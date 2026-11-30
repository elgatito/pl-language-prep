// One-item explanation in the user's native language. Pure Dart.

import '../exam/answer_text.dart';
import '../exam/content.dart';
import 'generation.dart';

const languageNames = {
  'en': 'English',
  'pl': 'Polish',
  'uk': 'Ukrainian',
  'be': 'Belarusian',
  'ru': 'Russian',
};

const _schema = {
  'type': 'object',
  'additionalProperties': false,
  'required': ['explanation'],
  'properties': {
    'explanation': {'type': 'string'},
  },
};

Future<String> explainItem({
  required LlmCall llm,
  required String provider,
  required String apiKey,
  required String model,
  required String nativeLang,
  required TaskContent task,
  required Item item,
  required String? userAnswer,
  String? transcript, // listening: what the recording says
}) async {
  final lang = languageNames[nativeLang] ?? nativeLang;
  final r = await llm(
    provider: provider,
    apiKey: apiKey,
    model: model,
    system:
        'You are a Polish teacher helping a learner after a Polish state '
        'certificate exam. Reply in $lang; quote Polish words as they are.',
    prompt: [
      'Task (${task.type}): ${task.instruction}',
      if (task.passage.isNotEmpty) 'Passage: ${task.passage}',
      if (transcript != null && transcript.isNotEmpty)
        'Recording transcript:\n$transcript',
      if (task.box.isNotEmpty) 'Box: ${task.box.join(' | ')}',
      'Item: ${item.prompt}',
      if (item.options.isNotEmpty) 'Options: ${item.options.join(' | ')}',
      'Correct: ${correctText(task, item)}',
      'Learner answered: ${userAnswer == null ? '(nothing)' : answerText(task, item, userAnswer)}',
      'Explain in 2-3 short sentences the rule or reason behind the correct '
          'answer and, if the learner was wrong, why theirs does not work.',
    ].join('\n'),
    schemaName: 'explanation',
    schema: _schema,
    effort: 'low',
  );
  return (r['explanation'] as String).trim();
}
