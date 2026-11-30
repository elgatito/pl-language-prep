import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart' hide Step;

import '../exam/listening_schedule.dart';
import 'task_view.dart';

/// Where recordings go; a fake in tests. No pause, seek or replay exists here.
abstract class ListeningOut {
  /// Plays the file from [from] (a resume mid-recording).
  Future<void> play(String path, Duration from);
  Future<void> stop();
  void dispose();
}

class _PlayerOut implements ListeningOut {
  AudioPlayer? _p;
  AudioPlayer get _player => _p ??= AudioPlayer();

  @override
  Future<void> play(String path, Duration from) => _player.play(
    DeviceFileSource(path),
    position: from > Duration.zero ? from : null,
  );

  @override
  Future<void> stop() => _p?.stop() ?? Future.value();

  @override
  void dispose() => _p?.dispose();
}

final listeningOutProvider = Provider<ListeningOut>((ref) {
  final out = _PlayerOut();
  ref.onDispose(out.dispose);
  return out;
});

/// Shows the current schedule step and plays its recording. [index] and
/// [offset] come from schedulePosition, so the panel only reacts to changes of
/// the step; it needs a rebuild around once a second for the countdown.
class ListeningPanel extends ConsumerStatefulWidget {
  const ListeningPanel({
    super.key,
    required this.steps,
    required this.index,
    required this.offset,
    required this.pathOf,
  });

  final List<Step> steps;
  final int index;
  final Duration offset;
  final String Function(String relative) pathOf;

  @override
  ConsumerState<ListeningPanel> createState() => _ListeningPanelState();
}

class _ListeningPanelState extends ConsumerState<ListeningPanel> {
  late final ListeningOut _out = ref.read(listeningOutProvider);

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(ListeningPanel old) {
    super.didUpdateWidget(old);
    if (old.index != widget.index) _sync();
  }

  @override
  void dispose() {
    unawaited(_out.stop());
    super.dispose();
  }

  // shortcut: a recording resumed mid-play seeks via audioplayers' position; if
  // a platform fails to seek, that step stays silent and the next one plays.
  void _sync() {
    final i = widget.index;
    if (i < widget.steps.length && widget.steps[i].kind == StepKind.play) {
      unawaited(
        _out
            .play(
              widget.pathOf(widget.steps[i].recording!.path!),
              widget.offset,
            )
            .catchError((_) {}),
      );
    } else {
      unawaited(_out.stop());
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final i = widget.index;
    final step = i < widget.steps.length ? widget.steps[i] : null;
    final left = step == null ? null : step.duration - widget.offset;
    final (IconData icon, String label) = switch (step?.kind) {
      null => (Icons.check_circle_outline, 'Koniec nagrań'),
      StepKind.readAhead => (
        Icons.hourglass_empty,
        'Czas na zapoznanie się z zadaniem',
      ),
      StepKind.pause => (Icons.pause_circle_outline, 'Przerwa'),
      StepKind.play => (
        Icons.volume_up_outlined,
        () {
          final n = playNumber(widget.steps, i);
          return 'Odtwarzanie ${n.n}/${n.of}';
        }(),
      ),
    };
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: scheme.secondaryContainer,
      child: Row(
        children: [
          Icon(icon, color: scheme.onSecondaryContainer),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              step?.task == null
                  ? label
                  : 'Zadanie ${step!.task! + 1} · $label',
              style: theme.textTheme.titleSmall?.copyWith(
                color: scheme.onSecondaryContainer,
              ),
            ),
          ),
          // The recording's own length is not shown: only waits count down.
          if (left != null && step!.kind != StepKind.play)
            Text(
              fmtClock(left + const Duration(milliseconds: 999)),
              style: theme.textTheme.titleMedium?.copyWith(
                fontFeatures: const [FontFeature.tabularFigures()],
                color: scheme.onSecondaryContainer,
              ),
            ),
        ],
      ),
    );
  }
}
