import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../ai/explain.dart';
import '../exam/answer_text.dart';
import '../exam/content.dart';
import '../exam/result.dart';
import '../exam/scoring.dart';
import '../l10n/app_localizations.dart';
import '../storage/database.dart';
import '../storage/providers.dart';
import 'exam_providers.dart';
import 'layout.dart';
import 'task_view.dart';

Color okColor(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
    ? const Color(0xFF81C784)
    : const Color(0xFF2E7D32);

class ResultsScreen extends ConsumerWidget {
  const ResultsScreen({super.key, required this.attemptId});

  final String attemptId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final b = ref.watch(attemptBundleProvider(attemptId)).value;
    final result = b?.result;
    if (b == null || result == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final threshold = b.spec.written.threshold;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.resultsTitle)),
      body: PageBody(
        children: [
          for (final v in verdicts(b.spec, result))
            SectionCard(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        moduleName(v.id),
                        style: theme.textTheme.titleMedium,
                      ),
                    ),
                    Text(
                      v.passed ? l10n.passed : l10n.notPassed,
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: v.passed ? okColor(context) : scheme.error,
                      ),
                    ),
                  ],
                ),
                Text(
                  '${fmtScore(v.score)} / ${fmtScore(v.max)}',
                  style: theme.textTheme.headlineMedium,
                ),
                // The tick marks the pass threshold.
                ScoreBar(
                  fraction: v.max == 0 ? 0 : v.score / v.max,
                  threshold: threshold,
                  color: v.passed ? okColor(context) : scheme.error,
                ),
                if (!v.passed)
                  Text(
                    l10n.pointsMissing(fmtScore(v.missing)),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: scheme.error,
                    ),
                  ),
              ],
            ),
          if (result['writing'] case final Map w)
            if (w['status'] != 'graded')
              SectionCard(
                title: moduleName('writing'),
                children: [
                  Text(switch (w['status']) {
                    'capture' => l10n.writingStatusCapture,
                    'confirm' => l10n.writingStatusConfirm,
                    _ => l10n.writingStatusPending,
                  }),
                  FilledButton(
                    onPressed: () => context.push('/writing/$attemptId'),
                    child: Text(
                      w['status'] == 'pending'
                          ? l10n.gradeAgain
                          : l10n.continueWriting,
                    ),
                  ),
                ],
              )
            else
              OutlinedButton(
                onPressed: () => context.push('/writing/$attemptId'),
                child: Text(l10n.writingFeedback),
              ),
          Text(
            l10n.resultsNote,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          FilledButton(
            onPressed: () => context.push('/review/$attemptId'),
            child: Text(l10n.reviewAnswers),
          ),
        ],
      ),
    );
  }
}

class ScoreBar extends StatelessWidget {
  const ScoreBar({
    super.key,
    required this.fraction,
    required this.threshold,
    required this.color,
  });

  final double fraction, threshold;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return LayoutBuilder(
      builder: (context, c) => Stack(
        clipBehavior: Clip.none,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: fraction,
              minHeight: 8,
              color: color,
              backgroundColor: scheme.surfaceContainerHighest,
            ),
          ),
          Positioned(
            left: c.maxWidth * threshold - 1,
            top: -3,
            bottom: -3,
            child: Container(width: 2, color: scheme.onSurface),
          ),
        ],
      ),
    );
  }
}

class ReviewScreen extends ConsumerWidget {
  const ReviewScreen({super.key, required this.attemptId});

