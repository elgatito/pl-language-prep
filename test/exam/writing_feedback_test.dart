import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pl_test_prep/ai/writing_grading.dart';
import 'package:pl_test_prep/exam/content.dart';
import 'package:pl_test_prep/exam/result.dart';
import 'package:pl_test_prep/exam/session.dart';
import 'package:pl_test_prep/exam/spec.dart';
import 'package:pl_test_prep/exam/writing_feedback.dart';

final spec = ExamSpec.fromJson(
  jsonDecode(File('assets/specs/b1.json').readAsStringSync()) as Json,
);

WritingError err(String quote, [String category = 'grammar']) => WritingError(
  quote: quote,
  category: category,
  correction: 'x',
  explanation: 'y',
);

Assessment assessment(Map<String, double> scores) => Assessment(
  scores: scores,
  reasons: {for (final k in scores.keys) k: 'powód'},
  errors: [],
  missing: [],
  comment: 'Dobrze.',
  commentTranslation: 'Good.',
);

void main() {
  group('matchErrors', () {
    const text = 'Wczoraj poszedłem do kino. Było fajne, ale kino było małe.';

    test('highlights the first free occurrence and sorts the spans', () {
      final r = matchErrors(text, [err('kino było'), err('do kino')]);
      expect(
        [for (final s in r.spans) text.substring(s.start, s.end)],
        ['do kino', 'kino było'],
      );
      expect(r.unmatched, isEmpty);
    });

    test('a repeated quote takes the next free place', () {
      final r = matchErrors(text, [err('kino'), err('kino')]);
      expect(r.spans.map((s) => s.start), [
        text.indexOf('kino'),
        text.lastIndexOf('kino'),
      ]);
    });

    test('ignores case; unmatched and overlapping quotes are returned', () {
      final r = matchErrors(text, [
        err('FAJNE'),
        err('nie ma tego'),
        err('do kino'),
        err('kino. Było'), // overlaps the first span
      ]);
      expect(r.spans, hasLength(2));
      expect(r.unmatched.map((e) => e.quote), ['nie ma tego', 'kino. Było']);
    });
  });

  test('feedback math: A + B per criterion and in total, with the verdict', () {
    final w = spec.written.writing!;
    final a = assessment({
      'content': 2.5,
      'form': 1.0,
      'length': 1.0,
      'lexis': 1.5,
      'syntax': 1.5,
      'style': 0.5,
      'grammar': 2.0,
      'orthography_punctuation': 1.0,
    });
    final b = assessment({
      'content': 2.0,
      'form': 1.5,
      'length': 0.5,
      'lexis': 1.0,
      'syntax': 1.5,
      'style': 1.0,
      'grammar': 2.5,
      'orthography_punctuation': 1.25,
    });
    // Survives the trip through the attempt's JSON.
    final g = WritingGrade.fromJson(
      jsonDecode(
        jsonEncode(WritingGrade(a: a, b: b, errors: [err('x')]).toJson()),
      ) as Json,
    );
    expect(g.perCriterion(w), {
      'task_completion': 8.5,
      'language_means': 7.0,
      'correctness': 6.75,
    });
    expect(g.total(w), 22.25);
    final pass = writingVerdict(spec, g.total(w), 30);
    expect(pass.passed, isTrue);
    final fail = writingVerdict(spec, 12.5, 30);
    expect((fail.passed, fail.missing), (false, 2.5));
  });

  test('edit log keeps only the tasks that differ', () {
    final log = editLog(
      {'a': 'Cześć Ola', 'b': 'tekst'},
      {'a': 'Cześć Ola', 'b': 'tekst [nieczytelne]'},
    );
    expect(log, [
      {'task': 'b', 'original': 'tekst', 'confirmed': 'tekst [nieczytelne]'},
    ]);
  });

  group('writing in the result', () {
    final plan = [ModulePlan('writing', 75)];
    ExamSession session(DateTime Function() now, {String? set}) {
      final s = ExamSession.start(now, plan: plan, breakMinutes: 10);
      if (set != null) s.answer(writingSetRef, set);
      return s..submitModule();
    }

    test('a chosen set waits for pages; no set scores 0 and is final', () {
      final now = DateTime.utc(2026);
      final chosen = buildResult(
        spec,
        WrittenContent([]),
        session(() => now, set: '2'),
      );
      expect(chosen['modules'], isEmpty);
      expect(chosen['writing'], {'status': 'capture', 'set': 2, 'pages': []});
      final none = buildResult(spec, WrittenContent([]), session(() => now));
      expect(none['modules'], [
        {'id': 'writing', 'score': 0.0, 'max': 30.0},
      ]);
      expect(none.containsKey('writing'), isFalse);
    });
  });
}
