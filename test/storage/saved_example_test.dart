import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pl_test_prep/storage/database.dart';
// ignore: depend_on_referenced_packages
import 'package:sqlite3/sqlite3.dart' as sqlite;

SavedExampleCompanion example(String id, String taskRef) =>
    SavedExampleCompanion.insert(
      id: id,
      attemptId: 'a1',
      taskRef: taskRef,
      kind: 'writing',
      title: 'Proszę napisać zaproszenie. 40 słów',
      content: 'Zapraszam Cię na urodziny.',
      createdAt: DateTime(2026, 3, 2),
    );

void main() {
  test('saved examples: insert, list, delete', () async {
    final db = ProfileDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await db
        .into(db.test)
        .insert(
          TestCompanion.insert(
            id: 't1',
            source: 'generated',
            level: 'B1',
            specVersion: 1,
            createdAt: DateTime(2026),
            status: 'ready',
            topicsJson: '[]',
            contentJson: '{}',
          ),
        );
    await db
        .into(db.attempt)
        .insert(
          AttemptCompanion.insert(
            id: 'a1',
            testId: 't1',
            mode: 'section',
            startedAt: DateTime(2026),
            stateJson: '{}',
            moduleId: const Value('writing'),
          ),
        );
    await db.into(db.savedExample).insert(example('e1', 'writing/a'));
    await db.into(db.savedExample).insert(example('e2', 'writing/b'));
    final rows = await db.select(db.savedExample).get();
    expect(rows.map((r) => r.taskRef), ['writing/a', 'writing/b']);
    expect(rows.first.content, 'Zapraszam Cię na urodziny.');
    await (db.delete(db.savedExample)..where((t) => t.id.equals('e1'))).go();
    expect((await db.select(db.savedExample).get()).single.id, 'e2');
  });

  test(
    'a v2 profile database gains saved_example and keeps its data',
    () async {
      final dir = Directory.systemTemp.createTempSync('v2');
      addTearDown(() => dir.deleteSync(recursive: true));
      final file = File('${dir.path}/profile.db');
      var db = ProfileDatabase(file);
      await db
          .into(db.test)
          .insert(
            TestCompanion.insert(
              id: 't1',
              source: 'generated',
              level: 'B1',
              specVersion: 1,
              createdAt: DateTime(2026),
              status: 'ready',
              topicsJson: '[]',
              contentJson: '{}',
            ),
          );
      await db.close();
      // Turn it back into a v2 file.
      sqlite.sqlite3.open(file.path)
        ..execute('DROP TABLE saved_example')
        ..execute('PRAGMA user_version = 2')
        ..close();

      db = ProfileDatabase(file);
      addTearDown(db.close);
      expect((await db.select(db.test).get()).single.id, 't1');
      expect(await db.select(db.savedExample).get(), isEmpty);
      final v = await db.customSelect('PRAGMA user_version').getSingle();
      expect(v.data.values.first, 3);
    },
  );
}
