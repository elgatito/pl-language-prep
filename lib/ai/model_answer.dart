// An exemplary answer for one writing task (SPEC F5 step 6). Pure Dart (no
// Flutter imports).

import 'dart:convert';

import '../exam/oral_content.dart';
import '../exam/spec.dart';
import '../exam/writing_content.dart';
import 'generation.dart';
import 'llm.dart';
import 'writing_forms.dart';

const _schema = {
  'type': 'object',
  'additionalProperties': false,
  'required': ['text'],
  'properties': {
    'text': {'type': 'string'},
  },
};

Future<String> generateModelAnswer({
  required ExamSpec spec,
  required WritingTaskContent task,
  required String provider,
  required String apiKey,
  required String model,
  LlmCall llm = generateJson,
}) async {
  final j = await llm(
    provider: provider,
    apiKey: apiKey,
    model: model,
    system:
        'You write model answers for the ${spec.level} Polish state '
        'certificate exam: correct natural Polish at exactly this level (no '
        'structures above it), the full layout of the text type, a clear '
        'structure, every point of the task covered.',
    prompt:
        'Task: ${task.instruction}\n'
        'Text type (${task.textType}): ${writingForms[task.textType]}\n'
        '${task.photoSpec == null ? '' : 'Photo given to the candidate: ${task.photoSpec}\n'}'
        'Length: ${task.targetWords} words (count hyphenated words as one).\n'
        'Return the answer text only, with line breaks as in handwriting.',
    schemaName: 'model_answer',
    schema: _schema,
    effort: 'medium',
  );
  final text = j['text'];
  if (text is! String || text.trim().isEmpty) {
    throw GenerationException('empty model answer');
  }
  return text;
}

/// An exemplary answer for one oral task of [set]: the photo description
/// (general to detail), the monologue (introduction, aspects, conclusion) or
/// a sample dialogue for the role card.
Future<String> generateOralModelAnswer({
  required ExamSpec spec,
  required OralSet set,
  required OralPhase phase,
  required String provider,
  required String apiKey,
  required String model,
  LlmCall llm = generateJson,
}) async {
  final m = set.monologue;
  final d = set.dialogue;
  final (task, form) = switch (phase) {
    OralPhase.photo => (
      '${set.photo.instruction}\nScene: ${jsonEncode(set.photo.sceneSpec.toJson())}',
      'A spoken description ordered from general to detail: people '
          '(appearance, clothing, emotions, relations, profession), place and '
          'positions (na pierwszym/drugim planie, z prawej strony, w głębi), '
          'colours, weather, season, time of day, mood, actions, what '
          'happened before and what will happen next. Use that vocabulary.',
    ),
    OralPhase.monologue => (
      '${m.instruction}${m.points.isEmpty ? '' : '\nPoints: ${m.points.join('; ')}'}',
      'One continuous speech: introduction, several aspects, conclusion, '
          'joined by linking phrases (na początku, kolejną sprawą, na '
          'końcu...).',
    ),
    OralPhase.dialogue => (
      '${d.situation}\nCandidate: ${d.candidateRole}. Examiner: '
          '${d.examinerRole}. Register: ${d.register}. Goals: ${d.goals.join('; ')}',
      'A dialogue of lines "Egzaminator: ..." and "Zdający: ..." in which '
          'the candidate opens, achieves every goal and closes, with polite '
          'forms fitting the register (Pan/Pani or ty).',
    ),
    OralPhase.warmup => throw ArgumentError('no model answer for warm-up'),
  };
  final minutes = spec.oral.tasks.firstWhere((t) => t.id == phase.name).minutes;
  final j = await llm(
    provider: provider,
    apiKey: apiKey,
    model: model,
    system:
        'You write model answers for the ${spec.level} Polish state '
        'certificate oral exam: natural spoken Polish at exactly this level '
        '(no structures above it), of a length a candidate can say in '
        '$minutes minutes at most.',
    prompt: 'Task: $task\n$form\nReturn the answer text only.',
    schemaName: 'oral_model_answer',
    schema: _schema,
    effort: 'medium',
  );
  final text = j['text'];
  if (text is! String || text.trim().isEmpty) {
    throw GenerationException('empty model answer');
  }
  return text;
}
