import 'package:flutter_test/flutter_test.dart';
import 'package:pl_test_prep/exam/progress.dart';

import 'spec_test.dart' show load;

SectionScore s(double f, int day, [String section = 'reading']) =>
    SectionScore(section, DateTime.utc(2026, 1, day), f * 30, 30);

void main() {
  test(
    'sectionScores: modules and a graded oral; pending and max 0 skipped',
    () {
      final at = DateTime.utc(2026, 1, 1);
      final r = sectionScores(at, {
        'modules': [
          {'id': 'listening', 'score': 15.0, 'max': 30.0},
          {'id': 'reading', 'score': 0.0, 'max': 0.0}, // all items disputed
        ],
        'oral': {'status': 'graded', 'score': 30.0, 'max': 40.0},
      });
      expect(r.map((e) => e.section), ['listening', 'speaking']);
      expect(r[1].fraction, 0.75);
      expect(
        sectionScores(at, {
          'modules': [],
          'oral': {'status': 'pending', 'set': 1},
        }),
        isEmpty,
      );
    },
  );

  test('chartRange fits the data and the threshold, within 0-100', () {
    expect(chartRange([s(.6, 1), s(.8, 2)], .5), (40.0, 90.0));
    expect(chartRange([s(.1, 1)], .5), (0.0, 60.0));
    expect(chartRange([s(1, 1)], .5), (40.0, 100.0));
    expect(chartRange([], .5), (40.0, 60.0));
  });

  test('seriesOf sorts by time', () {
    final all = [s(.5, 3), s(.6, 1, 'grammar'), s(.7, 2)];
    expect(seriesOf(all, 'reading').map((e) => e.fraction), [.7, .5]);
  });

  test('recentAverage: last 3 only, fewer than 3 uses what exists', () {
    expect(recentAverage([]), isNull);
    expect(recentAverage([s(.4, 1)]), closeTo(.4, 1e-9));
    final five = [s(0, 1), s(0, 2), s(.3, 3), s(.6, 4), s(.9, 5)];
    expect(recentAverage(five), closeTo(.6, 1e-9));
  });

  test('readiness uses threshold and threshold + 10 points', () {
    expect(readinessOf(null, .5), Readiness.noData);
    expect(readinessOf(.49, .5), Readiness.notReady);
    expect(readinessOf(.5, .5), Readiness.borderline);
    expect(readinessOf(.59, .5), Readiness.borderline);
    expect(readinessOf(.6, .5), Readiness.ready);
    expect(readinessOf(.7, .6), Readiness.ready); // 0.6 + 0.1 is not exact
    expect(readinessOf(.69, .6), Readiness.borderline);
  });

  test('weak spots and overall status', () {
    expect(isWeakSpot(Readiness.ready), isFalse);
    expect(isWeakSpot(Readiness.noData), isFalse);
    expect(isWeakSpot(Readiness.borderline), isTrue);
    expect(isWeakSpot(Readiness.notReady), isTrue);
    expect(overallReadiness([]), Readiness.noData);
    expect(
      overallReadiness([
        Readiness.noData,
        Readiness.ready,
        Readiness.borderline,
      ]),
      Readiness.borderline,
    );
    expect(
      overallReadiness([
        Readiness.ready,
        Readiness.notReady,
        Readiness.borderline,
      ]),
      Readiness.notReady,
    );
  });

  test('thresholds come from the spec: speaking is the oral one', () {
    final b2 = load('B2');
    expect(thresholdOf(b2, 'speaking'), 0.6);
    expect(thresholdOf(load('B1'), 'listening'), 0.5);
  });

  test('an oral-exempt candidate has no speaking section or readiness', () {
    expect(sectionsFor(oralExempt: false), sections);
    final exempt = sectionsFor(oralExempt: true);
    expect(exempt, ['listening', 'reading', 'grammar', 'writing']);
    // A failing speaking history does not drag the overall status down.
    final status = {
      for (final s in exempt) s: Readiness.ready,
      'speaking': Readiness.notReady,
    };
    expect(
      overallReadiness([for (final s in exempt) status[s]!]),
      Readiness.ready,
    );
    expect(overallReadiness(status.values), Readiness.notReady);
  });
}
