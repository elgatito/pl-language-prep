import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../storage/database.dart';
import 'exam_providers.dart';
import 'layout.dart';
import 'task_view.dart';

/// All attempts, newest first (SPEC F8).
class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final attempts = ref.watch(attemptsProvider).value ?? const [];
    return Scaffold(
      appBar: AppBar(title: Text(l10n.historyTitle)),
      body: PageBody(
        children: [
          if (attempts.isEmpty)
            Text(
              l10n.noDataYet,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          for (final a in attempts) SectionCard(children: [AttemptRow(a)]),
        ],
      ),
    );
  }
}

class AttemptRow extends StatelessWidget {
  const AttemptRow(this.attempt, {super.key});

  final AttemptData attempt;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final done = attempt.resultJson != null;
    final scores = done
        ? [
            for (final m
                in (jsonDecode(attempt.resultJson!) as Map)['modules'] as List)
              '${moduleName(m['id'] as String)}: '
                  '${fmtScore((m['score'] as num).toDouble())} / '
                  '${fmtScore((m['max'] as num).toDouble())}'
                  '${(m['max'] as num) > 0 ? ' (${((m['score'] as num) / (m['max'] as num) * 100).round()}%)' : ''}',
            if ((jsonDecode(attempt.resultJson!) as Map)['oral']
                case final Map o)
              if (o['status'] == 'graded')
                '${moduleName('speaking')}: ${fmtScore((o['score'] as num).toDouble())} / '
                    '${fmtScore((o['max'] as num).toDouble())}'
              else
                l10n.oralStatusPending,
            // Writing waits for its pages or its grade.
            if ((jsonDecode(attempt.resultJson!) as Map)['writing']
                case final Map w)
              if (w['status'] != 'graded')
                switch (w['status']) {
                  'capture' => l10n.writingStatusCapture,
                  'confirm' => l10n.writingStatusConfirm,
                  _ => l10n.writingStatusPending,
                },
          ]
        : [l10n.inProgress];
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: () => context.push(
        attempt.mode == 'oral'
            ? '/oral/${attempt.id}'
            : done
            ? '/results/${attempt.id}'
            : '/exam/${attempt.id}',
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${MaterialLocalizations.of(context).formatMediumDate(attempt.startedAt)}'
                  ' · ${switch (attempt.mode) {
                    'full_exam' => l10n.modeFull,
                    'full_written' => l10n.fullWrittenExam,
                    'oral' => l10n.oralExam,
                    _ => l10n.modeSection,
                  }}',
                  style: theme.textTheme.titleSmall,
                ),
                for (final s in scores)
                  Text(
                    s,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right),
        ],
      ),
    );
  }
}
