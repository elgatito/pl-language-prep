import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';

import '../ai/examiner.dart';
import '../ai/explain.dart' show languageNames;
import '../ai/oral_grading.dart';
import '../exam/oral_content.dart';
import '../exam/oral_session.dart';
import '../exam/spec.dart';
import '../l10n/app_localizations.dart';
import '../storage/database.dart';
import '../storage/providers.dart';
import 'exam_providers.dart';
import 'levels.dart';
import 'layout.dart';
import 'oral_feedback_view.dart';
import 'oral_runner.dart';
import 'task_view.dart';

const _roman = ['I', 'II', 'III', 'IV', 'V'];

// The exam itself is Polish whatever the UI language.
const phaseTitles = {
  OralPhase.warmup: 'Rozmowa wstępna',
  OralPhase.photo: 'Zadanie 1 · Opis ilustracji',
  OralPhase.monologue: 'Zadanie 2 · Monolog',
  OralPhase.dialogue: 'Zadanie 3 · Sytuacja komunikacyjna',
};

/// Creates the attempt row of an oral exam; the session starts at the draw.
Future<String> startOralAttempt(
  ProfileDatabase db,
  TestData test,
  ExamSpec spec, {
  String? writtenAttemptId,
}) async {
  final o = spec.oral;
  final session = OralSession.start(
    DateTime.now,
    minutes: {
      'prep': o.prepMinutes ?? 5,
      'warmup': o.warmupMinutes ?? 1,
      for (final t in o.tasks) t.id: t.minutes,
    },
    writtenAttemptId: writtenAttemptId,
  );
  final id = const Uuid().v4();
  await db
      .into(db.attempt)
      .insert(
        AttemptCompanion.insert(
          id: id,
          testId: test.id,
          mode: 'oral',
          startedAt: DateTime.now(),
          stateJson: jsonEncode(session.toJson()),
        ),
      );
  return id;
}

/// The photo of a set: a bundled pack photo (`asset:` path) or a file under
/// the profile's media folder.
class OralPhoto extends StatelessWidget {
  const OralPhoto({super.key, required this.path, required this.media});
  final String path;
  final Directory media;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(12),
    child: AspectRatio(
      aspectRatio: 3 / 2,
      child: path.startsWith('asset:')
          ? Image.asset(path.substring(6), fit: BoxFit.cover)
          : Image.file(File(p.join(media.path, path)), fit: BoxFit.cover),
    ),
  );
}

