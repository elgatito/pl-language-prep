import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../storage/providers.dart';
import 'languages.dart';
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
    return Scaffold(
      appBar: AppBar(title: Text(l10n.newProfile)),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _name,
              decoration: InputDecoration(labelText: l10n.profileName),
              validator: (v) =>
                  v == null || v.trim().isEmpty ? l10n.nameRequired : null,
            ),
            const SizedBox(height: 16),
            DropdownMenu<String>(
              label: Text(l10n.nativeLanguage),
              initialSelection: _lang,
              dropdownMenuEntries: [
                for (final e in languageNames.entries)
                  DropdownMenuEntry(value: e.key, label: e.value),
              ],
              onSelected: (v) => _lang = v ?? _lang,
            ),
            const SizedBox(height: 16),
            Text(l10n.targetLevel),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'B1', label: Text('B1')),
                ButtonSegment(value: 'B2', label: Text('B2')),
              ],
              selected: {_level},
              onSelectionChanged: (s) => setState(() => _level = s.first),
            ),
            const SizedBox(height: 24),
            FilledButton(onPressed: _create, child: Text(l10n.createProfile)),
          ],
        ),
      ),
    );
  }
}
