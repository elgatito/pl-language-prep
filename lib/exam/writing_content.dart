// One writing task and a set of two, as generated; the contract between the
// generator, the UI and grading. Pure Dart (no Flutter imports).

import 'spec.dart';

class WritingTaskContent {
  WritingTaskContent({
    required this.instruction,
    required this.textType,
    required this.targetWords,
    this.photoSpec,
  });

  WritingTaskContent.fromJson(Json j)
    : instruction = j['instruction'] as String,
      textType = j['textType'] as String,
      targetWords = j['targetWords'] as int,
      photoSpec = (j['photoSpec'] as String?)?.trim().isEmpty ?? true
          ? null
          : j['photoSpec'] as String;

  final String instruction; // Polish, ends with the required "N słów"
  final String textType; // a spec textTypes id
  final int targetWords;
  // Polish scene description for the image pipeline; task b only.
  final String? photoSpec;

  Json toJson() => {
    'instruction': instruction,
    'textType': textType,
    'targetWords': targetWords,
    'photoSpec': photoSpec ?? '',
  };
}

class WritingSet {
  WritingSet({required this.a, required this.b});

  WritingSet.fromJson(Json j)
    : a = WritingTaskContent.fromJson(j['a'] as Json),
      b = WritingTaskContent.fromJson(j['b'] as Json);

  final WritingTaskContent a;
  final WritingTaskContent b;

  Json toJson() => {'a': a.toJson(), 'b': b.toJson()};
}
