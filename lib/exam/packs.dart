// Bundled, human-reviewed test packs (assets/packs/<level>/<bundledId>.json).
// A pack is a test's contentJson plus the pack-only fields below. Pure Dart.

import 'dart:convert';

import 'content.dart';
import 'oral_content.dart';
import 'spec.dart';

const packOnlyFields = [
  'bundledId',
  'level',
  'specVersion',
  'topics',
  'approved',
];

class Pack {
  Pack._(this.json)
    : bundledId = json['bundledId'] as String,
      level = json['level'] as String,
      specVersion = json['specVersion'] as int,
      topics = List<String>.from(json['topics'] as List),
      approved = json['approved'] as bool;

  /// Throws [FormatException] when the pack is malformed (see [validatePack]).
  factory Pack.parse(String source) {
    final Json json;
    try {
      json = jsonDecode(source) as Json;
      validatePack(json);
      return Pack._(json);
    } on FormatException {
      rethrow;
    } catch (e) {
      throw FormatException('Invalid pack: $e');
    }
  }

  final Json json;
  final String bundledId;
  final String level;
  final int specVersion;
  final List<String> topics;
  final bool approved;

  /// The test's contentJson: the pack without its pack-only fields.
  Json get content => {
    for (final e in json.entries)
      if (!packOnlyFields.contains(e.key)) e.key: e.value,
  };
}

/// Structural check: pack fields, content parses with the app's own models,
/// every item has a key and every picture is a bundled asset (or not yet made).
void validatePack(Json j) {
  for (final k in packOnlyFields) {
    if (j[k] == null) throw FormatException('missing "$k"');
  }
  final content = WrittenContent.fromJson(j);
  final oral = j['oral'] == null ? null : OralTest.fromJson(j['oral'] as Json);
  if (!content.modules.any((m) => m.id == 'listening')) {
    throw const FormatException('no listening module');
  }
  for (final m in content.modules) {
    for (final t in m.tasks) {
      for (final i in [t.example, ...t.items]) {
        if (i.answers.isEmpty) {
          throw FormatException('${m.id}: item without key');
        }
      }
    }
  }
  final images = [
    for (final m in (j['modules'] as List))
      for (final t in (m['tasks'] as List)) ...(t['imagePaths'] as List? ?? []),
    for (final s in content.writing) s.b.photoPath,
    for (final s in oral?.sets ?? const <OralSet>[]) s.photo.imagePath,
  ];
  for (final p in images) {
    if (p != null && !(p as String).startsWith('asset:assets/')) {
      throw FormatException('image is not a bundled asset: $p');
    }
  }
}

/// Approved packs of [level] whose bundledId is not in [copiedBundledIds].
List<Pack> availableBundled(
  Iterable<String> packJsons,
  Iterable<String?> copiedBundledIds, {
  required String level,
}) {
  final copied = copiedBundledIds.toSet();
  return [
    for (final s in packJsons)
      if (Pack.parse(s) case final p
          when p.approved && p.level == level && !copied.contains(p.bundledId))
        p,
  ];
}

/// Values for a new `test` row (the caller adds id and createdAt).
Map<String, Object?> copyBundled(Pack p) => {
  'source': 'bundled',
  'bundledId': p.bundledId,
  'level': p.level,
  'specVersion': p.specVersion,
  'status': 'ready',
  'topicsJson': jsonEncode(p.topics),
  'contentJson': jsonEncode(p.content),
};
