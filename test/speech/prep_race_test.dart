import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pl_test_prep/ai/photo_pack.dart';
import 'package:pl_test_prep/app/exam_providers.dart' show serializedPrep;
import 'package:pl_test_prep/exam/spec.dart';
import 'package:pl_test_prep/exam/test_images.dart';
import 'package:pl_test_prep/speech/listening_audio.dart';
import 'package:pl_test_prep/storage/database.dart';

import '../ai/oral_test.dart' show validOral;
import '../exam/fixture.dart';

void main() {
  final spec = ExamSpec.fromJson(
    jsonDecode(File('assets/specs/b1.json').readAsStringSync()) as Json,
  );
  final pack = parsePhotoPack(File('assets/photos/photos.json').readAsStringSync());

  Future<void> run(bool serialized) async {
    final db = ProfileDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final media = Directory.systemTemp.createTempSync('race');
    await insertFixtureTest(
      db,
      listening: fixtureListening(rendered: false),
      oral: validOral(),
    );
    Future<void> audio() => renderTestListening(
      db,
      't1',
      mediaDir: media,
      // A slow renderer: the images are patched while it works.
      render: (jobs) => Future<void>.delayed(const Duration(milliseconds: 150)),
    );
    Future<void> images() => prepareTestImages(
      db,
      't1',
      spec: spec,
      media: media,
      pack: pack,
      random: Random(1),
      make: (d, path) async {
        await File(path).writeAsBytes([1]);
        return path;
      },
    );
    await Future.wait(
      serialized
          ? [serializedPrep('t1', audio), serializedPrep('t1', images)]
          : [audio(), images()],
    );
    final row = await db.select(db.test).getSingle();
    final j = jsonDecode(row.contentJson) as Json;
    final tasks = (j['modules'] as List).firstWhere(
      (m) => m['id'] == 'listening',
    )['tasks'] as List;
    final recs = [
      for (final t in tasks) ...[
        t['recording'],
        t['example']['recording'],
        for (final i in t['items']) i['recording'],
      ],
    ].where((r) => (r['segments'] as List).isNotEmpty);
    expect(recs, isNotEmpty);
    expect(recs.every((r) => r['path'] != null), isTrue, reason: 'audio paths');
    final imgs = [for (final t in tasks) ...t['imagePaths'] as List];
    expect(imgs.where((p) => p != null), isNotEmpty);
    expect(imgs.every((p) => p == null || (p as String).startsWith('t1/')), isTrue);
    expect(
      [for (final s in j['oral']['sets'] as List) s['photo']['imagePath']],
      everyElement(isNotNull),
    );
  }

  test('concurrent audio and image prep both keep their paths', () => run(false));
  test('serialized prep jobs keep both too', () => run(true));
}
