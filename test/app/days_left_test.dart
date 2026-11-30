import 'package:flutter_test/flutter_test.dart';
import 'package:pl_test_prep/app/days_left.dart';

void main() {
  final now = DateTime(2026, 3, 28, 23, 30);

  test('exam today is 0, time of day ignored', () {
    expect(daysLeft(DateTime(2026, 3, 28), now), 0);
  });

  test('counts calendar days across a DST change', () {
    expect(daysLeft(DateTime(2026, 4, 1), now), 4);
  });

  test('past exam shows nothing', () {
    expect(daysLeft(DateTime(2026, 3, 27), now), isNull);
  });
}
