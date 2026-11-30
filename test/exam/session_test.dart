import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:pl_test_prep/exam/session.dart';

void main() {
  var now = DateTime.utc(2026, 1, 1, 9);
  void at(int minutes) => now = DateTime.utc(2026, 1, 1, 9, minutes);

  final plan = [ModulePlan('reading', 40), ModulePlan('grammar', 45)];

  ExamSession full() =>
      ExamSession.start(() => now, plan: plan, breakMinutes: 10);

  // What the app does between a kill and the next start.
  ExamSession restore(ExamSession s) => ExamSession.fromJson(
    jsonDecode(jsonEncode(s.toJson())) as Map<String, dynamic>,
    () => now,
  );

  setUp(() => at(0));

  test('starts the first module with deadline now + minutes', () {
    final s = full();
    expect(s.phase, Phase.module);
    expect(s.moduleId, 'reading');
    expect(s.deadline, DateTime.utc(2026, 1, 1, 9, 40));
    expect(s.remaining, const Duration(minutes: 40));
  });

  test('normal flow: submit, break, next module, done', () {
    final s = full();
    at(10);
    expect(s.answer('reading/0/0', '1'), isTrue);
    expect(s.submitModule(), isTrue);
    expect(s.phase, Phase.rest);
    expect(s.moduleId, 'grammar');
    expect(s.deadline, DateTime.utc(2026, 1, 1, 9, 20));

    at(20);
    expect(s.phase, Phase.rest);
    s.tick();
    expect(s.phase, Phase.module);
    expect(s.deadline, DateTime.utc(2026, 1, 1, 10, 5));

    at(30);
    s.submitModule();
    expect(s.phase, Phase.done);
    expect(s.deadline, isNull);
    expect(s.submitted, ['reading', 'grammar']);
    expect(s.answers, {'reading/0/0': '1'});
  });

  test('deadline expiry auto-submits and drops late answers', () {
    final s = full();
    at(39);
    expect(s.answer('reading/0/0', 'a'), isTrue);
    at(40);
    expect(s.answer('reading/0/1', 'late'), isFalse);
    expect(s.phase, Phase.rest);
    expect(s.submitted, ['reading']);
    expect(s.answers, {'reading/0/0': 'a'});
    // The break runs from the deadline, not from when we noticed.
    expect(s.deadline, DateTime.utc(2026, 1, 1, 9, 50));
  });

  test('break can end early but never be extended', () {
    final s = full()..submitModule();
    at(3);
    final end = s.deadline;
    s.tick();
    expect(s.deadline, end);
    expect(s.endBreakEarly(), isTrue);
    expect(s.phase, Phase.module);
    expect(s.deadline, DateTime.utc(2026, 1, 1, 9, 48));
    // Not in a break any more: nothing to end.
    expect(s.endBreakEarly(), isFalse);
  });

  test('no going back: actions on a finished module do nothing', () {
    final s = full()..submitModule();
    expect(s.answer('reading/0/0', 'x'), isFalse);
    expect(s.submitModule(), isFalse);
    expect(s.answers, isEmpty);
  });

  test('resume mid-module keeps answers and the original deadline', () {
    final s = full();
    at(5);
    s.answer('reading/0/0', 'b');
    at(25);
    final r = restore(s)..tick();
    expect(r.phase, Phase.module);
    expect(r.answers, {'reading/0/0': 'b'});
    expect(r.remaining, const Duration(minutes: 15));
  });

  test('resume mid-break', () {
    final s = full();
    at(10);
    s.submitModule();
    at(15);
    final r = restore(s)..tick();
    expect(r.phase, Phase.rest);
    expect(r.remaining, const Duration(minutes: 5));
  });

  test('resume after the module deadline passed while the app was dead', () {
    final s = full();
    at(30);
    s.answer('reading/0/0', 'c');
    final saved = restore(s);
    at(44); // deadline was minute 40, break until 50
    saved.tick();
    expect(saved.phase, Phase.rest);
    expect(saved.submitted, ['reading']);
    expect(saved.answers, {'reading/0/0': 'c'});
    expect(saved.remaining, const Duration(minutes: 6));
  });

  test(
    'resume after the break also ended: next module runs from break end',
    () {
      final s = full();
      at(10);
      s.submitModule(); // break until 20
      final saved = restore(s);
      at(50); // grammar started at 20, ends at 65
      saved.tick();
      expect(saved.phase, Phase.module);
      expect(saved.moduleId, 'grammar');
      expect(saved.remaining, const Duration(minutes: 15));
    },
  );

  test('resume after everything expired finishes the exam', () {
    final s = full();
    final saved = restore(s);
    at(200);
    saved.tick();
    expect(saved.phase, Phase.done);
    expect(saved.submitted, ['reading', 'grammar']);
  });

  test('section practice: one module, no break', () {
    final s = ExamSession.start(
      () => now,
      plan: [ModulePlan('grammar', 45)],
      breakMinutes: 10,
    );
    at(45);
    s.tick();
    expect(s.phase, Phase.done);
    expect(s.submitted, ['grammar']);

    at(0);
    final t = ExamSession.start(
      () => now,
      plan: [ModulePlan('grammar', 45)],
      breakMinutes: 10,
    )..submitModule();
    expect(t.phase, Phase.done);
  });
}
