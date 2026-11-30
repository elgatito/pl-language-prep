import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import 'exam_providers.dart';
import 'layout.dart';

/// Model answers the user saved from the feedback screens.
class ExamplesScreen extends ConsumerWidget {
  const ExamplesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final rows = ref.watch(savedExamplesProvider).value ?? const [];
    return Scaffold(
      appBar: AppBar(title: Text(l10n.myExamples)),
      body: PageBody(
        children: [
          if (rows.isEmpty)
            Text(
              l10n.noExamples,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          for (final e in rows)
            SectionCard(
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        e.title,
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: l10n.delete,
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () async {
                        final db = await ref.read(activeDbProvider.future);
                        await (db.delete(
                          db.savedExample,
                        )..where((t) => t.id.equals(e.id))).go();
                      },
                    ),
                  ],
                ),
                Text(e.content),
              ],
            ),
        ],
      ),
    );
  }
}
