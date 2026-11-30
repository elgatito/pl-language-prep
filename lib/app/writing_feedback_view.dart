import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../ai/generation.dart' show LlmCall;
import '../ai/model_answer.dart';
import '../ai/writing_grading.dart';
import '../exam/spec.dart';
import '../exam/writing_feedback.dart';
import '../l10n/app_localizations.dart';
import '../storage/database.dart';
import '../storage/providers.dart';
import 'exam_providers.dart';
import 'layout.dart';
import 'results_screen.dart' show ScoreBar, okColor;
import 'task_view.dart';
import 'writing_view.dart';

// The official score card is in Polish whatever the UI language (SPEC F2).
const _criterionNames = {
  'task_completion': 'Wykonanie zadania',
  'language_means': 'Środki językowe',
  'correctness': 'Poprawność językowa',
};
const _subNames = {
  'content': 'treść (t)',
  'form': 'forma (f)',
  'length': 'objętość (o)',
  'lexis': 'leksyka (l)',
  'syntax': 'składnia (s)',
  'style': 'styl (st)',
  'grammar': 'gramatyka (g)',
  'orthography_punctuation': 'ortografia i interpunkcja (o)',
};
const _categoryNames = {
  'grammar': 'gramatyka',
  'lexical': 'leksyka',
  'style': 'styl',
  'punctuation': 'interpunkcja',
  'orthography': 'ortografia',
  'style_minor': 'drobny błąd stylu',
};
// One colour per official error category; used with alpha over either theme.
const _categoryColors = {
  'grammar': Color(0xFFE53935),
  'lexical': Color(0xFF1E88E5),
  'style': Color(0xFF8E24AA),
  'punctuation': Color(0xFFFB8C00),
  'orthography': Color(0xFF00897B),
  'style_minor': Color(0xFF7CB342),
};

Color categoryColor(String c) => _categoryColors[c] ?? const Color(0xFF757575);

String _pts(double v) => fmtScore(v);

class WritingFeedback extends ConsumerWidget {
  const WritingFeedback({
    super.key,
    required this.bundle,
    required this.attemptId,
  });

  final AttemptBundle bundle;
  final String attemptId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final spec = bundle.spec;
    final ws = spec.written.writing!;
    final w = bundle.result!['writing'] as Json;
    final set = bundle.content.writing[w['set'] as int];
    final grade = WritingGrade.fromJson(w['grade'] as Json);
    final texts = w['confirmed'] as Json;
    final max = spec.written.modules
        .firstWhere((m) => m.id == 'writing')
        .maxPoints!;
    final total = grade.total(ws);
    final v = writingVerdict(spec, total, max);
    final per = grade.perCriterion(ws);
    final color = v.passed ? okColor(context) : scheme.error;