class OralStartScreen extends ConsumerWidget {
  const OralStartScreen({super.key, required this.testId, this.writtenId});
  final String testId;
  final String? writtenId; // day 2 of a full exam: the written attempt

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final prof = ref.watch(activeProfileProvider).value;
    final test = (ref.watch(testsProvider).value ?? const [])
        .where((t) => t.id == testId)
        .firstOrNull;
    if (prof == null || test == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final store = ref.read(profileStoreProvider);
    final oral = oralOf(test.contentJson);
    final prep = ref.watch(imagePrepProvider)[test.id];
    final llmKey = ref.watch(apiKeyProvider((prof.id, prof.provider))).value;
    final openAiKey = ref.watch(apiKeyProvider((prof.id, 'openai'))).value;
    final models = Directory(p.join(store.root.path, 'models'));
    final String? why = llmKey == null || llmKey.isEmpty
        ? l10n.genNeedsKey
        : prof.model.isEmpty
        ? l10n.genNeedsModel
        : prof.speechBackend == 'openai'
        ? (openAiKey == null || openAiKey.isEmpty
              ? l10n.oralNeedsOpenAiKey
              : null)
        : missingOralModels(prof, models).isNotEmpty
        ? l10n.oralNeedsModels
        : null;
    final needsModels = why == l10n.oralNeedsModels;
    final imagesReady = oral != null && oralReady(oral);
    Future<void> start() async {
      final db = await ref.read(activeDbProvider.future);
      final spec = (await ref.read(specsProvider.future))[test.level]!;
      final id = await startOralAttempt(
        db,
        test,
        spec,
        writtenAttemptId: writtenId,
      );
      if (context.mounted) context.pushReplacement('/oral/$id');
    }

    return Scaffold(
      appBar: AppBar(title: Text(l10n.oralExam)),
      body: PageBody(
        children: [
          SectionCard(
            children: [
              Text(l10n.oralIntro),
              if (why != null)
                Text(why, style: TextStyle(color: theme.colorScheme.error)),
              if (needsModels)
                Align(
                  alignment: Alignment.centerLeft,
                  child: OutlinedButton(
                    onPressed: () => context.push('/speech-test'),
                    child: Text(l10n.speechTest),
                  ),
                ),
              if (!imagesReady)
                if (prep?.isLoading ?? false)
                  Text(l10n.imagesPreparing)
                else
                  Align(
                    alignment: Alignment.centerLeft,
                    child: OutlinedButton(
                      onPressed: () =>
                          ref.read(imagePrepProvider.notifier).prepare(testId),
                      child: Text(l10n.imagesPrepare),
                    ),
                  ),
              FilledButton(
                onPressed: why != null || !imagesReady ? null : start,
                child: Text(l10n.oralStart),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class OralScreen extends ConsumerStatefulWidget {
  const OralScreen({
    super.key,
    required this.attemptId,
    this.now = DateTime.now,
  });

  final String attemptId;
  final DateTime Function() now; // injectable for tests

  @override
  ConsumerState<OralScreen> createState() => _OralScreenState();
}

class _OralScreenState extends ConsumerState<OralScreen> {
  OralSession? _session;
  OralRunner? _runner;
  OralAudio? _audio;
  ProfileDatabase? _db;
  Directory? _media;
  Timer? _ticker;
  bool _finalised = false;
  bool _grading = false;
  String? _gradeError;

  String get _id => widget.attemptId;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    ref.listenManual(attemptBundleProvider(_id), (_, _) {});
    final b = await ref.read(attemptBundleProvider(_id).future);
    _db = await ref.read(activeDbProvider.future);
    _media = profileMedia(
      ref.read(profileStoreProvider),
      (await ref.read(activeIdProvider.future))!,
    );
    if (b.attempt.resultJson != null) {
      if (!mounted) return;
      setState(() {});
      // A grading that did not finish is offered by the pending view.
      return;
    }
    final s = OralSession.fromJson(
      jsonDecode(b.attempt.stateJson) as Json,
      widget.now,
    )..catchUp();
    final OralAudio audio = ref.read(oralAudioProvider);
    _audio = audio;
    final r = OralRunner(
      session: s,
      media: _media!,
      attemptId: _id,
      audio: audio,
      examiner: (phase, turns, left) async {
        final c = await _credentials();
        return examinerTurn(
          spec: b.spec,
          test: b.oral!,
          setIndex: s.set!,
          phase: phase,
          turns: turns,
          secondsLeft: left,
          provider: c.p.provider,
          apiKey: c.key,
          model: c.p.model,
          generate: ref.read(examinerTextProvider),
        );
      },
      save: _save,
    );
    if (!mounted) return;
    r.addListener(() => mounted ? setState(() {}) : null);
    setState(() {
      _session = s;
      _runner = r;
    });
    await _save();
    if (s.phase != null) r.begin();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => r.tick());
  }

  Future<({ProfileData p, String key})> _credentials() async {
    final noKey = AppLocalizations.of(context).genNeedsKey;
    final prof = (await ref.read(activeProfileProvider.future))!;
    final key =
        await ref.read(apiKeyProvider((prof.id, prof.provider)).future) ?? '';
    if (key.isEmpty) throw StateError(noKey);
    return (p: prof, key: key);
  }

  Future<void> _save() async {
    final s = _session!;
    final done = s.stage == OralStage.done && !_finalised;
    _finalised |= done;
    await (_db!.update(_db!.attempt)..where((t) => t.id.equals(_id))).write(
      AttemptCompanion(
        stateJson: Value(jsonEncode(s.toJson())),
        finishedAt: done ? Value(widget.now()) : const Value.absent(),
        resultJson: done
            ? Value(
                jsonEncode({
                  'modules': [],
                  'oral': {'status': 'pending', 'set': s.set},
                }),
              )
            : const Value.absent(),
      ),
    );
    if (done) {
      unawaited(_audio!.close());
      ref.invalidate(attemptBundleProvider(_id));
      unawaited(_grade());
    }
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _runner?.dispose();
    _audio?.close();
    super.dispose();
  }

  /// Safe to repeat: the transcript stays in the attempt until a grade
  /// replaces the pending state.
  Future<void> _grade() async {
    if (_grading) return;
    setState(() {
      _grading = true;
      _gradeError = null;
    });
    final l10n = AppLocalizations.of(context);
    try {
      final b = await ref.read(attemptBundleProvider(_id).future);
      final c = await _credentials();
      final turns =
          _session?.turns ??
          [
            for (final t
                in (jsonDecode(b.attempt.stateJson) as Json)['turns'] as List)
              OralTurn.fromJson(t as Json),
          ];
      final set = (b.result!['oral'] as Json)['set'] as int;
      final grade = await gradeOral(
        spec: b.spec,
        test: b.oral!,
        setIndex: set,
        turns: turns,
        nativeLanguage: languageNames[c.p.nativeLang] ?? c.p.nativeLang,
        provider: c.p.provider,
        apiKey: c.key,
        model: c.p.model,
        llm: ref.read(llmProvider),
      );
      await patchResult(
        ref,
        _id,
        (r) => (r['oral'] as Json)
          ..['status'] = 'graded'
          ..['grade'] = grade.toJson()
          ..['score'] = grade.total()
          ..['max'] = grade.maxPoints(b.spec.oral),
      );
    } catch (e) {
      if (mounted) setState(() => _gradeError = errorText(l10n, e));
    } finally {
      if (mounted) setState(() => _grading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    ref.watch(activeProfileProvider); // kept alive for the requests
    final b = ref.watch(attemptBundleProvider(_id)).value;
    final s = _session, r = _runner;
    final result = b?.result?['oral'] as Json?;
    if (b == null || _media == null || (result == null && s == null)) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (result != null) {
      final written =
          (jsonDecode(b.attempt.stateJson) as Json)['writtenAttemptId']
              as String?;
      return Scaffold(
        appBar: AppBar(title: Text(l10n.oralFeedback)),
        body: PageBody(
          children: [
            if (written != null)
              OutlinedButton(
                onPressed: () => context.push('/results/$written'),
                child: Text(l10n.examResultTitle),
              ),
            ...result['status'] == 'graded'
                ? [OralFeedback(bundle: b, attemptId: _id, media: _media!)]
                : _pending(l10n),
          ],
        ),
      );
    }
    final set = s!.set == null ? null : b.oral!.sets[s.set!];
    if (set == null) return _scaffold(l10n.oralExam, _draw(l10n, b.oral!));
    if (s.stage == OralStage.prep) {
      return _scaffold(
        l10n.oralExam,
        _prep(l10n, set, s),
        clock: s.secondsLeft,
      );
    }
    return _scaffold(
      phaseTitles[s.phase] ?? l10n.oralExam,
      _speaking(l10n, set, s, r!),
      clock: s.secondsLeft,
    );
  }

  Widget _scaffold(String title, List<Widget> children, {int? clock}) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    // Leaving does not stop the clock; the session resumes where time says.
    return PopScope(
      canPop: _session!.stage == OralStage.draw,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final navigator = Navigator.of(context);
        final leave = await showDialog<bool>(
          context: context,
          builder: (c) => AlertDialog(
            title: Text(l10n.leaveTitle),
            content: Text(l10n.oralLeaveBody),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(c, false),
                child: Text(l10n.stay),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(c, true),
                child: Text(l10n.leave),
              ),
            ],
          ),
        );
        if (leave ?? false) navigator.pop();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(title),
          actions: [
            if (clock != null)
              Padding(
                padding: const EdgeInsets.only(right: 16),
                child: Text(
                  fmtClock(Duration(seconds: clock)),
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontFeatures: const [FontFeature.tabularFigures()],
                    color: clock < 30 ? theme.colorScheme.error : null,
                  ),
                ),
              ),
          ],
        ),
        body: PageBody(children: children),
      ),
    );
  }

  List<Widget> _pending(AppLocalizations l10n) => [
    SectionCard(
      children: [
        if (_grading)
          Row(
            children: [
              const SizedBox.square(
                dimension: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              const SizedBox(width: 12),
              Expanded(child: Text(l10n.grading)),
            ],
          )
        else ...[
          Text(
            _gradeError != null
                ? l10n.oralGradeFailed(_gradeError!)
                : l10n.oralStatusPending,
            style: _gradeError == null
                ? null
                : TextStyle(color: Theme.of(context).colorScheme.error),
          ),
          FilledButton(onPressed: _grade, child: Text(l10n.gradeAgain)),
        ],
      ],
    ),
  ];

  List<Widget> _draw(AppLocalizations l10n, OralTest oral) => [
    Text(l10n.oralDrawHint),
    Row(
      children: [
        for (final i in List.generate(oral.sets.length, (i) => i)) ...[
          if (i > 0) const SizedBox(width: 12),
          Expanded(
            child: AspectRatio(
              aspectRatio: 3 / 4,
              child: Card(
                color: Theme.of(context).colorScheme.primaryContainer,
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => _runner!.draw(i),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.help_outline,
                          size: 40,
                          color: Theme.of(context)
                              .colorScheme
                              .onPrimaryContainer,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Zestaw ${_roman[i]}',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    ),
    OutlinedButton.icon(
      onPressed: () => _runner!.draw(
        DateTime.now().microsecondsSinceEpoch % oral.sets.length,
      ),
      icon: const Icon(Icons.casino_outlined),
      label: Text(l10n.oralDrawRandom),
    ),
  ];

  Widget _monologueCard(OralSet set) => SectionCard(
    title: phaseTitles[OralPhase.monologue],
    children: [
      Text(set.monologue.instruction),
      for (final pt in set.monologue.points) Text('• $pt'),
    ],
  );

  Widget _dialogueCard(OralSet set) => SectionCard(
    title: phaseTitles[OralPhase.dialogue],
    children: [
      Text(set.dialogue.situation),
      Text('Rola: ${set.dialogue.candidateRole}'),
      for (final g in set.dialogue.goals) Text('• $g'),
    ],
  );

  Widget _photo(OralSet set) =>
      OralPhoto(path: set.photo.imagePath!, media: _media!);

  List<Widget> _prep(AppLocalizations l10n, OralSet set, OralSession s) => [
    Text(l10n.oralPrepHint),
    _photo(set),
    _monologueCard(set),
    _dialogueCard(set),
    FilledButton(onPressed: _runner!.endPrep, child: Text(l10n.oralStartNow)),
  ];

  List<Widget> _speaking(
    AppLocalizations l10n,
    OralSet set,
    OralSession s,
    OralRunner r,
  ) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final st = r.status;
    final label = switch (st) {
      OralStatus.idle || OralStatus.thinking => l10n.oralThinking,
      OralStatus.examinerSpeaking => l10n.oralExaminerSpeaking,
      OralStatus.yourTurn => l10n.oralYourTurn,
      OralStatus.recording => l10n.oralRecording,
      OralStatus.transcribing => l10n.oralTranscribing,
      OralStatus.error => errorText(l10n, r.error!),
    };
    final recording = st == OralStatus.recording;
    return [
      if (s.phase == OralPhase.photo) ...[
        _photo(set),
        Text(set.photo.instruction, style: theme.textTheme.bodyLarge),
      ],
      if (s.phase == OralPhase.monologue) _monologueCard(set),
      if (s.phase == OralPhase.dialogue) _dialogueCard(set),
      SectionCard(
        children: [
          Center(
            child: Text(
              label,
              style: theme.textTheme.titleMedium?.copyWith(
                color: st == OralStatus.error ? scheme.error : null,
              ),
            ),
          ),
          if (r.micDenied) Text(l10n.micDenied),
          if (r.repeatNeeded) Text(l10n.oralRepeat),
          if (st == OralStatus.error)
            FilledButton(onPressed: r.begin, child: Text(l10n.oralRetry))
          else
            SizedBox(
              height: 72,
              width: double.infinity,
              child: FilledButton.icon(
                style: recording
                    ? FilledButton.styleFrom(backgroundColor: scheme.error)
                    : null,
                onPressed: recording
                    ? r.stopSpeaking
                    : st == OralStatus.yourTurn
                    ? r.startSpeaking
                    : null,
                icon: Icon(recording ? Icons.stop : Icons.mic, size: 32),
                label: Text(
                  recording ? 'Gotowe' : 'Mów',
                  style: theme.textTheme.headlineSmall,
                ),
              ),
            ),
        ],
      ),
    ];
  }
}
