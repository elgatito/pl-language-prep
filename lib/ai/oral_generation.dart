// Generates the oral test (warm-up + 3 sets of photo, monologue, dialogue)
// with an LLM, validates it against the spec and self-checks it. Pure Dart
// (no Flutter imports).

import 'dart:convert';
import 'dart:math';

import '../exam/oral_content.dart';
import '../exam/spec.dart';
import 'generation.dart';
import 'llm.dart';
import 'prompts.dart';

/// Rules the spec and SPEC §1.5 impose on [test]; empty when it conforms.
List<String> validateOralTest(ExamSpec spec, OralTest test) {
  final n = spec.oral.setsToDraw ?? 3;
  final errors = <String>[];
  if (test.warmup.length < 3 ||
      test.warmup.length > 4 ||
      test.warmup.any((q) => q.trim().isEmpty)) {
    errors.add('warmup needs 3-4 non-empty questions');
  }
  if (test.sets.length != n) {
    return [...errors, 'expected $n sets, got ${test.sets.length}'];
  }
  for (var i = 0; i < n; i++) {
    final s = test.sets[i];
    void err(String m) => errors.add('set ${i + 1}: $m');
    if (!spec.topics.contains(s.topic)) err('topic must be one of the topics');
    if (s.photo.instruction != photoInstruction) {
      err('photo instruction must be exactly "$photoInstruction"');
    }
    final sc = s.photo.sceneSpec;
    if (sc.people.length < 2 || sc.people.length > 4) {
      err('scene needs 2-4 people');
    }
    final texts = [
      sc.place,
      sc.foreground,
      sc.background,
      sc.leftRight,
      sc.colours,
      sc.weather,
      sc.season,
      sc.timeOfDay,
      sc.mood,
      sc.before,
      sc.after,
      sc.description,
      for (final p in sc.people) ...p.values,
      ...sc.actions,
    ];
    if (texts.any((t) => t.trim().isEmpty) || sc.actions.isEmpty) {
      err('scene has an empty field');
    }
    final m = s.monologue;
    final needsPoints =
        m.variant == 'topic_plan' || m.variant == 'topic_questions';
    if (m.instruction.trim().isEmpty) err('empty monologue instruction');
    if (!monologueVariants.contains(m.variant)) {
      err('unknown monologue variant ${m.variant}');
    } else if (needsPoints ? m.points.length < 2 : m.points.isNotEmpty) {
      err(
        needsPoints
            ? '${m.variant} needs at least 2 points'
            : '${m.variant} must have no points',
      );
    }
    final d = s.dialogue;
    if (d.situation.trim().isEmpty || d.examinerRole.trim().isEmpty) {
      err('empty dialogue card');
    }
    if (!dialogueRoles.contains(d.candidateRole)) {
      err('unknown candidateRole ${d.candidateRole}');
    }
    if (!dialogueRegisters.contains(d.register)) {
      err('unknown register ${d.register}');
    }
    if (d.goals.length < 2 || d.goals.any((g) => g.trim().isEmpty)) {
      err('dialogue needs at least 2 goals');
    }
  }
  for (final (name, values) in [
    ('topic', [for (final s in test.sets) s.topic]),
    ('monologue variant', [for (final s in test.sets) s.monologue.variant]),
    ('candidateRole', [for (final s in test.sets) s.dialogue.candidateRole]),
  ]) {
    if (values.toSet().length != values.length) {
      errors.add('$name must differ between sets');
    }
  }
  final registers = {for (final s in test.sets) s.dialogue.register};
  if (registers.length < 2) {
    errors.add('use both formal and informal dialogues');
  }
  return errors;
}

String _prompt(ExamSpec spec, List<String> topics) =>
    'Write one ${spec.level} oral exam as the JSON object: 3-4 warm-up '
    'questions and ${topics.length} sets, set i on topic i (copy the topic '
    'text exactly into "topic"): ${topics.join(' | ')}\n'
    'Warm-up: short Polish questions about the candidate (introduction, '
    'origin, daily life, why Polish).\n'
    'Per set:\n'
    '- photo: instruction exactly "$photoInstruction". sceneSpec describes an '
    'ORIGINAL, photographable everyday scene on the set topic with 2-4 '
    'people. Cover every point: place; per person appearance, clothing, '
    'emotion, relation to the others, a guessable profession; foreground, '
    'background and who/what is left/right; colours; weather, season, time '
    'of day; mood; what each person is doing (actions, one entry each); what '
    'happened before and what will happen next. English or Polish keywords '
    'are fine in the fields, description = one Polish paragraph of the scene. '
    'No text, signs, brands, logos or real people in the scene.\n'
    '- monologue: instruction = a Polish task card on a topic related to the '
    'set. variant: topic (just a topic), topic_plan (topic + 3-4 plan points '
    'in points), topic_questions (topic + 3-4 guiding questions in points) '
    'or opinion (an opinion to agree or disagree with, "Proszę uzasadnić"). '
    'points is [] for topic and opinion. Use a different variant in every '
    'set.\n'
    '- dialogue: situation = the Polish role-play card (a concrete everyday '
    'situation: booking, persuading, asking for information, apologising, '
    'inviting...). candidateRole is one of ${dialogueRoles.join(', ')} and '
    'differs between sets; examinerRole = who the examiner plays (Polish). '
    'register formal (Pan/Pani) or informal; use both across the sets. goals '
    '= 2-4 things the candidate must achieve (Polish).\n'
    'Language level: ${spec.level}. Everything the candidate reads is Polish.';

