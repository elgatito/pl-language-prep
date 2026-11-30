// Generates one written module (reading or grammar) with an LLM, validates it
// against the spec and self-checks it. Pure Dart (no Flutter imports).

import 'dart:convert';
import 'dart:math';

import '../exam/content.dart';
import '../exam/spec.dart';
import 'llm.dart';
import 'prompts.dart';

/// The shape of [generateJson]; tests and the CLI inject their own.
typedef LlmCall = Future<Json> Function({
  required String provider,
  required String apiKey,
  required String model,
  required String system,
  required String prompt,
  required String schemaName,
  required Json schema,
  String effort,
});

class GenerationException implements Exception {
  GenerationException(this.message);
  final String message;

  @override
  String toString() => 'GenerationException: $message';
}

// Spec task type -> content type (same shape).
const _alias = {'mc_fragments': 'mc', 'match_titles': 'matching'};
const _choice = {'mc', 'lexical_choice', 'choose_form'};
const _index = {'matching', 'insert_fragments'};
const _boxed = {'matching', 'insert_fragments', 'fill_from_box'};

String _contentType(Task t) => _alias[t.type] ?? t.type;

Module _module(ExamSpec spec, String id) =>
    spec.written.modules.firstWhere((m) => m.id == id);

Json _moduleSchema(Module m) => {
  'type': 'object',
  'additionalProperties': false,
  'required': [for (var i = 1; i <= m.tasks.length; i++) 't$i'],
  'properties': {
    for (var i = 0; i < m.tasks.length; i++)
      't${i + 1}': taskSchemas[_contentType(m.tasks[i])]!,
  },
};

const problemsSchema = {
  'type': 'object',
  'additionalProperties': false,
  'required': ['problems'],
  'properties': {
    'problems': {
      'type': 'array',
      'items': {
        'type': 'object',
        'additionalProperties': false,
        'required': ['task', 'item', 'problem'],
        'properties': {
          'task': {'type': 'integer'},
          'item': {'type': 'integer'},
          'problem': {'type': 'string'},
        },
      },
    },
  },
};

String _taskBrief(int n, Task t) {
  final ct = _contentType(t);
  final parts = [
    '${t.items} items',
    if (_choice.contains(ct)) '${t.options ?? 3} options per item',
    if (_boxed.contains(ct))
      'the box has ${_boxSize(t)} entries: one per item, one for the '
          'example, plus ${t.distractors ?? 0} unused',
  ];
  return 't$n (${t.type}${t.area == null ? '' : ', area: ${t.area}'}): '
      '${parts.join(', ')}. ${taskNotes[t.type]}'
      '${t.area == null ? '' : ' Area: ${areaNotes[t.area]}'}';
}

// The box also holds the example's own entry (as in the official paper).
int _boxSize(Task t) => t.items + 1 + (t.distractors ?? 0);

String _prompt(Module m, ExamSpec spec, List<String> topics) =>
    'Write the module "${m.id}" of a ${spec.level} exam as the JSON object '
    'with one property per task, in this order.\n'
    'Theme (use for the texts; vary subtopics): ${topics.join(' | ')}\n\n'
    '${[for (var i = 0; i < m.tasks.length; i++) _taskBrief(i + 1, m.tasks[i])].join('\n\n')}';

