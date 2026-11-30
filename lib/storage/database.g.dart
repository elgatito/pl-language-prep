// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'database.dart';

// ignore_for_file: type=lint
class $ProfileTable extends Profile with TableInfo<$ProfileTable, ProfileData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ProfileTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nativeLangMeta = const VerificationMeta(
    'nativeLang',
  );
  @override
  late final GeneratedColumn<String> nativeLang = GeneratedColumn<String>(
    'native_lang',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _targetLevelMeta = const VerificationMeta(
    'targetLevel',
  );
  @override
  late final GeneratedColumn<String> targetLevel = GeneratedColumn<String>(
    'target_level',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _examDateMeta = const VerificationMeta(
    'examDate',
  );
  @override
  late final GeneratedColumn<DateTime> examDate = GeneratedColumn<DateTime>(
    'exam_date',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _providerMeta = const VerificationMeta(
    'provider',
  );
  @override
  late final GeneratedColumn<String> provider = GeneratedColumn<String>(
    'provider',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _modelMeta = const VerificationMeta('model');
  @override
  late final GeneratedColumn<String> model = GeneratedColumn<String>(
    'model',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _speechBackendMeta = const VerificationMeta(
    'speechBackend',
  );
  @override
  late final GeneratedColumn<String> speechBackend = GeneratedColumn<String>(
    'speech_backend',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _generatePhotosMeta = const VerificationMeta(
    'generatePhotos',
  );
  @override
  late final GeneratedColumn<bool> generatePhotos = GeneratedColumn<bool>(
    'generate_photos',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("generate_photos" IN (0, 1))',
    ),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    nativeLang,
    targetLevel,
    examDate,
    provider,
    model,
    speechBackend,
    generatePhotos,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'profile';
  @override
  VerificationContext validateIntegrity(
    Insertable<ProfileData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('native_lang')) {
      context.handle(
        _nativeLangMeta,
        nativeLang.isAcceptableOrUnknown(data['native_lang']!, _nativeLangMeta),
      );
    } else if (isInserting) {
      context.missing(_nativeLangMeta);
    }
    if (data.containsKey('target_level')) {
      context.handle(
        _targetLevelMeta,
        targetLevel.isAcceptableOrUnknown(
          data['target_level']!,
          _targetLevelMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_targetLevelMeta);
    }
    if (data.containsKey('exam_date')) {
      context.handle(
        _examDateMeta,
        examDate.isAcceptableOrUnknown(data['exam_date']!, _examDateMeta),
      );
    }
    if (data.containsKey('provider')) {
      context.handle(
        _providerMeta,
        provider.isAcceptableOrUnknown(data['provider']!, _providerMeta),
      );
    } else if (isInserting) {
      context.missing(_providerMeta);
    }
    if (data.containsKey('model')) {
      context.handle(
        _modelMeta,
        model.isAcceptableOrUnknown(data['model']!, _modelMeta),
      );
    } else if (isInserting) {
      context.missing(_modelMeta);
    }
    if (data.containsKey('speech_backend')) {
      context.handle(
        _speechBackendMeta,
        speechBackend.isAcceptableOrUnknown(
          data['speech_backend']!,
          _speechBackendMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_speechBackendMeta);
    }
    if (data.containsKey('generate_photos')) {
      context.handle(
        _generatePhotosMeta,
        generatePhotos.isAcceptableOrUnknown(
          data['generate_photos']!,
          _generatePhotosMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_generatePhotosMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ProfileData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ProfileData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      nativeLang: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}native_lang'],
      )!,
      targetLevel: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}target_level'],
      )!,
      examDate: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}exam_date'],
      ),
      provider: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}provider'],
      )!,
      model: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}model'],
      )!,
      speechBackend: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}speech_backend'],
      )!,
      generatePhotos: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}generate_photos'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $ProfileTable createAlias(String alias) {
    return $ProfileTable(attachedDatabase, alias);
  }
}

