import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';

import 'database.dart';

String apiKeyName(String profileId, String provider) =>
    'apiKey.$profileId.$provider';

class ProfileStore {
  ProfileStore(this.root, this.secure)
    : _dir = Directory(p.join(root.path, 'profiles')) {
    // One DB class, one file per profile: the "same executor" warning is a false alarm.
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  }

  final Directory root;
  final Directory _dir;
  final FlutterSecureStorage secure;
  final _open = <String, ProfileDatabase>{};

  Directory profileDir(String id) => Directory(p.join(_dir.path, id));
  File get _activeFile => File(p.join(_dir.path, 'active'));

  Future<ProfileDatabase> open(String id) async {
    final existing = _open[id];
    if (existing != null) return existing;
    return _open[id] = ProfileDatabase(
      File(p.join(profileDir(id).path, 'profile.db')),
    );
  }

  /// Creates the folder and the single profile row; returns the new id.
  Future<String> create({
    required String name,
    required String nativeLang,
    String targetLevel = 'B1',
  }) async {
    final id = const Uuid().v4();
    await Directory(p.join(profileDir(id).path, 'media'))
        .create(recursive: true);
    final db = await open(id);
    await db
        .into(db.profile)
        .insert(
          ProfileCompanion.insert(
            id: id,
            name: name,
            nativeLang: nativeLang,
            targetLevel: targetLevel,
            provider: 'claude',
            model: 'claude-opus-5-5',
            speechBackend: 'offline',
            generatePhotos: false,
            createdAt: DateTime.now(),
          ),
        );
    return id;
  }

  Future<List<({String id, String name})>> list() async {
    if (!_dir.existsSync()) return [];
    final result = <({String id, String name})>[];
    for (final d in _dir.listSync().whereType<Directory>()) {
      final id = p.basename(d.path);
      if (!File(p.join(d.path, 'profile.db')).existsSync()) continue;
      final db = await open(id);
      ProfileData? row;
      try {
        row = await db.select(db.profile).getSingleOrNull();
      } catch (_) {
        // Not a usable profile DB (e.g. empty file): skip it.
      }
      if (row != null) {
        result.add((id: id, name: row.name));
      } else {
        await _open
            .remove(id)
            ?.close(); // don't hold a skipped folder's DB open
      }
    }
    result.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return result;
  }

  Future<void> delete(String id) async {
    await _open.remove(id)?.close();
    if (profileDir(id).existsSync()) {
      await profileDir(id).delete(recursive: true);
    }
    for (final provider in ['claude', 'openai']) {
      await secure.delete(key: apiKeyName(id, provider));
    }
  }

  Future<String?> activeId() async {
    if (!_activeFile.existsSync()) return null;
    final id = (await _activeFile.readAsString()).trim();
    return profileDir(id).existsSync() ? id : null;
  }

  Future<void> setActive(String id) async {
    await _dir.create(recursive: true);
    await _activeFile.writeAsString(id);
  }
}
