// A long-lived isolate for the oral exam's offline speech: the examiner voice
// and Whisper are loaded once per session and serve requests over a SendPort
// (the one-shot functions of offline_speech.dart reload the model per call).

import 'dart:async';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:sherpa_onnx/sherpa_onnx.dart' as sherpa;

import 'listening_audio.dart';
import 'offline_speech.dart';

/// The engines inside the worker; faked in tests.
abstract class SpeechEngines {
  Uint8List tts(String text); // WAV bytes
  String stt(String wavPath);
  void dispose();
}

/// Built once inside the isolate; a top-level function so it can be sent.
typedef EnginesFactory = SpeechEngines Function(Object? arg);

/// [arg] = [modelsDir, voiceId, whisperId]. Models load on first use.
SpeechEngines sherpaEngines(Object? arg) {
  final [dir as String, voice as String, whisper as String] = arg as List;
  sherpa.initBindings();
  return _Sherpa(dir, voice, whisper);
}

class _Sherpa implements SpeechEngines {
  _Sherpa(this.dir, this.voice, this.whisper);
  final String dir, voice, whisper;
  sherpa.OfflineTts? _tts;
  sherpa.OfflineRecognizer? _stt;

  @override
  Uint8List tts(String text) {
    final a = (_tts ??= loadTts(dir, voice)).generate(text: text);
    if (a.samples.isEmpty) throw StateError('TTS produced no audio');
    return encodeWav(
      Clip(
        Int16List.fromList([
          for (final x in a.samples) (x.clamp(-1.0, 1.0) * 32767).round(),
        ]),
        a.sampleRate,
      ),
    );
  }

  @override
  String stt(String wavPath) =>
      recognize(_stt ??= loadRecognizer(dir, whisper), wavPath);

  @override
  void dispose() {
    _tts?.free();
    _stt?.free();
  }
}

void _entry(List<Object?> init) {
  final out = init[0] as SendPort;
  final engines = (init[1] as EnginesFactory)(init[2]);
  final inbox = ReceivePort();
  out.send(inbox.sendPort);
  inbox.listen((m) {
    if (m == null) {
      engines.dispose();
      inbox.close();
      return;
    }
    final [id, kind, payload] = m as List;
    try {
      out.send([
        id,
        kind == 'tts'
            ? engines.tts(payload as String)
            : engines.stt(payload as String),
        null,
      ]);
    } catch (e) {
      out.send([id, null, '$e']);
    }
  });
}

class OralSpeechWorker {
  OralSpeechWorker._(this._replies) {
    _replies.listen((m) {
      if (m is SendPort) return _ready.complete(m);
      final [id, value, error] = m as List;
      final c = _pending.remove(id)!;
      error == null ? c.complete(value) : c.completeError(StateError('$error'));
    });
  }

  final ReceivePort _replies;
  final _ready = Completer<SendPort>();
  final _pending = <int, Completer<Object?>>{};
  var _next = 0;

  static Future<OralSpeechWorker> start(
    EnginesFactory factory,
    Object? arg,
  ) async {
    final w = OralSpeechWorker._(ReceivePort());
    await Isolate.spawn(_entry, [w._replies.sendPort, factory, arg]);
    await w._ready.future;
    return w;
  }

  Future<T> _ask<T>(String kind, String payload) async {
    final c = Completer<Object?>();
    _pending[_next] = c;
    (await _ready.future).send([_next++, kind, payload]);
    return await c.future as T;
  }

  Future<Uint8List> tts(String text) => _ask('tts', text);
  Future<String> stt(String wavPath) => _ask('stt', wavPath);

  void dispose() {
    _ready.future.then(
      (to) => to.send(null),
    ); // the isolate ends with its inbox
    _replies.close();
  }
}
