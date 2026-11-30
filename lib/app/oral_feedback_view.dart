import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import '../ai/model_answer.dart';
import '../ai/oral_grading.dart';
import '../exam/oral_content.dart';
import '../exam/spec.dart';
import '../l10n/app_localizations.dart';
import 'exam_providers.dart';
import 'layout.dart';
import 'oral_runner.dart';
import 'results_screen.dart' show ScoreBar, okColor;
import 'task_view.dart';
import 'writing_feedback_view.dart' show ErrorRow, ModelAnswerBox;

// The official score card is in Polish whatever the UI language (SPEC F2).
const _criterionNames = {
  'communication': 'Komunikacja',
  'task_completion': 'Wykonanie zadania',
  'grammar': 'Gramatyka',
  'vocabulary': 'Słownictwo',
};

const _taskNames = {
  OralPhase.warmup: 'Rozmowa wstępna',
  OralPhase.photo: 'Zadanie 1 · Opis ilustracji',
  OralPhase.monologue: 'Zadanie 2 · Monolog',
  OralPhase.dialogue: 'Zadanie 3 · Sytuacja komunikacyjna',
};

String _pts(double v) => fmtScore(v);

class OralFeedback extends ConsumerWidget {
  const OralFeedback({
    super.key,
    required this.bundle,
    required this.attemptId,
    required this.media,
  });

  final AttemptBundle bundle;
  final String attemptId;
  final Directory media;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final o = bundle.spec.oral;
    final r = bundle.result!['oral'] as Json;
    final grade = OralGrade.fromJson(r['grade'] as Json);
    final set = bundle.oral!.sets[r['set'] as int];
    final turns = [
      for (final t in ((jsonDecode(bundle.attempt.stateJson) as Json))['turns'] as List)
        OralTurn.fromJson(t as Json),
    ];
    final total = grade.total();
    final max = grade.maxPoints(o);
    final passed = grade.percent(o) >= o.threshold;
    final color = passed ? okColor(context) : scheme.error;
    final per = grade.perCriterion();
    final cMax = criterionMax(o);
    final missing = {...grade.a.missing, ...grade.b.missing};
    final notAssessed = o.rubric.any((c) => c.needsAudio);

    Widget answer(OralPhase phase) => ModelAnswerBox(
      attemptId: attemptId,
      section: 'oral',
      id: phase.name,
      title: _taskNames[phase]!,
      w: r,
      generate: (p, key, llm) => generateOralModelAnswer(
        spec: bundle.spec,
        set: set,
        phase: phase,
        provider: p.provider,
        apiKey: key,
        model: p.model,
        llm: llm,
      ),
    );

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
                      'Mówienie',
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                  Text(
                    passed ? l10n.passed : l10n.notPassed,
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
                threshold: o.threshold,
                color: color,
              ),
              if (!passed)
                Text(
                  l10n.pointsMissing(_pts(o.threshold * max - total)),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.error,
                  ),
                ),
              if (notAssessed)
                Text(
                  l10n.pronNotAssessed,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
            ],
          ),
          for (final id in per.keys)
            SectionCard(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        _criterionNames[id] ?? id,
                        style: theme.textTheme.titleMedium,
                      ),
                    ),
                    Text(
                      '${_pts(per[id]!)} / ${_pts(cMax * 2)}',
                      style: theme.textTheme.titleMedium,
                    ),
                  ],
                ),
                for (final (x, a) in [('A', grade.a), ('B', grade.b)])
                  Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text:
                              '${l10n.assessor(x)} · ${_pts(a.scores[id]!)} / ${_pts(cMax)}',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        if ((a.reasons[id] ?? '').isNotEmpty)
                          TextSpan(text: ' — ${a.reasons[id]}'),
                      ],
                    ),
                  ),
              ],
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
          for (final phase in OralPhase.values)
            SectionCard(
              title: '${l10n.transcriptTitle} · ${_taskNames[phase]}',
              children: [
                for (final t in turns)
                  if (t.phase == phase)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text.rich(
                            TextSpan(
                              children: [
                                TextSpan(
                                  text:
                                      '${t.examiner ? l10n.examinerLabel : l10n.youLabel}: ',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    color: t.examiner
                                        ? scheme.onSurfaceVariant
                                        : scheme.primary,
                                  ),
                                ),
                                TextSpan(text: t.text),
                              ],
                            ),
                          ),
                        ),
                        if (t.audio != null)
                          IconButton(
                            tooltip: l10n.playRecording,
                            icon: const Icon(Icons.play_circle_outline),
                            onPressed: () => ref
                                .read(oralAudioProvider)
                                .play(p.join(media.path, t.audio!)),
                          ),
                      ],
                    ),
                if (phase != OralPhase.warmup) answer(phase),
              ],
            ),
        ]) ...[child, const SizedBox(height: 16)],
      ],
    );
  }
}