    // Errors go to the text they are found in; the rest are listed apart.
    final inA = matchErrors(texts['a'] as String, grade.errors);
    final inB = matchErrors(texts['b'] as String, inA.unmatched);
    final edits = List<Json>.from(
      (w['edits'] as List?)?.map((e) => e as Json) ?? const [],
    );
    final missing = {...grade.a.missing, ...grade.b.missing};

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final child in [
          SectionCard(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      moduleName('writing'),
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                  Text(
                    v.passed ? l10n.passed : l10n.notPassed,
                    style: theme.textTheme.labelLarge?.copyWith(color: color),
                  ),
                ],
              ),
              Text(
                '${_pts(total)} / ${_pts(max)}',
                style: theme.textTheme.headlineMedium,
              ),
              ScoreBar(
                fraction: total / max,
                threshold: spec.written.threshold,
                color: color,
              ),
              if (!v.passed)
                Text(
                  l10n.pointsMissing(_pts(v.missing)),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.error,
                  ),
                ),
            ],
          ),
          for (final c in ws.rubric)
            SectionCard(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        _criterionNames[c.id] ?? c.id,
                        style: theme.textTheme.titleMedium,
                      ),
                    ),
                    Text(
                      '${_pts(per[c.id]!)} / ${_pts(c.sub.values.fold(0.0, (x, y) => x + y) * 2)}',
                      style: theme.textTheme.titleMedium,
                    ),
                  ],
                ),
                for (final (x, a) in [('A', grade.a), ('B', grade.b)])
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${l10n.assessor(x)} · '
                        '${_pts(c.sub.keys.fold(0.0, (s, k) => s + a.scores[k]!))}'
                        ' / ${_pts(c.sub.values.fold(0.0, (s, m) => s + m))}',
                        style: theme.textTheme.labelLarge,
                      ),
                      for (final k in c.sub.keys)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text.rich(
                            TextSpan(
                              children: [
                                TextSpan(
                                  text:
                                      '${_subNames[k] ?? k}: ${_pts(a.scores[k]!)} / ${_pts(c.sub[k]!)}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                if ((a.reasons[k] ?? '').isNotEmpty)
                                  TextSpan(text: ' — ${a.reasons[k]}'),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
              ],
            ),
          for (final (id, task, m) in [('a', set.a, inA), ('b', set.b, inB)])
            SectionCard(
              title: '${l10n.yourText} · Zadanie $id',
              children: [
                WordCountLine(
                  spec: spec,
                  text: texts[id] as String,
                  target: task.targetWords,
                  style: theme.textTheme.bodyMedium,
                ),
                _Highlighted(text: texts[id] as String, spans: m.spans),
                ModelAnswerBox(
                  attemptId: attemptId,
                  section: 'writing',
                  id: id,
                  title: task.instruction,
                  w: w,
                  generate: (p, key, llm) => generateModelAnswer(
                    spec: spec,
                    task: task,
                    provider: p.provider,
                    apiKey: key,
                    model: p.model,
                    llm: llm,
                  ),
                ),
              ],
            ),
          if (inB.unmatched.isNotEmpty)
            SectionCard(
              title: l10n.notFoundInText,
              children: [for (final e in inB.unmatched) ErrorRow(e)],
            ),
          if (grade.errors.isNotEmpty)
            SectionCard(
              title: l10n.errorsTitle,
              children: [for (final e in grade.errors) ErrorRow(e)],
            ),
          if (missing.isNotEmpty)
            SectionCard(
              title: l10n.whatsMissing,
              children: [for (final m in missing) Text('• $m')],
            ),
          SectionCard(
            title: l10n.examinerComment,
            children: [
              for (final (x, a) in [('A', grade.a), ('B', grade.b)])
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l10n.assessor(x), style: theme.textTheme.labelLarge),
                    const SizedBox(height: 4),
                    Text(a.comment),
                    const SizedBox(height: 4),
                    Text(
                      a.commentTranslation,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
            ],
          ),
          if (edits.isNotEmpty)
            SectionCard(
              title: l10n.editLogTitle,
              children: [
                for (final e in edits) ...[
                  Text(
                    'Zadanie ${e['task']}',
                    style: theme.textTheme.labelLarge,
                  ),
                  Text(
                    '${l10n.transcriptionLabel}: ${e['original']}',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  Text('${l10n.confirmedLabel}: ${e['confirmed']}'),
                ],
              ],
            ),
        ]) ...[child, const SizedBox(height: 16)],
      ],
    );
  }
}

class _Highlighted extends StatelessWidget {
  const _Highlighted({required this.text, required this.spans});

  final String text;
  final List<Highlight> spans;

  @override
  Widget build(BuildContext context) {
    var at = 0;
    final parts = <InlineSpan>[];
    for (final s in spans) {
      if (s.start > at) parts.add(TextSpan(text: text.substring(at, s.start)));
      final c = categoryColor(s.error.category);
      parts.add(
        TextSpan(
          text: text.substring(s.start, s.end),
          style: TextStyle(
            backgroundColor: c.withValues(alpha: 0.28),
            decoration: TextDecoration.underline,
            decorationColor: c,
            decorationThickness: 2,
          ),
        ),
      );
      at = s.end;
    }
    if (at < text.length) parts.add(TextSpan(text: text.substring(at)));
    return Text.rich(
      TextSpan(children: parts),
      style: Theme.of(context).textTheme.bodyLarge,
    );
  }
}

