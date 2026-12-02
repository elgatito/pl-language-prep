import 'dart:convert';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../exam/progress.dart';
import '../exam/spec.dart';
import '../l10n/app_localizations.dart';
import '../storage/providers.dart';
import 'days_left.dart';
import 'exam_providers.dart';
import 'layout.dart';
import 'levels.dart';
import 'practice_screen.dart';
import 'results_screen.dart' show okColor;
import 'task_view.dart';

/// Every graded section score of the profile's attempts on tests of its
/// current target level (testsProvider is already limited to it).
final sectionScoresProvider = Provider<List<SectionScore>>((ref) {
  final ids = {
    for (final t in ref.watch(testsProvider).value ?? const []) t.id,
  };
  return [
    for (final a in ref.watch(attemptsProvider).value ?? const [])
      if (a.resultJson != null && ids.contains(a.testId))
        ...sectionScores(a.startedAt, jsonDecode(a.resultJson!) as Json),
  ];
});

/// Progress, weak spots and readiness (SPEC F8) for Home.
class Dashboard extends ConsumerWidget {
  const Dashboard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final p = ref.watch(activeProfileProvider).value;
    final spec = ref.watch(specsProvider).value?[p?.targetLevel];
    if (p == null || spec == null) return const SizedBox.shrink();
    final all = ref.watch(sectionScoresProvider);
    final sections = sectionsFor(oralExempt: p.oralExempt);
    final series = {for (final s in sections) s: seriesOf(all, s)};
    final status = {
      for (final s in sections)
        s: readinessOf(recentAverage(series[s]!), thresholdOf(spec, s)),
    };
    final weak = [
      for (final s in sections)
        if (isWeakSpot(status[s]!)) s,
    ];
    final days = p.examDate == null
        ? null
        : daysLeft(p.examDate!, DateTime.now());
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionCard(
          title: l10n.progressTitle,
          children: [
            LayoutBuilder(
              builder: (context, c) {
                final cols = c.maxWidth >= 560 ? 3 : 2;
                final w = (c.maxWidth - 12 * (cols - 1)) / cols;
                return Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    for (final s in sections)
                      SizedBox(
                        width: w,
                        child: _Trend(
                          section: s,
                          series: series[s]!,
                          threshold: thresholdOf(spec, s),
                        ),
                      ),
                  ],
                );
              },
            ),
            OutlinedButton.icon(
              onPressed: () => context.push('/history'),
              icon: const Icon(Icons.history),
              label: Text(l10n.historyTitle),
            ),
          ],
        ),
        if (weak.isNotEmpty) ...[
          const SizedBox(height: 16),
          SectionCard(
            title: l10n.weakSpotsTitle,
            children: [
              for (final s in weak)
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            moduleName(s),
                            style: theme.textTheme.titleSmall,
                          ),
                          Text(
                            l10n.weakSpotAvg(
                              '${(recentAverage(series[s]!)! * 100).round()}',
                            ),
                            style: muted,
                          ),
                        ],
                      ),
                    ),
                    OutlinedButton(
                      onPressed: () => _practise(context, ref, s),
                      child: Text(l10n.practiseThis),
                    ),
                  ],
                ),
            ],
          ),
        ],
        if (days != null) ...[
          const SizedBox(height: 16),
          SectionCard(
            title: l10n.readinessTitle,
            children: [
              Text(l10n.daysLeft(days), style: theme.textTheme.headlineSmall),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final s in sections)
                    _StatusChip(moduleName(s), status[s]!),
                ],
              ),
              Text(switch (overallReadiness(status.values)) {
                Readiness.ready => l10n.readinessOverallReady,
                Readiness.borderline => l10n.readinessOverallBorderline,
                Readiness.notReady => l10n.readinessOverallNotReady,
                Readiness.noData => l10n.readinessOverallNoData,
              }, style: muted),
            ],
          ),
        ],
      ],
    );
  }

  /// Section practice on the newest ready test.
  Future<void> _practise(
    BuildContext context,
    WidgetRef ref,
    String section,
  ) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    final test = (ref.read(testsProvider).value ?? const [])
        .where((t) => t.status == 'ready')
        .firstOrNull;
    if (test == null) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.noPracticeTest)));
      return;
    }
    if (section == 'speaking') {
      router.push('/oral-start/${test.id}');
      return;
    }
    try {
      final spec = (await ref.read(specsProvider.future))[test.level]!;
      final id = await startAttempt(
        await ref.read(activeDbProvider.future),
        test,
        spec,
        section,
        media: profileMedia(
          ref.read(profileStoreProvider),
          ref.read(activeIdProvider).value!,
        ),
      );
      router.push('/exam/$id');
    } on StateError {
      messenger.showSnackBar(SnackBar(content: Text(l10n.audioNotReady)));
    }
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip(this.label, this.status);

  final String label;
  final Readiness status;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final (text, color) = switch (status) {
      Readiness.ready => (l10n.readinessReady, okColor(context)),
      Readiness.borderline => (
        l10n.readinessBorderline,
        const Color(0xFFB26A00),
      ),
      Readiness.notReady => (l10n.readinessNotReady, scheme.error),
      Readiness.noData => (l10n.readinessNoData, scheme.onSurfaceVariant),
    };
    return Chip(
      visualDensity: VisualDensity.compact,
      side: BorderSide(color: color),
      label: Text('$label: $text', style: TextStyle(color: color)),
    );
  }
}

/// One section's % over time with the pass threshold as a dashed line.
class _Trend extends StatelessWidget {
  const _Trend({
    required this.section,
    required this.series,
    required this.threshold,
  });

  final String section;
  final List<SectionScore> series;
  final double threshold;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final range = chartRange(series, threshold);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 36),
          child: Text(
            moduleName(section),
            style: theme.textTheme.labelLarge,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        Text(
          series.isEmpty ? '–' : '${(series.last.fraction * 100).round()}%',
          style: theme.textTheme.titleLarge?.copyWith(color: scheme.primary),
        ),
        const SizedBox(height: 6),
        SizedBox(
          height: 72,
          child: series.isEmpty
              ? Center(
                  child: Text(
                    l10n.noDataYet,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                )
              : LineChart(
                  LineChartData(
                    minY: range.$1,
                    maxY: range.$2,
                    minX: 0,
                    maxX: series.length < 2 ? 1 : series.length - 1.0,
                    gridData: const FlGridData(show: false),
                    titlesData: const FlTitlesData(show: false),
                    borderData: FlBorderData(show: false),
                    lineTouchData: const LineTouchData(enabled: false),
                    extraLinesData: ExtraLinesData(
                      horizontalLines: [
                        HorizontalLine(
                          y: threshold * 100,
                          color: scheme.onSurfaceVariant,
                          strokeWidth: 1,
                          dashArray: [4, 4],
                        ),
                      ],
                    ),
                    lineBarsData: [
                      LineChartBarData(
                        spots: [
                          for (final (i, s) in series.indexed)
                            FlSpot(i.toDouble(), s.fraction * 100),
                        ],
                        isCurved: false,
                        color: scheme.primary,
                        barWidth: 2,
                        dotData: const FlDotData(show: true),
                      ),
                    ],
                  ),
                ),
        ),
      ],
    );
  }
}
