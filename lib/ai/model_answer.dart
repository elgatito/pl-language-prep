// An exemplary answer for one writing task (SPEC F5 step 6). Pure Dart (no
// Flutter imports).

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
