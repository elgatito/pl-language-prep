import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:share_plus/share_plus.dart';

import '../l10n/app_localizations.dart';
import '../storage/export_target.dart';
import '../storage/providers.dart';
import '../storage/transfer.dart';
import 'layout.dart';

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
    final navigator = Navigator.of(context, rootNavigator: true);
    final store = ref.read(profileStoreProvider);
    final android = Platform.isAndroid;
    // Desktop: ask for the folder first; file_picker's saveFile only accepts the whole file as bytes.
    String? dir;
    if (!android) {
      dir = (await FilePicker.pickDirectory())?.toFilePath();
      if (dir == null || !context.mounted) return;
    }
    final work = Directory(
      '${store.root.path}/export-${DateTime.now().microsecondsSinceEpoch}',
    )..createSync();
    unawaited(
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => PopScope(
          canPop: false,
          child: AlertDialog(
            content: Row(
              children: [
                const CircularProgressIndicator(),
                const SizedBox(width: 24),
                Expanded(child: Text(l10n.exportingProfile)),
              ],
            ),
          ),
        ),
      ),
    );
    try {
      final tmp = exportTarget(work, name);
      await exportProfile(store, id, tmp);
      if (android) {
        // Hands the file to the share sheet by path (copied on disk, never loaded into memory).
        await SharePlus.instance.share(
          ShareParams(files: [XFile(tmp.path, mimeType: 'application/zip')]),
        );
        return;
      }
      final saved = await saveExport(
        tmp,
        Directory(dir!),
        name,
        (target) async =>
            await showDialog<bool>(
              context: context,
              builder: (context) => AlertDialog(
                content: Text(l10n.overwriteFileBody(p.basename(target.path))),
                actions: [
                  TextButton(
                    onPressed: () => context.pop(false),
                    child: Text(l10n.cancel),
                  ),
                  TextButton(
                    onPressed: () => context.pop(true),
                    child: Text(l10n.overwrite),
                  ),
                ],
              ),
            ) ??
            false,
      );
      if (saved != null) {
        messenger.showSnackBar(SnackBar(content: Text(l10n.profileExported)));
      }
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.exportFailed('$e'))));
    } finally {
      navigator.pop();
      if (work.existsSync()) work.deleteSync(recursive: true);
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
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.profilesTitle),
        actions: [
          IconButton(
            tooltip: l10n.importProfile,
            icon: const Icon(Icons.file_open_outlined),
            onPressed: () => _import(context, ref),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/create'),
        icon: const Icon(Icons.add),
        label: Text(l10n.newProfile),
      ),
      body: PageBody(
        children: [
          for (final p in ref.watch(profilesProvider).value ?? const [])
            Card(
              clipBehavior: Clip.antiAlias,
              child: ListTile(
                contentPadding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
                leading: CircleAvatar(
                  backgroundColor: p.id == active
                      ? scheme.primary
                      : scheme.surfaceContainerHighest,
                  foregroundColor: p.id == active
                      ? scheme.onPrimary
                      : scheme.onSurfaceVariant,
                  child: Text(
                    String.fromCharCode(p.name.runes.first).toUpperCase(),
                  ),
                ),
                title: Text(p.name, overflow: TextOverflow.ellipsis),
                subtitle: p.id == active
                    ? Text(
                        l10n.activeBadge,
                        style: TextStyle(color: scheme.primary),
                      )
                    : null,
                onTap: () => ref.read(activeIdProvider.notifier).set(p.id),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    PopupMenuButton<VoidCallback>(
                      tooltip: l10n.moreActions,
                      onSelected: (f) => f(),
                      itemBuilder: (_) => [
                        PopupMenuItem(
                          value: () => _export(context, ref, p.id, p.name),
                          child: Text(l10n.exportProfile),
                        ),
                        PopupMenuItem(
                          value: () => _delete(context, ref, p.id, p.name),
                          child: Text(l10n.deleteProfile),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 48), // clear of the FAB
        ],
      ),
    );
  }
}
