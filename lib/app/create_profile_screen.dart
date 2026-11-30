import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../storage/providers.dart';
import 'languages.dart';
import 'levels.dart';
import 'locale_provider.dart';

class CreateProfileScreen extends ConsumerStatefulWidget {
  const CreateProfileScreen({super.key});

  @override
  ConsumerState<CreateProfileScreen> createState() => _State();
}

class _State extends ConsumerState<CreateProfileScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  late String _lang = ref.read(localeProvider).languageCode;
  String _level = 'B1';

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    if (!_form.currentState!.validate()) return;
    final id = await ref
        .read(profileStoreProvider)
        .create(
          name: _name.text.trim(),
          nativeLang: _lang,
          targetLevel: _level,
        );
    ref.invalidate(profilesProvider);
    await ref.read(activeIdProvider.notifier).set(id);
    if (mounted) context.go('/');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: Navigator.canPop(context) ? AppBar() : null,
      body: Form(
        key: _form,
        child: Align(
          alignment: Alignment.center,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Icon(
                          Icons.school_outlined,
                          size: 40,
                          color: theme.colorScheme.primary,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          l10n.appTitle,
                          style: theme.textTheme.headlineMedium,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          l10n.homePlaceholder,
                          style: theme.textTheme.bodyLarge?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 24),
                        TextFormField(
                          controller: _name,
                          decoration: InputDecoration(
                            labelText: l10n.profileName,
                          ),
                          validator: (v) => v == null || v.trim().isEmpty
                              ? l10n.nameRequired
                              : null,
                        ),
                        const SizedBox(height: 16),
                        DropdownMenu<String>(
                          expandedInsets: EdgeInsets.zero,
                          label: Text(l10n.nativeLanguage),
                          initialSelection: _lang,
                          dropdownMenuEntries: [
                            for (final e in languageNames.entries)
                              DropdownMenuEntry(value: e.key, label: e.value),
                          ],
                          onSelected: (v) => _lang = v ?? _lang,
                        ),
                        const SizedBox(height: 16),
                        LevelPicker(
                          value: _level,
                          onChanged: (v) => setState(() => _level = v),
                        ),
                        const SizedBox(height: 24),
                        FilledButton(
                          onPressed: _create,
                          child: Text(l10n.createProfile),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
