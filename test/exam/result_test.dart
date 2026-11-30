import 'package:flutter_test/flutter_test.dart';
import 'package:pl_test_prep/exam/result.dart';
import 'package:pl_test_prep/exam/scoring.dart';

import 'fixture.dart';
import 'spec_test.dart' show load;

void main() {
  test('applyDisputes rescores closed modules and keeps the writing grade', () {
    final spec = load('B1');
    final reading = spec.written.modules.firstWhere((m) => m.id == 'reading');
    final content = fixtureContent.modules.firstWhere((m) => m.id == 'reading');
    final answers = {'reading/0/0': 'wrong', 'reading/0/1': 'wrong'};
    final base = scoreModule(reading, content, answers);
    final result = {
      'modules': [
        {'id': 'reading', 'score': base.score, 'max': base.max},
        {'id': 'writing', 'score': 12.0, 'max': 30.0},
      ],
      'disputed': ['reading/0/0'],
    };
    applyDisputes(spec, fixtureContent, answers, result);
    final m = (result['modules'] as List).first as Map;
    final points = reading.tasks[0].points;
    expect(m['max'], base.max - points);
    expect(m['score'], base.score); // the disputed item was wrong anyway
    expect(((result['modules'] as List)[1] as Map)['score'], 12.0);
    (result['disputed'] as List).clear();
    applyDisputes(spec, fixtureContent, answers, result);
    expect(m['max'], base.max);
  });
}
