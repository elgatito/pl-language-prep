import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pl_test_prep/app/model_settings.dart';
import 'package:pl_test_prep/storage/database.dart';
// ignore: depend_on_referenced_packages
import 'package:sqlite3/sqlite3.dart' as sqlite;

const _modelColumns = [
  'openai_tts_model',
  'openai_stt_model',
  'openai_image_model',
  'offline_voice',
  'offline_whisper',
];
const _v5Columns = ['oral_exempt', 'system_live_stt'];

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
      final raw = sqlite.sqlite3.open(file.path)
        ..execute('DROP TABLE saved_example');
      for (final c in [..._modelColumns, ..._v5Columns]) {
        raw.execute('ALTER TABLE profile DROP COLUMN $c');
      }
      raw
        ..execute('PRAGMA user_version = 2')
        ..close();

      db = ProfileDatabase(file);
      addTearDown(db.close);
      expect((await db.select(db.test).get()).single.id, 't1');
      expect(await db.select(db.savedExample).get(), isEmpty);
      final v = await db.customSelect('PRAGMA user_version').getSingle();
      expect(v.data.values.first, 5);
    },
  );

  test('a v3 profile database gains the model columns, null = default', () async {
    final dir = Directory.systemTemp.createTempSync('v3');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/profile.db');
    var db = ProfileDatabase(file);
    await db.into(db.profile).insert(
          ProfileCompanion.insert(
            id: 'p',
            name: 'Ola',
            nativeLang: 'pl',
            targetLevel: 'B1',
            provider: 'claude',
            model: 'm',
            speechBackend: 'offline',
            generatePhotos: false,
            createdAt: DateTime(2026),
          ),
        );
    await db.close();
    final raw = sqlite.sqlite3.open(file.path);
    for (final c in [..._modelColumns, ..._v5Columns]) {
      raw.execute('ALTER TABLE profile DROP COLUMN $c');
    }
    raw
      ..execute('PRAGMA user_version = 3')
      ..close();

    db = ProfileDatabase(file);
    addTearDown(db.close);
    final row = await db.select(db.profile).getSingle();
    expect(row.name, 'Ola');
    expect(row.openaiSttModel, isNull);
    expect(row.sttModel, 'gpt-transcribe');
    expect(row.oralExempt, isFalse);
    expect(row.systemLiveStt, isFalse);
    expect(row.oralVoice, 'vits-piper-pl_PL-gosia-medium-int8');
    await (db.update(db.profile)).write(
      const ProfileCompanion(offlineWhisper: Value('sherpa-onnx-whisper-tiny')),
    );
    expect(
      (await db.select(db.profile).getSingle()).oralWhisper,
      'sherpa-onnx-whisper-tiny',
    );
  });

  test('a v4 profile database gains the oral/live flags, off', () async {
    final dir = Directory.systemTemp.createTempSync('v4');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/profile.db');
    var db = ProfileDatabase(file);
    await db.into(db.profile).insert(
          ProfileCompanion.insert(
            id: 'p',
            name: 'Ola',
            nativeLang: 'pl',
            targetLevel: 'B1',
            provider: 'claude',
            model: 'm',
            speechBackend: 'offline',
            generatePhotos: false,
            createdAt: DateTime(2026),
          ),
        );
    await db.close();
    sqlite.sqlite3.open(file.path)
      ..execute('ALTER TABLE profile DROP COLUMN oral_exempt')
      ..execute('ALTER TABLE profile DROP COLUMN system_live_stt')
      ..execute('PRAGMA user_version = 4')
      ..close();

    db = ProfileDatabase(file);
    addTearDown(db.close);
    var row = await db.select(db.profile).getSingle();
    expect(row.name, 'Ola');
    expect(row.oralExempt, isFalse);
    expect(row.systemLiveStt, isFalse);
    await db.update(db.profile).write(
      const ProfileCompanion(
        oralExempt: Value(true),
        systemLiveStt: Value(true),
      ),
    );
    row = await db.select(db.profile).getSingle();
    expect(row.oralExempt && row.systemLiveStt, isTrue); // persisted
  });
}
