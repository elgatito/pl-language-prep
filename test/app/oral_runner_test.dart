import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:pl_test_prep/app/oral_runner.dart';
import 'package:pl_test_prep/exam/oral_content.dart';
import 'package:pl_test_prep/exam/oral_session.dart';

import 'oral_fakes.dart';

void main() {
  var now = DateTime.utc(2026, 3, 2, 9);
  late Directory media;
  late OralSession session;
  late FakeOralAudio audio;
  late OralRunner runner;
  final saved = <String>[];
  final asked = <(OralPhase, int, int)>[]; // phase, turns so far, seconds left

  Future<void> until(bool Function() ok) async {
    for (var i = 0; i < 200 && !ok(); i++) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
    expect(ok(), isTrue);
  }

  setUp(() {
    now = DateTime.utc(2026, 3, 2, 9);
    saved.clear();
    asked.clear();
    media = Directory.systemTemp.createTempSync('oral_runner');
    session = OralSession.start(
      () => now,
      minutes: {'prep': 5, 'warmup': 1, 'photo': 5, 'monologue': 5, 'dialogue': 5},
    );
    audio = FakeOralAudio();
    runner = OralRunner(
      session: session,
      media: media,
      attemptId: 'a1',
      audio: audio,
      examiner: (phase, turns, left) async {
        asked.add((phase, turns.length, left));
        return 'Pytanie ${turns.length ~/ 2 + 1}';
      },
      save: () async => saved.add(jsonEncode(session.toJson())),
    );
    addTearDown(runner.dispose);
  });

  Future<void> speak() async {
    await until(() => runner.status == OralStatus.yourTurn);
    await runner.startSpeaking();
    expect(runner.status, OralStatus.recording);
    await runner.stopSpeaking();
  }

  test('examiner, candidate, transcription, next examiner; saved per turn', () async {
    await runner.draw(1);
    await runner.endPrep();
    await speak();
    await until(() => session.turns.length >= 3);
    final t = session.turns;
    expect([t[0].examiner, t[1].examiner, t[2].examiner], [true, false, true]);
    expect(t[0].text, 'Pytanie 1');
    expect(t[1].text, 'odpowiedź 0');
    expect(t[1].audio, p.join('a1', 'oral', 'turn_1.wav'));
    expect(File(p.join(media.path, t[1].audio!)).existsSync(), isTrue);
    expect(audio.said, ['Pytanie 1', 'Pytanie 2']);
    // The recording is in the store before its transcript.
    final withEmptyText = saved.where(
      (s) => (jsonDecode(s)['turns'] as List).any(
        (t) => t['examiner'] == false && t['text'] == '',
      ),
    );
    expect(withEmptyText, isNotEmpty);
    expect(jsonDecode(saved.last)['turns'], hasLength(3));
    expect(asked.first, (OralPhase.warmup, 0, 60));
  });

  test('live system transcript is the turn text; Whisper is not used', () async {
    audio.live = ['to jest na żywo'];
    audio.failTranscribe = true; // would throw if Whisper ran
    await runner.draw(1);
    await runner.endPrep();
    await speak();
    await until(() => session.turns.length >= 3);
    expect(session.turns[1].text, 'to jest na żywo');
    expect(session.turns[1].audio, isNull);
    expect(runner.status, isNot(OralStatus.error));
  });

  test('live failure with a WAV falls back to Whisper', () async {
    audio
      ..live = [null]
      ..alsoRecord = true;
    await runner.draw(1);
    await runner.endPrep();
    await speak();
    await until(() => session.turns.length >= 3);
    expect(session.turns[1].text, 'odpowiedź 0');
    expect(session.turns[1].audio, isNotNull);
  });

  test('live failure without a WAV asks to repeat, then takes the retry', () async {
    audio.live = [null, 'drugi raz'];
    await runner.draw(1);
    await runner.endPrep();
    await speak();
    await until(() => runner.repeatNeeded);
    expect(session.turns.where((t) => !t.examiner), isEmpty);
    expect(runner.status, OralStatus.yourTurn);
    await runner.startSpeaking();
    expect(runner.repeatNeeded, isFalse);
    await runner.stopSpeaking();
    await until(() => session.turns.length >= 3);
    expect(session.turns[1].text, 'drugi raz');
  });

  test('the examiner closes at the deadline and the next phase starts', () async {
    await runner.draw(0);
    await runner.endPrep();
    await until(() => runner.status == OralStatus.yourTurn);
    now = now.add(const Duration(seconds: 61));
    runner.tick();
    await until(() => session.phase == OralPhase.photo);
    final warm = session.turnsOf(OralPhase.warmup);
    expect(warm.last.text, closingPhrase);
    expect(audio.said, contains(closingPhrase));
    // The new phase opens with its own examiner turn, with the task's time.
    await until(() => asked.any((a) => a.$1 == OralPhase.photo));
    expect(asked.last, (OralPhase.photo, 0, 300));
  });

  test('a recording running into the deadline is kept and transcribed', () async {
    await runner.draw(0);
    await runner.endPrep();
    await until(() => runner.status == OralStatus.yourTurn);
    await runner.startSpeaking();
    now = now.add(const Duration(seconds: 61));
    runner.tick();
    await until(() => session.phase == OralPhase.photo);
    final warm = session.turnsOf(OralPhase.warmup);
    expect(warm.map((t) => t.examiner), [true, false, true]);
    expect(warm[1].text, 'odpowiedź 0');
    expect(warm[2].text, closingPhrase);
  });

  test('a failed transcription keeps the recording and retries it', () async {
    audio.failTranscribe = true;
    await runner.draw(0);
    await runner.endPrep();
    await speak();
    await until(() => runner.status == OralStatus.error);
    expect(session.turns.last.audio, isNotNull);
    expect(session.turns.last.text, '');
    audio.failTranscribe = false;
    runner.begin();
    await until(() => session.turns.length >= 3);
    expect(session.turns[1].text, 'odpowiedź 0');
    expect(asked, hasLength(2), reason: 'no extra examiner call for the retry');
  });

  test('a restart with a recording still to transcribe continues with it', () async {
    await runner.draw(0);
    await runner.endPrep();
    await until(() => runner.status == OralStatus.yourTurn);
    runner.dispose();
    // What the store held when the app was killed during transcription.
    final restored = OralSession.fromJson(
      jsonDecode(saved.last) as Map<String, dynamic>,
      () => now,
    )..add(
        OralTurn(
          phase: OralPhase.warmup,
          examiner: false,
          text: '',
          seconds: 5,
          audio: 'a1/oral/turn_1.wav',
        ),
      );
    await File(p.join(media.path, 'a1/oral/turn_1.wav')).create(recursive: true);
    await File(p.join(media.path, 'a1/oral/turn_1.wav')).writeAsBytes([7]);
    final r2 = OralRunner(
      session: restored,
      media: media,
      attemptId: 'a1',
      audio: audio,
      examiner: (phase, turns, left) async => 'dalej',
      save: () async {},
    )..begin();
    addTearDown(r2.dispose);
    await until(() => restored.turns.length >= 3);
    expect(restored.turns[1].text, 'odpowiedź 7');
  });
}
