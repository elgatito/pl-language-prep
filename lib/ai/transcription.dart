// Handwriting transcription (SPEC F5 step 3): page photos or PDFs to the
// writer's exact text for task a and b. Pure Dart (no Flutter imports).

import '../exam/spec.dart';
import 'generation.dart';
import 'llm.dart';

/// [LlmCall] plus page attachments; [generateJson] fits both.
typedef VisionCall = Future<Json> Function({
  required String provider,
  required String apiKey,
  required String model,
  required String system,
  required String prompt,
  required String schemaName,
  required Json schema,
  String effort,
  List<Attachment> attachments,
});

const _system = '''
You transcribe handwritten Polish exam answers from photos or scans, as a scribe, not an editor.
- Copy exactly what is written, keeping every spelling, grammar, punctuation and capitalisation error and the layout cues (place and date, greeting, signature, paragraphs). Never correct, complete or improve anything.
- A word you cannot read with confidence is written as [nieczytelne]. Do not guess.
- Crossed-out text is omitted. The answers to task a and task b are separate texts; the writer marks them with "a"/"b" labels or they follow the task order.
- In notes (English) report anything the reviewer should check: doubtful letters, missing pages, a text you could not assign to a or b. Empty list if none.
''';

const _schema = {
  'type': 'object',
  'additionalProperties': false,
  'required': ['a', 'b', 'notes'],
  'properties': {
    'a': {'type': 'string'},
    'b': {'type': 'string'},
    'notes': {
      'type': 'array',
      'items': {'type': 'string'},
    },
  },
};

Future<({String a, String b, List<String> notes})> transcribePages({
  required List<Attachment> pages,
  required String provider,
  required String apiKey,
  required String model,
  VisionCall llm = generateJson,
}) async {
  if (pages.isEmpty) throw GenerationException('no pages to transcribe');
  final j = await llm(
    provider: provider,
    apiKey: apiKey,
    model: model,
    system: _system,
    prompt:
        'The ${pages.length} attached page(s) are in order. Transcribe the '
        'answers to task a (short form) and task b (long form).',
    schemaName: 'transcription',
    schema: _schema,
    effort: 'medium',
    attachments: pages,
  );
  final a = j['a'], b = j['b'], notes = j['notes'];
  if (a is! String || b is! String || notes is! List) {
    throw GenerationException('transcription does not match the schema');
  }
  return (a: a, b: b, notes: [for (final n in notes) '$n']);
}
