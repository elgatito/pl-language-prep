// The oral exam's turn loop: examiner turn -> speech -> candidate turn
// (push-to-talk recording) -> speech-to-text -> next examiner turn. All I/O is
// behind [OralAudio] and [ExaminerCall] so tests drive it with stubs; the
// session is saved after every turn, so a kill loses nothing.

import 'dart:async';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:record/record.dart';

import '../ai/examiner.dart' show TextCall;
import '../ai/llm.dart';
import '../exam/listening_content.dart' show Segment;
import '../exam/oral_content.dart';
import '../exam/oral_session.dart';
import '../speech/listening_audio.dart';
import '../speech/model_download.dart';
import '../speech/models.dart';
import '../speech/openai_stt.dart';
import '../speech/oral_worker.dart';
import '../speech/openai_tts.dart';
import '../storage/providers.dart';
import 'exam_providers.dart';

enum OralStatus {
  idle,
  thinking,
  examinerSpeaking,
  yourTurn,
  recording,
  transcribing,
  error,
}

/// Speech and sound for the oral exam; a fake in tests.
abstract class OralAudio {
  /// Speaks [text] with the examiner voice; completes when it has played.
  Future<void> say(String text);

  /// Starts a 16 kHz mono WAV recording; false when the microphone is denied.
  Future<bool> record(String path);
  Future<void> stopRecording();

  /// Starts playing a recording (review).
  Future<void> play(String path);
  Future<String> transcribe(File wav);

  /// Frees what a session holds (the offline speech worker).
  Future<void> close();
}

typedef ExaminerCall = Future<String> Function(
  OralPhase phase,
  List<OralTurn> turns,
  int secondsLeft,
);

/// The text of a candidate turn nobody could make out.
const unintelligible = '(niewyraźnie)';

class OralRunner extends ChangeNotifier {
  OralRunner({
    required this.session,
    required this.media,
    required this.attemptId,
    required this.audio,
    required this.examiner,
    required this.save,
  });

  final OralSession session;
  final Directory media;
  final String attemptId;
  final OralAudio audio;
  final ExaminerCall examiner;
  final Future<void> Function() save;

  OralStatus status = OralStatus.idle;
  Object? error;
  bool micDenied = false;
  Future<void>? _loop;
  Completer<void>? _turnEnd;
  String? _recorded; // path relative to media
  int _recordedAt = 0;
  bool _disposed = false;

  void _set(OralStatus s) {
    status = s;
    if (!_disposed) notifyListeners();
  }

  /// Runs the loop (again after an error); a no-op while it runs.
  void begin() => _loop ??= _run().whenComplete(() => _loop = null);

  /// The user fixes the set; the preparation starts.
  Future<void> draw(int i) async {
    session.draw(i);
    await save();
    notifyListeners();
  }

  Future<void> endPrep() async {
    if (session.stage != OralStage.prep) return;
    session.advance();
    await save();
    notifyListeners();
    begin();
  }

  /// Once a second: a preparation that ran out starts the exam; a candidate
  /// turn that runs into the deadline ends.
  void tick() {
    if (session.stage == OralStage.prep && session.expired) {
      endPrep();
    } else if (session.expired) {
      if (status == OralStatus.recording) {
        stopSpeaking();
      } else if (status == OralStatus.yourTurn) {
        _finishTurn();
      }
    }
    notifyListeners();
  }

  Future<void> startSpeaking() async {
    if (status != OralStatus.yourTurn) return;
    final rel = p.join(attemptId, 'oral', 'turn_${session.turns.length}.wav');
    _recordedAt = session.secondsIn;
    micDenied = !await audio.record(p.join(media.path, rel));
    if (micDenied) return notifyListeners();
    _recorded = rel;
    _set(OralStatus.recording);
  }

  Future<void> stopSpeaking() async {
    if (status != OralStatus.recording) return;
    await audio.stopRecording();
    _finishTurn();
  }

  void _finishTurn() {
    if (_turnEnd?.isCompleted == false) _turnEnd!.complete();
  }

  Future<void> _run() async {
    error = null;
    try {
      while (!_disposed && session.phase != null) {
        final phase = session.phase!;
        final turns = session.turns;
        final last = turns.isEmpty ? null : turns.last;
        if (last != null &&
            !last.examiner &&
            last.text.isEmpty &&
            last.audio != null) {
          await _transcribe(turns.length - 1); // a recording left over
        } else if (session.expired) {
          await _close(phase);
        } else if (last != null && last.examiner && last.phase == phase) {
          await _candidateTurn(phase);
        } else {
          await _examinerTurn(phase);
        }
      }
      _set(OralStatus.idle);
    } catch (e) {
      error = e;
      _set(OralStatus.error);
    }
  }

