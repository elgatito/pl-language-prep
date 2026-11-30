// What is stored in attempt.resultJson once a session is done. Pure Dart.
//   {"modules": [{"id", "score", "max"}], "explanations": {"<itemRef>|<lang>": text},
//    "disputed": [itemRef]}  (items reported as having a wrong key; not scored)

import 'content.dart';
import 'scoring.dart';
import 'session.dart';
import 'spec.dart';

Json buildResult(ExamSpec spec, WrittenContent content, ExamSession s) {
  Module module(String id) =>
      spec.written.modules.firstWhere((m) => m.id == id);
  final set = int.tryParse(s.answers[writingSetRef] ?? '');
  final taken = s.submitted.contains('writing');
  return {
    'modules': [
      for (final id in s.submitted)
        if (id != 'writing')
          () {
            final r = scoreModule(
              module(id),
              content.modules.firstWhere((c) => c.id == id),
              s.answers,
            );
            return {'id': id, 'score': r.score, 'max': r.max};
          }()
        // No set chosen: nothing to grade. Otherwise the module row is added
        // when grading finishes (writing_flow.dart).
        else if (set == null)
          {'id': id, 'score': 0.0, 'max': module(id).maxPoints},
    ],
    if (taken && set != null) 'writing': writingStart(set),
    'explanations': <String, String>{},
  };
}

/// Scores of the closed modules again, after [result]'s "disputed" changed.
/// Writing keeps its grade.
void applyDisputes(
  ExamSpec spec,
  WrittenContent content,
  Map<String, String> answers,
  Json result,
) {
  final disputed = {...?(result['disputed'] as List?)?.cast<String>()};
  for (final m in result['modules'] as List) {
    if (m['id'] == 'writing') continue;
    final r = scoreModule(
      spec.written.modules.firstWhere((x) => x.id == m['id']),
      content.modules.firstWhere((c) => c.id == m['id']),
      answers,
      disputed,
    );
    m
      ..['score'] = r.score
      ..['max'] = r.max;
  }
}

/// Key of the chosen writing set in the session's answers.
const writingSetRef = 'writing/set';

/// The writing part of a result before any page is added. [status] moves
/// capture -> confirm -> pending -> graded; texts and pages are never dropped.
///   {"status", "set", "pages": [media path], "transcription": {a,b,notes},
///    "confirmed": {a,b}, "edits": [{task,original,confirmed}],
///    "grade": WritingGrade json, "modelAnswers": {a,b}}
Json writingStart(int set) => {
  'status': 'capture',
  'set': set,
  'pages': <String>[],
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
