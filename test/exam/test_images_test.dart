import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pl_test_prep/ai/photo_pack.dart';
import 'package:pl_test_prep/exam/spec.dart';
import 'package:pl_test_prep/exam/test_images.dart';
import 'package:pl_test_prep/storage/database.dart';

import '../ai/oral_test.dart' show validOral;

void main() {
  final spec = ExamSpec.fromJson(
    jsonDecode(File('assets/specs/b1.json').readAsStringSync()) as Json,
  );
  final pack = parsePhotoPack(File('assets/photos/photos.json').readAsStringSync());
  late ProfileDatabase db;
  late Directory media;

  Future<void> insert(String id, Json content) => db
      .into(db.test)
      .insert(
        TestCompanion.insert(
          id: id,
          source: 'generated',
          level: 'B1',
          specVersion: 1,
          createdAt: DateTime(2026),
          status: 'ready',
          topicsJson: '[]',
          contentJson: jsonEncode(content),
        ),
      );

  Future<Json> content(String id) async => jsonDecode(
    (await (db.select(db.test)..where((t) => t.id.equals(id))).getSingle())
        .contentJson,
  ) as Json;

  setUp(() {
    db = ProfileDatabase.forTesting(NativeDatabase.memory());
    media = Directory.systemTemp.createTempSync('images');
  });
  tearDown(() => db.close());

  Json listeningImages() => {
    'id': 'listening',
    'tasks': [
      {
        'imageSpecs': ['a', 'b'],
        'imagePaths': [null, null],
      },
    ],
  };

  test('generated photos win; a failed one falls back to the pack', () async {
    await insert('t', {
      'modules': [listeningImages()],
      'oral': validOral(),
      'writing': [
        {
          'a': {'photoSpec': ''},
          'b': {'photoSpec': 'Rodzina na statku'},
        },
      ],
    });
    final asked = <String>[];
    await prepareTestImages(
      db,
      't',
      spec: spec,
      media: media,
      pack: pack,
      random: Random(1),
      make: (description, path) async {
        asked.add(path.split('/').last);
        if (path.endsWith('set_2.jpg')) return null; // the vision check failed
        await File(path).writeAsBytes([1]);
        return path;
      },
    );
    final j = await content('t');
    final sets = j['oral']['sets'] as List;
    expect(sets[0]['photo']['imagePath'], 't/oral/set_1.jpg');
    expect(sets[0]['photo']['sceneSpec']['people'], isNotEmpty);
    expect(File('${media.path}/t/oral/set_1.jpg').existsSync(), isTrue);
    // The pack photo replaces the scene by its own description.
    final fallback = sets[1]['photo'];
    expect(fallback['imagePath'], startsWith(packPrefix));
    final used = pack.firstWhere(
      (p) => fallback['imagePath'] == '$packPrefix${p.file}',
    );
    expect(fallback['sceneSpec']['description'], used.sceneSpec);
    expect(fallback['sceneSpec']['people'], isEmpty);
    expect(j['modules'][0]['tasks'][0]['imagePaths'], [
      't/listening/img_t1_1.jpg',
      't/listening/img_t1_2.jpg',
    ]);
    expect(j['writing'][0]['b']['photoPath'], 't/writing/photo_1.jpg');
  });

  test('without generation: pack photos by topic, avoiding earlier tests, '
      'placeholders elsewhere', () async {
    // The first photo of set 1's topic (index 0 -> block 1) is already used.
    final topic1 = pack.where((p) => p.topics.contains(1)).toList();
    expect(topic1.length, greaterThan(1));
    final old = validOral();
    ((old['sets'] as List)[0]['photo'] as Json)['imagePath'] =
        '$packPrefix${topic1.first.file}';
    await insert('old', {'modules': [], 'oral': old});
    await insert('t', {
      'modules': [listeningImages()],
      'oral': validOral(),
    });
    for (var seed = 0; seed < 10; seed++) {
      await (db.update(db.test)..where((t) => t.id.equals('t'))).write(
        TestCompanion.insert(
          id: 't',
          source: 'generated',
          level: 'B1',
          specVersion: 1,
          createdAt: DateTime(2026),
          status: 'ready',
          topicsJson: '[]',
          contentJson: jsonEncode({
            'modules': [listeningImages()],
            'oral': validOral(),
          }),
        ),
      );
      await prepareTestImages(
        db,
        't',
        spec: spec,
        media: media,
        pack: pack,
        random: Random(seed),
      );
      final sets = (await content('t'))['oral']['sets'] as List;
      final files = [for (final s in sets) s['photo']['imagePath'] as String];
      expect(files, everyElement(startsWith(packPrefix)));
      expect(files[0], isNot('$packPrefix${topic1.first.file}'));
      expect(files.toSet(), hasLength(3), reason: 'no photo twice in a test');
    }
    final j = await content('t');
    expect(j['modules'][0]['tasks'][0]['imagePaths'], [null, null]);
  });
}
