// The fixed playback script of the listening module, which the exam player
// follows step by step: no seeking, no replays. Pure Dart.

import 'listening_content.dart';
import 'spec.dart';

enum StepKind { readAhead, play, pause }

class Step {
  const Step(this.kind, this.duration, {this.task, this.item, this.recording});

  final StepKind kind;
  final Duration duration;
  final int? task; // zero-based task index; null for none
  // Zero-based item, -1 for the example; null when the task's one recording plays.
  final int? item;
  final Recording? recording; // play steps only
}

// Used while the spec does not state the timings (timingVerified false).
const _defaultReadAhead = 30;
const _defaultPause = 10;

/// Per task: read-ahead time, then each recording (the example first for
/// per-item tasks) played `plays` times with a pause between plays and between
/// recordings; nothing after the task's last play, the next task's read-ahead
/// follows. [audio] gives a rendered recording's length.
List<Step> listeningSchedule(
  Module spec,
  ListeningContent content,
  Duration Function(Recording) audio,
) {
  final readAhead = Duration(
    seconds: spec.readAheadSeconds ?? _defaultReadAhead,
  );
  final pause = Duration(
    seconds: spec.pauseBetweenPlaysSeconds ?? _defaultPause,
  );
  final steps = <Step>[];
  for (var n = 0; n < content.tasks.length; n++) {
    final t = content.tasks[n];
    steps.add(Step(StepKind.readAhead, readAhead, task: n));
    final units = t.recording.segments.isNotEmpty
        ? [(null, t.recording)]
        : [
            (-1, t.example.recording),
            for (var i = 0; i < t.items.length; i++) (i, t.items[i].recording),
          ];
    for (var u = 0; u < units.length; u++) {
      final (item, rec) = units[u];
      for (var p = 0; p < t.plays; p++) {
        steps.add(
          Step(StepKind.play, audio(rec), task: n, item: item, recording: rec),
        );
        if (p < t.plays - 1 || u < units.length - 1) {
          steps.add(Step(StepKind.pause, pause, task: n, item: item));
        }
      }
    }
  }
  return steps;
}
