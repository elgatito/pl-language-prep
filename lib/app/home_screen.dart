import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../storage/providers.dart';
import 'create_profile_screen.dart';
import 'dashboard.dart';
import 'days_left.dart';
import 'layout.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final profile = ref.watch(activeProfileProvider);
    if (!profile.hasValue) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final p = profile.value;
    if (p == null) return const CreateProfileScreen(); // first run
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final days = p.examDate == null
        ? null
        : daysLeft(p.examDate!, DateTime.now());
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: scheme.onSurfaceVariant,
    );
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.appTitle),
        actions: [
          IconButton(
            tooltip: l10n.profilesTitle,
            icon: const Icon(Icons.people_outline),
            onPressed: () => context.push('/profiles'),
          ),
          IconButton(
            tooltip: l10n.settingsTitle,
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => context.push('/settings'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: PageBody(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.greeting(p.name),
                  style: theme.textTheme.headlineMedium,
                ),
                const SizedBox(height: 4),
                Text(l10n.homePlaceholder, style: muted),
              ],
            ),
          ),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: scheme.primaryContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      p.targetLevel,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: scheme.onPrimaryContainer,
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.homeLevel(p.targetLevel),
                          style: theme.textTheme.titleMedium,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          p.examDate == null
                              ? l10n.setExamDate
                              : days == null
                              ? l10n.examPassed
                              : l10n.daysLeft(days),
                          style: muted,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          SectionCard(
            children: [
              Row(
                children: [
                  Icon(Icons.school_outlined, size: 32, color: scheme.primary),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Text(
                      l10n.practice,
                      style: theme.textTheme.titleLarge,
                    ),
                  ),
                ],
              ),
              Text(l10n.practiceBlurb, style: muted),
              FilledButton(
                onPressed: () => context.push('/practice'),
                child: Text(l10n.openPractice),
              ),
            ],
          ),
          OutlinedButton.icon(
            onPressed: () => context.push('/examples'),
            icon: const Icon(Icons.bookmarks_outlined),
            label: Text(l10n.myExamples),
          ),
          const Dashboard(),
        ],
      ),
    );
  }
}
