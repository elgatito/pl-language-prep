// Generates the listening module with an LLM, validates it against the spec
// and self-checks it; same flow as generateModule. Pure Dart.

import 'dart:convert';
import 'dart:math';

import '../exam/listening_content.dart';
import '../exam/spec.dart';
import 'generation.dart';
import 'listening_prompts.dart';
import 'llm.dart';
import 'prompts.dart';

Module _module(ExamSpec spec) =>
    spec.written.modules.firstWhere((m) => m.id == 'listening');

Json _moduleSchema(Module m) => {
  'type': 'object',
  'additionalProperties': false,
  'required': [for (var i = 1; i <= m.tasks.length; i++) 't$i'],
  'properties': {
    for (var i = 0; i < m.tasks.length; i++)
      't${i + 1}': listeningTaskSchemas[m.tasks[i].type]!,
  },
};

// The box also holds the example's own entry, as in the official paper.
int _boxSize(Task t) => t.items + 1 + (t.distractors ?? 0);

String _brief(int n, Task t) {
  final parts = [
    '${t.items} items, played ${t.plays ?? 1} time(s)',
    if (t.options != null) '${t.options} options per item',
    if (t.type == 'match_columns')
      'box of ${_boxSize(t)} entries: one per item, one for the example, '
          '${t.distractors ?? 0} unused',
    if (t.type == 'match_images')
      '${_boxSize(t)} illustrations, matched one-to-one: one per item, one for the example, ${t.distractors ?? 0} unused (every answer index, the example\'s included, is different)',
  ];
  return 't$n (${t.type}): ${parts.join(', ')}. ${listeningNotes[t.type]}';
}

String _prompt(Module m, ExamSpec spec, List<String> topics) =>
    'Write the module "listening" of a ${spec.level} exam as the JSON object '
    'with one property per task, in this order.\n'
    'Theme (use for the scripts; vary subtopics): ${topics.join(' | ')}\n\n'
    '$listeningStyle\n'
    '${[for (var i = 0; i < m.tasks.length; i++) _brief(i + 1, m.tasks[i])].join('\n\n')}';

String _flat(String s) =>
    s.toLowerCase().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).join(' ');

/// Rules the spec imposes on [c]; empty when it conforms.
List<String> validateListening(Module spec, ListeningContent c) {
  final errors = <String>[];
  if (c.tasks.length != spec.tasks.length) {
    return ['expected ${spec.tasks.length} tasks, got ${c.tasks.length}'];
  }
  for (var n = 0; n < spec.tasks.length; n++) {
    final t = spec.tasks[n];
    final tc = c.tasks[n];
    final tag = 't${n + 1}';
    void err(String where, String m) => errors.add('$tag $where: $m');

    void recording(String where, Recording r, {required bool wanted}) {
      if (!wanted) {
        if (r.segments.isNotEmpty) err(where, 'must have no recording');
        return;
      }
      if (r.segments.isEmpty) err(where, 'recording is empty');
      final genders = <String, String>{};
      for (final s in r.segments) {
        if (s.text.trim().isEmpty) err(where, 'empty segment text');
        if (s.speaker.trim().isEmpty) err(where, 'empty speaker id');
        if (!const {'f', 'm'}.contains(s.gender)) {
          err(where, 'speaker ${s.speaker} needs gender f or m');
        } else if (genders.putIfAbsent(s.speaker, () => s.gender) != s.gender) {
          err(where, 'speaker ${s.speaker} changes gender');
        }
      }
      if (t.type == 'mc_situation' && r.segments.length != 1) {
        err(where, 'must be one utterance');
      }
      if (t.type == 'mc_dialogue' && genders.length < 2) {
        err(where, 'needs two speakers');
      }
    }

    if (tc.type != t.type) err('', 'type must be ${t.type}');
    if (tc.items.length != t.items) {
      err('', 'expected ${t.items} items, got ${tc.items.length}');
    }
    if (tc.instruction.trim().isEmpty) err('', 'empty instruction');
    if (tc.plays != (t.plays ?? 1)) err('', 'plays must be ${t.plays ?? 1}');

    final shared = t.type == 'true_false' || t.type == 'match_columns';
    recording('recording', tc.recording, wanted: shared);
    final boxed = t.type == 'match_columns';
    final images = t.type == 'match_images';
    if (boxed && tc.box.length != _boxSize(t)) {
      err('', 'box needs ${_boxSize(t)} entries, got ${tc.box.length}');
    }
    if (!boxed && tc.box.isNotEmpty) err('', 'box must be empty');
    if (images) {
      if (tc.imageSpecs.length != _boxSize(t) ||
          tc.imageSpecs.any((s) => s.trim().isEmpty)) {
        err('', 'needs ${_boxSize(t)} non-empty imageSpecs');
      }
    } else if (tc.imageSpecs.isNotEmpty) {
      err('', 'imageSpecs must be empty');
    }

    final used = <int>{};
    for (var i = 0; i <= tc.items.length; i++) {
      final item = i == 0 ? tc.example : tc.items[i - 1];
      final where = i == 0 ? 'example' : 'item $i';
      recording(where, item.recording, wanted: !shared);
      // The script must not be printed on the answer sheet.
      for (final r in [item.recording, tc.recording]) {
        final script = _flat(r.segments.map((s) => s.text).join(' '));
        if (script.isNotEmpty &&
            [
              item.prompt,
              ...item.options,
            ].any((x) => _flat(x).contains(script))) {
          err(where, 'prompt or options repeat the recording text');
        }
      }
      if (item.prompt.trim().isEmpty) err(where, 'empty prompt');
      final a = item.answers.length == 1 ? item.answers[0] : null;
      if (a == null) {
        err(where, 'needs exactly one answer');
      } else if (t.options != null) {
        final k = int.tryParse(a);
        if (item.options.length != t.options ||
            item.options.any((o) => o.trim().isEmpty)) {
          err(where, 'needs ${t.options} options');
        }
        if (k == null || k < 0 || k >= item.options.length) {
          err(where, 'answer must be one valid option index');
        }
      } else if (t.type == 'true_false') {
        if (a != 'TAK' && a != 'NIE') err(where, 'answer must be TAK or NIE');
      } else {
        final k = int.tryParse(a);
        final size = boxed ? tc.box.length : tc.imageSpecs.length;
        if (k == null || k < 0 || k >= size) {
          err(where, 'answer must be one valid index');
        } else if (!used.add(k)) {
          err(where, 'entry $k is used twice');
        }
      }
    }
  }
  return errors;
}

