import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pl_test_prep/exam/spec.dart';
import 'package:pl_test_prep/exam/word_count.dart';

WritingSpec _w(Json patch) {
  final j = jsonDecode(File('assets/specs/b1.json').readAsStringSync()) as Json;
  final w = (j['written'] as Json)['writing'] as Json;
  w
    ..remove('lengthToleranceWords')
    ..addAll(patch);
  return WritingSpec.fromJson(w);
}

void main() {
  test('counts words, hyphenated words once, numbers, ignores punctuation', () {
    expect(countWords('Kocham cię, mamo!'), 3);
    expect(countWords('Biało-czerwona flaga'), 2);
    expect(countWords('Mam 3 koty – i psa ...'), 5);
    expect(countWords('Tel. 692 301 212.'), 4);
    expect(countWords('  \n '), 0);
    expect(countWords('To jest [nieczytelne] słowo'), 4);
    expect(countWords('Łódź\nżółć'), 2);
  });

  test('tolerance in words', () {
    final w = _w({'lengthToleranceWords': 20});
    expect(withinTolerance(w, 20, 40), isTrue);
    expect(withinTolerance(w, 60, 40), isTrue);
    expect(withinTolerance(w, 61, 40), isFalse);
  });

  test('tolerance in percent', () {
    final w = _w({'lengthTolerancePercent': 10});
    expect(withinTolerance(w, 234, 260), isTrue);
    expect(withinTolerance(w, 233, 260), isFalse);
    expect(withinTolerance(w, 286, 260), isTrue);
    expect(withinTolerance(w, 287, 260), isFalse);
  });
}
