// What is stored in attempt.resultJson once a session is done. Pure Dart.
//   {"modules": [{"id", "score", "max"}], "explanations": {"<itemRef>|<lang>": text}}

import 'content.dart';
import 'scoring.dart';
import 'session.dart';
import 'spec.dart';

Json buildResult(ExamSpec spec, WrittenContent content, ExamSession s) => {
  'modules': [
    for (final id in s.submitted)
      () {
        final m = spec.written.modules.firstWhere((m) => m.id == id);
        final r = scoreModule(
          m,
          content.modules.firstWhere((c) => c.id == id),
          s.answers,
        );
        return {'id': id, 'score': r.score, 'max': r.max};
      }(),
  ],
  'explanations': <String, String>{},
};

/// Pass/fail over the modules actually taken.
List<Verdict> verdicts(ExamSpec spec, Json result) =>
    evaluate(spec.written.passRule, spec.written.threshold, [
      for (final m in result['modules'] as List)
        Part(
          (m as Json)['id'] as String,
          'written',
          (m['score'] as num).toDouble(),
          (m['max'] as num).toDouble(),
        ),
    ]);
