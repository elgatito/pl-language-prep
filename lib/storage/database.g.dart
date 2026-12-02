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
  static const VerificationMeta _openaiTtsModelMeta = const VerificationMeta(
    'openaiTtsModel',
  );
  @override
  late final GeneratedColumn<String> openaiTtsModel = GeneratedColumn<String>(
    'openai_tts_model',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _openaiSttModelMeta = const VerificationMeta(
    'openaiSttModel',
  );
  @override
  late final GeneratedColumn<String> openaiSttModel = GeneratedColumn<String>(
    'openai_stt_model',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _openaiImageModelMeta = const VerificationMeta(
    'openaiImageModel',
  );
  @override
  late final GeneratedColumn<String> openaiImageModel = GeneratedColumn<String>(
    'openai_image_model',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _offlineVoiceMeta = const VerificationMeta(
    'offlineVoice',
  );
  @override
  late final GeneratedColumn<String> offlineVoice = GeneratedColumn<String>(
    'offline_voice',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _offlineWhisperMeta = const VerificationMeta(
    'offlineWhisper',
  );
  @override
  late final GeneratedColumn<String> offlineWhisper = GeneratedColumn<String>(
    'offline_whisper',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _oralExemptMeta = const VerificationMeta(
    'oralExempt',
  );
  @override
  late final GeneratedColumn<bool> oralExempt = GeneratedColumn<bool>(
    'oral_exempt',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("oral_exempt" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _systemLiveSttMeta = const VerificationMeta(
    'systemLiveStt',
  );
  @override
  late final GeneratedColumn<bool> systemLiveStt = GeneratedColumn<bool>(
    'system_live_stt',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("system_live_stt" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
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
    openaiTtsModel,
    openaiSttModel,
    openaiImageModel,
    offlineVoice,
    offlineWhisper,
    oralExempt,
    systemLiveStt,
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
    if (data.containsKey('openai_tts_model')) {
      context.handle(
        _openaiTtsModelMeta,
        openaiTtsModel.isAcceptableOrUnknown(
          data['openai_tts_model']!,
          _openaiTtsModelMeta,
        ),
      );
    }
    if (data.containsKey('openai_stt_model')) {
      context.handle(
        _openaiSttModelMeta,
        openaiSttModel.isAcceptableOrUnknown(
          data['openai_stt_model']!,
          _openaiSttModelMeta,
        ),
      );
    }
    if (data.containsKey('openai_image_model')) {
      context.handle(
        _openaiImageModelMeta,
        openaiImageModel.isAcceptableOrUnknown(
          data['openai_image_model']!,
          _openaiImageModelMeta,
        ),
      );
    }
    if (data.containsKey('offline_voice')) {
      context.handle(
        _offlineVoiceMeta,
        offlineVoice.isAcceptableOrUnknown(
          data['offline_voice']!,
          _offlineVoiceMeta,
        ),
      );
    }
    if (data.containsKey('offline_whisper')) {
      context.handle(
        _offlineWhisperMeta,
        offlineWhisper.isAcceptableOrUnknown(
          data['offline_whisper']!,
          _offlineWhisperMeta,
        ),
      );
    }
    if (data.containsKey('oral_exempt')) {
      context.handle(
        _oralExemptMeta,
        oralExempt.isAcceptableOrUnknown(data['oral_exempt']!, _oralExemptMeta),
      );
    }
    if (data.containsKey('system_live_stt')) {
      context.handle(
        _systemLiveSttMeta,
        systemLiveStt.isAcceptableOrUnknown(
          data['system_live_stt']!,
          _systemLiveSttMeta,
        ),
      );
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
      openaiTtsModel: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}openai_tts_model'],
      ),
      openaiSttModel: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}openai_stt_model'],
      ),
      openaiImageModel: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}openai_image_model'],
      ),
      offlineVoice: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}offline_voice'],
      ),
      offlineWhisper: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}offline_whisper'],
      ),
      oralExempt: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}oral_exempt'],
      )!,
      systemLiveStt: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}system_live_stt'],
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
  final String? openaiTtsModel;
  final String? openaiSttModel;
  final String? openaiImageModel;
  final String? offlineVoice;
  final String? offlineWhisper;
  final bool oralExempt;
  final bool systemLiveStt;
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
    this.openaiTtsModel,
    this.openaiSttModel,
    this.openaiImageModel,
    this.offlineVoice,
    this.offlineWhisper,
    required this.oralExempt,
    required this.systemLiveStt,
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
    if (!nullToAbsent || openaiTtsModel != null) {
      map['openai_tts_model'] = Variable<String>(openaiTtsModel);
    }
    if (!nullToAbsent || openaiSttModel != null) {
      map['openai_stt_model'] = Variable<String>(openaiSttModel);
    }
    if (!nullToAbsent || openaiImageModel != null) {
      map['openai_image_model'] = Variable<String>(openaiImageModel);
    }
    if (!nullToAbsent || offlineVoice != null) {
      map['offline_voice'] = Variable<String>(offlineVoice);
    }
    if (!nullToAbsent || offlineWhisper != null) {
      map['offline_whisper'] = Variable<String>(offlineWhisper);
    }
    map['oral_exempt'] = Variable<bool>(oralExempt);
    map['system_live_stt'] = Variable<bool>(systemLiveStt);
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
      openaiTtsModel: openaiTtsModel == null && nullToAbsent
          ? const Value.absent()
          : Value(openaiTtsModel),
      openaiSttModel: openaiSttModel == null && nullToAbsent
          ? const Value.absent()
          : Value(openaiSttModel),
      openaiImageModel: openaiImageModel == null && nullToAbsent
          ? const Value.absent()
          : Value(openaiImageModel),
      offlineVoice: offlineVoice == null && nullToAbsent
          ? const Value.absent()
          : Value(offlineVoice),
      offlineWhisper: offlineWhisper == null && nullToAbsent
          ? const Value.absent()
          : Value(offlineWhisper),
      oralExempt: Value(oralExempt),
      systemLiveStt: Value(systemLiveStt),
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
      openaiTtsModel: serializer.fromJson<String?>(json['openaiTtsModel']),
      openaiSttModel: serializer.fromJson<String?>(json['openaiSttModel']),
      openaiImageModel: serializer.fromJson<String?>(json['openaiImageModel']),
      offlineVoice: serializer.fromJson<String?>(json['offlineVoice']),
      offlineWhisper: serializer.fromJson<String?>(json['offlineWhisper']),
      oralExempt: serializer.fromJson<bool>(json['oralExempt']),
      systemLiveStt: serializer.fromJson<bool>(json['systemLiveStt']),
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
      'openaiTtsModel': serializer.toJson<String?>(openaiTtsModel),
      'openaiSttModel': serializer.toJson<String?>(openaiSttModel),
      'openaiImageModel': serializer.toJson<String?>(openaiImageModel),
      'offlineVoice': serializer.toJson<String?>(offlineVoice),
      'offlineWhisper': serializer.toJson<String?>(offlineWhisper),
      'oralExempt': serializer.toJson<bool>(oralExempt),
      'systemLiveStt': serializer.toJson<bool>(systemLiveStt),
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
    Value<String?> openaiTtsModel = const Value.absent(),
    Value<String?> openaiSttModel = const Value.absent(),
    Value<String?> openaiImageModel = const Value.absent(),
    Value<String?> offlineVoice = const Value.absent(),
    Value<String?> offlineWhisper = const Value.absent(),
    bool? oralExempt,
    bool? systemLiveStt,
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
    openaiTtsModel: openaiTtsModel.present
        ? openaiTtsModel.value
        : this.openaiTtsModel,
    openaiSttModel: openaiSttModel.present
        ? openaiSttModel.value
        : this.openaiSttModel,
    openaiImageModel: openaiImageModel.present
        ? openaiImageModel.value
        : this.openaiImageModel,
    offlineVoice: offlineVoice.present ? offlineVoice.value : this.offlineVoice,
    offlineWhisper: offlineWhisper.present
        ? offlineWhisper.value
        : this.offlineWhisper,
    oralExempt: oralExempt ?? this.oralExempt,
    systemLiveStt: systemLiveStt ?? this.systemLiveStt,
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
      openaiTtsModel: data.openaiTtsModel.present
          ? data.openaiTtsModel.value
          : this.openaiTtsModel,
      openaiSttModel: data.openaiSttModel.present
          ? data.openaiSttModel.value
          : this.openaiSttModel,
      openaiImageModel: data.openaiImageModel.present
          ? data.openaiImageModel.value
          : this.openaiImageModel,
      offlineVoice: data.offlineVoice.present
          ? data.offlineVoice.value
          : this.offlineVoice,
      offlineWhisper: data.offlineWhisper.present
          ? data.offlineWhisper.value
          : this.offlineWhisper,
      oralExempt: data.oralExempt.present
          ? data.oralExempt.value
          : this.oralExempt,
      systemLiveStt: data.systemLiveStt.present
          ? data.systemLiveStt.value
          : this.systemLiveStt,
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
          ..write('createdAt: $createdAt, ')
          ..write('openaiTtsModel: $openaiTtsModel, ')
          ..write('openaiSttModel: $openaiSttModel, ')
          ..write('openaiImageModel: $openaiImageModel, ')
          ..write('offlineVoice: $offlineVoice, ')
          ..write('offlineWhisper: $offlineWhisper, ')
          ..write('oralExempt: $oralExempt, ')
          ..write('systemLiveStt: $systemLiveStt')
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
    openaiTtsModel,
    openaiSttModel,
    openaiImageModel,
    offlineVoice,
    offlineWhisper,
    oralExempt,
    systemLiveStt,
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
          other.createdAt == this.createdAt &&
          other.openaiTtsModel == this.openaiTtsModel &&
          other.openaiSttModel == this.openaiSttModel &&
          other.openaiImageModel == this.openaiImageModel &&
          other.offlineVoice == this.offlineVoice &&
          other.offlineWhisper == this.offlineWhisper &&
          other.oralExempt == this.oralExempt &&
          other.systemLiveStt == this.systemLiveStt);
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
  final Value<String?> openaiTtsModel;
  final Value<String?> openaiSttModel;
  final Value<String?> openaiImageModel;
  final Value<String?> offlineVoice;
  final Value<String?> offlineWhisper;
  final Value<bool> oralExempt;
  final Value<bool> systemLiveStt;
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
    this.openaiTtsModel = const Value.absent(),
    this.openaiSttModel = const Value.absent(),
    this.openaiImageModel = const Value.absent(),
    this.offlineVoice = const Value.absent(),
    this.offlineWhisper = const Value.absent(),
    this.oralExempt = const Value.absent(),
    this.systemLiveStt = const Value.absent(),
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
    this.openaiTtsModel = const Value.absent(),
    this.openaiSttModel = const Value.absent(),
    this.openaiImageModel = const Value.absent(),
    this.offlineVoice = const Value.absent(),
    this.offlineWhisper = const Value.absent(),
    this.oralExempt = const Value.absent(),
    this.systemLiveStt = const Value.absent(),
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
    Expression<String>? openaiTtsModel,
    Expression<String>? openaiSttModel,
    Expression<String>? openaiImageModel,
    Expression<String>? offlineVoice,
    Expression<String>? offlineWhisper,
    Expression<bool>? oralExempt,
    Expression<bool>? systemLiveStt,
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
      if (openaiTtsModel != null) 'openai_tts_model': openaiTtsModel,
      if (openaiSttModel != null) 'openai_stt_model': openaiSttModel,
      if (openaiImageModel != null) 'openai_image_model': openaiImageModel,
      if (offlineVoice != null) 'offline_voice': offlineVoice,
      if (offlineWhisper != null) 'offline_whisper': offlineWhisper,
      if (oralExempt != null) 'oral_exempt': oralExempt,
      if (systemLiveStt != null) 'system_live_stt': systemLiveStt,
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
    Value<String?>? openaiTtsModel,
    Value<String?>? openaiSttModel,
    Value<String?>? openaiImageModel,
    Value<String?>? offlineVoice,
    Value<String?>? offlineWhisper,
    Value<bool>? oralExempt,
    Value<bool>? systemLiveStt,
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
      openaiTtsModel: openaiTtsModel ?? this.openaiTtsModel,
      openaiSttModel: openaiSttModel ?? this.openaiSttModel,
      openaiImageModel: openaiImageModel ?? this.openaiImageModel,
      offlineVoice: offlineVoice ?? this.offlineVoice,
      offlineWhisper: offlineWhisper ?? this.offlineWhisper,
      oralExempt: oralExempt ?? this.oralExempt,
      systemLiveStt: systemLiveStt ?? this.systemLiveStt,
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
    if (openaiTtsModel.present) {
      map['openai_tts_model'] = Variable<String>(openaiTtsModel.value);
    }
    if (openaiSttModel.present) {
      map['openai_stt_model'] = Variable<String>(openaiSttModel.value);
    }
    if (openaiImageModel.present) {
      map['openai_image_model'] = Variable<String>(openaiImageModel.value);
    }
    if (offlineVoice.present) {
      map['offline_voice'] = Variable<String>(offlineVoice.value);
    }
    if (offlineWhisper.present) {
      map['offline_whisper'] = Variable<String>(offlineWhisper.value);
    }
    if (oralExempt.present) {
      map['oral_exempt'] = Variable<bool>(oralExempt.value);
    }
    if (systemLiveStt.present) {
      map['system_live_stt'] = Variable<bool>(systemLiveStt.value);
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
          ..write('openaiTtsModel: $openaiTtsModel, ')
          ..write('openaiSttModel: $openaiSttModel, ')
          ..write('openaiImageModel: $openaiImageModel, ')
          ..write('offlineVoice: $offlineVoice, ')
          ..write('offlineWhisper: $offlineWhisper, ')
          ..write('oralExempt: $oralExempt, ')
          ..write('systemLiveStt: $systemLiveStt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $TestTable extends Test with TableInfo<$TestTable, TestData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TestTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sourceMeta = const VerificationMeta('source');
  @override
  late final GeneratedColumn<String> source = GeneratedColumn<String>(
    'source',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bundledIdMeta = const VerificationMeta(
    'bundledId',
  );
  @override
  late final GeneratedColumn<String> bundledId = GeneratedColumn<String>(
    'bundled_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _levelMeta = const VerificationMeta('level');
  @override
  late final GeneratedColumn<String> level = GeneratedColumn<String>(
    'level',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _specVersionMeta = const VerificationMeta(
    'specVersion',
  );
  @override
  late final GeneratedColumn<int> specVersion = GeneratedColumn<int>(
    'spec_version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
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
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _topicsJsonMeta = const VerificationMeta(
    'topicsJson',
  );
  @override
  late final GeneratedColumn<String> topicsJson = GeneratedColumn<String>(
    'topics_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _contentJsonMeta = const VerificationMeta(
    'contentJson',
  );
  @override
  late final GeneratedColumn<String> contentJson = GeneratedColumn<String>(
    'content_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    source,
    bundledId,
    level,
    specVersion,
    createdAt,
    status,
    topicsJson,
    contentJson,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'test';
  @override
  VerificationContext validateIntegrity(
    Insertable<TestData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('source')) {
      context.handle(
        _sourceMeta,
        source.isAcceptableOrUnknown(data['source']!, _sourceMeta),
      );
    } else if (isInserting) {
      context.missing(_sourceMeta);
    }
    if (data.containsKey('bundled_id')) {
      context.handle(
        _bundledIdMeta,
        bundledId.isAcceptableOrUnknown(data['bundled_id']!, _bundledIdMeta),
      );
    }
    if (data.containsKey('level')) {
      context.handle(
        _levelMeta,
        level.isAcceptableOrUnknown(data['level']!, _levelMeta),
      );
    } else if (isInserting) {
      context.missing(_levelMeta);
    }
    if (data.containsKey('spec_version')) {
      context.handle(
        _specVersionMeta,
        specVersion.isAcceptableOrUnknown(
          data['spec_version']!,
          _specVersionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_specVersionMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('topics_json')) {
      context.handle(
        _topicsJsonMeta,
        topicsJson.isAcceptableOrUnknown(data['topics_json']!, _topicsJsonMeta),
      );
    } else if (isInserting) {
      context.missing(_topicsJsonMeta);
    }
    if (data.containsKey('content_json')) {
      context.handle(
        _contentJsonMeta,
        contentJson.isAcceptableOrUnknown(
          data['content_json']!,
          _contentJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_contentJsonMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  TestData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TestData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      source: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source'],
      )!,
      bundledId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}bundled_id'],
      ),
      level: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}level'],
      )!,
      specVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}spec_version'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      topicsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}topics_json'],
      )!,
      contentJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}content_json'],
      )!,
    );
  }

  @override
  $TestTable createAlias(String alias) {
    return $TestTable(attachedDatabase, alias);
  }
}

