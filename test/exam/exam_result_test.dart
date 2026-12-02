import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pl_test_prep/exam/exam_result.dart';
import 'package:pl_test_prep/exam/spec.dart';

import 'spec_test.dart' show load;

Json written(List<(String, double)> scores, {String? writing}) => {
  'modules': [
    for (final (id, s) in scores) {'id': id, 'score': s, 'max': 30.0},
  ],
  if (writing != null) 'writing': {'status': writing},
};

Json oral(double score, {bool graded = true}) => {
  'modules': [],
  'oral': graded
      ? {'status': 'graded', 'score': score, 'max': 40.0}
      : {'status': 'pending', 'set': 0},
};

void main() {
  final b1 = load('B1'); // each_module, 50%
  final b2 = load('B2'); // each_module, 60%
  final a2 = load('A2'); // aggregate, 50%
  final ok = [('listening', 20.0), ('reading', 20.0), ('grammar', 20.0)];

  test('each_module: all parts at threshold pass (B1 50%)', () {
    final r = combineExam(b1, written([...ok, ('writing', 15.0)]), oral(20));
    expect(r.outcome, Outcome.positive);
    expect(r.verdicts.map((v) => v.id), [
      'listening',
      'reading',
      'grammar',
      'writing',
      'speaking',
    ]);
    expect(r.pending, isEmpty);
  });

  test('each_module: a strong sum does not rescue one weak part', () {
    final r = combineExam(b1, written([...ok, ('writing', 14.5)]), oral(40));
    expect(r.outcome, Outcome.negative);
    expect(r.verdicts.where((v) => !v.passed).single.missing, 0.5);
  });

  test('B2 needs 60% in the oral part too', () {
    final w = written([...ok, ('writing', 20.0)]);
    expect(combineExam(b2, w, oral(23)).outcome, Outcome.negative);
    expect(combineExam(b2, w, oral(24)).outcome, Outcome.positive);
  });

  test('aggregate: written summed, oral apart', () {
    final w = written([
      ('listening', 5.0),
      ('reading', 25.0),
      ('writing', 20.0),
    ]);
    final r = combineExam(a2, w, oral(20));
    expect(r.verdicts.map((v) => v.id), ['written', 'oral']);
    expect(r.outcome, Outcome.positive);
    expect(combineExam(a2, w, oral(19)).outcome, Outcome.negative);
  });

  test('oral not taken: pending, unless a part already failed', () {
    final good = written([...ok, ('writing', 15.0)]);
    final r = combineExam(b1, good, null);
    expect(r.outcome, Outcome.pending);
    expect(r.pending.single.id, 'speaking');
    expect(r.pending.single.notTaken, isTrue);
    final bad = written([('listening', 1.0), ...ok.skip(1), ('writing', 15.0)]);
    expect(combineExam(b1, bad, null).outcome, Outcome.negative);
  });

  test('pending gradings: writing and oral waiting', () {
    final r = combineExam(
      b1,
      written(ok, writing: 'pending'),
      oral(0, graded: false),
    );
    expect(r.outcome, Outcome.pending);
    expect(r.pending.map((p) => (p.id, p.notTaken)), [
      ('writing', false),
      ('speaking', false),
    ]);
    expect(r.verdicts.length, 3);
  });

  test('aggregate: a group with a pending part has no verdict yet', () {
    final w = written([
      ('listening', 1.0),
      ('reading', 1.0),
    ], writing: 'confirm');
    final r = combineExam(a2, w, oral(30));
    expect(r.verdicts.map((v) => v.id), ['oral']);
    expect(r.outcome, Outcome.pending); // the written sum may still pass
    expect(combineExam(a2, w, oral(5)).outcome, Outcome.negative);
  });

  test('written and oral parts use their own thresholds', () {
    final w = written([...ok, ('writing', 18.0)]); // 60% everywhere
    ExamSpec withThresholds(double written, double oral) {
      final raw = jsonDecode(File('assets/specs/b1.json').readAsStringSync())
          as Json;
      raw['written']['threshold'] = written;
      raw['oral']['threshold'] = oral;
      return ExamSpec.fromJson(raw);
    }

    // Oral 24/40 = 60%.
    expect(combineExam(withThresholds(0.5, 0.7), w, oral(24)).outcome,
        Outcome.negative);
    expect(combineExam(withThresholds(0.7, 0.5), w, oral(24)).outcome,
        Outcome.negative); // written 60% < 70%
    expect(combineExam(withThresholds(0.6, 0.6), w, oral(24)).outcome,
        Outcome.positive);
    final r = combineExam(withThresholds(0.5, 0.7), w, oral(24));
    expect(r.verdicts.where((v) => !v.passed).map((v) => v.id), ['speaking']);
  });

  group('oral exempt (from 2027-01-01)', () {
    test('each_module: written parts alone decide, nothing pending', () {
      final w = written([...ok, ('writing', 15.0)]);
      for (final oralPart in [null, oral(0), oral(0, graded: false)]) {
        final r = combineExam(b1, w, oralPart, oralExempt: true);
        expect(r.outcome, Outcome.positive);
        expect(r.verdicts.map((v) => v.id), [
          'listening',
          'reading',
          'grammar',
          'writing',
        ]);
        expect(r.pending, isEmpty);
        expect(r.oralExempt, isTrue);
      }
      // Not exempt: the same inputs wait for the oral part.
      expect(combineExam(b1, w, null).outcome, Outcome.pending);
    });

    test('each_module: a failed written part still fails', () {
      final w = written([...ok, ('writing', 14.0)]);
      expect(
        combineExam(b1, w, null, oralExempt: true).outcome,
        Outcome.negative,
      );
    });

    test('aggregate: only the written group is judged', () {
      final w = written([
        ('listening', 5.0),
        ('reading', 25.0),
        ('writing', 20.0),
      ]);
      final r = combineExam(a2, w, null, oralExempt: true);
      expect(r.verdicts.map((v) => v.id), ['written']);
      expect(r.outcome, Outcome.positive);
      expect(r.pending, isEmpty);
    });

    test('an ungraded writing task still keeps the exam pending', () {
      final w = written([...ok], writing: 'pending');
      final r = combineExam(b1, w, null, oralExempt: true);
      expect(r.outcome, Outcome.pending);
      expect(r.pending.map((p) => p.id), ['writing']);
    });
  });
}
