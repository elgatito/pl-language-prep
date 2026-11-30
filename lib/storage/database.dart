import 'package:drift/drift.dart';
import 'package:drift/native.dart';

import 'dart:io';

part 'database.g.dart';

const profileSchemaVersion = 1;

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

  @override
  Set<Column> get primaryKey => {id};
}

@DriftDatabase(tables: [Profile])
class ProfileDatabase extends _$ProfileDatabase {
  ProfileDatabase(File file, {DatabaseSetup? setup})
    : super(NativeDatabase(file, setup: setup));

  ProfileDatabase.forTesting(super.executor);

  @override
  int get schemaVersion => profileSchemaVersion;
}
