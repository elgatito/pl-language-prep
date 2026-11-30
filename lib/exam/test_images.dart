// Fills a stored test's pictures: the oral photos (generated, else a pack
// photo), the listening illustrations and the writing photo (generated only;
// without generation they keep their text placeholders).

import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:drift/drift.dart';
import 'package:path/path.dart' as p;

import '../ai/photo_pack.dart';
import '../storage/database.dart';
import 'spec.dart';

/// The image model of GPT Image generation.
// shortcut: fixed model; it should become a setting.
const imageModel = 'gpt-image-1-mini';

const packPrefix = 'asset:assets/photos/';

/// Generates the picture for [description] into the absolute [path] (with the
/// vision check); null when it failed.
typedef MakeImage = Future<String?> Function(String description, String path);

/// A scene spec for a pack photo: only its description is known.
Json packScene(String description) => {
  'place': '',
  'people': [],
  for (final k in [
    'foreground',
    'background',
    'leftRight',
    'colours',
    'weather',
    'season',
    'timeOfDay',
    'mood',
  ])
    k: '',
  'actions': [],
  'before': '',
  'after': '',
  'description': description,
};

/// Pack photo ids the profile's other tests already used.
Set<String> usedPackPhotos(Iterable<String> contentJsons) => {
  for (final c in contentJsons)
    for (final s in (jsonDecode(c) as Json)['oral']?['sets'] ?? const [])
      if (s['photo']['imagePath'] case final String path)
        if (path.startsWith(packPrefix)) p.basenameWithoutExtension(path),
};

Future<void> prepareTestImages(
  ProfileDatabase db,
  String testId, {
  required ExamSpec spec,
  required Directory media,
  required List<PackPhoto> pack,
  required Random random,
  MakeImage? make,
}) async {
  final rows = await db.select(db.test).get();
  // Pack file names are ids plus extension; ids are what the pack lists.
  final avoid = usedPackPhotos([
    for (final r in rows)
      if (r.id != testId) r.contentJson,
  ]);

  // Field-scoped read-modify-write in a transaction: other jobs (audio
  // rendering) may change the same row meanwhile.
  Future<void> patch(void Function(Json json) change) =>
      db.transaction(() async {
        final row = await (db.select(
          db.test,
        )..where((t) => t.id.equals(testId))).getSingle();
        final json = jsonDecode(row.contentJson) as Json;
        change(json);
        await (db.update(db.test)..where((t) => t.id.equals(testId))).write(
          TestCompanion(contentJson: Value(jsonEncode(json))),
        );
      });

  Future<String?> generate(String description, String rel) async {
    if (make == null) return null;
    await File(p.join(media.path, rel)).parent.create(recursive: true);
    try {
      return await make(description, p.join(media.path, rel)) == null
          ? null
          : rel;
    } catch (_) {
      return null; // key, network, vision: the caller falls back
    }
  }

  final json = jsonDecode(
    (await (db.select(
      db.test,
    )..where((t) => t.id.equals(testId))).getSingle()).contentJson,
  ) as Json;

  final sets = (json['oral']?['sets'] as List?) ?? const [];
  for (final (i, s) in sets.indexed) {
    if (s['photo']['imagePath'] != null) continue;
    final desc = s['photo']['sceneSpec']['description'] as String;
    final rel = '$testId/oral/set_${i + 1}.jpg';
    final made = await generate(desc, rel);
    final topic = spec.topics.indexOf(s['topic'] as String) + 1;
    final photo = made == null
        ? pickPackPhoto(pack, topic, avoid, random)
        : null;
    if (photo != null) avoid.add(photo.id);
    await patch((j) {
      final ph = j['oral']['sets'][i]['photo'] as Json;
      if (photo == null) {
        ph['imagePath'] = made;
      } else {
        ph['imagePath'] = '$packPrefix${photo.file}';
        ph['sceneSpec'] = packScene(photo.sceneSpec);
      }
    });
  }

  for (final (n, m) in ((json['modules'] as List?) ?? const []).indexed) {
    if (m['id'] != 'listening') continue;
    for (final (t, task) in (m['tasks'] as List).indexed) {
      for (final (i, scene) in (task['imageSpecs'] as List).indexed) {
        if (task['imagePaths'][i] != null) continue;
        final rel = '$testId/listening/img_t${t + 1}_${i + 1}.jpg';
        final made = await generate(scene as String, rel);
        if (made != null) {
          await patch(
            (j) => j['modules'][n]['tasks'][t]['imagePaths'][i] = made,
          );
        }
      }
    }
  }

  for (final (i, s) in ((json['writing'] as List?) ?? const []).indexed) {
    final b = s['b'] as Json;
    final scene = b['photoSpec'] as String?;
    if (scene == null || scene.isEmpty || b['photoPath'] != null) continue;
    final made = await generate(scene, '$testId/writing/photo_${i + 1}.jpg');
    if (made != null) {
      await patch((j) => j['writing'][i]['b']['photoPath'] = made);
    }
  }
}
