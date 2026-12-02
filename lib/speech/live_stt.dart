// Live transcription of a candidate turn by Android's own SpeechRecognizer
// (PLAN phase 1 fallback: "use the platform SpeechRecognizer for live turns").
// The recognizer lives in MainActivity.kt behind one MethodChannel; no plugin
// (the speech_to_text package was rejected: it drags an unverifiable Windows
// native plugin in and forces partial results; this is ~90 lines of Kotlin).

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

const liveSttChannel = MethodChannel('pl.prep/live_stt');

/// Whether this platform has the system recognizer (hides the setting
/// elsewhere); overridden in tests and screenshots.
final systemSttSupportedProvider = Provider<bool>((_) => Platform.isAndroid);

/// What the platform side offers. Errors are [PlatformException]s whose code
/// is one of: no_match, speech_timeout, network, busy, audio, permission,
/// language, unavailable, cancelled, or error_N.
abstract class SystemRecognizer {
  Future<bool> get available;

  /// Listens until the recognizer ends the utterance or [stop] is called;
  /// completes with the best transcript ('' if none).
  Future<String> listen();

  /// Ends the utterance now; [listen] then completes with what was heard.
  Future<void> stop();
  Future<void> cancel();
}

class ChannelRecognizer implements SystemRecognizer {
  ChannelRecognizer([MethodChannel? channel]) : _ch = channel ?? liveSttChannel;
  final MethodChannel _ch;

  @override
  Future<bool> get available async =>
      await _ch.invokeMethod<bool>('available') ?? false;

  // Polish, on-device when a pack is installed; partial results stay off.
  @override
  Future<String> listen() async =>
      await _ch.invokeMethod<String>('listen', {
        'locale': 'pl-PL',
        'preferOffline': true,
      }) ??
      '';

  @override
  Future<void> stop() => _ch.invokeMethod<void>('stop');

  @override
  Future<void> cancel() => _ch.invokeMethod<void>('cancel');
}

/// Engine choice: the system recognizer only when the profile asks for it, the
/// platform has it and it is installed/enabled; otherwise Whisper on a WAV.
Future<bool> useSystemStt({
  required bool selected,
  required bool supported,
  required SystemRecognizer recognizer,
}) async => selected && supported && await recognizer.available;

/// One candidate turn. The system recognizer ends an utterance at the first
/// pause, so while the user has not pressed "done" a silent end listens again
/// and the pieces are joined.
class LiveTurn {
  LiveTurn.start(this._r) {
    result = _run();
  }
  final SystemRecognizer _r;
  bool _stopped = false;

  /// The transcript, or null when the recognizer failed or heard nothing
  /// (the caller falls back to Whisper on a WAV, or asks to repeat).
  late final Future<String?> result;

  Future<String?> _run() async {
    final parts = <String>[];
    while (true) {
      try {
        final t = (await _r.listen()).trim();
        if (t.isNotEmpty) parts.add(t);
      } on PlatformException catch (e) {
        // Silence is not a failure; anything else ends the turn with what
        // there is.
        if (e.code != 'no_match' && e.code != 'speech_timeout') break;
      }
      if (_stopped) break;
    }
    return parts.isEmpty ? null : parts.join(' ');
  }

  Future<String?> stop() async {
    _stopped = true;
    try {
      await _r.stop();
    } on PlatformException {
      // nothing was listening
    }
    return result;
  }

  Future<void> cancel() async {
    _stopped = true;
    try {
      await _r.cancel();
    } on PlatformException {
      // nothing was listening
    }
  }
}