class ErrorRow extends StatelessWidget {
  const ErrorRow(this.e, {super.key});
  final WritingError e;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = categoryColor(e.category);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.1),
        border: Border(left: BorderSide(color: c, width: 4)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: e.quote,
                  style: const TextStyle(
                    decoration: TextDecoration.lineThrough,
                  ),
                ),
                const WidgetSpan(
                  alignment: PlaceholderAlignment.middle,
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 6),
                    child: Icon(Icons.arrow_forward, size: 16),
                  ),
                ),
                TextSpan(
                  text: e.correction,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
          Text(
            _categoryNames[e.category] ?? e.category,
            style: theme.textTheme.labelMedium?.copyWith(color: c),
          ),
          Text(e.explanation, style: theme.textTheme.bodyMedium),
        ],
      ),
    );
  }
}

/// "Show a model answer" for one task; cached in the attempt, savable.
class ModelAnswerBox extends ConsumerStatefulWidget {
  const ModelAnswerBox({
    super.key,
    required this.attemptId,
    required this.section,
    required this.id,
    required this.title,
    required this.w,
    required this.generate,
  });

  final String attemptId, id, title;
  final String section; // the result key: writing | oral
  final Json w; // that section of the result
  final Future<String> Function(ProfileData p, String key, LlmCall llm)
  generate;

  @override
  ConsumerState<ModelAnswerBox> createState() => _ModelAnswerState();
}

class _ModelAnswerState extends ConsumerState<ModelAnswerBox> {
  bool _busy = false;

  String? get _cached =>
      ((widget.w['modelAnswers'] as Json?)?[widget.id]) as String?;

  Future<void> _show() async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final p = (await ref.read(activeProfileProvider.future))!;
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
      final text = await widget.generate(p, key, ref.read(llmProvider));
      await patchResult(
        ref,
        widget.attemptId,
        (r) =>
            (((r[widget.section] as Json)['modelAnswers'] ??=
                        <String, dynamic>{})
                    as Json)[widget.id] =
                text,
      );
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.modelAnswerFailed(errorText(l10n, e)))),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save(String text) async {
    final db = await ref.read(activeDbProvider.future);
    await db
        .into(db.savedExample)
        .insert(
          SavedExampleCompanion.insert(
            id: const Uuid().v4(),
            attemptId: widget.attemptId,
            taskRef: '${widget.section}/${widget.id}',
            kind: widget.section == 'oral' ? 'speaking' : 'writing',
            title: widget.title,
            content: text,
            createdAt: DateTime.now(),
          ),
        );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    ref.watch(activeProfileProvider); // kept alive for the request
    final text = _cached;
    if (text == null) {
      return Align(
        alignment: Alignment.centerLeft,
        child: OutlinedButton.icon(
          onPressed: _busy ? null : _show,
          icon: _busy
              ? const SizedBox.square(
                  dimension: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.auto_stories_outlined, size: 18),
          label: Text(l10n.showModelAnswer),
        ),
      );
    }
    final saved = (ref.watch(savedExamplesProvider).value ?? const []).any(
      (e) =>
          e.attemptId == widget.attemptId &&
          e.taskRef == '${widget.section}/${widget.id}',
    );
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.modelAnswerTitle, style: theme.textTheme.labelLarge),
          const SizedBox(height: 8),
          Text(text),
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: saved ? null : () => _save(text),
            icon: Icon(
              saved ? Icons.check : Icons.bookmark_add_outlined,
              size: 18,
            ),
            label: Text(saved ? l10n.exampleSaved : l10n.saveExample),
          ),
        ],
      ),
    );
  }
}
