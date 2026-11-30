import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../storage/providers.dart';
import '../storage/transfer.dart';

class ProfilesScreen extends ConsumerWidget {
  const ProfilesScreen({super.key});

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    String id,
    String name,
  ) async {
    final l10n = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.deleteProfile),
        content: Text(l10n.deleteProfileBody(name)),
        actions: [
          TextButton(
            onPressed: () => context.pop(false),
            child: Text(l10n.cancel),
          ),
          TextButton(
            onPressed: () => context.pop(true),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
    if (ok != true) return;
    final store = ref.read(profileStoreProvider);
    if (ref.read(activeIdProvider).value == id) {
      final others = (await store.list()).where((p) => p.id != id);
      // Stops watching the DB before it is closed; with no profile left, Home shows the create form.
      await ref
          .read(activeIdProvider.notifier)
          .set(others.isEmpty ? null : others.first.id);
    }
    await store.delete(id);
    ref.invalidate(profilesProvider);
  }

  Future<void> _export(
    BuildContext context,
    WidgetRef ref,
    String id,
    String name,
  ) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final store = ref.read(profileStoreProvider);
    final tmp = File(
      '${store.root.path}/export-${DateTime.now().microsecondsSinceEpoch}.pltp',
    );
    try {
      await exportProfile(store, id, tmp);
      // shortcut: file_picker's saveFile needs the whole zip in memory (large media can run out of
      // memory, notably on Android); upgrade to a streaming SAF save.
      final saved = await FilePicker.saveFile(
        fileName: '$name.pltp',
        bytes: await tmp.readAsBytes(),
      );
      if (saved != null) {
        messenger.showSnackBar(SnackBar(content: Text(l10n.profileExported)));
      }
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.exportFailed('$e'))));
    } finally {
      if (tmp.existsSync()) tmp.deleteSync();
    }
  }

  Future<void> _import(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final picked = await FilePicker.pickFile();
    final path = picked?.path;
    if (path == null) return;
    try {
      await importProfile(ref.read(profileStoreProvider), File(path));
      ref.invalidate(profilesProvider);
      messenger.showSnackBar(SnackBar(content: Text(l10n.profileImported)));
    } on FormatException catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.importFailed(e.message))),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final active = ref.watch(activeIdProvider).value;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.profilesTitle),
        actions: [
          IconButton(
            tooltip: l10n.importProfile,
            icon: const Icon(Icons.file_open),
            onPressed: () => _import(context, ref),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/create'),
        icon: const Icon(Icons.add),
        label: Text(l10n.newProfile),
      ),
      body: ListView(
        children: [
          for (final p in ref.watch(profilesProvider).value ?? const [])
            ListTile(
              leading: Icon(
                p.id == active
                    ? Icons.radio_button_checked
                    : Icons.radio_button_off,
              ),
              title: Text(p.name),
              onTap: () => ref.read(activeIdProvider.notifier).set(p.id),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: l10n.exportProfile,
                    icon: const Icon(Icons.file_upload),
                    onPressed: () => _export(context, ref, p.id, p.name),
                  ),
                  IconButton(
                    tooltip: l10n.deleteProfile,
                    icon: const Icon(Icons.delete),
                    onPressed: () => _delete(context, ref, p.id, p.name),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