  final String attemptId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final b = ref.watch(attemptBundleProvider(attemptId)).value;
    final result = b?.result;
    if (b == null || result == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final answers = Map<String, String>.from(
      (jsonDecode(b.attempt.stateJson) as Map)['answers'] as Map,
    );
    final explanations = Map<String, dynamic>.from(
      result['explanations'] as Map,
    );
    return Scaffold(
      appBar: AppBar(title: Text(l10n.reviewTitle)),
      body: PageBody(
        children: [
          for (final m in result['modules'] as List)
            if ((m as Map)['id'] != 'writing') ...[
              Text(
                moduleName(m['id'] as String),
                style: theme.textTheme.titleLarge,
              ),
              for (final (t, task)
                  in b.content.modules
                      .firstWhere((c) => c.id == m['id'])
                      .tasks
                      .indexed)
                SectionCard(
                  title: 'Zadanie ${t + 1}',
                  children: [
                    Text(
                      task.instruction,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    for (final (i, item) in task.items.indexed)
                      _ReviewItem(
                        key: ValueKey(itemRef(m['id'] as String, t, i)),
                        attemptId: attemptId,
                        itemKey: itemRef(m['id'] as String, t, i),
                        task: task,
                        item: item,
                        number: i + 1,
                        answer: answers[itemRef(m['id'] as String, t, i)],
                        points: b.spec.written.modules
                            .firstWhere((s) => s.id == m['id'])
                            .tasks[t]
                            .points,
                        explanations: explanations,
                        transcript: m['id'] == 'listening'
                            ? () {
                                final lt = b.listening!.tasks[t];
                                final shared = lt.recording.transcript;
                                return shared.isNotEmpty
                                    ? shared
                                    : lt.items[i].recording.transcript;
                              }()
                            : null,
                      ),
                  ],
                ),
            ],
        ],
      ),
    );
  }
}

class _ReviewItem extends ConsumerStatefulWidget {
  const _ReviewItem({
    super.key,
    required this.attemptId,
    required this.itemKey,
    required this.task,
    required this.item,
    required this.number,
    required this.answer,
    required this.points,
    required this.explanations,
    this.transcript,
  });

  final String attemptId, itemKey;
  final TaskContent task;
  final Item item;
  final int number;
  final String? answer;
  final double points;
  final Map<String, dynamic> explanations;
  final String? transcript;

  @override
  ConsumerState<_ReviewItem> createState() => _ReviewItemState();
}

class _ReviewItemState extends ConsumerState<_ReviewItem> {
  bool _busy = false;

  Future<void> _explain() async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final p = ref.read(activeProfileProvider).value!;
    final key = await ref.read(apiKeyProvider((p.id, p.provider)).future);
    if (key == null || key.isEmpty || p.model.isEmpty) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            key == null || key.isEmpty ? l10n.genNeedsKey : l10n.genNeedsModel,
          ),
        ),
      );
      return;
    }
    setState(() => _busy = true);
    try {
      final text = await explainItem(
        llm: ref.read(llmProvider),
        provider: p.provider,
        apiKey: key,
        model: p.model,
        nativeLang: p.nativeLang,
        task: widget.task,
        item: widget.item,
        userAnswer: widget.answer,
        transcript: widget.transcript,
      );
      // Re-read so a concurrent explanation of another item is not lost.
      final db = await ref.read(activeDbProvider.future);
      final row = await (db.select(
        db.attempt,
      )..where((t) => t.id.equals(widget.attemptId))).getSingle();
      final r = jsonDecode(row.resultJson!) as Map<String, dynamic>;
      (r['explanations'] as Map)[_cacheKey(p.nativeLang)] = text;
      await (db.update(db.attempt)..where((t) => t.id.equals(widget.attemptId)))
          .write(AttemptCompanion(resultJson: Value(jsonEncode(r))));
      ref.invalidate(attemptBundleProvider(widget.attemptId));
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.explainFailed(errorText(l10n, e)))),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _cacheKey(String lang) => '${widget.itemKey}|$lang';

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final lang = ref.watch(
      activeProfileProvider.select((p) => p.value?.nativeLang ?? 'en'),
    );
    final ok = isCorrect(widget.item, widget.answer);
    final color = ok ? okColor(context) : scheme.error;
    final explanation = widget.explanations[_cacheKey(lang)] as String?;
    final answer = widget.answer == null || widget.answer!.trim().isEmpty
        ? null
        : answerText(widget.task, widget.item, widget.answer!);
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        border: Border(left: BorderSide(color: color, width: 4)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  '${widget.number}. ${widget.item.prompt}',
                  style: theme.textTheme.bodyLarge,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                l10n.pointsShort(
                  '${fmtScore(ok ? widget.points : 0)} / ${fmtScore(widget.points)}',
                ),
                style: theme.textTheme.labelLarge?.copyWith(color: color),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${l10n.yourAnswer}: ${answer ?? l10n.noAnswer}',
            style: theme.textTheme.bodyMedium?.copyWith(color: color),
          ),
          if (!ok)
            Text(
              '${l10n.correctAnswer}: ${correctText(widget.task, widget.item)}',
              style: theme.textTheme.bodyMedium,
            ),
          if (explanation != null) ...[
            const SizedBox(height: 8),
            Text(explanation, style: theme.textTheme.bodyMedium),
          ] else
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: _busy ? null : _explain,
                icon: _busy
                    ? const SizedBox.square(
                        dimension: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.lightbulb_outline, size: 18),
                label: Text(l10n.explain),
              ),
            ),
        ],
      ),
    );
  }
}
