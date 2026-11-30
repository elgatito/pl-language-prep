// Generates the writing sets (3 x a + b) with an LLM and validates them
// against the spec. Pure Dart (no Flutter imports).

import 'dart:math';

import '../exam/spec.dart';
import '../exam/writing_content.dart';
import 'generation.dart';
import 'llm.dart';
import 'prompts.dart';
import 'writing_forms.dart';

// Short forms for task a; everything else is a long form for task b.
const shortTextTypes = {
  'zyczenia',
  'pozdrowienia',
  'zaproszenie',
  'zawiadomienie',
  'ogloszenie',
};

const _taskSchema = {
  'type': 'object',
  'additionalProperties': false,
  'required': ['instruction', 'textType', 'targetWords', 'photoSpec'],
  'properties': {
    'instruction': {'type': 'string'},
    'textType': {'type': 'string'},
    'targetWords': {'type': 'integer'},
    'photoSpec': {'type': 'string'},
  },
};

Json _setsSchema(int n) => {
  'type': 'object',
  'additionalProperties': false,
  'required': ['sets'],
  'properties': {
    'sets': {
      'type': 'array',
      'minItems': n,
      'maxItems': n,
      'items': {
        'type': 'object',
        'additionalProperties': false,
        'required': ['a', 'b'],
        'properties': {'a': _taskSchema, 'b': _taskSchema},
      },
    },
  },
};

/// Rules the spec imposes on [sets]; empty when they conform.
List<String> validateWritingSets(ExamSpec spec, List<WritingSet> sets) {
  final w = spec.written.writing!;
  if (sets.length != w.setsToChooseFrom) {
    return ['expected ${w.setsToChooseFrom} sets, got ${sets.length}'];
  }
  final errors = <String>[];
  for (var s = 0; s < sets.length; s++) {
    final tasks = [sets[s].a, sets[s].b];
    for (var k = 0; k < tasks.length; k++) {
      final t = tasks[k];
      final r = w.tasks[k];
      final name = 'set ${s + 1}${r.id}';
      if (!spec.textTypes.contains(t.textType)) {
        errors.add('$name: unknown textType ${t.textType}');
      } else if (shortTextTypes.contains(t.textType) != (k == 0)) {
        errors.add(
          '$name: textType ${t.textType} is a '
          '${k == 0 ? 'long' : 'short'} form',
        );
      }
      if (t.targetWords < r.minWords || t.targetWords > r.maxWords) {
        errors.add('$name: targetWords must be ${r.minWords}-${r.maxWords}');
      }
      if (!t.instruction.trim().endsWith('${t.targetWords} słów')) {
        errors.add('$name: instruction must end with "${t.targetWords} słów"');
      }
      if (t.photoSpec != null && !r.photoPromptAllowed) {
        errors.add('$name: photoSpec is not allowed');
      }
    }
  }
  for (final k in ['a', 'b']) {
    final types = [
      for (final s in sets) k == 'a' ? s.a.textType : s.b.textType,
    ];
    if (types.toSet().length != types.length) {
      errors.add('task $k: text types must differ between sets');
    }
  }
  return errors;
}

String _prompt(ExamSpec spec, List<String> topics) {
  final w = spec.written.writing!;
  String range(WritingTask t) => '${t.minWords}-${t.maxWords}';
  final forms = [for (final t in spec.textTypes) '$t: ${writingForms[t]}']
      .join('\n');
  final photo = w.tasks[1].photoPromptAllowed
      ? 'Task b of at most one set may rely on a photograph (the instruction '
            'then says "Proszę wykorzystać tę fotografię."); photoSpec is '
            'then a Polish description of the scene (people, place, '
            'action). Otherwise photoSpec = "". Task a always has '
            'photoSpec = "".\n'
      : 'photoSpec is always "".\n';
  return 'Write ${w.setsToChooseFrom} writing sets for a ${spec.level} exam '
      'as the JSON object. Each set has task a (a SHORT form: one of '
      '${shortTextTypes.join(', ')}; ${range(w.tasks[0])} words) and task b '
      '(a LONG form: any other text type; ${range(w.tasks[1])} words). '
      'Text types must differ between the sets, separately for a and for b.\n'
      'Per task: instruction = the Polish task text in the official style '
      '(a situation such as "Jest Pani/Pan...", "Organizuje Pani/Pan..." '
      'plus what to write), ending with the required length as one number, '
      'e.g. "40 słów"; textType = the id; targetWords = that number.\n'
      '$photo'
      'Theme (use for situations; vary subtopics): ${topics.join(' | ')}\n\n'
      'Text types:\n$forms';
}

({List<WritingSet>? sets, List<String> errors}) _parse(ExamSpec spec, Json j) {
  try {
    final sets = [
      for (final s in j['sets'] as List) WritingSet.fromJson(s as Json),
    ];
    return (sets: sets, errors: validateWritingSets(spec, sets));
  } catch (_) {
    return (sets: null, errors: ['output does not match the schema']);
  }
}

/// Costs 1 LLM call, 2 when the first answer breaks a rule.
Future<({List<WritingSet> sets, List<String> topics})> generateWritingSets({
  required ExamSpec spec,
  required String provider,
  required String apiKey,
  required String model,
  required List<String> avoidTopics,
  required Random random,
  LlmCall llm = generateJson,
}) async {
  final fresh = spec.topics.where((t) => !avoidTopics.contains(t)).toList();
  final pool = fresh.isEmpty ? [...spec.topics] : fresh;
  pool.shuffle(random);
  final topics = pool.take(3).toList();

  final base = _prompt(spec, topics);
  final schema = _setsSchema(spec.written.writing!.setsToChooseFrom);
  Future<Json> call(String prompt) => llm(
    provider: provider,
    apiKey: apiKey,
    model: model,
    system: systemPrompt,
    prompt: prompt,
    schemaName: 'writing_sets',
    schema: schema,
    effort: 'medium',
  );

  var r = _parse(spec, await call(base));
  if (r.errors.isNotEmpty) {
    r = _parse(
      spec,
      await call(
        '$base\n\nYour previous answer was invalid, fix these errors:\n'
        '${r.errors.map((e) => '- $e').join('\n')}',
      ),
    );
  }
  if (r.errors.isNotEmpty) {
    throw GenerationException('invalid writing: ${r.errors.join('; ')}');
  }
  return (sets: r.sets!, topics: topics);
}
