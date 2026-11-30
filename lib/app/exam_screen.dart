import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart' hide Step;
import 'package:path/path.dart' as p;

import '../exam/listening_schedule.dart';
import '../exam/result.dart';
import '../exam/session.dart';
import '../l10n/app_localizations.dart';
import '../speech/listening_audio.dart';
import '../storage/database.dart';
import '../storage/providers.dart';
import 'exam_providers.dart';
import 'layout.dart';
import 'listening_panel.dart';
import 'results_screen.dart';
import 'task_view.dart';
import 'writing_view.dart';

/// Runs an attempt: restores its persisted [ExamSession], saves it after every
/// transition and answer, and shows the results once the session is done.
class ExamScreen extends ConsumerStatefulWidget {
  const ExamScreen({
    super.key,
    required this.attemptId,
    this.now = DateTime.now,
  });

  final String attemptId;
  final DateTime Function() now; // injectable for tests

  @override
  ConsumerState<ExamScreen> createState() => _ExamScreenState();
}

class _ExamScreenState extends ConsumerState<ExamScreen> {
  AttemptBundle? _bundle;
  ProfileDatabase? _db;
  ExamSession? _session;
  Timer? _ticker, _debounce;
  Directory? _media; // the profile's media folder (recordings, images)
  List<Step> _steps = const []; // the listening schedule, if the paper has one
  bool _audioBroken = false; // a recording is missing or unreadable

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    // Held for the screen's life: an unwatched autoDispose provider can be
    // disposed before its load finishes.
    ref.listenManual(attemptBundleProvider(widget.attemptId), (_, _) {});
    final b = await ref.read(attemptBundleProvider(widget.attemptId).future);
    _db = await ref.read(activeDbProvider.future);
    final id = await ref.read(activeIdProvider.future);
    _media = profileMedia(ref.read(profileStoreProvider), id!);
    final l = b.listening;
    if (l != null) {
      try {
        final paths = {
          for (final t in l.tasks)
            for (final r in [
              t.recording,
              t.example.recording,
              ...t.items.map((i) => i.recording),
            ])
              if (r.path != null) r.path!,
        };
        final lengths = {
          for (final (i, bytes) in (await Future.wait([
            for (final f in paths) File(p.join(_media!.path, f)).readAsBytes(),
          ])).indexed)
            paths.elementAt(i): decodeWav(bytes).duration,
        };
        _steps = listeningSchedule(
          b.spec.written.modules.firstWhere((m) => m.id == 'listening'),
          l,
          (r) => lengths[r.path]!,
        );
      } catch (_) {
        _audioBroken = true; // the exam shows why; the clock keeps running
      }
    }
    if (!mounted) return;
    final s = ExamSession.fromJson(
      jsonDecode(b.attempt.stateJson) as Map<String, dynamic>,
      widget.now,
    )..tick(); // a deadline that passed while away submits the module
    setState(() {
      _bundle = b;
      _session = s;
    });
    if (b.attempt.finishedAt == null) await _save();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  String _signature() => '${_session!.phase}${_session!.submitted.length}';

  void _tick() {
    final s = _session!;
    final before = _signature();
    s.tick();
    setState(() {});
    if (_signature() != before) _save();
  }

  Future<void> _save() async {
    final s = _session!, b = _bundle!;
    final done = s.phase == Phase.done;
    final finalize = done && b.attempt.resultJson == null;
    await (_db!.update(
      _db!.attempt,
    )..where((t) => t.id.equals(widget.attemptId))).write(
      AttemptCompanion(
        stateJson: Value(jsonEncode(s.toJson())),
        finishedAt: finalize ? Value(widget.now()) : const Value.absent(),
        resultJson: finalize
            ? Value(jsonEncode(buildResult(b.spec, b.content, s)))
            : const Value.absent(),
      ),
    );
    if (finalize && mounted) {
      ref.invalidate(attemptBundleProvider(widget.attemptId));
    }
  }

  Future<void> _chooseSet(int i) async {
    if (_session!.answers.containsKey(writingSetRef)) return; // locked
    if (!await _confirm(
      'Zestaw nr ${i + 1}',
      'Wybieram zestaw nr ${i + 1}. Wyboru nie można zmienić.',
      'Wybieram',
      AppLocalizations.of(context).cancel,
    )) {
      return;
    }
    _answer(writingSetRef, '$i', typed: false);
  }

  void _answer(String itemRef, String value, {required bool typed}) {
    final before = _signature();
    _session!.answer(itemRef, value);
    setState(() {});
    _debounce?.cancel();
    if (_signature() != before || !typed) {
      _save();
    } else {
      _debounce = Timer(const Duration(milliseconds: 500), _save);
    }
  }

