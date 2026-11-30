import 'dart:io';
import 'dart:isolate';

import 'package:path/path.dart' as p;
import 'package:sherpa_onnx/sherpa_onnx.dart' as sherpa;

// Both calls run in a short-lived isolate (inference blocks for seconds) and
// reload the model each time. shortcut: a long-lived worker with a cached
// model is needed for the examiner loop, once the spike shows what is slow.

String _file(String dir, bool Function(String) match) => p.join(
  dir,
  Directory(dir).listSync().map((e) => p.basename(e.path)).firstWhere(match),
);

/// Loads the TTS engine of installed voice [voiceId]; the caller frees it.
sherpa.OfflineTts loadTts(String modelsDir, String voiceId) {
  final dir = p.join(modelsDir, voiceId);
  return sherpa.OfflineTts(
    sherpa.OfflineTtsConfig(
      model: sherpa.OfflineTtsModelConfig(
        vits: sherpa.OfflineTtsVitsModelConfig(
          model: _file(dir, (f) => f.endsWith('.onnx')),
          tokens: p.join(dir, 'tokens.txt'),
          dataDir: p.join(dir, 'espeak-ng-data'),
        ),
        numThreads: 2,
        debug: false,
      ),
    ),
  );
}

/// Synthesizes Polish [text] with the installed voice [voiceId] into [out] (WAV).
Future<File> tts(
  Directory modelsDir,
  String text,
  String voiceId,
  File out,
) async {
  final path = modelsDir.path;
  await Isolate.run(() {
    sherpa.initBindings();
    final engine = loadTts(path, voiceId);
    try {
      final audio = engine.generate(text: text);
      if (audio.samples.isEmpty ||
          !sherpa.writeWave(
            filename: out.path,
            samples: audio.samples,
            sampleRate: audio.sampleRate,
          )) {
        throw StateError('TTS produced no audio');
      }
    } finally {
      engine.free();
    }
  });
  return out;
}

/// Transcribes a WAV with the installed Whisper model [whisperId], as Polish.
Future<String> stt(Directory modelsDir, File wav, String whisperId) {
  final dir = p.join(modelsDir.path, whisperId);
  return Isolate.run(() {
    sherpa.initBindings();
    final recognizer = sherpa.OfflineRecognizer(
      sherpa.OfflineRecognizerConfig(
        model: sherpa.OfflineModelConfig(
          whisper: sherpa.OfflineWhisperModelConfig(
            encoder: _file(dir, (f) => f.endsWith('-encoder.int8.onnx')),
            decoder: _file(dir, (f) => f.endsWith('-decoder.int8.onnx')),
            language: 'pl',
            task: 'transcribe',
          ),
          tokens: _file(dir, (f) => f.endsWith('-tokens.txt')),
          numThreads: 2,
          debug: false,
        ),
      ),
    );
    final stream = recognizer.createStream();
    try {
      final w = sherpa.readWave(wav.path);
      stream.acceptWaveform(samples: w.samples, sampleRate: w.sampleRate);
      recognizer.decode(stream);
      return recognizer.getResult(stream).text.trim();
    } finally {
      stream.free();
      recognizer.free();
    }
  });
}