class ProfileData extends DataClass implements Insertable<ProfileData> {
  final String id;
  final String name;
  final String nativeLang;
  final String targetLevel;
  final DateTime? examDate;
  final String provider;
  final String model;
  final String speechBackend;
  final bool generatePhotos;
  final DateTime createdAt;
  const ProfileData({
    required this.id,
    required this.name,
    required this.nativeLang,
    required this.targetLevel,
    this.examDate,
    required this.provider,
    required this.model,
    required this.speechBackend,
    required this.generatePhotos,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['native_lang'] = Variable<String>(nativeLang);
    map['target_level'] = Variable<String>(targetLevel);
    if (!nullToAbsent || examDate != null) {
      map['exam_date'] = Variable<DateTime>(examDate);
    }
    map['provider'] = Variable<String>(provider);
    map['model'] = Variable<String>(model);
    map['speech_backend'] = Variable<String>(speechBackend);
    map['generate_photos'] = Variable<bool>(generatePhotos);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  ProfileCompanion toCompanion(bool nullToAbsent) {
    return ProfileCompanion(
      id: Value(id),
      name: Value(name),
      nativeLang: Value(nativeLang),
      targetLevel: Value(targetLevel),
      examDate: examDate == null && nullToAbsent
          ? const Value.absent()
          : Value(examDate),
      provider: Value(provider),
      model: Value(model),
      speechBackend: Value(speechBackend),
      generatePhotos: Value(generatePhotos),
      createdAt: Value(createdAt),
    );
  }

  factory ProfileData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ProfileData(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      nativeLang: serializer.fromJson<String>(json['nativeLang']),
      targetLevel: serializer.fromJson<String>(json['targetLevel']),
      examDate: serializer.fromJson<DateTime?>(json['examDate']),
      provider: serializer.fromJson<String>(json['provider']),
      model: serializer.fromJson<String>(json['model']),
      speechBackend: serializer.fromJson<String>(json['speechBackend']),
      generatePhotos: serializer.fromJson<bool>(json['generatePhotos']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'nativeLang': serializer.toJson<String>(nativeLang),
      'targetLevel': serializer.toJson<String>(targetLevel),
      'examDate': serializer.toJson<DateTime?>(examDate),
      'provider': serializer.toJson<String>(provider),
      'model': serializer.toJson<String>(model),
      'speechBackend': serializer.toJson<String>(speechBackend),
      'generatePhotos': serializer.toJson<bool>(generatePhotos),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  ProfileData copyWith({
    String? id,
    String? name,
    String? nativeLang,
    String? targetLevel,
    Value<DateTime?> examDate = const Value.absent(),
    String? provider,
    String? model,
    String? speechBackend,
    bool? generatePhotos,
    DateTime? createdAt,
  }) => ProfileData(
    id: id ?? this.id,
    name: name ?? this.name,
    nativeLang: nativeLang ?? this.nativeLang,
    targetLevel: targetLevel ?? this.targetLevel,
    examDate: examDate.present ? examDate.value : this.examDate,
    provider: provider ?? this.provider,
    model: model ?? this.model,
    speechBackend: speechBackend ?? this.speechBackend,
    generatePhotos: generatePhotos ?? this.generatePhotos,
    createdAt: createdAt ?? this.createdAt,
  );
  ProfileData copyWithCompanion(ProfileCompanion data) {
    return ProfileData(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      nativeLang: data.nativeLang.present
          ? data.nativeLang.value
          : this.nativeLang,
      targetLevel: data.targetLevel.present
          ? data.targetLevel.value
          : this.targetLevel,
      examDate: data.examDate.present ? data.examDate.value : this.examDate,
      provider: data.provider.present ? data.provider.value : this.provider,
      model: data.model.present ? data.model.value : this.model,
      speechBackend: data.speechBackend.present
          ? data.speechBackend.value
          : this.speechBackend,
      generatePhotos: data.generatePhotos.present
          ? data.generatePhotos.value
          : this.generatePhotos,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ProfileData(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('nativeLang: $nativeLang, ')
          ..write('targetLevel: $targetLevel, ')
          ..write('examDate: $examDate, ')
          ..write('provider: $provider, ')
          ..write('model: $model, ')
          ..write('speechBackend: $speechBackend, ')
          ..write('generatePhotos: $generatePhotos, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    nativeLang,
    targetLevel,
    examDate,
    provider,
    model,
    speechBackend,
    generatePhotos,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ProfileData &&
          other.id == this.id &&
          other.name == this.name &&
          other.nativeLang == this.nativeLang &&
          other.targetLevel == this.targetLevel &&
          other.examDate == this.examDate &&
          other.provider == this.provider &&
          other.model == this.model &&
          other.speechBackend == this.speechBackend &&
          other.generatePhotos == this.generatePhotos &&
          other.createdAt == this.createdAt);
}

class ProfileCompanion extends UpdateCompanion<ProfileData> {
  final Value<String> id;
  final Value<String> name;
  final Value<String> nativeLang;
  final Value<String> targetLevel;
  final Value<DateTime?> examDate;
  final Value<String> provider;
  final Value<String> model;
  final Value<String> speechBackend;
  final Value<bool> generatePhotos;
  final Value<DateTime> createdAt;
  final Value<int> rowid;
  const ProfileCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.nativeLang = const Value.absent(),
    this.targetLevel = const Value.absent(),
    this.examDate = const Value.absent(),
    this.provider = const Value.absent(),
    this.model = const Value.absent(),
    this.speechBackend = const Value.absent(),
    this.generatePhotos = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ProfileCompanion.insert({
    required String id,
    required String name,
    required String nativeLang,
    required String targetLevel,
    this.examDate = const Value.absent(),
    required String provider,
    required String model,
    required String speechBackend,
    required bool generatePhotos,
    required DateTime createdAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       nativeLang = Value(nativeLang),
       targetLevel = Value(targetLevel),
       provider = Value(provider),
       model = Value(model),
       speechBackend = Value(speechBackend),
       generatePhotos = Value(generatePhotos),
       createdAt = Value(createdAt);
  static Insertable<ProfileData> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? nativeLang,
    Expression<String>? targetLevel,
    Expression<DateTime>? examDate,
    Expression<String>? provider,
    Expression<String>? model,
    Expression<String>? speechBackend,
    Expression<bool>? generatePhotos,
    Expression<DateTime>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (nativeLang != null) 'native_lang': nativeLang,
      if (targetLevel != null) 'target_level': targetLevel,
      if (examDate != null) 'exam_date': examDate,
      if (provider != null) 'provider': provider,
      if (model != null) 'model': model,
      if (speechBackend != null) 'speech_backend': speechBackend,
      if (generatePhotos != null) 'generate_photos': generatePhotos,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ProfileCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String>? nativeLang,
    Value<String>? targetLevel,
    Value<DateTime?>? examDate,
    Value<String>? provider,
    Value<String>? model,
    Value<String>? speechBackend,
    Value<bool>? generatePhotos,
    Value<DateTime>? createdAt,
    Value<int>? rowid,
  }) {
    return ProfileCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      nativeLang: nativeLang ?? this.nativeLang,
      targetLevel: targetLevel ?? this.targetLevel,
      examDate: examDate ?? this.examDate,
      provider: provider ?? this.provider,
      model: model ?? this.model,
      speechBackend: speechBackend ?? this.speechBackend,
      generatePhotos: generatePhotos ?? this.generatePhotos,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (nativeLang.present) {
      map['native_lang'] = Variable<String>(nativeLang.value);
    }
    if (targetLevel.present) {
      map['target_level'] = Variable<String>(targetLevel.value);
    }
    if (examDate.present) {
      map['exam_date'] = Variable<DateTime>(examDate.value);
    }
    if (provider.present) {
      map['provider'] = Variable<String>(provider.value);
    }
    if (model.present) {
      map['model'] = Variable<String>(model.value);
    }
    if (speechBackend.present) {
      map['speech_backend'] = Variable<String>(speechBackend.value);
    }
    if (generatePhotos.present) {
      map['generate_photos'] = Variable<bool>(generatePhotos.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ProfileCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('nativeLang: $nativeLang, ')
          ..write('targetLevel: $targetLevel, ')
          ..write('examDate: $examDate, ')
          ..write('provider: $provider, ')
          ..write('model: $model, ')
          ..write('speechBackend: $speechBackend, ')
          ..write('generatePhotos: $generatePhotos, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$ProfileDatabase extends GeneratedDatabase {
  _$ProfileDatabase(QueryExecutor e) : super(e);
  $ProfileDatabaseManager get managers => $ProfileDatabaseManager(this);
  late final $ProfileTable profile = $ProfileTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [profile];
}

typedef $$ProfileTableCreateCompanionBuilder = ProfileCompanion Function({
  required String id,
  required String name,
  required String nativeLang,
  required String targetLevel,
  Value<DateTime?> examDate,
  required String provider,
  required String model,
  required String speechBackend,
  required bool generatePhotos,
  required DateTime createdAt,
  Value<int> rowid,
});
typedef $$ProfileTableUpdateCompanionBuilder = ProfileCompanion Function({
  Value<String> id,
  Value<String> name,
  Value<String> nativeLang,
  Value<String> targetLevel,
  Value<DateTime?> examDate,
  Value<String> provider,
  Value<String> model,
  Value<String> speechBackend,
  Value<bool> generatePhotos,
  Value<DateTime> createdAt,
  Value<int> rowid,
});

class $$ProfileTableFilterComposer
    extends Composer<_$ProfileDatabase, $ProfileTable> {
  $$ProfileTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get nativeLang => $composableBuilder(
    column: $table.nativeLang,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get targetLevel => $composableBuilder(
    column: $table.targetLevel,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get examDate => $composableBuilder(
    column: $table.examDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get provider => $composableBuilder(
    column: $table.provider,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get model => $composableBuilder(
    column: $table.model,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get speechBackend => $composableBuilder(
    column: $table.speechBackend,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get generatePhotos => $composableBuilder(
    column: $table.generatePhotos,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ProfileTableOrderingComposer
    extends Composer<_$ProfileDatabase, $ProfileTable> {
  $$ProfileTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get nativeLang => $composableBuilder(
    column: $table.nativeLang,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get targetLevel => $composableBuilder(
    column: $table.targetLevel,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get examDate => $composableBuilder(
    column: $table.examDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get provider => $composableBuilder(
    column: $table.provider,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get model => $composableBuilder(
    column: $table.model,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get speechBackend => $composableBuilder(
    column: $table.speechBackend,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get generatePhotos => $composableBuilder(
    column: $table.generatePhotos,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ProfileTableAnnotationComposer
    extends Composer<_$ProfileDatabase, $ProfileTable> {
  $$ProfileTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get nativeLang => $composableBuilder(
    column: $table.nativeLang,
    builder: (column) => column,
  );

  GeneratedColumn<String> get targetLevel => $composableBuilder(
    column: $table.targetLevel,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get examDate =>
      $composableBuilder(column: $table.examDate, builder: (column) => column);

  GeneratedColumn<String> get provider =>
      $composableBuilder(column: $table.provider, builder: (column) => column);

  GeneratedColumn<String> get model =>
      $composableBuilder(column: $table.model, builder: (column) => column);

  GeneratedColumn<String> get speechBackend => $composableBuilder(
    column: $table.speechBackend,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get generatePhotos => $composableBuilder(
    column: $table.generatePhotos,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$ProfileTableTableManager
    extends
        RootTableManager<
          _$ProfileDatabase,
          $ProfileTable,
          ProfileData,
          $$ProfileTableFilterComposer,
          $$ProfileTableOrderingComposer,
          $$ProfileTableAnnotationComposer,
          $$ProfileTableCreateCompanionBuilder,
          $$ProfileTableUpdateCompanionBuilder,
          (
            ProfileData,
            BaseReferences<_$ProfileDatabase, $ProfileTable, ProfileData>,
          ),
          ProfileData,
          PrefetchHooks Function()
        > {
  $$ProfileTableTableManager(_$ProfileDatabase db, $ProfileTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ProfileTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ProfileTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ProfileTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> nativeLang = const Value.absent(),
                Value<String> targetLevel = const Value.absent(),
                Value<DateTime?> examDate = const Value.absent(),
                Value<String> provider = const Value.absent(),
                Value<String> model = const Value.absent(),
                Value<String> speechBackend = const Value.absent(),
                Value<bool> generatePhotos = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ProfileCompanion(
                id: id,
                name: name,
                nativeLang: nativeLang,
                targetLevel: targetLevel,
                examDate: examDate,
                provider: provider,
                model: model,
                speechBackend: speechBackend,
                generatePhotos: generatePhotos,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                required String nativeLang,
                required String targetLevel,
                Value<DateTime?> examDate = const Value.absent(),
                required String provider,
                required String model,
                required String speechBackend,
                required bool generatePhotos,
                required DateTime createdAt,
                Value<int> rowid = const Value.absent(),
              }) => ProfileCompanion.insert(
                id: id,
                name: name,
                nativeLang: nativeLang,
                targetLevel: targetLevel,
                examDate: examDate,
                provider: provider,
                model: model,
                speechBackend: speechBackend,
                generatePhotos: generatePhotos,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ProfileTable, ProfileData>(table),
                  BaseReferences<_$ProfileDatabase, $ProfileTable, ProfileData>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ProfileTableProcessedTableManager =
    ProcessedTableManager<
      _$ProfileDatabase,
      $ProfileTable,
      ProfileData,
      $$ProfileTableFilterComposer,
      $$ProfileTableOrderingComposer,
      $$ProfileTableAnnotationComposer,
      $$ProfileTableCreateCompanionBuilder,
      $$ProfileTableUpdateCompanionBuilder,
      (
        ProfileData,
        BaseReferences<_$ProfileDatabase, $ProfileTable, ProfileData>,
      ),
      ProfileData,
      PrefetchHooks Function()
    >;

class $ProfileDatabaseManager {
  final _$ProfileDatabase _db;
  $ProfileDatabaseManager(this._db);
  $$ProfileTableTableManager get profile =>
      $$ProfileTableTableManager(_db, _db.profile);
}
