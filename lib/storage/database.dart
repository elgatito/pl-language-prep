import 'package:drift/drift.dart';
import 'package:drift/native.dart';

import 'dart:io';

part 'database.g.dart';

const profileSchemaVersion = 5;

class Profile extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get nativeLang => text()(); // en|pl|uk|be|ru
  TextColumn get targetLevel => text()(); // B1|B2
  DateTimeColumn get examDate => dateTime().nullable()();
  TextColumn get provider => text()(); // claude|openai
  TextColumn get model => text()();
  TextColumn get speechBackend => text()(); // offline|openai
  BoolColumn get generatePhotos => boolean()();
  DateTimeColumn get createdAt => dateTime()();
  // Model choices (they depend on the user's provider account); null = the
  // default in app/model_settings.dart.
  TextColumn get openaiTtsModel => text().nullable()();
  TextColumn get openaiSttModel => text().nullable()();
  TextColumn get openaiImageModel => text().nullable()();
  TextColumn get offlineVoice => text().nullable()(); // speech model id
  TextColumn get offlineWhisper => text().nullable()(); // speech model id
  // Documented hearing/speech impairment: the oral part is waived (Dz.U. 2026
  // poz. 676 art. 11h ust. 7, from 2027-01-01).
  BoolColumn get oralExempt => boolean().withDefault(const Constant(false))();
  // Android only: live oral turns go to the system recognizer, not Whisper.
  BoolColumn get systemLiveStt =>
      boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

class Test extends Table {
  TextColumn get id => text()();
  TextColumn get source => text()(); // bundled|generated
  TextColumn get bundledId => text().nullable()();
  TextColumn get level => text()();
  IntColumn get specVersion => integer()();
  DateTimeColumn get createdAt => dateTime()();
  TextColumn get status => text()(); // generating|ready|failed
  TextColumn get topicsJson => text()();
  TextColumn get contentJson => text()();

  @override
  Set<Column> get primaryKey => {id};
}

// ARCHITECTURE §5's module_run is folded into stateJson (the serialized
// ExamSession, written on every transition) until grading needs its own rows.
// media and explanation tables come with their features.
class Attempt extends Table {
  TextColumn get id => text()();
  TextColumn get testId => text().references(Test, #id)();
  TextColumn get mode => text()(); // full_written|section
  TextColumn get moduleId => text().nullable()();
  DateTimeColumn get startedAt => dateTime()();
  DateTimeColumn get finishedAt => dateTime().nullable()();
  TextColumn get stateJson => text()();
  TextColumn get resultJson => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

// A model answer the user kept; taskRef is e.g. "writing/a".
class SavedExample extends Table {
  TextColumn get id => text()();
  TextColumn get attemptId => text().references(Attempt, #id)();
  TextColumn get taskRef => text()();
  TextColumn get kind => text()(); // writing|speaking
  TextColumn get title => text()();
  TextColumn get content => text().named('text')();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

@DriftDatabase(tables: [Profile, Test, Attempt, SavedExample])
class ProfileDatabase extends _$ProfileDatabase {
  ProfileDatabase(File file, {DatabaseSetup? setup})
    : super(NativeDatabase(file, setup: setup));

  ProfileDatabase.forTesting(super.executor);

  @override
  int get schemaVersion => profileSchemaVersion;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        await m.createTable(test);
        await m.createTable(attempt);
      }
      if (from < 3) await m.createTable(savedExample);
      if (from < 4) {
        for (final c in [
          profile.openaiTtsModel,
          profile.openaiSttModel,
          profile.openaiImageModel,
          profile.offlineVoice,
          profile.offlineWhisper,
        ]) {
          await m.addColumn(profile, c);
        }
      }
      if (from < 5) {
        await m.addColumn(profile, profile.oralExempt);
        await m.addColumn(profile, profile.systemLiveStt);
      }
    },
  );
}