({ListeningContent? content, List<String> errors}) _parse(Module m, Json json) {
  try {
    final c = ListeningContent([
      for (var i = 1; i <= m.tasks.length; i++)
        ListeningTask.fromJson({
          ...json['t$i'] as Json,
          'plays': m.tasks[i - 1].plays ?? 1,
        }),
    ]);
    return (content: c, errors: validateListening(m, c));
  } catch (_) {
    return (content: null, errors: ['output does not match the schema']);
  }
}

/// Generates the listening module. Same call budget as [generateModule]:
/// 2 LLM calls at best, 6 at worst.
Future<({ListeningContent content, List<String> topics})> generateListening({
  required ExamSpec spec,
  required String provider,
  required String apiKey,
  required String model,
  required List<String> avoidTopics,
  required Random random,
  LlmCall llm = generateJson,
}) async {
  final m = _module(spec);
  final topics = pickTopics(spec, avoidTopics, random);

  Future<Json> call(String system, String prompt, String name, Json schema) =>
      llm(
        provider: provider,
        apiKey: apiKey,
        model: model,
        system: system,
        prompt: prompt,
        schemaName: name,
        schema: schema,
        effort: 'medium',
      );

  Future<ListeningContent> generate(String feedback) async {
    final base = _prompt(m, spec, topics) + feedback;
    final schema = _moduleSchema(m);
    var r = _parse(m, await call(systemPrompt, base, 'listening', schema));
    if (r.errors.isNotEmpty) {
      r = _parse(
        m,
        await call(
          systemPrompt,
          '$base\n\nYour previous answer was invalid, fix these errors:\n'
              '${r.errors.map((e) => '- $e').join('\n')}',
          'listening',
          schema,
        ),
      );
    }
    if (r.errors.isNotEmpty) {
      throw GenerationException('invalid listening: ${r.errors.join('; ')}');
    }
    return r.content!;
  }

  Future<List<String>> selfCheck(ListeningContent c) async {
    final out = await call(
      selfCheckSystemPrompt,
      '$listeningSelfCheckInstructions\nModule JSON (tasks in order, t1 = '
          'first; recordings are the scripts):\n'
          '${[for (var i = 0; i < c.tasks.length; i++) 't${i + 1}: ${jsonEncode(c.tasks[i].toJson())}'].join('\n')}',
      'problems',
      problemsSchema,
    );
    return [
      for (final p in out['problems'] as List)
        't${(p as Json)['task']} item ${p['item']}: ${p['problem']}',
    ];
  }

  var content = await generate('');
  var problems = await selfCheck(content);
  if (problems.isNotEmpty) {
    content = await generate(
      '\n\nAn earlier draft had these problems, avoid them:\n'
      '${problems.map((p) => '- $p').join('\n')}',
    );
    problems = await selfCheck(content);
    if (problems.isNotEmpty) {
      throw GenerationException('self-check: ${problems.join('; ')}');
    }
  }
  return (content: content, topics: topics);
}
