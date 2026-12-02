import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../exam/content.dart';
import '../exam/packs.dart';
import '../exam/session.dart';
import '../exam/spec.dart';
import '../l10n/app_localizations.dart';
import '../storage/database.dart';
import '../storage/providers.dart';
import 'exam_providers.dart';
import 'layout.dart';
import 'levels.dart';
import 'task_view.dart';

/// The spec's modules this test has content for, in spec order.
List<Module> presentModules(ExamSpec spec, WrittenContent content) => [
  for (final m in spec.written.modules)
    if (m.id == 'writing'
        ? content.writing.isNotEmpty
        : content.modules.any((c) => c.id == m.id))
      m,
];

/// Creates the attempt row for [moduleId] (one module) or the whole paper.
Future<String> startAttempt(
  ProfileDatabase db,
  TestData test,
  ExamSpec spec,
  String? moduleId, {
  required Directory media,
  bool exam = false, // the written day of a full exam
}) async {
  final content = WrittenContent.fromJson(jsonDecode(test.contentJson) as Json);
  final l = listeningOf(test.contentJson);
  if (l != null &&
      !listeningRendered(l, media) &&
      (moduleId == null || moduleId == 'listening')) {
    throw StateError('listening audio is not rendered');
  }
  final plan = [
    for (final m in presentModules(spec, content))
      if (moduleId == null || m.id == moduleId) ModulePlan(m.id, m.minutes!),
  ];
  final session = ExamSession.start(
    DateTime.now,
    plan: plan,
    breakMinutes: spec.written.breakMinutes,
  );
  final id = const Uuid().v4();
  await db
      .into(db.attempt)
      .insert(
        AttemptCompanion.insert(
          id: id,
          testId: test.id,
          mode: moduleId != null
              ? 'section'
              : exam
              ? 'full_exam'
              : 'full_written',
          moduleId: Value(moduleId),
          startedAt: DateTime.now(),
          stateJson: jsonEncode(session.toJson()),
        ),
      );
  return id;
}

class PracticeScreen extends ConsumerWidget {
  const PracticeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final p = ref.watch(activeProfileProvider).value;
    if (p == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    ref.listen(generationProvider, (_, next) {
      if (next.hasError) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.genFailed(errorText(l10n, next.error!)))),
        );
      }
    });
    final generating = ref.watch(generationProvider).isLoading;
    final key = ref.watch(apiKeyProvider((p.id, p.provider))).value;
    final tests = ref.watch(testsProvider).value ?? const [];
    final attempts = ref.watch(attemptsProvider).value ?? const [];
    final bundled = availableBundled(
      ref.watch(bundledPackSourcesProvider(p.targetLevel)).value ?? const [],
      tests.map((t) => t.bundledId),
      level: p.targetLevel,
    );
    final String? why = !ref.watch(readyLevelsProvider).contains(p.targetLevel)
        ? l10n.genLevelNotReady
        : key == null || key.isEmpty
        ? l10n.genNeedsKey
        : p.model.isEmpty
        ? l10n.genNeedsModel
        : null;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.practice)),
      body: PageBody(
        children: [
          SectionCard(
            title: l10n.homeLevel(p.targetLevel),
            children: [
              if (why != null)
                Text(
                  why,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              FilledButton.icon(
                onPressed: why != null || generating
                    ? null
                    : () => ref.read(generationProvider.notifier).start(),
                icon: const Icon(Icons.auto_awesome_outlined),
                label: Text(l10n.generateTest),
              ),
            ],
          ),
          for (final pack in bundled) _PackCard(pack),
          if (tests.isEmpty && bundled.isEmpty)
            Text(
              l10n.noTests,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          for (final t in tests)
            _TestCard(
              test: t,
              attempts: [
                for (final a in attempts)
                  if (a.testId == t.id) a,
              ],
              generating: generating,
            ),
        ],
      ),
    );
  }
}

