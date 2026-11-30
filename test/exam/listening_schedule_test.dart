import 'package:flutter_test/flutter_test.dart';
import 'package:pl_test_prep/exam/listening_content.dart';
import 'package:pl_test_prep/exam/listening_schedule.dart';
import 'package:pl_test_prep/exam/spec.dart';

Recording rec(String text) =>
    Recording([Segment(speaker: 's1', gender: 'f', text: text)]);

ListeningItem item(Recording r) =>
    ListeningItem(prompt: 'p', options: [], answers: ['0'], recording: r);

ListeningTask task(
  String type,
  int plays,
  Recording shared,
  List<Recording> per,
) => ListeningTask(
  type: type,
  instruction: 'i',
  plays: plays,
  recording: shared,
  box: [],
  imageSpecs: [],
  example: item(per.isEmpty ? Recording([]) : per.first),
  items: [for (final r in per.skip(per.isEmpty ? 0 : 1)) item(r)],
);

String show(List<Step> s) => s
    .map(
      (x) => switch (x.kind) {
        StepKind.readAhead => 'R${x.duration.inSeconds}',
        StepKind.pause => 'P${x.duration.inSeconds}',
        StepKind.play => 'play${x.task}.${x.item}',
      },
    )
    .join(' ');

void main() {
  final spec = Module.fromJson({
    'id': 'listening',
    'readAheadSeconds': 30,
    'pauseBetweenPlaysSeconds': 10,
  });
  Duration audio(Recording r) =>
      Duration(seconds: r.segments.first.text.length);

  test(
    'plays 1, per-item recordings: example first, pause between, none after',
    () {
      final c = ListeningContent([
        task('mc_situation', 1, Recording([]), [
          rec('a'),
          rec('bb'),
          rec('ccc'),
        ]),
      ]);
      final s = listeningSchedule(spec, c, audio);
      expect(show(s), 'R30 play0.-1 P10 play0.0 P10 play0.1');
      expect(s[3].duration, const Duration(seconds: 2));
      expect(s.last.recording, same(c.tasks[0].items[1].recording));
    },
  );

  test('plays 2, shared recording: read-ahead, play, pause, play', () {
    final c = ListeningContent([
      task('true_false', 2, rec('abcd'), [rec('x')]),
    ]);
    expect(
      show(listeningSchedule(spec, c, audio)),
      'R30 play0.null P10 play0.null',
    );
  });

  test('plays 2 per item, then the next task starts with its read-ahead', () {
    final c = ListeningContent([
      task('mc_dialogue', 2, Recording([]), [rec('a'), rec('b')]),
      task('true_false', 1, rec('c'), [rec('x')]),
    ]);
    expect(
      show(listeningSchedule(spec, c, audio)),
      'R30 play0.-1 P10 play0.-1 P10 play0.0 P10 play0.0 R30 play1.null',
    );
  });

  test('missing spec timings fall back to 30 / 10 seconds', () {
    final c = ListeningContent([
      task('true_false', 2, rec('a'), [rec('x')]),
    ]);
    final s = listeningSchedule(Module.fromJson({'id': 'listening'}), c, audio);
    expect(show(s), 'R30 play0.null P10 play0.null');
  });
}