  Future<void> _examinerTurn(OralPhase phase) async {
    _set(OralStatus.thinking);
    final secs = session.secondsIn;
    final text = await examiner(
      phase,
      session.turnsOf(phase),
      session.secondsLeft,
    );
    if (_disposed || session.expired) return; // the loop closes the task
    _set(OralStatus.examinerSpeaking);
    await audio.say(text);
    session.add(
      OralTurn(phase: phase, examiner: true, text: text, seconds: secs),
    );
    await save();
  }

  Future<void> _candidateTurn(OralPhase phase) async {
    _recorded = null;
    _turnEnd = Completer();
    _set(OralStatus.yourTurn);
    await _turnEnd!.future;
    if (_disposed || _recorded == null) return;
    session.add(
      OralTurn(
        phase: phase,
        examiner: false,
        text: '',
        seconds: _recordedAt,
        audio: _recorded,
      ),
    );
    await save();
    await _transcribe(session.turns.length - 1);
  }

  Future<void> _transcribe(int i) async {
    _set(OralStatus.transcribing);
    final t = session.turns[i];
    final text = await audio.transcribe(File(p.join(media.path, t.audio!)));
    session.turns[i] = OralTurn(
      phase: t.phase,
      examiner: false,
      text: text.isEmpty ? unintelligible : text,
      seconds: t.seconds,
      audio: t.audio,
    );
    await save();
  }

  Future<void> _close(OralPhase phase) async {
    _set(OralStatus.examinerSpeaking);
    session.add(
      OralTurn(
        phase: phase,
        examiner: true,
        text: closingPhrase,
        seconds: session.minutes[session.stage.name]! * 60,
      ),
    );
    await save();
    try {
      await audio.say(closingPhrase);
    } catch (_) {} // the time is up anyway
    session.advance();
    await save();
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    if (status == OralStatus.recording) audio.stopRecording();
    _finishTurn();
    super.dispose();
  }
}

/// Microphone, player and the profile's speech backend.
class DeviceAudio implements OralAudio {
  DeviceAudio(this._ref);
  final Ref _ref;
  final _rec = AudioRecorder();
  final _player = AudioPlayer();
  Future<OralSpeechWorker>? _worker;

  // One worker per session: the voice and Whisper load once.
  Future<OralSpeechWorker> _offline(Directory models) =>
      _worker ??= OralSpeechWorker.start(sherpaEngines, [
        models.path,
        oralVoiceId,
        oralWhisperId,
      ]);

  @override
  Future<void> close() async {
    final w = _worker;
    _worker = null;
    (await w)?.dispose();
  }

  Future<({String backend, String openAiKey, Directory models})> _cfg() async {
    final prof = (await _ref.read(activeProfileProvider.future))!;
    return (
      backend: prof.speechBackend,
      openAiKey:
          await _ref.read(apiKeyProvider((prof.id, 'openai')).future) ?? '',
      models: Directory(
        p.join(_ref.read(profileStoreProvider).root.path, 'models'),
      ),
    );
  }

  @override
  Future<void> say(String text) async {
    final c = await _cfg();
    final out = File(p.join(Directory.systemTemp.path, 'oral_say.wav'));
    if (c.backend == 'openai') {
      await openAiRenderer(apiKey: c.openAiKey, model: openAiTtsModel)([
        RenderJob([
          Segment(speaker: 'examiner', gender: 'f', text: text),
        ], out.path),
      ]);
    } else {
      await out.writeAsBytes(await (await _offline(c.models)).tts(text));
    }
    final length = decodeWav(await out.readAsBytes()).duration;
    final done = _player.onPlayerComplete.first;
    await _player.play(DeviceFileSource(out.path));
    await done.timeout(length + const Duration(seconds: 2), onTimeout: () {});
  }

  @override
  Future<bool> record(String path) async {
    if (!await _rec.hasPermission()) return false;
    await File(path).parent.create(recursive: true);
    await _rec.start(
      const RecordConfig(
        encoder: AudioEncoder.wav,
        sampleRate: 16000,
        numChannels: 1,
      ),
      path: path,
    );
    return true;
  }

  @override
  Future<void> stopRecording() => _rec.stop();

  @override
  Future<void> play(String path) => _player.play(DeviceFileSource(path));

  @override
  Future<String> transcribe(File wav) async {
    final c = await _cfg();
    return c.backend == 'openai'
        ? openAiTranscribe(apiKey: c.openAiKey, wav: wav)
        : (await _offline(c.models)).stt(wav.path);
  }
}

final oralAudioProvider = Provider<OralAudio>((ref) {
  final a = DeviceAudio(ref);
  ref.onDispose(() {
    a.close();
    a._rec.dispose();
    a._player.dispose();
  });
  return a;
});

/// Examiner replies; overridden in tests.
final examinerTextProvider = Provider<TextCall>((ref) => generateText);

/// Models the offline backend needs for the oral exam that are not installed.
List<SpeechModel> missingOralModels(Directory models) => [
  for (final id in [oralVoiceId, oralWhisperId])
    if (!isModelInstalled(models, modelById(id))) modelById(id),
];