/// A bundled test not yet in the profile; adding it copies it and renders
/// its listening audio on the device.
class _PackCard extends ConsumerWidget {
  const _PackCard(this.pack);

  final Pack pack;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return SectionCard(
      title: l10n.includedTest,
      children: [
        if (pack.topics.isNotEmpty) Text(pack.topics.join(' · '), style: muted),
        Text(l10n.includedTestHint, style: muted),
        Align(
          alignment: Alignment.centerLeft,
          child: FilledButton(
            onPressed: () async {
              final id = await copyBundledTest(
                await ref.read(activeDbProvider.future),
                pack,
              );
              unawaited(ref.read(audioPrepProvider.notifier).prepare(id));
            },
            child: Text(l10n.addIncludedTest),
          ),
        ),
      ],
    );
  }
}

class _TestCard extends ConsumerWidget {
  const _TestCard({
    required this.test,
    required this.attempts,
    required this.generating,
  });

  final TestData test;
  final List<AttemptData> attempts;
  final bool
  generating; // the running generation, if any, owns a 'generating' row

  Directory _media(WidgetRef ref) => profileMedia(
    ref.read(profileStoreProvider),
    ref.read(activeIdProvider).value!,
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final topics = List<String>.from(jsonDecode(test.topicsJson) as List);
    var best = -1.0;
    for (final a in attempts) {
      if (a.resultJson == null) continue;
      var s = 0.0, m = 0.0;
      for (final r in (jsonDecode(a.resultJson!) as Map)['modules'] as List) {
        s += (r['score'] as num).toDouble();
        m += (r['max'] as num).toDouble();
      }
      if (m > 0 && s / m > best) best = s / m;
    }
    final listening = test.status == 'ready'
        ? listeningOf(test.contentJson)
        : null;
    final audioReady =
        listening == null || listeningRendered(listening, _media(ref));
    final prep = ref.watch(audioPrepProvider)[test.id];
    final open = attempts
        .where((a) => a.finishedAt == null && a.mode != 'oral')
        .firstOrNull;
    final openOral = attempts
        .where((a) => a.finishedAt == null && a.mode == 'oral')
        .firstOrNull;
    final oral = test.status == 'ready' ? oralOf(test.contentJson) : null;
    final images = ref.watch(imagePrepProvider)[test.id];
    // A 'generating' row nobody is working on (app was killed) is stale.
    final stale = test.status == 'generating' && !generating;
    final failed = test.status == 'failed' || stale;
    return SectionCard(
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                MaterialLocalizations.of(context)
                    .formatMediumDate(test.createdAt),
                style: theme.textTheme.titleMedium,
              ),
            ),
            if (test.status == 'generating' && !stale) ...[
              const SizedBox.square(
                dimension: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              const SizedBox(width: 8),
              Text(l10n.testGenerating),
            ] else if (failed) ...[
              Text(l10n.testFailed, style: TextStyle(color: scheme.error)),
              IconButton(
                tooltip: l10n.delete,
                icon: const Icon(Icons.delete_outline),
                onPressed: () async {
                  final db = await ref.read(activeDbProvider.future);
                  await (db.delete(
                    db.test,
                  )..where((t) => t.id.equals(test.id))).go();
                },
              ),
            ],
          ],
        ),
        if (topics.isNotEmpty)
          Text(
            topics.join(' · '),
            style: theme.textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        if (best >= 0) Text(l10n.bestScore((best * 100).round().toString())),
        if (!audioReady)
          if (prep?.isLoading ?? false)
            Row(
              children: [
                const SizedBox.square(
                  dimension: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                const SizedBox(width: 8),
                Text(l10n.audioPreparing),
              ],
            )
          else ...[
            if (prep?.hasError ?? false)
              Text(
                prep!.error is AudioNeedsVoices
                    ? l10n.audioNeedsVoices
                    : l10n.audioFailed('${prep.error}'),
                style: TextStyle(color: scheme.error),
              ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (prep?.error is AudioNeedsVoices)
                  OutlinedButton(
                    onPressed: () => context.push('/speech-test'),
                    child: Text(l10n.speechTest),
                  ),
                OutlinedButton(
                  onPressed: () =>
                      ref.read(audioPrepProvider.notifier).prepare(test.id),
                  child: Text(l10n.audioPrepare),
                ),
              ],
            ),
          ],
        if (oral != null && images != null)
          if (images.isLoading)
            Row(
              children: [
                const SizedBox.square(
                  dimension: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                const SizedBox(width: 8),
                Text(l10n.imagesPreparing),
              ],
            )
          else if (images.hasError)
            Text(
              l10n.imagesFailed(errorText(l10n, images.error!)),
              style: TextStyle(color: scheme.error),
            ),
        if (test.status == 'ready')
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (open != null)
                FilledButton(
                  onPressed: () => context.push('/exam/${open.id}'),
                  child: Text(l10n.resume),
                ),
              (open == null ? FilledButton.new : OutlinedButton.new)(
                onPressed: () => _choose(context, ref),
                child: Text(l10n.startTest),
              ),
              if (oral != null)
                OutlinedButton(
                  onPressed: () => context.push(
                    openOral == null
                        ? '/oral-start/${test.id}'
                        : '/oral/${openOral.id}',
                  ),
                  child: Text(
                    openOral == null ? l10n.oralExam : l10n.resumeOral,
                  ),
                ),
            ],
          ),
      ],
    );
  }

  Future<void> _choose(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final spec = (await ref.read(specsProvider.future))[test.level]!;
    final content = WrittenContent.fromJson(
      jsonDecode(test.contentJson) as Json,
    );
    final modules = presentModules(spec, content);
    // Exempt candidates take the full written exam; oral practice stays on
    // the test card.
    final hasOral =
        oralOf(test.contentJson) != null &&
        !(ref.read(activeProfileProvider).value?.oralExempt ?? false);
    // Without its recordings the listening module cannot run, so neither can
    // the full exam; reading and grammar practice still can.
    final l = listeningOf(test.contentJson);
    final noAudio = l != null && !listeningRendered(l, _media(ref));
    if (!context.mounted) return;
    final pick = await showDialog<String>(
      context: context,
      builder: (c) => SimpleDialog(
        title: Text(l10n.startTest),
        children: [
          ListTile(
            title: Text(l10n.fullWrittenExam),
            subtitle: Text(
              noAudio
                  ? l10n.audioNotReady
                  : l10n.fullExamHint(
                      '${modules.fold(0, (s, m) => s + m.minutes!)}',
                    ),
            ),
            enabled: !noAudio,
            onTap: () => Navigator.pop(c, ''),
          ),
          if (hasOral)
            ListTile(
              title: Text(l10n.fullExamOption),
              subtitle: Text(
                noAudio ? l10n.audioNotReady : l10n.fullExamOptionHint,
              ),
              enabled: !noAudio,
              onTap: () => Navigator.pop(c, 'exam'),
            ),
          const Divider(),
          for (final m in modules)
            ListTile(
              enabled: !(noAudio && m.id == 'listening'),
              title: Text(moduleName(m.id)),
              subtitle: Text(
                noAudio && m.id == 'listening'
                    ? l10n.audioNotReady
                    : '${l10n.modeSection} · ${l10n.minutesShort('${m.minutes}')}',
              ),
              onTap: () => Navigator.pop(c, m.id),
            ),
        ],
      ),
    );
    if (pick == null || !context.mounted) return;
    final db = await ref.read(activeDbProvider.future);
    final id = await startAttempt(
      db,
      test,
      spec,
      pick.isEmpty || pick == 'exam' ? null : pick,
      media: _media(ref),
      exam: pick == 'exam',
    );
    if (context.mounted) context.push('/exam/$id');
  }
}
