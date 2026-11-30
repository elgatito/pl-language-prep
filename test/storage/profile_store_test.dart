import 'dart:io';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pl_test_prep/storage/profile_store.dart';

void main() {
  late Directory root;
  late ProfileStore store;
  const secure = FlutterSecureStorage();

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    root = Directory.systemTemp.createTempSync('profiles_test');
    store = ProfileStore(root, secure);
  });

  tearDown(() => root.deleteSync(recursive: true));

  test('create stores a default row that round-trips through the DB', () async {
    final id = await store.create(name: 'Anna', nativeLang: 'uk');
    expect(Directory('${root.path}/profiles/$id/media').existsSync(), isTrue);

    final db = await store.open(id);
    final row = await db.select(db.profile).getSingle();
    expect(row.id, id);
    expect(row.name, 'Anna');
    expect(row.nativeLang, 'uk');
    expect(row.targetLevel, 'B1');
    expect(row.examDate, isNull);
    expect(row.provider, 'claude');
    expect(row.model, 'claude-opus-5-5');
    expect(row.speechBackend, 'offline');
    expect(row.generatePhotos, isFalse);
  });

  test('list and switch active profile, which survives a new store', () async {
    expect(await store.list(), isEmpty);
    expect(await store.activeId(), isNull);
    final b = await store.create(name: 'Bob', nativeLang: 'en');
    final a = await store.create(name: 'Ann', nativeLang: 'pl');
    expect((await store.list()).map((p) => p.name), ['Ann', 'Bob']);

    await store.setActive(b);
    expect(await ProfileStore(root, secure).activeId(), b);
    await store.setActive(a);
    expect(await store.activeId(), a);
  });

  test('delete removes the folder, API keys and the active marker', () async {
    final id = await store.create(name: 'Anna', nativeLang: 'en');
    final other = await store.create(name: 'Bob', nativeLang: 'en');
    await store.setActive(id);
    await secure.write(key: apiKeyName(id, 'claude'), value: 'k1');
    await secure.write(key: apiKeyName(id, 'openai'), value: 'k2');
    await secure.write(key: apiKeyName(other, 'claude'), value: 'k3');

    await store.delete(id);

    expect(store.profileDir(id).existsSync(), isFalse);
    expect(await secure.read(key: apiKeyName(id, 'claude')), isNull);
    expect(await secure.read(key: apiKeyName(id, 'openai')), isNull);
    expect(await secure.read(key: apiKeyName(other, 'claude')), 'k3');
    expect(await store.activeId(), isNull);
    expect((await store.list()).map((p) => p.id), [other]);
  });

  test('list skips stray folders without creating anything in them', () async {
    final id = await store.create(name: 'Anna', nativeLang: 'en');
    final empty = Directory('${root.path}/profiles/stray')..createSync();
    final noRow = Directory('${root.path}/profiles/norow')..createSync();
    File('${noRow.path}/profile.db').writeAsBytesSync([]);

    expect((await store.list()).map((p) => p.id), [id]);
    expect(empty.listSync(), isEmpty);
    expect(noRow.listSync().map((e) => e.path.split('/').last), ['profile.db']);
  });
}
