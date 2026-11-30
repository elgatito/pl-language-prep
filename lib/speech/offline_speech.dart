import 'dart:io';
import 'dart:isolate';

import 'package:path/path.dart' as p;
import 'package:sherpa_onnx/sherpa_onnx.dart' as sherpa;

// Both calls run in a short-lived isolate (inference blocks for seconds) and
// reload the model each time; the oral exam uses oral_worker.dart instead.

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

/// Loads the Whisper recognizer of installed model [whisperId], as Polish;
/// the caller frees it.
sherpa.OfflineRecognizer loadRecognizer(String modelsDir, String whisperId) {
  final dir = p.join(modelsDir, whisperId);
  return sherpa.OfflineRecognizer(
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
}

/// Recognizes the WAV at [path] with a loaded [recognizer].
String recognize(sherpa.OfflineRecognizer recognizer, String path) {
  final stream = recognizer.createStream();
  try {
    final w = sherpa.readWave(path);
    stream.acceptWaveform(samples: w.samples, sampleRate: w.sampleRate);
    recognizer.decode(stream);
    return recognizer.getResult(stream).text.trim();
  } finally {
    stream.free();
  }
}

/// Transcribes a WAV with the installed Whisper model [whisperId], as Polish.
Future<String> stt(Directory modelsDir, File wav, String whisperId) {
  final dir = modelsDir.path;
  return Isolate.run(() {
    sherpa.initBindings();
    final recognizer = loadRecognizer(dir, whisperId);
    try {
      return recognize(recognizer, wav.path);
    } finally {
      recognizer.free();
    }
  });
}
