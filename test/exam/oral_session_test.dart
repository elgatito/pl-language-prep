import 'package:flutter_test/flutter_test.dart';
import 'package:pl_test_prep/exam/oral_content.dart';
import 'package:pl_test_prep/exam/oral_session.dart';

void main() {
  var now = DateTime.utc(2026, 3, 2, 9);
  void at(int minutes, [int seconds = 0]) =>
      now = DateTime.utc(2026, 3, 2, 9, minutes, seconds);
  OralSession start() => OralSession.start(
    () => now,
    minutes: {
      'prep': 5,
      'warmup': 1,
      'photo': 5,
      'monologue': 5,
      'dialogue': 5,
    },
  );
  OralSession restore(OralSession s) =>
      OralSession.fromJson(s.toJson(), () => now);

  setUp(() => at(0));

  test('draw fixes the set and starts the preparation', () {
    final s = start();
    expect(s.stage, OralStage.draw);
    expect(s.deadline, isNull);
    at(0, 20);
    s.draw(2);
    s.draw(0); // locked
    expect(s.set, 2);
    expect(s.stage, OralStage.prep);
    expect(s.deadline, DateTime.utc(2026, 3, 2, 9, 5, 20));
    expect(s.secondsLeft, 300);
  });

  test('preparation can end early; phases run from the moment they start', () {
    final s = start()..draw(1);
    at(2);
    s.advance();
    expect(s.phase, OralPhase.warmup);
    expect(s.deadline, DateTime.utc(2026, 3, 2, 9, 3));
    at(2, 30);
    expect(s.secondsIn, 30);
    expect(s.expired, isFalse);
    at(3);
    expect(s.expired, isTrue);
  });

  test('resume mid-phase keeps the stage and its deadline', () {
    final s = start()..draw(0);
    at(5);
    s.advance(); // warmup 9:05-9:06
    s.add(
      OralTurn(phase: OralPhase.warmup, examiner: true, text: 'x', seconds: 1),
    );
    at(5, 30);
    final r = restore(s)..catchUp();
    expect(r.stage, OralStage.warmup);
    expect(r.deadline, s.deadline);
    expect(r.turns, hasLength(1));
  });

  test('deadlines that passed replay at their own times, with closings', () {
    final s = start()..draw(0);
    at(5);
    s.advance(); // warmup 9:05-9:06
    at(30); // app away until 9:30: photo 9:06-9:11, monologue to 9:16, dialogue to 9:21
    final r = restore(s)..catchUp();
    expect(r.stage, OralStage.done);
    expect(r.turns.map((t) => t.phase), OralPhase.values);
    expect(r.turns.every((t) => t.examiner && t.text == closingPhrase), isTrue);
    expect(r.turns.map((t) => t.seconds), [60, 300, 300, 300]);
  });

  test('away into the second task: continues in monologue', () {
    final s = start()..draw(0);
    at(5);
    s.advance();
    at(13); // photo ended 9:11, monologue runs until 9:16
    final r = restore(s)..catchUp();
    expect(r.phase, OralPhase.monologue);
    expect(r.start, DateTime.utc(2026, 3, 2, 9, 11));
    expect(r.secondsLeft, 3 * 60);
    expect(r.turnsOf(OralPhase.warmup), hasLength(1));
    expect(r.turnsOf(OralPhase.photo), hasLength(1));
  });

  test('an unfinished preparation that ran out starts the warm-up on time', () {
    final s = start()..draw(0);
    at(5, 40);
    final r = restore(s)..catchUp();
    expect(r.phase, OralPhase.warmup);
    expect(r.start, DateTime.utc(2026, 3, 2, 9, 5));
    expect(r.turns, isEmpty); // no closing words after a preparation
    expect(r.secondsLeft, 20);
  });

  test('the link to the written attempt survives a restart', () {
    final s = OralSession.start(
      () => now,
      minutes: {'prep': 5},
      writtenAttemptId: 'w1',
    );
    expect(restore(s).writtenAttemptId, 'w1');
    expect(restore(start()).writtenAttemptId, isNull);
  });
}
