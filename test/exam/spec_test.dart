import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pl_test_prep/exam/spec.dart';

ExamSpec load(String level) => ExamSpec.fromJson(
  jsonDecode(
    File('assets/specs/${level.toLowerCase()}.json').readAsStringSync(),
  ) as Json,
);

void main() {
  // level: (passRule, threshold, written max, oral max, module ids), SPEC 1.1.
  const std = ['listening', 'reading', 'grammar', 'writing'];
  const facts = {
    'A1': ('aggregate', 0.5, 120, 10, ['listening', 'reading', 'writing']),
    'A2': (
      'aggregate',
      0.5,
      160,
      10,
      ['listening', 'reading_grammar', 'writing'],
    ),
    'B1': ('each_module', 0.5, 190, 15, std),
    'B2': ('each_module', 0.6, 250, 15, std),
    'C1': ('each_module', 0.6, 250, 20, std),
    'C2': ('each_module', 0.6, 290, 30, std),
  };

  for (final e in facts.entries) {
    test('${e.key} matches SPEC 1.1', () {
      final s = load(e.key);
      final (rule, threshold, written, oral, modules) = e.value;
      expect(s.level, e.key);
      expect(s.written.passRule, rule);
      expect(s.written.threshold, threshold);
      expect(s.oral.threshold, threshold);
      expect(s.written.maxMinutes, written);
      expect(s.oral.maxMinutes, oral);
      expect([for (final m in s.written.modules) m.id], modules);
      expect(s.complete, e.key == 'B1');
    });
  }

  test('B2 writing facts from SPEC 1.4', () {
    final w = load('B2').written.writing!;
    expect(w.setsToChooseFrom, 4);
    expect(w.lengthTolerancePercent, 10);
  });

  test('module minutes fit the written limit where known', () {
    for (final l in facts.keys) {
      final s = load(l);
      final sum = s.written.modules.fold<int>(
        0,
        (a, m) => a + (m.minutes ?? 0),
      );
      expect(sum, lessThanOrEqualTo(s.written.maxMinutes), reason: l);
    }
  });

  group('complete specs', () {
    final spec = load('B1');
    final modules = {for (final m in spec.written.modules) m.id: m};

    test('task items * points sum to module maxPoints', () {
      for (final m in modules.values.where((m) => m.tasks.isNotEmpty)) {
        final sum = m.tasks.fold<double>(0, (s, t) => s + t.items * t.points);
        expect(sum, m.maxPoints, reason: m.id);
      }
    });

    test('writing rubric: 15 per assessor, 30 in total', () {
      final w = spec.written.writing!;
      final perAssessor = w.rubric
          .expand((c) => c.sub.values)
          .fold<double>(0, (s, v) => s + v);
      expect(perAssessor, 15);
      expect(perAssessor * w.assessors!, modules['writing']!.maxPoints);
    });

    test('oral time limit holds', () {
      final oral = spec.oral.tasks.fold<int>(0, (s, t) => s + t.minutes);
      expect(oral, lessThanOrEqualTo(spec.oral.maxMinutes));
    });

    test('module and oral totals', () {
      expect([for (final id in std) modules[id]!.maxPoints], [30, 30, 30, 30]);
      expect(spec.oral.maxPoints, 40);
    });
  });
}
