import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive_io.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';

import 'database.dart';
import 'profile_store.dart';

const _maxEntries = 10000;
const _maxBytes = 2 * 1024 * 1024 * 1024;
const _maxManifestBytes = 64 * 1024;

/// Writes profile [id] to [out] as a `.pltp` zip: manifest.json, profile.db, media/**.
Future<void> exportProfile(ProfileStore store, String id, File out) async {
  final db = await store.open(id);
  final name = (await db.select(db.profile).getSingle()).name;
  final copy = File(p.join(store.root.path, 'export-${const Uuid().v4()}.db'));
  final zip = ZipFileEncoder()..create(out.path);
  try {
    // VACUUM INTO gives a consistent snapshot while the DB stays open.
    await db.customStatement(
      "VACUUM INTO '${copy.path.replaceAll("'", "''")}'",
    );
    zip.addArchiveFile(
      ArchiveFile.string(
        'manifest.json',
        jsonEncode({
          'format': 1,
          'schemaVersion': db.schemaVersion,
          'profileName': name,
          'createdAt': DateTime.now().toUtc().toIso8601String(),
        }),
      ),
    );
    await zip.addFile(copy, 'profile.db');
    final media = Directory(p.join(store.profileDir(id).path, 'media'));
    if (media.existsSync()) {
      for (final f in media.listSync(recursive: true).whereType<File>()) {
        final rel = p.posix.joinAll(
          p.split(p.relative(f.path, from: media.path)),
        );
        await zip.addFile(f, 'media/$rel');
      }
    }
    await zip.close();
  } catch (_) {
    await zip.close();
    if (out.existsSync()) out.deleteSync();
    rethrow;
  } finally {
    if (copy.existsSync()) copy.deleteSync();
  }
}

/// Wraps [_inner] and throws as soon as more than [limit] bytes are written, so a
/// zip that inflates far past its declared size cannot fill the disk or memory.
@visibleForTesting
class BoundedOutput extends OutputStream {
  BoundedOutput(OutputStream inner, this.limit)
    : _inner = inner,
      super(byteOrder: inner.byteOrder);

  final OutputStream _inner;
  final int limit;

  void _room(int n) {
    if (_inner.length + n > limit) throw const FormatException('too large');
  }

  @override
  int get length => _inner.length;
  @override
  bool get isOpen => _inner.isOpen;
  @override
  Future<void> close() => _inner.close();
  @override
  void closeSync() => _inner.closeSync();
  @override
  void clear() => _inner.clear();
  @override
  void flush() => _inner.flush();
  @override
  Uint8List subset(int start, [int? end]) => _inner.subset(start, end);
  @override
  void writeByte(int value) {
    _room(1);
    _inner.writeByte(value);
  }

  @override
  void writeBytes(List<int> bytes, {int? length}) {
    _room(length ?? bytes.length);
    _inner.writeBytes(bytes, length: length);
  }

  @override
  void writeRange(Uint8List bytes, int start, int end) {
    _room(end - start);
    _inner.writeRange(bytes, start, end);
  }

  // Decode streams write through writeBytes (checked); a stored entry is as long
  // as its bytes in the zip, so a check after the write is enough.
  @override
  void writeStream(InputStream stream) {
    _inner.writeStream(stream);
    _room(0);
  }
}

/// True when [name] is a safe relative zip path that is one of the allowed entries.
@visibleForTesting
bool isAllowedEntryName(String name) {
  if (name.isEmpty ||
      name.contains(RegExp(r'[\\\x00]')) ||
      name.startsWith('/') ||
      RegExp(r'^[A-Za-z]:').hasMatch(name)) {
    return false;
  }
  final segments = name.endsWith('/')
      ? name.substring(0, name.length - 1).split('/')
      : name.split('/');
  if (segments.any((s) => s.isEmpty || s == '.' || s == '..')) return false;
  return name == 'manifest.json' ||
      name == 'profile.db' ||
      segments.first == 'media';
}

