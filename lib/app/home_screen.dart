import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../storage/providers.dart';
import 'create_profile_screen.dart';
import 'days_left.dart';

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
    final days = p.examDate == null
        ? null
        : daysLeft(p.examDate!, DateTime.now());
    return Scaffold(
      appBar: AppBar(title: Text(l10n.appTitle)),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(p.name, style: Theme.of(context).textTheme.headlineMedium),
            Text(l10n.homeLevel(p.targetLevel)),
            if (days != null) Text(l10n.daysLeft(days)),
            const SizedBox(height: 24),
            Text(l10n.homePlaceholder),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: () => context.push('/profiles'),
              child: Text(l10n.profilesTitle),
            ),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: () => context.push('/settings'),
              child: Text(l10n.settingsTitle),
            ),
          ],
        ),
      ),
    );
  }
}
