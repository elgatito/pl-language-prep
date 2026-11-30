import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pl_test_prep/exam/listening_content.dart';
import 'package:pl_test_prep/speech/listening_audio.dart';
import 'package:pl_test_prep/storage/database.dart';

Segment seg(String speaker, String gender, [String text = 'abc']) =>
    Segment(speaker: speaker, gender: gender, text: text);

Clip clip(int n, {int rate = 1000, int v = 1}) =>
    Clip(Int16List.fromList(List.filled(n, v)), rate);

void main() {
  test('voices are assigned by gender; same-gender extras change speed', () {
    final v = assignVoices([
      seg('a', 'f'),
      seg('b', 'm'),
      seg('c', 'f'),
      seg('b', 'm'),
    ], offlineVoices);
    expect(v['a']!.id, contains('gosia'));
    expect(v['b']!.id, contains('darkman'));
    expect(v['c']!.id, v['a']!.id);
    expect(v['c']!.speed, isNot(v['a']!.speed));
    expect(v.length, 3);
  });

  test('WAV header and round trip', () {
    final bytes = encodeWav(clip(10, rate: 22050, v: -5));
    final b = ByteData.sublistView(bytes);
    expect(String.fromCharCodes(bytes.sublist(0, 4)), 'RIFF');
    expect(String.fromCharCodes(bytes.sublist(36, 40)), 'data');
    expect(bytes.length, 44 + 20);
    expect(b.getUint32(4, Endian.little), bytes.length - 8);
    expect(b.getUint32(24, Endian.little), 22050);
    final back = decodeWav(bytes);
    expect(back.rate, 22050);
    expect(back.samples, List.filled(10, -5));
  });

  test('decodeWav takes a placeholder data size and rejects stereo', () {
    final bytes = encodeWav(clip(4));
    ByteData.sublistView(bytes).setUint32(40, 0xFFFFFFFF, Endian.little);
    expect(decodeWav(bytes).samples.length, 4);
    ByteData.sublistView(bytes).setUint16(22, 2, Endian.little);
    expect(() => decodeWav(bytes), throwsFormatException);
  });

  test('joinClips inserts silence between clips only', () {
    final j = joinClips([clip(100), clip(50, v: 2)], [400]);
    expect(j.samples.length, 100 + 400 + 50); // 400 ms at 1 kHz
    expect(j.samples[99], 1);
    expect(j.samples[100], 0);
    expect(j.samples[499], 0);
    expect(j.samples[500], 2);
    expect(j.duration, const Duration(milliseconds: 550));
  });

  test('joinClips fails on different sample rates', () {
    expect(
      () => joinClips([clip(1), clip(1, rate: 2000)], [0]),
      throwsStateError,
    );
  });

  test(
    'renderRecording: default gap, explicit pause, voice per speaker',
    () async {
      final used = <String>[];
      final wav = await renderRecording(
        [
          Segment(speaker: 'a', gender: 'f', text: 'x', pauseAfterMs: 1000),
          seg('b', 'm', 'y'),
          seg('a', 'f', 'z'),
        ],
        offlineVoices,
        (text, v) {
          used.add('$text:${v.id.contains('gosia') ? 'f' : 'm'}');
          return clip(100);
        },
      );
      expect(used, ['x:f', 'y:m', 'z:f']);
      expect(decodeWav(wav).samples.length, 300 + 1000 + 400);
    },
  );

  group('storage', () {
    late Directory tmp;
    setUp(() => tmp = Directory.systemTemp.createTempSync('listening'));
    tearDown(() => tmp.deleteSync(recursive: true));

    ListeningContent content() => ListeningContent([
      ListeningTask(
        type: 'true_false',
        instruction: 'i',
        plays: 2,
        recording: Recording([seg('a', 'f')]),
        box: [],
        imageSpecs: [],
        example: ListeningItem(
          prompt: 'p',
          options: [],
          answers: ['TAK'],
          recording: Recording([]),
        ),
        items: [
          ListeningItem(
            prompt: 'p',
            options: [],
            answers: ['NIE'],
            recording: Recording([]),
          ),
        ],
      ),
    ]);

    Future<void> fake(List<RenderJob> jobs) async {
      for (final j in jobs) {
        await writeWav(j.outPath, encodeWav(clip(10)));
      }
    }

    test('renderListening renders only recordings with segments', () async {
      final c = content();
      await renderListening(c, mediaDir: tmp, testId: 'T', render: fake);
      expect(c.tasks[0].recording.path, 'T/listening/t1_main.wav');
      expect(c.tasks[0].items[0].recording.path, isNull);
      expect(File('${tmp.path}/T/listening/t1_main.wav').existsSync(), true);
    });

    test('renderTestListening saves paths into contentJson', () async {
      final db = ProfileDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      await db
          .into(db.test)
          .insert(
            TestCompanion.insert(
              id: 'T',
              source: 'generated',
              level: 'B1',
              specVersion: 1,
              createdAt: DateTime(2026),
              status: 'ready',
              topicsJson: '[]',
              contentJson: jsonEncode({
                'modules': [
                  content().toJson(),
                  {'id': 'reading', 'tasks': []},
                ],
              }),
            ),
          );
      await renderTestListening(db, 'T', mediaDir: tmp, render: fake);
      final row = await db.select(db.test).getSingle();
      final mods = (jsonDecode(row.contentJson) as Map)['modules'] as List;
      final back = ListeningContent.fromJson(mods[0] as Map<String, dynamic>);
      expect(back.tasks[0].recording.path, 'T/listening/t1_main.wav');
      expect(mods[1]['id'], 'reading');
    });
  });
}