/// Imports a `.pltp` file as a new profile and returns its id.
/// Throws [FormatException] and leaves profiles/ untouched on any problem.
Future<String> importProfile(
  ProfileStore store,
  File file, {
  int maxEntries = _maxEntries,
  int maxBytes = _maxBytes,
}) async {
  final newId = const Uuid().v4();
  final staging = Directory(p.join(store.root.path, 'import-staging', newId));
  final input = InputFileStream(file.path);
  ProfileDatabase? db;
  try {
    final entries = ZipDecoder().decodeStream(input).files;
    if (entries.length > maxEntries) {
      throw const FormatException('too many entries');
    }
    var declared = 0;
    final seen = <String>{};
    for (final e in entries) {
      if (!isAllowedEntryName(e.name) || !seen.add(e.name)) {
        throw FormatException('unsafe or unexpected entry: ${e.name}');
      }
      if (e.isSymbolicLink) throw FormatException('symlink: ${e.name}');
      declared += e.size;
    }
    if (declared > maxBytes) throw const FormatException('too large');

    final byName = {for (final e in entries) e.name: e};
    final manifestEntry = byName['manifest.json'];
    if (manifestEntry == null || manifestEntry.size > _maxManifestBytes) {
      throw const FormatException('missing manifest');
    }
    final manifestOut = OutputMemoryStream();
    manifestEntry.writeContent(BoundedOutput(manifestOut, manifestEntry.size));
    final manifest = jsonDecode(utf8.decode(manifestOut.getBytes()));
    if (manifest is! Map || manifest['format'] != 1) {
      throw const FormatException('unsupported format');
    }
    final version = manifest['schemaVersion'];
    if (version is! int || version > profileSchemaVersion) {
      throw const FormatException('newer schema');
    }
    if (byName['profile.db'] == null) {
      throw const FormatException('missing profile.db');
    }

    // Stream to disk; each entry may not inflate past its declared size.
    for (final e in entries) {
      if (e.name == 'manifest.json') continue;
      final target = p.join(staging.path, e.name);
      if (e.isDirectory) {
        await Directory(target).create(recursive: true);
        continue;
      }
      await Directory(p.dirname(target)).create(recursive: true);
      final out = OutputFileStream(target);
      try {
        e.writeContent(BoundedOutput(out, e.size));
      } finally {
        await out.close();
      }
    }
    await Directory(p.join(staging.path, 'media')).create(recursive: true);

    // The DB is untrusted: no triggers/views (they would run on our UPDATE), no newer schema.
    db = ProfileDatabase(
      File(p.join(staging.path, 'profile.db')),
      setup: (raw) {
        raw.execute('PRAGMA trusted_schema = OFF');
        final objects = raw.select(
          "SELECT count(*) FROM sqlite_master WHERE type IN ('trigger','view')",
        );
        final v = raw.select('PRAGMA user_version');
        if (objects.first.values.first != 0 ||
            (v.first.values.first as int) > profileSchemaVersion) {
          throw const FormatException('unsafe database');
        }
      },
    );
    final rows = await db.select(db.profile).get();
    if (rows.length != 1) throw const FormatException('expected one profile');
    final names = {for (final x in await store.list()) x.name};
    var name = rows.single.name;
    for (var n = 2; names.contains(name); n++) {
      name = '${rows.single.name} ($n)';
    }
    await db
        .update(db.profile)
        .write(ProfileCompanion(id: Value(newId), name: Value(name)));
    await db.close();
    db = null;
    await Directory(p.dirname(store.profileDir(newId).path))
        .create(recursive: true);
    await staging.rename(store.profileDir(newId).path);
    return newId;
  } catch (e) {
    await db?.close();
    if (staging.existsSync()) staging.deleteSync(recursive: true);
    if (e is FormatException) rethrow;
    throw FormatException('not a valid profile file ($e)');
  } finally {
    await input.close();
  }
}
