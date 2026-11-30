import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pl_test_prep/exam/spec.dart';

void main() {
  final spec = ExamSpec.fromJson(
    jsonDecode(File('assets/specs/b1.json').readAsStringSync()) as Json,
  );
  final modules = {for (final m in spec.written.modules) m.id: m};

  test('task items * points sum to module maxPoints', () {
    for (final m in modules.values.where((m) => m.tasks.isNotEmpty)) {
      final sum = m.tasks.fold<double>(0, (s, t) => s + t.items * t.points);
      expect(sum, m.maxPoints, reason: m.id);
    }
  });

  test('writing rubric: 15 per assessor, 30 in total', () {
    final w = spec.written.writing;
    final perAssessor = w.rubric
        .expand((c) => c.sub.values)
        .fold<double>(0, (s, v) => s + v);
    expect(perAssessor, 15);
    expect(perAssessor * w.assessors, modules['writing']!.maxPoints);
  });

  test('time limits hold', () {
    final written = modules.values.fold<int>(0, (s, m) => s + m.minutes);
    expect(written, lessThanOrEqualTo(spec.written.maxMinutes));
    final oral = spec.oral.tasks.fold<int>(0, (s, t) => s + t.minutes);
    expect(oral, lessThanOrEqualTo(spec.oral.maxMinutes));
  });

  test('module and oral totals', () {
    expect(
      [
        for (final id in ['listening', 'reading', 'grammar', 'writing'])
          modules[id]!.maxPoints,
      ],
      [30, 30, 30, 30],
    );
    expect(spec.oral.maxPoints, 40);
  });
}
