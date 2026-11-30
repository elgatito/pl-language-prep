import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../exam/spec.dart';
import '../l10n/app_localizations.dart';

const levels = ['A1', 'A2', 'B1', 'B2', 'C1', 'C2'];

/// All bundled exam specs by level.
final specsProvider = FutureProvider<Map<String, ExamSpec>>(
  (ref) async => {
    for (final l in levels)
      l: ExamSpec.fromJson(
        jsonDecode(
          await rootBundle.loadString(
            'assets/specs/${l.toLowerCase()}.json',
            // The bundle caches the Future, which can outlive a test's fake-async zone.
            cache: false,
          ),
        ) as Json,
      ),
  },
);

/// Levels whose exam format data is complete.
final readyLevelsProvider = Provider<Set<String>>(
  (ref) => {
    for (final s in ref.watch(specsProvider).value?.values ?? <ExamSpec>[])
      if (s.complete) s.level,
  },
);

class LevelPicker extends ConsumerWidget {
  const LevelPicker({super.key, required this.value, required this.onChanged});

  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.targetLevel, style: Theme.of(context).textTheme.labelLarge),
        const SizedBox(height: 8),
        SegmentedButton<String>(
          showSelectedIcon: false,
          segments: [
            for (final l in levels) ButtonSegment(value: l, label: Text(l)),
          ],
          selected: {value},
          onSelectionChanged: (s) => onChanged(s.first),
        ),
        if (ref.watch(specsProvider).hasValue &&
            !ref.watch(readyLevelsProvider).contains(value))
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              l10n.formatPending,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
      ],
    );
  }
}