const _oralSystem = '''
You are an author of official-style ORAL task sets for the Polish state certificate exam (certyfikat znajomości języka polskiego jako obcego).
- Everything the candidate reads or hears (task cards, questions) is in Polish only, at the requested CEFR level; do not use structures above it.
- Everything is ORIGINAL: never reproduce or closely paraphrase a real exam paper.
- Situations are realistic and everyday. Photo scenes are ones a candidate at that level can describe with the vocabulary of the topic.
- Role cards force the candidate to achieve their goals by speaking with the examiner; the examiner's role must be able to resist or ask questions.
''';

const _selfCheck = '''
Check every set of the oral exam:
- the scene can be shown in one still photograph and is consistent: people count, actions, positions, before/after and the Polish description agree;
- the scene has no text, brands or real people and is original;
- the monologue card is clear, fits the level and its variant matches points;
- the role-play card is realistic, the register fits the roles, and every goal can be achieved by talking with the examiner;
- the Polish is correct and natural.
Return {"problems":[{"task":<set number, 1-based>,"item":0,"problem":"<short description>"}]}.
''';

({OralTest? test, List<String> errors}) _parse(ExamSpec spec, Json j) {
  try {
    final test = OralTest.fromJson(j);
    return (test: test, errors: validateOralTest(spec, test));
  } catch (_) {
    return (test: null, errors: ['output does not match the schema']);
  }
}

/// Costs 2 LLM calls at best (generate + self-check), 6 at worst (each
/// generation retried once on validation errors, one regeneration after
/// self-check problems).
Future<({OralTest test, List<String> topics})> generateOralTest({
  required ExamSpec spec,
  required String provider,
  required String apiKey,
  required String model,
  required List<String> avoidTopics,
  required Random random,
  LlmCall llm = generateJson,
}) async {
  final n = spec.oral.setsToDraw ?? 3;
  final topics = <String>[];
  while (topics.length < n) {
    // pickTopics falls back to the whole list once the fresh ones run out,
    // so a repeat is possible then; draw again.
    final t = pickTopics(spec, [...avoidTopics, ...topics], random).first;
    if (!topics.contains(t)) topics.add(t);
  }
  final schema = oralTestSchema(n);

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

  Future<OralTest> generate(String feedback) async {
    final base = _prompt(spec, topics) + feedback;
    var r = _parse(spec, await call(_oralSystem, base, 'oral_test', schema));
    if (r.errors.isNotEmpty) {
      r = _parse(
        spec,
        await call(
          _oralSystem,
          '$base\n\nYour previous answer was invalid, fix these errors:\n'
              '${r.errors.map((e) => '- $e').join('\n')}',
          'oral_test',
          schema,
        ),
      );
    }
    if (r.errors.isNotEmpty) {
      throw GenerationException('invalid oral: ${r.errors.join('; ')}');
    }
    return r.test!;
  }

  Future<List<String>> selfCheck(OralTest t) async {
    final out = await call(
      selfCheckSystemPrompt,
      '$_selfCheck\nOral exam JSON:\n${jsonEncode(t.toJson())}',
      'problems',
      problemsSchema,
    );
    return [
      for (final p in out['problems'] as List)
        'set ${(p as Json)['task']}: ${p['problem']}',
    ];
  }

  var test = await generate('');
  var problems = await selfCheck(test);
  if (problems.isNotEmpty) {
    test = await generate(
      '\n\nAn earlier draft had these problems, avoid them:\n'
      '${problems.map((p) => '- $p').join('\n')}',
    );
    problems = await selfCheck(test);
    if (problems.isNotEmpty) {
      throw GenerationException('self-check: ${problems.join('; ')}');
    }
  }
  return (test: test, topics: topics);
}
