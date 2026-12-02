// Progress over time (SPEC F8): per-section series, weak spots, readiness.
// Pure Dart. Only graded parts count: a pending writing or oral grade has no
// entry in the attempt's result yet.

import 'dart:math';

import 'spec.dart';

const sections = ['listening', 'reading', 'grammar', 'writing', 'speaking'];

/// The sections that count for a candidate; one exempt from the oral part
/// has no speaking trend, weak spot or readiness.
List<String> sectionsFor({required bool oralExempt}) => [
  for (final s in sections)
    if (!(oralExempt && s == 'speaking')) s,
];

class SectionScore {
  SectionScore(this.section, this.at, this.score, this.max);
  final String section;
  final DateTime at;
  final double score;
  final double max;

  double get fraction => score / max;
}

/// The graded sections of one attempt's resultJson. A section whose items
/// were all disputed (max 0) has no percentage and is skipped.
List<SectionScore> sectionScores(DateTime at, Json result) => [
  for (final m in result['modules'] as List)
    if ((m['max'] as num) > 0)
      SectionScore(
        m['id'] as String,
        at,
        (m['score'] as num).toDouble(),
        (m['max'] as num).toDouble(),
      ),
  if (result['oral'] case final Map o)
    if (o['status'] == 'graded' && (o['max'] as num) > 0)
      SectionScore(
        'speaking',
        at,
        (o['score'] as num).toDouble(),
        (o['max'] as num).toDouble(),
      ),
];

/// [section]'s scores, oldest first.
List<SectionScore> seriesOf(List<SectionScore> all, String section) =>
    all.where((s) => s.section == section).toList()
      ..sort((a, b) => a.at.compareTo(b.at));

double thresholdOf(ExamSpec spec, String section) =>
    section == 'speaking' ? spec.oral.threshold : spec.written.threshold;

/// The chart's y range in percent: the data and the pass threshold with 10
/// points of margin, within 0-100.
(double, double) chartRange(List<SectionScore> series, double threshold) {
  final ys = [threshold * 100, for (final s in series) s.fraction * 100];
  return (
    (ys.reduce(min) - 10).clamp(0, 100).toDouble(),
    (ys.reduce(max) + 10).clamp(0, 100).toDouble(),
  );
}

/// Mean percentage of the newest [n] scores of [series] (oldest first); with
/// fewer, of those there are; null with none.
double? recentAverage(List<SectionScore> series, {int n = 3}) {
  if (series.isEmpty) return null;
  final last = series.sublist(series.length > n ? series.length - n : 0);
  return last.fold(0.0, (s, e) => s + e.fraction) / last.length;
}

enum Readiness { ready, borderline, notReady, noData }

/// ready: average >= threshold + 10 points; borderline: >= threshold.
Readiness readinessOf(double? average, double threshold) {
  const eps = 1e-9;
  if (average == null) return Readiness.noData;
  if (average >= threshold + 0.1 - eps) return Readiness.ready;
  return average >= threshold - eps ? Readiness.borderline : Readiness.notReady;
}

/// A weak spot is anything with data that is not ready.
bool isWeakSpot(Readiness r) =>
    r == Readiness.borderline || r == Readiness.notReady;

/// The worst status of the sections that have data.
Readiness overallReadiness(Iterable<Readiness> all) {
  final known = all.where((r) => r != Readiness.noData);
  if (known.isEmpty) return Readiness.noData;
  return known.reduce((a, b) => a.index >= b.index ? a : b);
}