/// Rules the spec imposes on [c]; empty when it conforms.
List<String> validateModule(Module spec, ModuleContent c) {
  final errors = <String>[];
  if (c.tasks.length != spec.tasks.length) {
    return ['expected ${spec.tasks.length} tasks, got ${c.tasks.length}'];
  }
  for (var n = 0; n < spec.tasks.length; n++) {
    final t = spec.tasks[n];
    final tc = c.tasks[n];
    final ct = _contentType(t);
    void err(int item, String m) =>
        errors.add('t${n + 1}${item == 0 ? ' example' : ' item $item'}: $m');
    if (tc.type != ct) errors.add('t${n + 1}: type must be $ct');
    if (tc.items.length != t.items) {
      errors.add(
        't${n + 1}: expected ${t.items} items, got ${tc.items.length}',
      );
    }
    if (tc.instruction.trim().isEmpty) {
      errors.add('t${n + 1}: empty instruction');
    }
    if (_boxed.contains(ct) && tc.box.length != _boxSize(t)) {
      errors.add(
        't${n + 1}: box needs ${_boxSize(t)} entries, got ${tc.box.length}',
      );
    }
    if (ct == 'insert_fragments') {
      for (var g = 0; g <= t.items; g++) {
        if (!tc.passage.contains('[$g]')) {
          errors.add('t${n + 1}: passage lacks gap [$g]');
        }
      }
    }
    final used = <int>{};
    for (var i = 0; i <= tc.items.length; i++) {
      final item = i == 0 ? tc.example : tc.items[i - 1];
      if (item.prompt.trim().isEmpty) err(i, 'empty prompt');
      if (item.answers.isEmpty || item.answers.any((a) => a.trim().isEmpty)) {
        err(i, 'needs non-empty answers');
        continue;
      }
      if (_choice.contains(ct)) {
        final want = t.options ?? 3;
        final a = item.answers.length == 1
            ? int.tryParse(item.answers[0])
            : null;
        if (item.options.length != want) err(i, 'needs $want options');
        if (a == null || a < 0 || a >= item.options.length) {
          err(i, 'answers must be one valid option index');
        }
      } else if (_index.contains(ct)) {
        final a = item.answers.length == 1
            ? int.tryParse(item.answers[0])
            : null;
        if (a == null || a < 0 || a >= tc.box.length) {
          err(i, 'answers must be one valid box index');
        } else if (!used.add(a)) {
          err(i, 'box entry $a is used twice');
        }
      } else if (ct == 'true_false') {
        if (item.answers.length != 1 ||
            !const {'TAK', 'NIE'}.contains(item.answers[0])) {
          err(i, 'answer must be TAK or NIE');
        }
      }
    }
  }
  return errors;
}

/// Parses the model output, converting shape surprises into error strings.
({ModuleContent? content, List<String> errors}) _parse(Module m, Json json) {
  try {
    final content = ModuleContent(
      id: m.id,
      tasks: [
        for (var i = 1; i <= m.tasks.length; i++)
          TaskContent.fromJson(json['t$i'] as Json),
      ],
    );
    return (content: content, errors: validateModule(m, content));
  } catch (_) {
    return (content: null, errors: ['output does not match the schema']);
  }
}

/// One or two random topics, preferring ones not in [avoid].
List<String> pickTopics(ExamSpec spec, List<String> avoid, Random random) {
  final fresh = spec.topics.where((t) => !avoid.contains(t)).toList();
  final pool = fresh.isEmpty ? [...spec.topics] : fresh;
  pool.shuffle(random);
  return pool.take(1 + random.nextInt(2)).toList();
}

/// Generates the content for [moduleId] ('reading' or 'grammar'). Costs 2 LLM
/// calls at best (generate + self-check), 6 at worst (each generation retried
/// once on validation errors, one regeneration after self-check problems).
Future<({ModuleContent content, List<String> topics})> generateModule({
  required ExamSpec spec,
  required String moduleId,
  required String provider,
  required String apiKey,
  required String model,
  required List<String> avoidTopics,
  required Random random,
  LlmCall llm = generateJson,
}) async {
  final m = _module(spec, moduleId);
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

  Future<ModuleContent> generate(String feedback) async {
    final base = _prompt(m, spec, topics) + feedback;
    final schema = _moduleSchema(m);
    var r = _parse(m, await call(systemPrompt, base, moduleId, schema));
    if (r.errors.isNotEmpty) {
      r = _parse(
        m,
        await call(
          systemPrompt,
          '$base\n\nYour previous answer was invalid, fix these errors:\n'
          '${r.errors.map((e) => '- $e').join('\n')}',
          moduleId,
          schema,
        ),
      );
    }
    if (r.errors.isNotEmpty) {
      throw GenerationException('invalid $moduleId: ${r.errors.join('; ')}');
    }
    return r.content!;
  }

  Future<List<String>> selfCheck(ModuleContent c) async {
    final out = await call(
      selfCheckSystemPrompt,
      '$selfCheckInstructions\nModule JSON (tasks in order, t1 = first):\n'
          '${_numbered(c)}',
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

String _numbered(ModuleContent c) => [
  for (var i = 0; i < c.tasks.length; i++)
    't${i + 1}: ${jsonEncode(c.tasks[i].toJson())}',
].join('\n');
