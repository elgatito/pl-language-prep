// The result of a full exam: the written attempt and the oral attempt judged
// by the level's pass rule (SPEC §1.1). Pure Dart.

import 'scoring.dart';
import 'spec.dart';

enum Outcome { positive, negative, pending }

/// A part that cannot be judged yet: [id] is a module id or 'speaking';
/// [notTaken] separates "not done" from "waiting for its grade".
class PendingPart {
  PendingPart(this.id, {required this.notTaken});
  final String id;
  final bool notTaken;
}

class ExamResult {
  ExamResult(
    this.outcome,
    this.verdicts,
    this.pending, {
    this.oralExempt = false,
  });

  /// Negative as soon as one known unit fails, positive only when nothing is
  /// pending, else pending.
  final Outcome outcome;

  /// Per module and oral under "each_module"; per written/oral group under
  /// "aggregate". Units with a pending part are left out.
  final List<Verdict> verdicts;
  final List<PendingPart> pending;

  /// The oral part is waived (documented impairment): only the written parts
  /// were judged.
  final bool oralExempt;
}

/// [written] is the written attempt's resultJson; [oral] the oral attempt's,
/// null when that attempt was not finished. With [oralExempt] the oral attempt
/// is ignored and nothing waits for it (SPEC §1, from 2027-01-01).
ExamResult combineExam(
  ExamSpec spec,
  Json written,
  Json? oral, {
  bool oralExempt = false,
}) {
  final parts = <Part>[
    for (final m in written['modules'] as List)
      Part(
        m['id'] as String,
        'written',
        (m['score'] as num).toDouble(),
        (m['max'] as num).toDouble(),
      ),
  ];
  final pending = <PendingPart>[];
  if (written['writing'] case final Map w when w['status'] != 'graded') {
    pending.add(PendingPart('writing', notTaken: false));
  }
  if (oralExempt) {
    // no oral part, no oral verdict
  } else if (oral?['oral'] case final Map o) {
    if (o['status'] == 'graded') {
      parts.add(
        Part(
          'speaking',
          'oral',
          (o['score'] as num).toDouble(),
          (o['max'] as num).toDouble(),
        ),
      );
    } else {
      pending.add(PendingPart('speaking', notTaken: false));
    }
  } else {
    pending.add(PendingPart('speaking', notTaken: true));
  }
  final aggregate = spec.written.passRule == 'aggregate';
  // Under "aggregate" a group with a pending part has no total yet.
  final open = {
    for (final p in pending)
      if (aggregate) p.id == 'speaking' ? 'oral' : 'written',
  };
  // Each group is judged against its own threshold.
  final verdicts = [
    for (final (group, threshold) in [
      ('written', spec.written.threshold),
      ('oral', spec.oral.threshold),
    ])
      ...evaluate(spec.written.passRule, threshold, [
        for (final p in parts)
          if (p.group == group && !open.contains(p.group)) p,
      ]),
  ];
  return ExamResult(
    verdicts.any((v) => !v.passed)
        ? Outcome.negative
        : pending.isEmpty
        ? Outcome.positive
        : Outcome.pending,
    verdicts,
    pending,
    oralExempt: oralExempt,
  );
}
