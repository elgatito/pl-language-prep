import 'dart:convert';
import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pl_test_prep/app/model_settings.dart';
import 'package:pl_test_prep/storage/database.dart';
import 'package:pl_test_prep/storage/profile_store.dart';
import 'package:pl_test_prep/storage/transfer.dart';
// ignore: depend_on_referenced_packages
import 'package:sqlite3/sqlite3.dart' as sqlite;

void main() {
  late Directory root;
  late ProfileStore store;
  late String id;

  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    root = Directory.systemTemp.createTempSync('transfer_test');
    store = ProfileStore(root, const FlutterSecureStorage());
    id = await store.create(name: 'Anna', nativeLang: 'uk');
    final media = '${root.path}/profiles/$id/media';
    File('$media/a.bin').writeAsBytesSync([1, 2, 3]);
    Directory('$media/sub').createSync();
    File('$media/sub/b.bin').writeAsBytesSync(List.filled(5000, 7));
  });

  tearDown(() => root.deleteSync(recursive: true));

  File zipOf(Map<String, List<int>> entries) {
    final a = Archive();
    entries.forEach((n, b) => a.add(ArchiveFile.bytes(n, b)));
    final f = File('${root.path}/in-${entries.hashCode}.pltp');
    f.writeAsBytesSync(ZipEncoder().encode(a));
    return f;
  }

  Map<String, List<int>> valid() => {
    'manifest.json': utf8.encode('{"format":1,"schemaVersion":1}'),
    'profile.db': File('${root.path}/profiles/$id/profile.db')
        .readAsBytesSync(),
  };

  Future<void> rejects(
    Map<String, List<int>> entries, {
    int maxBytes = 2 * 1024 * 1024 * 1024,
    int maxEntries = 10000,
  }) async {
    final before = Directory('${root.path}/profiles').listSync().length;
    await expectLater(
      importProfile(
        store,
        zipOf(entries),
        maxBytes: maxBytes,
        maxEntries: maxEntries,
      ),
      throwsFormatException,
    );
    expect(Directory('${root.path}/profiles').listSync().length, before);
    final staging = Directory('${root.path}/import-staging');
    expect(!staging.existsSync() || staging.listSync().isEmpty, isTrue);
  }

  test('round trip keeps data, media and gives a new id and name', () async {
    final out = File('${root.path}/out.pltp');
    await exportProfile(store, id, out);

    final names = ZipDecoder()
        .decodeBytes(out.readAsBytesSync())
        .files
        .map((f) => f.name)
        .toSet();
    expect(names, {
      'manifest.json',
      'profile.db',
      'media/a.bin',
      'media/sub/b.bin',
    });

    final newId = await importProfile(store, out);
    expect(newId, isNot(id));
    final oldDb = await store.open(id);
    final a = await oldDb.select(oldDb.profile).getSingle();
    final db = await store.open(newId);
    final b = await db.select(db.profile).getSingle();
    expect(b.id, newId);
    expect(b.name, 'Anna (2)');
    expect(b.copyWith(id: id, name: 'Anna'), a);
    final m = '${root.path}/profiles/$newId/media';
    expect(File('$m/a.bin').readAsBytesSync(), [1, 2, 3]);
    expect(File('$m/sub/b.bin').readAsBytesSync(), List.filled(5000, 7));
    expect(Directory('${root.path}/import-staging').listSync(), isEmpty);
  });

  test('imports a schema v1 profile and migrates it to v5', () async {
    final v1 = File('${root.path}/v1.db');
    sqlite.sqlite3.open(v1.path)
      ..execute('''
        CREATE TABLE profile (
          id TEXT NOT NULL PRIMARY KEY, name TEXT NOT NULL,
          native_lang TEXT NOT NULL, target_level TEXT NOT NULL,
          exam_date INTEGER NULL, provider TEXT NOT NULL, model TEXT NOT NULL,
          speech_backend TEXT NOT NULL, generate_photos INTEGER NOT NULL,
          created_at INTEGER NOT NULL)''')
      ..execute(
        "INSERT INTO profile VALUES ('old', 'Olga', 'pl', 'B1', NULL, "
        "'claude', 'm', 'offline', 0, 0)",
      )
      ..execute('PRAGMA user_version = 1')
      ..close();

    final newId = await importProfile(
      store,
      zipOf({...valid(), 'profile.db': v1.readAsBytesSync()}),
    );
    final db = await store.open(newId);
    expect((await db.select(db.profile).getSingle()).name, 'Olga');
    expect(await db.select(db.test).get(), isEmpty);
    expect(await db.select(db.attempt).get(), isEmpty);
    expect(await db.select(db.savedExample).get(), isEmpty);
    final version = await db.customSelect('PRAGMA user_version').getSingle();
    expect(version.data.values.first, 5);
    final row = await db.select(db.profile).getSingle();
    expect(row.openaiTtsModel, isNull);
    expect(row.offlineWhisper, isNull);
    expect(row.oralExempt, isFalse);
    expect(row.systemLiveStt, isFalse);
    expect(row.ttsModel, 'gpt-4o-mini-tts');
  });

  test('rejects unsafe or unexpected entries', () async {
    await rejects({
      ...valid(),
      '../evil.txt': [1],
    });
    await rejects({
      ...valid(),
      '/abs.txt': [1],
    });
    await rejects({
      ...valid(),
      'media/../../x': [1],
    });
    await rejects({
      ...valid(),
      'other.txt': [1],
    });
  });

  test('rejects bad manifest or missing parts', () async {
    await rejects({'profile.db': valid()['profile.db']!});
    await rejects({
      ...valid(),
      'manifest.json': utf8.encode('{"format":2,"schemaVersion":1}'),
    });
    await rejects({
      ...valid(),
      'manifest.json': utf8.encode(
        '{"format":1,"schemaVersion":${profileSchemaVersion + 1}}',
      ),
    });
    await rejects({'manifest.json': valid()['manifest.json']!});
  });

  test('rejects an empty profile db and oversized content', () async {
    final empty = File('${root.path}/empty.db');
    final db = ProfileDatabase(empty);
    await db.customSelect('select 1').get();
    await db.close();
    await rejects({...valid(), 'profile.db': empty.readAsBytesSync()});
    await rejects(valid(), maxBytes: 10);
  });

  test('rejects too many entries', () async {
    await rejects(valid(), maxEntries: 1);
  });

  test('rejects a DB with a trigger', () async {
    final f = File('${root.path}/trig.db');
    f.writeAsBytesSync(valid()['profile.db']!);
    final db = ProfileDatabase(f);
    await db.customStatement(
      'CREATE TRIGGER t AFTER UPDATE ON profile BEGIN SELECT 1; END',
    );
    await db.close();
    await rejects({...valid(), 'profile.db': f.readAsBytesSync()});
  });

  test('BoundedOutput throws past its limit', () {
    final out = BoundedOutput(OutputMemoryStream(), 3)
      ..writeBytes([1, 2])
      ..writeByte(3);
    expect(() => out.writeByte(4), throwsFormatException);
    expect(
      () => BoundedOutput(OutputMemoryStream(), 3).writeBytes([1, 2, 3, 4]),
      throwsFormatException,
    );
  });

  test('entry names', () {
    for (final ok in [
      'media/a/b.png',
      'profile.db',
      'manifest.json',
      'media/x/',
      'media/', // directory entry
    ]) {
      expect(isAllowedEntryName(ok), isTrue, reason: ok);
    }
    for (final bad in [
      r'media\x',
      'C:x',
      'media/a\x00',
      'media/a//b',
      './x',
      'media/./x',
      'profile.db/x',
      'MEDIA/x',
      '',
      '/media/x',
      'media/../x',
    ]) {
      expect(isAllowedEntryName(bad), isFalse, reason: bad);
    }
  });
}