class TestData extends DataClass implements Insertable<TestData> {
  final String id;
  final String source;
  final String? bundledId;
  final String level;
  final int specVersion;
  final DateTime createdAt;
  final String status;
  final String topicsJson;
  final String contentJson;
  const TestData({
    required this.id,
    required this.source,
    this.bundledId,
    required this.level,
    required this.specVersion,
    required this.createdAt,
    required this.status,
    required this.topicsJson,
    required this.contentJson,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['source'] = Variable<String>(source);
    if (!nullToAbsent || bundledId != null) {
      map['bundled_id'] = Variable<String>(bundledId);
    }
    map['level'] = Variable<String>(level);
    map['spec_version'] = Variable<int>(specVersion);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['status'] = Variable<String>(status);
    map['topics_json'] = Variable<String>(topicsJson);
    map['content_json'] = Variable<String>(contentJson);
    return map;
  }

  TestCompanion toCompanion(bool nullToAbsent) {
    return TestCompanion(
      id: Value(id),
      source: Value(source),
      bundledId: bundledId == null && nullToAbsent
          ? const Value.absent()
          : Value(bundledId),
      level: Value(level),
      specVersion: Value(specVersion),
      createdAt: Value(createdAt),
      status: Value(status),
      topicsJson: Value(topicsJson),
      contentJson: Value(contentJson),
    );
  }

  factory TestData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TestData(
      id: serializer.fromJson<String>(json['id']),
      source: serializer.fromJson<String>(json['source']),
      bundledId: serializer.fromJson<String?>(json['bundledId']),
      level: serializer.fromJson<String>(json['level']),
      specVersion: serializer.fromJson<int>(json['specVersion']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      status: serializer.fromJson<String>(json['status']),
      topicsJson: serializer.fromJson<String>(json['topicsJson']),
      contentJson: serializer.fromJson<String>(json['contentJson']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'source': serializer.toJson<String>(source),
      'bundledId': serializer.toJson<String?>(bundledId),
      'level': serializer.toJson<String>(level),
      'specVersion': serializer.toJson<int>(specVersion),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'status': serializer.toJson<String>(status),
      'topicsJson': serializer.toJson<String>(topicsJson),
      'contentJson': serializer.toJson<String>(contentJson),
    };
  }

  TestData copyWith({
    String? id,
    String? source,
    Value<String?> bundledId = const Value.absent(),
    String? level,
    int? specVersion,
    DateTime? createdAt,
    String? status,
    String? topicsJson,
    String? contentJson,
  }) => TestData(
    id: id ?? this.id,
    source: source ?? this.source,
    bundledId: bundledId.present ? bundledId.value : this.bundledId,
    level: level ?? this.level,
    specVersion: specVersion ?? this.specVersion,
    createdAt: createdAt ?? this.createdAt,
    status: status ?? this.status,
    topicsJson: topicsJson ?? this.topicsJson,
    contentJson: contentJson ?? this.contentJson,
  );
  TestData copyWithCompanion(TestCompanion data) {
    return TestData(
      id: data.id.present ? data.id.value : this.id,
      source: data.source.present ? data.source.value : this.source,
      bundledId: data.bundledId.present ? data.bundledId.value : this.bundledId,
      level: data.level.present ? data.level.value : this.level,
      specVersion: data.specVersion.present
          ? data.specVersion.value
          : this.specVersion,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      status: data.status.present ? data.status.value : this.status,
      topicsJson: data.topicsJson.present
          ? data.topicsJson.value
          : this.topicsJson,
      contentJson: data.contentJson.present
          ? data.contentJson.value
          : this.contentJson,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TestData(')
          ..write('id: $id, ')
          ..write('source: $source, ')
          ..write('bundledId: $bundledId, ')
          ..write('level: $level, ')
          ..write('specVersion: $specVersion, ')
          ..write('createdAt: $createdAt, ')
          ..write('status: $status, ')
          ..write('topicsJson: $topicsJson, ')
          ..write('contentJson: $contentJson')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    source,
    bundledId,
    level,
    specVersion,
    createdAt,
    status,
    topicsJson,
    contentJson,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TestData &&
          other.id == this.id &&
          other.source == this.source &&
          other.bundledId == this.bundledId &&
          other.level == this.level &&
          other.specVersion == this.specVersion &&
          other.createdAt == this.createdAt &&
          other.status == this.status &&
          other.topicsJson == this.topicsJson &&
          other.contentJson == this.contentJson);
}

class TestCompanion extends UpdateCompanion<TestData> {
  final Value<String> id;
  final Value<String> source;
  final Value<String?> bundledId;
  final Value<String> level;
  final Value<int> specVersion;
  final Value<DateTime> createdAt;
  final Value<String> status;
  final Value<String> topicsJson;
  final Value<String> contentJson;
  final Value<int> rowid;
  const TestCompanion({
    this.id = const Value.absent(),
    this.source = const Value.absent(),
    this.bundledId = const Value.absent(),
    this.level = const Value.absent(),
    this.specVersion = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.status = const Value.absent(),
    this.topicsJson = const Value.absent(),
    this.contentJson = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TestCompanion.insert({
    required String id,
    required String source,
    this.bundledId = const Value.absent(),
    required String level,
    required int specVersion,
    required DateTime createdAt,
    required String status,
    required String topicsJson,
    required String contentJson,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       source = Value(source),
       level = Value(level),
       specVersion = Value(specVersion),
       createdAt = Value(createdAt),
       status = Value(status),
       topicsJson = Value(topicsJson),
       contentJson = Value(contentJson);
  static Insertable<TestData> custom({
    Expression<String>? id,
    Expression<String>? source,
    Expression<String>? bundledId,
    Expression<String>? level,
    Expression<int>? specVersion,
    Expression<DateTime>? createdAt,
    Expression<String>? status,
    Expression<String>? topicsJson,
    Expression<String>? contentJson,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (source != null) 'source': source,
      if (bundledId != null) 'bundled_id': bundledId,
      if (level != null) 'level': level,
      if (specVersion != null) 'spec_version': specVersion,
      if (createdAt != null) 'created_at': createdAt,
      if (status != null) 'status': status,
      if (topicsJson != null) 'topics_json': topicsJson,
      if (contentJson != null) 'content_json': contentJson,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TestCompanion copyWith({
    Value<String>? id,
    Value<String>? source,
    Value<String?>? bundledId,
    Value<String>? level,
    Value<int>? specVersion,
    Value<DateTime>? createdAt,
    Value<String>? status,
    Value<String>? topicsJson,
    Value<String>? contentJson,
    Value<int>? rowid,
  }) {
    return TestCompanion(
      id: id ?? this.id,
      source: source ?? this.source,
      bundledId: bundledId ?? this.bundledId,
      level: level ?? this.level,
      specVersion: specVersion ?? this.specVersion,
      createdAt: createdAt ?? this.createdAt,
      status: status ?? this.status,
      topicsJson: topicsJson ?? this.topicsJson,
      contentJson: contentJson ?? this.contentJson,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (source.present) {
      map['source'] = Variable<String>(source.value);
    }
    if (bundledId.present) {
      map['bundled_id'] = Variable<String>(bundledId.value);
    }
    if (level.present) {
      map['level'] = Variable<String>(level.value);
    }
    if (specVersion.present) {
      map['spec_version'] = Variable<int>(specVersion.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (topicsJson.present) {
      map['topics_json'] = Variable<String>(topicsJson.value);
    }
    if (contentJson.present) {
      map['content_json'] = Variable<String>(contentJson.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TestCompanion(')
          ..write('id: $id, ')
          ..write('source: $source, ')
          ..write('bundledId: $bundledId, ')
          ..write('level: $level, ')
          ..write('specVersion: $specVersion, ')
          ..write('createdAt: $createdAt, ')
          ..write('status: $status, ')
          ..write('topicsJson: $topicsJson, ')
          ..write('contentJson: $contentJson, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $AttemptTable extends Attempt with TableInfo<$AttemptTable, AttemptData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AttemptTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _testIdMeta = const VerificationMeta('testId');
  @override
  late final GeneratedColumn<String> testId = GeneratedColumn<String>(
    'test_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES test (id)',
    ),
  );
  static const VerificationMeta _modeMeta = const VerificationMeta('mode');
  @override
  late final GeneratedColumn<String> mode = GeneratedColumn<String>(
    'mode',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _moduleIdMeta = const VerificationMeta(
    'moduleId',
  );
  @override
  late final GeneratedColumn<String> moduleId = GeneratedColumn<String>(
    'module_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _startedAtMeta = const VerificationMeta(
    'startedAt',
  );
  @override
  late final GeneratedColumn<DateTime> startedAt = GeneratedColumn<DateTime>(
    'started_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _finishedAtMeta = const VerificationMeta(
    'finishedAt',
  );
  @override
  late final GeneratedColumn<DateTime> finishedAt = GeneratedColumn<DateTime>(
    'finished_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _stateJsonMeta = const VerificationMeta(
    'stateJson',
  );
  @override
  late final GeneratedColumn<String> stateJson = GeneratedColumn<String>(
    'state_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _resultJsonMeta = const VerificationMeta(
    'resultJson',
  );
  @override
  late final GeneratedColumn<String> resultJson = GeneratedColumn<String>(
    'result_json',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    testId,
    mode,
    moduleId,
    startedAt,
    finishedAt,
    stateJson,
    resultJson,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'attempt';
  @override
  VerificationContext validateIntegrity(
    Insertable<AttemptData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('test_id')) {
      context.handle(
        _testIdMeta,
        testId.isAcceptableOrUnknown(data['test_id']!, _testIdMeta),
      );
    } else if (isInserting) {
      context.missing(_testIdMeta);
    }
    if (data.containsKey('mode')) {
      context.handle(
        _modeMeta,
        mode.isAcceptableOrUnknown(data['mode']!, _modeMeta),
      );
    } else if (isInserting) {
      context.missing(_modeMeta);
    }
    if (data.containsKey('module_id')) {
      context.handle(
        _moduleIdMeta,
        moduleId.isAcceptableOrUnknown(data['module_id']!, _moduleIdMeta),
      );
    }
    if (data.containsKey('started_at')) {
      context.handle(
        _startedAtMeta,
        startedAt.isAcceptableOrUnknown(data['started_at']!, _startedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_startedAtMeta);
    }
    if (data.containsKey('finished_at')) {
      context.handle(
        _finishedAtMeta,
        finishedAt.isAcceptableOrUnknown(data['finished_at']!, _finishedAtMeta),
      );
    }
    if (data.containsKey('state_json')) {
      context.handle(
        _stateJsonMeta,
        stateJson.isAcceptableOrUnknown(data['state_json']!, _stateJsonMeta),
      );
    } else if (isInserting) {
      context.missing(_stateJsonMeta);
    }
    if (data.containsKey('result_json')) {
      context.handle(
        _resultJsonMeta,
        resultJson.isAcceptableOrUnknown(data['result_json']!, _resultJsonMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  AttemptData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AttemptData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      testId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}test_id'],
      )!,
      mode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}mode'],
      )!,
      moduleId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}module_id'],
      ),
      startedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}started_at'],
      )!,
      finishedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}finished_at'],
      ),
      stateJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}state_json'],
      )!,
      resultJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}result_json'],
      ),
    );
  }

  @override
  $AttemptTable createAlias(String alias) {
    return $AttemptTable(attachedDatabase, alias);
  }
}

class AttemptData extends DataClass implements Insertable<AttemptData> {
  final String id;
  final String testId;
  final String mode;
  final String? moduleId;
  final DateTime startedAt;
  final DateTime? finishedAt;
  final String stateJson;
  final String? resultJson;
  const AttemptData({
    required this.id,
    required this.testId,
    required this.mode,
    this.moduleId,
    required this.startedAt,
    this.finishedAt,
    required this.stateJson,
    this.resultJson,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['test_id'] = Variable<String>(testId);
    map['mode'] = Variable<String>(mode);
    if (!nullToAbsent || moduleId != null) {
      map['module_id'] = Variable<String>(moduleId);
    }
    map['started_at'] = Variable<DateTime>(startedAt);
    if (!nullToAbsent || finishedAt != null) {
      map['finished_at'] = Variable<DateTime>(finishedAt);
    }
    map['state_json'] = Variable<String>(stateJson);
    if (!nullToAbsent || resultJson != null) {
      map['result_json'] = Variable<String>(resultJson);
    }
    return map;
  }

  AttemptCompanion toCompanion(bool nullToAbsent) {
    return AttemptCompanion(
      id: Value(id),
      testId: Value(testId),
      mode: Value(mode),
      moduleId: moduleId == null && nullToAbsent
          ? const Value.absent()
          : Value(moduleId),
      startedAt: Value(startedAt),
      finishedAt: finishedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(finishedAt),
      stateJson: Value(stateJson),
      resultJson: resultJson == null && nullToAbsent
          ? const Value.absent()
          : Value(resultJson),
    );
  }

  factory AttemptData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AttemptData(
      id: serializer.fromJson<String>(json['id']),
      testId: serializer.fromJson<String>(json['testId']),
      mode: serializer.fromJson<String>(json['mode']),
      moduleId: serializer.fromJson<String?>(json['moduleId']),
      startedAt: serializer.fromJson<DateTime>(json['startedAt']),
      finishedAt: serializer.fromJson<DateTime?>(json['finishedAt']),
      stateJson: serializer.fromJson<String>(json['stateJson']),
      resultJson: serializer.fromJson<String?>(json['resultJson']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'testId': serializer.toJson<String>(testId),
      'mode': serializer.toJson<String>(mode),
      'moduleId': serializer.toJson<String?>(moduleId),
      'startedAt': serializer.toJson<DateTime>(startedAt),
      'finishedAt': serializer.toJson<DateTime?>(finishedAt),
      'stateJson': serializer.toJson<String>(stateJson),
      'resultJson': serializer.toJson<String?>(resultJson),
    };
  }

  AttemptData copyWith({
    String? id,
    String? testId,
    String? mode,
    Value<String?> moduleId = const Value.absent(),
    DateTime? startedAt,
    Value<DateTime?> finishedAt = const Value.absent(),
    String? stateJson,
    Value<String?> resultJson = const Value.absent(),
  }) => AttemptData(
    id: id ?? this.id,
    testId: testId ?? this.testId,
    mode: mode ?? this.mode,
    moduleId: moduleId.present ? moduleId.value : this.moduleId,
    startedAt: startedAt ?? this.startedAt,
    finishedAt: finishedAt.present ? finishedAt.value : this.finishedAt,
    stateJson: stateJson ?? this.stateJson,
    resultJson: resultJson.present ? resultJson.value : this.resultJson,
  );
  AttemptData copyWithCompanion(AttemptCompanion data) {
    return AttemptData(
      id: data.id.present ? data.id.value : this.id,
      testId: data.testId.present ? data.testId.value : this.testId,
      mode: data.mode.present ? data.mode.value : this.mode,
      moduleId: data.moduleId.present ? data.moduleId.value : this.moduleId,
      startedAt: data.startedAt.present ? data.startedAt.value : this.startedAt,
      finishedAt: data.finishedAt.present
          ? data.finishedAt.value
          : this.finishedAt,
      stateJson: data.stateJson.present ? data.stateJson.value : this.stateJson,
      resultJson: data.resultJson.present
          ? data.resultJson.value
          : this.resultJson,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AttemptData(')
          ..write('id: $id, ')
          ..write('testId: $testId, ')
          ..write('mode: $mode, ')
          ..write('moduleId: $moduleId, ')
          ..write('startedAt: $startedAt, ')
          ..write('finishedAt: $finishedAt, ')
          ..write('stateJson: $stateJson, ')
          ..write('resultJson: $resultJson')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    testId,
    mode,
    moduleId,
    startedAt,
    finishedAt,
    stateJson,
    resultJson,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AttemptData &&
          other.id == this.id &&
          other.testId == this.testId &&
          other.mode == this.mode &&
          other.moduleId == this.moduleId &&
          other.startedAt == this.startedAt &&
          other.finishedAt == this.finishedAt &&
          other.stateJson == this.stateJson &&
          other.resultJson == this.resultJson);
}

class AttemptCompanion extends UpdateCompanion<AttemptData> {
  final Value<String> id;
  final Value<String> testId;
  final Value<String> mode;
  final Value<String?> moduleId;
  final Value<DateTime> startedAt;
  final Value<DateTime?> finishedAt;
  final Value<String> stateJson;
  final Value<String?> resultJson;
  final Value<int> rowid;
  const AttemptCompanion({
    this.id = const Value.absent(),
    this.testId = const Value.absent(),
    this.mode = const Value.absent(),
    this.moduleId = const Value.absent(),
    this.startedAt = const Value.absent(),
    this.finishedAt = const Value.absent(),
    this.stateJson = const Value.absent(),
    this.resultJson = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AttemptCompanion.insert({
    required String id,
    required String testId,
    required String mode,
    this.moduleId = const Value.absent(),
    required DateTime startedAt,
    this.finishedAt = const Value.absent(),
    required String stateJson,
    this.resultJson = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       testId = Value(testId),
       mode = Value(mode),
       startedAt = Value(startedAt),
       stateJson = Value(stateJson);
  static Insertable<AttemptData> custom({
    Expression<String>? id,
    Expression<String>? testId,
    Expression<String>? mode,
    Expression<String>? moduleId,
    Expression<DateTime>? startedAt,
    Expression<DateTime>? finishedAt,
    Expression<String>? stateJson,
    Expression<String>? resultJson,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (testId != null) 'test_id': testId,
      if (mode != null) 'mode': mode,
      if (moduleId != null) 'module_id': moduleId,
      if (startedAt != null) 'started_at': startedAt,
      if (finishedAt != null) 'finished_at': finishedAt,
      if (stateJson != null) 'state_json': stateJson,
      if (resultJson != null) 'result_json': resultJson,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AttemptCompanion copyWith({
    Value<String>? id,
    Value<String>? testId,
    Value<String>? mode,
    Value<String?>? moduleId,
    Value<DateTime>? startedAt,
    Value<DateTime?>? finishedAt,
    Value<String>? stateJson,
    Value<String?>? resultJson,
    Value<int>? rowid,
  }) {
    return AttemptCompanion(
      id: id ?? this.id,
      testId: testId ?? this.testId,
      mode: mode ?? this.mode,
      moduleId: moduleId ?? this.moduleId,
      startedAt: startedAt ?? this.startedAt,
      finishedAt: finishedAt ?? this.finishedAt,
      stateJson: stateJson ?? this.stateJson,
      resultJson: resultJson ?? this.resultJson,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (testId.present) {
      map['test_id'] = Variable<String>(testId.value);
    }
    if (mode.present) {
      map['mode'] = Variable<String>(mode.value);
    }
    if (moduleId.present) {
      map['module_id'] = Variable<String>(moduleId.value);
    }
    if (startedAt.present) {
      map['started_at'] = Variable<DateTime>(startedAt.value);
    }
    if (finishedAt.present) {
      map['finished_at'] = Variable<DateTime>(finishedAt.value);
    }
    if (stateJson.present) {
      map['state_json'] = Variable<String>(stateJson.value);
    }
    if (resultJson.present) {
      map['result_json'] = Variable<String>(resultJson.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AttemptCompanion(')
          ..write('id: $id, ')
          ..write('testId: $testId, ')
          ..write('mode: $mode, ')
          ..write('moduleId: $moduleId, ')
          ..write('startedAt: $startedAt, ')
          ..write('finishedAt: $finishedAt, ')
          ..write('stateJson: $stateJson, ')
          ..write('resultJson: $resultJson, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SavedExampleTable extends SavedExample
    with TableInfo<$SavedExampleTable, SavedExampleData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SavedExampleTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _attemptIdMeta = const VerificationMeta(
    'attemptId',
  );
  @override
  late final GeneratedColumn<String> attemptId = GeneratedColumn<String>(
    'attempt_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES attempt (id)',
    ),
  );
  static const VerificationMeta _taskRefMeta = const VerificationMeta(
    'taskRef',
  );
  @override
  late final GeneratedColumn<String> taskRef = GeneratedColumn<String>(
    'task_ref',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _contentMeta = const VerificationMeta(
    'content',
  );
  @override
  late final GeneratedColumn<String> content = GeneratedColumn<String>(
    'text',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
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
    attemptId,
    taskRef,
    kind,
    title,
    content,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'saved_example';
  @override
  VerificationContext validateIntegrity(
    Insertable<SavedExampleData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('attempt_id')) {
      context.handle(
        _attemptIdMeta,
        attemptId.isAcceptableOrUnknown(data['attempt_id']!, _attemptIdMeta),
      );
    } else if (isInserting) {
      context.missing(_attemptIdMeta);
    }
    if (data.containsKey('task_ref')) {
      context.handle(
        _taskRefMeta,
        taskRef.isAcceptableOrUnknown(data['task_ref']!, _taskRefMeta),
      );
    } else if (isInserting) {
      context.missing(_taskRefMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('text')) {
      context.handle(
        _contentMeta,
        content.isAcceptableOrUnknown(data['text']!, _contentMeta),
      );
    } else if (isInserting) {
      context.missing(_contentMeta);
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
  SavedExampleData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SavedExampleData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      attemptId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}attempt_id'],
      )!,
      taskRef: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}task_ref'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      content: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}text'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $SavedExampleTable createAlias(String alias) {
    return $SavedExampleTable(attachedDatabase, alias);
  }
}

class SavedExampleData extends DataClass
    implements Insertable<SavedExampleData> {
  final String id;
  final String attemptId;
  final String taskRef;
  final String kind;
  final String title;
  final String content;
  final DateTime createdAt;
  const SavedExampleData({
    required this.id,
    required this.attemptId,
    required this.taskRef,
    required this.kind,
    required this.title,
    required this.content,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['attempt_id'] = Variable<String>(attemptId);
    map['task_ref'] = Variable<String>(taskRef);
    map['kind'] = Variable<String>(kind);
    map['title'] = Variable<String>(title);
    map['text'] = Variable<String>(content);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  SavedExampleCompanion toCompanion(bool nullToAbsent) {
    return SavedExampleCompanion(
      id: Value(id),
      attemptId: Value(attemptId),
      taskRef: Value(taskRef),
      kind: Value(kind),
      title: Value(title),
      content: Value(content),
      createdAt: Value(createdAt),
    );
  }

  factory SavedExampleData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SavedExampleData(
      id: serializer.fromJson<String>(json['id']),
      attemptId: serializer.fromJson<String>(json['attemptId']),
      taskRef: serializer.fromJson<String>(json['taskRef']),
      kind: serializer.fromJson<String>(json['kind']),
      title: serializer.fromJson<String>(json['title']),
      content: serializer.fromJson<String>(json['content']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'attemptId': serializer.toJson<String>(attemptId),
      'taskRef': serializer.toJson<String>(taskRef),
      'kind': serializer.toJson<String>(kind),
      'title': serializer.toJson<String>(title),
      'content': serializer.toJson<String>(content),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  SavedExampleData copyWith({
    String? id,
    String? attemptId,
    String? taskRef,
    String? kind,
    String? title,
    String? content,
    DateTime? createdAt,
  }) => SavedExampleData(
    id: id ?? this.id,
    attemptId: attemptId ?? this.attemptId,
    taskRef: taskRef ?? this.taskRef,
    kind: kind ?? this.kind,
    title: title ?? this.title,
    content: content ?? this.content,
    createdAt: createdAt ?? this.createdAt,
  );
  SavedExampleData copyWithCompanion(SavedExampleCompanion data) {
    return SavedExampleData(
      id: data.id.present ? data.id.value : this.id,
      attemptId: data.attemptId.present ? data.attemptId.value : this.attemptId,
      taskRef: data.taskRef.present ? data.taskRef.value : this.taskRef,
      kind: data.kind.present ? data.kind.value : this.kind,
      title: data.title.present ? data.title.value : this.title,
      content: data.content.present ? data.content.value : this.content,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SavedExampleData(')
          ..write('id: $id, ')
          ..write('attemptId: $attemptId, ')
          ..write('taskRef: $taskRef, ')
          ..write('kind: $kind, ')
          ..write('title: $title, ')
          ..write('content: $content, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, attemptId, taskRef, kind, title, content, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SavedExampleData &&
          other.id == this.id &&
          other.attemptId == this.attemptId &&
          other.taskRef == this.taskRef &&
          other.kind == this.kind &&
          other.title == this.title &&
          other.content == this.content &&
          other.createdAt == this.createdAt);
}

class SavedExampleCompanion extends UpdateCompanion<SavedExampleData> {
  final Value<String> id;
  final Value<String> attemptId;
  final Value<String> taskRef;
  final Value<String> kind;
  final Value<String> title;
  final Value<String> content;
  final Value<DateTime> createdAt;
  final Value<int> rowid;
  const SavedExampleCompanion({
    this.id = const Value.absent(),
    this.attemptId = const Value.absent(),
    this.taskRef = const Value.absent(),
    this.kind = const Value.absent(),
    this.title = const Value.absent(),
    this.content = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SavedExampleCompanion.insert({
    required String id,
    required String attemptId,
    required String taskRef,
    required String kind,
    required String title,
    required String content,
    required DateTime createdAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       attemptId = Value(attemptId),
       taskRef = Value(taskRef),
       kind = Value(kind),
       title = Value(title),
       content = Value(content),
       createdAt = Value(createdAt);
  static Insertable<SavedExampleData> custom({
    Expression<String>? id,
    Expression<String>? attemptId,
    Expression<String>? taskRef,
    Expression<String>? kind,
    Expression<String>? title,
    Expression<String>? content,
    Expression<DateTime>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (attemptId != null) 'attempt_id': attemptId,
      if (taskRef != null) 'task_ref': taskRef,
      if (kind != null) 'kind': kind,
      if (title != null) 'title': title,
      if (content != null) 'text': content,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SavedExampleCompanion copyWith({
    Value<String>? id,
    Value<String>? attemptId,
    Value<String>? taskRef,
    Value<String>? kind,
    Value<String>? title,
    Value<String>? content,
    Value<DateTime>? createdAt,
    Value<int>? rowid,
  }) {
    return SavedExampleCompanion(
      id: id ?? this.id,
      attemptId: attemptId ?? this.attemptId,
      taskRef: taskRef ?? this.taskRef,
      kind: kind ?? this.kind,
      title: title ?? this.title,
      content: content ?? this.content,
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
    if (attemptId.present) {
      map['attempt_id'] = Variable<String>(attemptId.value);
    }
    if (taskRef.present) {
      map['task_ref'] = Variable<String>(taskRef.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (content.present) {
      map['text'] = Variable<String>(content.value);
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
    return (StringBuffer('SavedExampleCompanion(')
          ..write('id: $id, ')
          ..write('attemptId: $attemptId, ')
          ..write('taskRef: $taskRef, ')
          ..write('kind: $kind, ')
          ..write('title: $title, ')
          ..write('content: $content, ')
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
  late final $TestTable test = $TestTable(this);
  late final $AttemptTable attempt = $AttemptTable(this);
  late final $SavedExampleTable savedExample = $SavedExampleTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    profile,
    test,
    attempt,
    savedExample,
  ];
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
  Value<String?> openaiTtsModel,
  Value<String?> openaiSttModel,
  Value<String?> openaiImageModel,
  Value<String?> offlineVoice,
  Value<String?> offlineWhisper,
  Value<bool> oralExempt,
  Value<bool> systemLiveStt,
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
  Value<String?> openaiTtsModel,
  Value<String?> openaiSttModel,
  Value<String?> openaiImageModel,
  Value<String?> offlineVoice,
  Value<String?> offlineWhisper,
  Value<bool> oralExempt,
  Value<bool> systemLiveStt,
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

  ColumnFilters<String> get openaiTtsModel => $composableBuilder(
    column: $table.openaiTtsModel,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get openaiSttModel => $composableBuilder(
    column: $table.openaiSttModel,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get openaiImageModel => $composableBuilder(
    column: $table.openaiImageModel,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get offlineVoice => $composableBuilder(
    column: $table.offlineVoice,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get offlineWhisper => $composableBuilder(
    column: $table.offlineWhisper,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get oralExempt => $composableBuilder(
    column: $table.oralExempt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get systemLiveStt => $composableBuilder(
    column: $table.systemLiveStt,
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

  ColumnOrderings<String> get openaiTtsModel => $composableBuilder(
    column: $table.openaiTtsModel,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get openaiSttModel => $composableBuilder(
    column: $table.openaiSttModel,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get openaiImageModel => $composableBuilder(
    column: $table.openaiImageModel,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get offlineVoice => $composableBuilder(
    column: $table.offlineVoice,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get offlineWhisper => $composableBuilder(
    column: $table.offlineWhisper,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get oralExempt => $composableBuilder(
    column: $table.oralExempt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get systemLiveStt => $composableBuilder(
    column: $table.systemLiveStt,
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

  GeneratedColumn<String> get openaiTtsModel => $composableBuilder(
    column: $table.openaiTtsModel,
    builder: (column) => column,
  );

  GeneratedColumn<String> get openaiSttModel => $composableBuilder(
    column: $table.openaiSttModel,
    builder: (column) => column,
  );

  GeneratedColumn<String> get openaiImageModel => $composableBuilder(
    column: $table.openaiImageModel,
    builder: (column) => column,
  );

  GeneratedColumn<String> get offlineVoice => $composableBuilder(
    column: $table.offlineVoice,
    builder: (column) => column,
  );

  GeneratedColumn<String> get offlineWhisper => $composableBuilder(
    column: $table.offlineWhisper,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get oralExempt => $composableBuilder(
    column: $table.oralExempt,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get systemLiveStt => $composableBuilder(
    column: $table.systemLiveStt,
    builder: (column) => column,
  );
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
                Value<String?> openaiTtsModel = const Value.absent(),
                Value<String?> openaiSttModel = const Value.absent(),
                Value<String?> openaiImageModel = const Value.absent(),
                Value<String?> offlineVoice = const Value.absent(),
                Value<String?> offlineWhisper = const Value.absent(),
                Value<bool> oralExempt = const Value.absent(),
                Value<bool> systemLiveStt = const Value.absent(),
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
                openaiTtsModel: openaiTtsModel,
                openaiSttModel: openaiSttModel,
                openaiImageModel: openaiImageModel,
                offlineVoice: offlineVoice,
                offlineWhisper: offlineWhisper,
                oralExempt: oralExempt,
                systemLiveStt: systemLiveStt,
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
                Value<String?> openaiTtsModel = const Value.absent(),
                Value<String?> openaiSttModel = const Value.absent(),
                Value<String?> openaiImageModel = const Value.absent(),
                Value<String?> offlineVoice = const Value.absent(),
                Value<String?> offlineWhisper = const Value.absent(),
                Value<bool> oralExempt = const Value.absent(),
                Value<bool> systemLiveStt = const Value.absent(),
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
                openaiTtsModel: openaiTtsModel,
                openaiSttModel: openaiSttModel,
                openaiImageModel: openaiImageModel,
                offlineVoice: offlineVoice,
                offlineWhisper: offlineWhisper,
                oralExempt: oralExempt,
                systemLiveStt: systemLiveStt,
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
typedef $$TestTableCreateCompanionBuilder = TestCompanion Function({
  required String id,
  required String source,
  Value<String?> bundledId,
  required String level,
  required int specVersion,
  required DateTime createdAt,
  required String status,
  required String topicsJson,
  required String contentJson,
  Value<int> rowid,
});
typedef $$TestTableUpdateCompanionBuilder = TestCompanion Function({
  Value<String> id,
  Value<String> source,
  Value<String?> bundledId,
  Value<String> level,
  Value<int> specVersion,
  Value<DateTime> createdAt,
  Value<String> status,
  Value<String> topicsJson,
  Value<String> contentJson,
  Value<int> rowid,
});

final class $$TestTableReferences
    extends BaseReferences<_$ProfileDatabase, $TestTable, TestData> {
  $$TestTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$AttemptTable, List<AttemptData>>
  _attemptRefsTable(_$ProfileDatabase db) => MultiTypedResultKey.fromTable(
    db.attempt,
    aliasName: 'test__id__attempt__test_id',
  );

  $$AttemptTableProcessedTableManager get attemptRefs {
    final manager = $$AttemptTableTableManager(
      $_db,
      $_db.attempt,
    ).filter((f) => f.testId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_attemptRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$TestTableFilterComposer
    extends Composer<_$ProfileDatabase, $TestTable> {
  $$TestTableFilterComposer({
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

  ColumnFilters<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get bundledId => $composableBuilder(
    column: $table.bundledId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get level => $composableBuilder(
    column: $table.level,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get specVersion => $composableBuilder(
    column: $table.specVersion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get topicsJson => $composableBuilder(
    column: $table.topicsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get contentJson => $composableBuilder(
    column: $table.contentJson,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> attemptRefs(
    Expression<bool> Function($$AttemptTableFilterComposer f) f,
  ) {
    final $$AttemptTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.attempt,
      getReferencedColumn: (t) => t.testId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AttemptTableFilterComposer(
            $db: $db,
            $table: $db.attempt,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$TestTableOrderingComposer
    extends Composer<_$ProfileDatabase, $TestTable> {
  $$TestTableOrderingComposer({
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

  ColumnOrderings<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get bundledId => $composableBuilder(
    column: $table.bundledId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get level => $composableBuilder(
    column: $table.level,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get specVersion => $composableBuilder(
    column: $table.specVersion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get topicsJson => $composableBuilder(
    column: $table.topicsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get contentJson => $composableBuilder(
    column: $table.contentJson,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$TestTableAnnotationComposer
    extends Composer<_$ProfileDatabase, $TestTable> {
  $$TestTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<String> get bundledId =>
      $composableBuilder(column: $table.bundledId, builder: (column) => column);

  GeneratedColumn<String> get level =>
      $composableBuilder(column: $table.level, builder: (column) => column);

  GeneratedColumn<int> get specVersion => $composableBuilder(
    column: $table.specVersion,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get topicsJson => $composableBuilder(
    column: $table.topicsJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get contentJson => $composableBuilder(
    column: $table.contentJson,
    builder: (column) => column,
  );

  Expression<T> attemptRefs<T extends Object>(
    Expression<T> Function($$AttemptTableAnnotationComposer a) f,
  ) {
    final $$AttemptTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.attempt,
      getReferencedColumn: (t) => t.testId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AttemptTableAnnotationComposer(
            $db: $db,
            $table: $db.attempt,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$TestTableTableManager
    extends
        RootTableManager<
          _$ProfileDatabase,
          $TestTable,
          TestData,
          $$TestTableFilterComposer,
          $$TestTableOrderingComposer,
          $$TestTableAnnotationComposer,
          $$TestTableCreateCompanionBuilder,
          $$TestTableUpdateCompanionBuilder,
          (TestData, $$TestTableReferences),
          TestData,
          PrefetchHooks Function({bool attemptRefs})
        > {
  $$TestTableTableManager(_$ProfileDatabase db, $TestTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TestTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TestTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TestTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> source = const Value.absent(),
                Value<String?> bundledId = const Value.absent(),
                Value<String> level = const Value.absent(),
                Value<int> specVersion = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<String> topicsJson = const Value.absent(),
                Value<String> contentJson = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TestCompanion(
                id: id,
                source: source,
                bundledId: bundledId,
                level: level,
                specVersion: specVersion,
                createdAt: createdAt,
                status: status,
                topicsJson: topicsJson,
                contentJson: contentJson,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String source,
                Value<String?> bundledId = const Value.absent(),
                required String level,
                required int specVersion,
                required DateTime createdAt,
                required String status,
                required String topicsJson,
                required String contentJson,
                Value<int> rowid = const Value.absent(),
              }) => TestCompanion.insert(
                id: id,
                source: source,
                bundledId: bundledId,
                level: level,
                specVersion: specVersion,
                createdAt: createdAt,
                status: status,
                topicsJson: topicsJson,
                contentJson: contentJson,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$TestTable, TestData>(table),
                  $$TestTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({attemptRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (attemptRefs) db.attempt],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (attemptRefs)
                    await $_getPrefetchedDataByColumns<
                      TestData,
                      $TestTable,
                      AttemptData,
                      $AttemptTable
                    >(
                      currentTable: table,
                      referencedTable: $$TestTableReferences._attemptRefsTable(
                        db,
                      ),
                      managerFromTypedResult: (p0) =>
                          $$TestTableReferences(db, table, p0).attemptRefs,
                      currentColumn: 'id',
                      referencedColumn: 'test_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$TestTableProcessedTableManager =
    ProcessedTableManager<
      _$ProfileDatabase,
      $TestTable,
      TestData,
      $$TestTableFilterComposer,
      $$TestTableOrderingComposer,
      $$TestTableAnnotationComposer,
      $$TestTableCreateCompanionBuilder,
      $$TestTableUpdateCompanionBuilder,
      (TestData, $$TestTableReferences),
      TestData,
      PrefetchHooks Function({bool attemptRefs})
    >;
typedef $$AttemptTableCreateCompanionBuilder = AttemptCompanion Function({
  required String id,
  required String testId,
  required String mode,
  Value<String?> moduleId,
  required DateTime startedAt,
  Value<DateTime?> finishedAt,
  required String stateJson,
  Value<String?> resultJson,
  Value<int> rowid,
});
typedef $$AttemptTableUpdateCompanionBuilder = AttemptCompanion Function({
  Value<String> id,
  Value<String> testId,
  Value<String> mode,
  Value<String?> moduleId,
  Value<DateTime> startedAt,
  Value<DateTime?> finishedAt,
  Value<String> stateJson,
  Value<String?> resultJson,
  Value<int> rowid,
});

final class $$AttemptTableReferences
    extends BaseReferences<_$ProfileDatabase, $AttemptTable, AttemptData> {
  $$AttemptTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $TestTable _testIdTable(_$ProfileDatabase db) =>
      db.test.createAlias('attempt__test_id__test__id');

  $$TestTableProcessedTableManager get testId {
    final $_column = $_itemColumn<String>('test_id')!;

    final manager = $$TestTableTableManager(
      $_db,
      $_db.test,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_testIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$SavedExampleTable, List<SavedExampleData>>
  _savedExampleRefsTable(_$ProfileDatabase db) => MultiTypedResultKey.fromTable(
    db.savedExample,
    aliasName: 'attempt__id__saved_example__attempt_id',
  );

  $$SavedExampleTableProcessedTableManager get savedExampleRefs {
    final manager = $$SavedExampleTableTableManager(
      $_db,
      $_db.savedExample,
    ).filter((f) => f.attemptId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_savedExampleRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$AttemptTableFilterComposer
    extends Composer<_$ProfileDatabase, $AttemptTable> {
  $$AttemptTableFilterComposer({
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

  ColumnFilters<String> get mode => $composableBuilder(
    column: $table.mode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get moduleId => $composableBuilder(
    column: $table.moduleId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get startedAt => $composableBuilder(
    column: $table.startedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get finishedAt => $composableBuilder(
    column: $table.finishedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get stateJson => $composableBuilder(
    column: $table.stateJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get resultJson => $composableBuilder(
    column: $table.resultJson,
    builder: (column) => ColumnFilters(column),
  );

  $$TestTableFilterComposer get testId {
    final $$TestTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.testId,
      referencedTable: $db.test,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TestTableFilterComposer(
            $db: $db,
            $table: $db.test,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> savedExampleRefs(
    Expression<bool> Function($$SavedExampleTableFilterComposer f) f,
  ) {
    final $$SavedExampleTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.savedExample,
      getReferencedColumn: (t) => t.attemptId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SavedExampleTableFilterComposer(
            $db: $db,
            $table: $db.savedExample,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$AttemptTableOrderingComposer
    extends Composer<_$ProfileDatabase, $AttemptTable> {
  $$AttemptTableOrderingComposer({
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

  ColumnOrderings<String> get mode => $composableBuilder(
    column: $table.mode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get moduleId => $composableBuilder(
    column: $table.moduleId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get startedAt => $composableBuilder(
    column: $table.startedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get finishedAt => $composableBuilder(
    column: $table.finishedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get stateJson => $composableBuilder(
    column: $table.stateJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get resultJson => $composableBuilder(
    column: $table.resultJson,
    builder: (column) => ColumnOrderings(column),
  );

  $$TestTableOrderingComposer get testId {
    final $$TestTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.testId,
      referencedTable: $db.test,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TestTableOrderingComposer(
            $db: $db,
            $table: $db.test,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$AttemptTableAnnotationComposer
    extends Composer<_$ProfileDatabase, $AttemptTable> {
  $$AttemptTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get mode =>
      $composableBuilder(column: $table.mode, builder: (column) => column);

  GeneratedColumn<String> get moduleId =>
      $composableBuilder(column: $table.moduleId, builder: (column) => column);

  GeneratedColumn<DateTime> get startedAt =>
      $composableBuilder(column: $table.startedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get finishedAt => $composableBuilder(
    column: $table.finishedAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get stateJson =>
      $composableBuilder(column: $table.stateJson, builder: (column) => column);

  GeneratedColumn<String> get resultJson => $composableBuilder(
    column: $table.resultJson,
    builder: (column) => column,
  );

  $$TestTableAnnotationComposer get testId {
    final $$TestTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.testId,
      referencedTable: $db.test,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TestTableAnnotationComposer(
            $db: $db,
            $table: $db.test,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> savedExampleRefs<T extends Object>(
    Expression<T> Function($$SavedExampleTableAnnotationComposer a) f,
  ) {
    final $$SavedExampleTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.savedExample,
      getReferencedColumn: (t) => t.attemptId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SavedExampleTableAnnotationComposer(
            $db: $db,
            $table: $db.savedExample,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$AttemptTableTableManager
    extends
        RootTableManager<
          _$ProfileDatabase,
          $AttemptTable,
          AttemptData,
          $$AttemptTableFilterComposer,
          $$AttemptTableOrderingComposer,
          $$AttemptTableAnnotationComposer,
          $$AttemptTableCreateCompanionBuilder,
          $$AttemptTableUpdateCompanionBuilder,
          (AttemptData, $$AttemptTableReferences),
          AttemptData,
          PrefetchHooks Function({bool testId, bool savedExampleRefs})
        > {
  $$AttemptTableTableManager(_$ProfileDatabase db, $AttemptTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AttemptTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AttemptTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AttemptTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> testId = const Value.absent(),
                Value<String> mode = const Value.absent(),
                Value<String?> moduleId = const Value.absent(),
                Value<DateTime> startedAt = const Value.absent(),
                Value<DateTime?> finishedAt = const Value.absent(),
                Value<String> stateJson = const Value.absent(),
                Value<String?> resultJson = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AttemptCompanion(
                id: id,
                testId: testId,
                mode: mode,
                moduleId: moduleId,
                startedAt: startedAt,
                finishedAt: finishedAt,
                stateJson: stateJson,
                resultJson: resultJson,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String testId,
                required String mode,
                Value<String?> moduleId = const Value.absent(),
                required DateTime startedAt,
                Value<DateTime?> finishedAt = const Value.absent(),
                required String stateJson,
                Value<String?> resultJson = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AttemptCompanion.insert(
                id: id,
                testId: testId,
                mode: mode,
                moduleId: moduleId,
                startedAt: startedAt,
                finishedAt: finishedAt,
                stateJson: stateJson,
                resultJson: resultJson,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$AttemptTable, AttemptData>(table),
                  $$AttemptTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({testId = false, savedExampleRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (savedExampleRefs) db.savedExample],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (testId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.testId,
                        referencedTable: $$AttemptTableReferences._testIdTable(
                          db,
                        ),
                        referencedColumn: $$AttemptTableReferences
                            ._testIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [
                  if (savedExampleRefs)
                    await $_getPrefetchedDataByColumns<
                      AttemptData,
                      $AttemptTable,
                      SavedExampleData,
                      $SavedExampleTable
                    >(
                      currentTable: table,
                      referencedTable: $$AttemptTableReferences
                          ._savedExampleRefsTable(db),
                      managerFromTypedResult: (p0) => $$AttemptTableReferences(
                        db,
                        table,
                        p0,
                      ).savedExampleRefs,
                      currentColumn: 'id',
                      referencedColumn: 'attempt_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$AttemptTableProcessedTableManager =
    ProcessedTableManager<
      _$ProfileDatabase,
      $AttemptTable,
      AttemptData,
      $$AttemptTableFilterComposer,
      $$AttemptTableOrderingComposer,
      $$AttemptTableAnnotationComposer,
      $$AttemptTableCreateCompanionBuilder,
      $$AttemptTableUpdateCompanionBuilder,
      (AttemptData, $$AttemptTableReferences),
      AttemptData,
      PrefetchHooks Function({bool testId, bool savedExampleRefs})
    >;
typedef $$SavedExampleTableCreateCompanionBuilder =
    SavedExampleCompanion Function({
      required String id,
      required String attemptId,
      required String taskRef,
      required String kind,
      required String title,
      required String content,
      required DateTime createdAt,
      Value<int> rowid,
    });
typedef $$SavedExampleTableUpdateCompanionBuilder =
    SavedExampleCompanion Function({
      Value<String> id,
      Value<String> attemptId,
      Value<String> taskRef,
      Value<String> kind,
      Value<String> title,
      Value<String> content,
      Value<DateTime> createdAt,
      Value<int> rowid,
    });

final class $$SavedExampleTableReferences
    extends
        BaseReferences<
          _$ProfileDatabase,
          $SavedExampleTable,
          SavedExampleData
        > {
  $$SavedExampleTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $AttemptTable _attemptIdTable(_$ProfileDatabase db) =>
      db.attempt.createAlias('saved_example__attempt_id__attempt__id');

  $$AttemptTableProcessedTableManager get attemptId {
    final $_column = $_itemColumn<String>('attempt_id')!;

    final manager = $$AttemptTableTableManager(
      $_db,
      $_db.attempt,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_attemptIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$SavedExampleTableFilterComposer
    extends Composer<_$ProfileDatabase, $SavedExampleTable> {
  $$SavedExampleTableFilterComposer({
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

  ColumnFilters<String> get taskRef => $composableBuilder(
    column: $table.taskRef,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get content => $composableBuilder(
    column: $table.content,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  $$AttemptTableFilterComposer get attemptId {
    final $$AttemptTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.attemptId,
      referencedTable: $db.attempt,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AttemptTableFilterComposer(
            $db: $db,
            $table: $db.attempt,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SavedExampleTableOrderingComposer
    extends Composer<_$ProfileDatabase, $SavedExampleTable> {
  $$SavedExampleTableOrderingComposer({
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

  ColumnOrderings<String> get taskRef => $composableBuilder(
    column: $table.taskRef,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get content => $composableBuilder(
    column: $table.content,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$AttemptTableOrderingComposer get attemptId {
    final $$AttemptTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.attemptId,
      referencedTable: $db.attempt,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AttemptTableOrderingComposer(
            $db: $db,
            $table: $db.attempt,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SavedExampleTableAnnotationComposer
    extends Composer<_$ProfileDatabase, $SavedExampleTable> {
  $$SavedExampleTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get taskRef =>
      $composableBuilder(column: $table.taskRef, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get content =>
      $composableBuilder(column: $table.content, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  $$AttemptTableAnnotationComposer get attemptId {
    final $$AttemptTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.attemptId,
      referencedTable: $db.attempt,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AttemptTableAnnotationComposer(
            $db: $db,
            $table: $db.attempt,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SavedExampleTableTableManager
    extends
        RootTableManager<
          _$ProfileDatabase,
          $SavedExampleTable,
          SavedExampleData,
          $$SavedExampleTableFilterComposer,
          $$SavedExampleTableOrderingComposer,
          $$SavedExampleTableAnnotationComposer,
          $$SavedExampleTableCreateCompanionBuilder,
          $$SavedExampleTableUpdateCompanionBuilder,
          (SavedExampleData, $$SavedExampleTableReferences),
          SavedExampleData,
          PrefetchHooks Function({bool attemptId})
        > {
  $$SavedExampleTableTableManager(
    _$ProfileDatabase db,
    $SavedExampleTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SavedExampleTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SavedExampleTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SavedExampleTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> attemptId = const Value.absent(),
                Value<String> taskRef = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String> content = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SavedExampleCompanion(
                id: id,
                attemptId: attemptId,
                taskRef: taskRef,
                kind: kind,
                title: title,
                content: content,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String attemptId,
                required String taskRef,
                required String kind,
                required String title,
                required String content,
                required DateTime createdAt,
                Value<int> rowid = const Value.absent(),
              }) => SavedExampleCompanion.insert(
                id: id,
                attemptId: attemptId,
                taskRef: taskRef,
                kind: kind,
                title: title,
                content: content,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SavedExampleTable, SavedExampleData>(table),
                  $$SavedExampleTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({attemptId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (attemptId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.attemptId,
                        referencedTable: $$SavedExampleTableReferences
                            ._attemptIdTable(db),
                        referencedColumn: $$SavedExampleTableReferences
                            ._attemptIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$SavedExampleTableProcessedTableManager =
    ProcessedTableManager<
      _$ProfileDatabase,
      $SavedExampleTable,
      SavedExampleData,
      $$SavedExampleTableFilterComposer,
      $$SavedExampleTableOrderingComposer,
      $$SavedExampleTableAnnotationComposer,
      $$SavedExampleTableCreateCompanionBuilder,
      $$SavedExampleTableUpdateCompanionBuilder,
      (SavedExampleData, $$SavedExampleTableReferences),
      SavedExampleData,
      PrefetchHooks Function({bool attemptId})
    >;

class $ProfileDatabaseManager {
  final _$ProfileDatabase _db;
  $ProfileDatabaseManager(this._db);
  $$ProfileTableTableManager get profile =>
      $$ProfileTableTableManager(_db, _db.profile);
  $$TestTableTableManager get test => $$TestTableTableManager(_db, _db.test);
  $$AttemptTableTableManager get attempt =>
      $$AttemptTableTableManager(_db, _db.attempt);
  $$SavedExampleTableTableManager get savedExample =>
      $$SavedExampleTableTableManager(_db, _db.savedExample);
}