  @override
  void dispose() {
    _ticker?.cancel();
    if (_debounce?.isActive ?? false) {
      _debounce!.cancel();
      _save();
    }
    super.dispose();
  }

  Future<bool> _confirm(
    String title,
    String body,
    String yes,
    String no,
  ) async =>
      await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(title),
          content: Text(body),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: Text(no),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: Text(yes),
            ),
          ],
        ),
      ) ??
      false;

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context);
    if (!await _confirm(
      l10n.submitTitle,
      l10n.submitBody,
      l10n.finish,
      l10n.cancel,
    )) {
      return;
    }
    _session!.submitModule();
    setState(() {});
    await _save();
  }

  @override
  Widget build(BuildContext context) {
    final s = _session;
    if (s == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (s.phase == Phase.done) {
      return ResultsScreen(attemptId: widget.attemptId);
    }
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final urgent = s.remaining < const Duration(minutes: 5);
    Widget clock(double size) => Text(
      fmtClock(s.remaining),
      style: theme.textTheme.headlineMedium?.copyWith(
        fontSize: size,
        fontFeatures: const [FontFeature.tabularFigures()],
        color: urgent ? theme.colorScheme.error : null,
      ),
    );
    // Listening follows its schedule from the module start, so a restart
    // lands on the same step.
    final listening = s.moduleId == 'listening' && s.phase == Phase.module;
    final broken = listening && _audioBroken;
    final pos = listening && !broken
        ? schedulePosition(
            _steps,
            widget.now().difference(
              s.deadline!.subtract(
                Duration(
                  minutes: s.plan
                      .firstWhere((m) => m.id == 'listening')
                      .minutes,
                ),
              ),
            ),
          )
        : null;
    final playing = pos != null && pos.index < _steps.length
        ? _steps[pos.index]
        : null;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final navigator = Navigator.of(context);
        if (await _confirm(
          l10n.leaveTitle,
          l10n.leaveBody,
          l10n.leave,
          l10n.stay,
        )) {
          navigator.pop();
        }
      },
      child: Scaffold(
        body: SafeArea(
          child: s.phase == Phase.rest
              ? _BreakView(
                  clock: clock(56),
                  next: moduleName(s.moduleId!),
                  onStart: () {
                    s.endBreakEarly();
                    setState(() {});
                    _save();
                  },
                )
              : broken
              ? _AudioBrokenView(clock: clock(28))
              : Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                      decoration: BoxDecoration(
                        border: Border(
                          bottom: BorderSide(
                            color: theme.colorScheme.outlineVariant,
                          ),
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  moduleName(s.moduleId!),
                                  style: theme.textTheme.titleMedium,
                                ),
                                clock(28),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          FilledButton.tonal(
                            onPressed: _submit,
                            child: const Text('Zakończ moduł'),
                          ),
                        ],
                      ),
                    ),
                    if (pos != null)
                      ListeningPanel(
                        steps: _steps,
                        index: pos.index,
                        offset: pos.offset,
                        pathOf: (r) => p.join(_media!.path, r),
                      ),
                    Expanded(
                      child: PageBody(
                        key: ValueKey(s.moduleId),
                        children: s.moduleId == 'writing'
                            ? writingChildren(
                                context,
                                sets: _bundle!.content.writing,
                                chosen: int.tryParse(
                                  s.answers[writingSetRef] ?? '',
                                ),
                                onChoose: _chooseSet,
                                mediaDir: _media,
                              )
                            : [
                                for (final (i, t)
                                    in _bundle!.content.modules
                                        .firstWhere((m) => m.id == s.moduleId)
                                        .tasks
                                        .indexed)
                                  TaskView(
                                    moduleId: s.moduleId!,
                                    index: i,
                                    task: t,
                                    answers: s.answers,
                                    onAnswer: _answer,
                                    listening: listening
                                        ? _bundle!.listening!.tasks[i]
                                        : null,
                                    mediaDir: _media,
                                    activeItem: playing?.task == i
                                        ? playing!.item
                                        : null,
                                  ),
                              ],
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

class _AudioBrokenView extends StatelessWidget {
  const _AudioBrokenView({required this.clock});
  final Widget clock;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              clock,
              const SizedBox(height: 16),
              Text(l10n.audioMissing, textAlign: TextAlign.center),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: () => context.go('/practice'),
                child: Text(l10n.practice),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BreakView extends StatelessWidget {
  const _BreakView({
    required this.clock,
    required this.next,
    required this.onStart,
  });

  final Widget clock;
  final String next;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Przerwa', style: theme.textTheme.headlineMedium),
              const SizedBox(height: 16),
              clock,
              const SizedBox(height: 16),
              Text(
                next,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),
              FilledButton(
                onPressed: onStart,
                child: const Text('Rozpocznij następny moduł teraz'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
