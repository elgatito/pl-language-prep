import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';

const levels = ['A1', 'A2', 'B1', 'B2', 'C1', 'C2'];

// Levels whose exam format data exists (to be derived from the spec files later).
const readyLevels = {'B1'};

class LevelPicker extends StatelessWidget {
  const LevelPicker({super.key, required this.value, required this.onChanged});

  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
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
        if (!readyLevels.contains(value))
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
