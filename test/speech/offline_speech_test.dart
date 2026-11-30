import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:pl_test_prep/speech/models.dart';
import 'package:sherpa_onnx/sherpa_onnx.dart' as sherpa;

// Needs the native sherpa-onnx library (LD_LIBRARY_PATH on Linux) and models:
//   SPEECH_MODELS_DIR=<dir with <model id>/ folders> flutter test test/speech
final _dir = Platform.environment['SPEECH_MODELS_DIR'];

const _texts = {
  'short': 'Dzień dobry, jak się Pan czuje?',
  'long':
      'W weekend planuję odwiedzić rodziców, którzy mieszkają pod Krakowem. '
      'Jeśli pogoda będzie dobra, pójdziemy razem na długi spacer w góry. '
      'W niedzielę wieczorem wrócę do domu i przygotuję się do pracy.',
};

int _median(List<int> v) => (v..sort())[v.length ~/ 2];

String _file(String dir, String suffix) => p.join(
  dir,
  Directory(dir)
      .listSync()
      .map((e) => p.basename(e.path))
      .firstWhere((f) => f.endsWith(suffix)),
);

void main() {
  test(
    'warm timings: each voice x each whisper, short and long text',
    () {
      sherpa.initBindings();
      final models = _dir!;
      final out = <String>[];
      void log(String s) {
        out.add(s);
        // ignore: avoid_print
        print(s);
      }

      // voice -> text -> wav
      final wavs = <String, Map<String, File>>{};
      final tmp = Directory.systemTemp.createTempSync('speech');
      for (final v in speechModels.where((m) => m.kind == ModelKind.tts)) {
        final dir = p.join(models, v.id);
        final sw = Stopwatch()..start();
        final engine = sherpa.OfflineTts(
          sherpa.OfflineTtsConfig(
            model: sherpa.OfflineTtsModelConfig(
              vits: sherpa.OfflineTtsVitsModelConfig(
                model: _file(dir, '.onnx'),
                tokens: p.join(dir, 'tokens.txt'),
                dataDir: p.join(dir, 'espeak-ng-data'),
              ),
              numThreads: 2,
              debug: false,
            ),
          ),
        );
        final load = sw.elapsedMilliseconds;
        for (final t in _texts.entries) {
          final ms = <int>[];
          late sherpa.GeneratedAudio audio;
          for (var i = 0; i < 3; i++) {
            sw.reset();
            audio = engine.generate(text: t.value);
            ms.add(sw.elapsedMilliseconds);
          }
          final secs = audio.samples.length / audio.sampleRate;
          final f = File(p.join(tmp.path, '${v.id}-${t.key}.wav'));
          sherpa.writeWave(
            filename: f.path,
            samples: audio.samples,
            sampleRate: audio.sampleRate,
          );
          (wavs[v.id] ??= {})[t.key] = f;
          final warm = _median(ms);
          log(
            'TTS ${v.id} ${t.key}: load ${load}ms, warm ${warm}ms, audio ${secs.toStringAsFixed(1)}s, RTF ${(secs / (warm / 1000)).toStringAsFixed(2)}',
          );
        }
        engine.free();
      }

      for (final w in speechModels.where((m) => m.kind == ModelKind.stt)) {
        final dir = p.join(models, w.id);
        final sw = Stopwatch()..start();
        final rec = sherpa.OfflineRecognizer(
          sherpa.OfflineRecognizerConfig(
            model: sherpa.OfflineModelConfig(
              whisper: sherpa.OfflineWhisperModelConfig(
                encoder: _file(dir, '-encoder.int8.onnx'),
                decoder: _file(dir, '-decoder.int8.onnx'),
                language: 'pl',
                task: 'transcribe',
              ),
              tokens: _file(dir, 'tokens.txt'),
              numThreads: 2,
              debug: false,
            ),
          ),
        );
        final load = sw.elapsedMilliseconds;
        for (final v in wavs.entries) {
          for (final t in v.value.entries) {
            final wave = sherpa.readWave(t.value.path);
            final secs = wave.samples.length / wave.sampleRate;
            final ms = <int>[];
            var text = '';
            for (var i = 0; i < 3; i++) {
              final s = rec.createStream();
              s.acceptWaveform(
                samples: Float32List.fromList(wave.samples),
                sampleRate: wave.sampleRate,
              );
              sw.reset();
              rec.decode(s);
              ms.add(sw.elapsedMilliseconds);
              text = rec.getResult(s).text.trim();
              s.free();
            }
            final warm = _median(ms);
            log(
              'STT ${w.id} <- ${v.key} ${t.key}: load ${load}ms, warm ${warm}ms, audio ${secs.toStringAsFixed(1)}s, RTF ${(secs / (warm / 1000)).toStringAsFixed(2)} -> "$text"',
            );
            expect(text, isNotEmpty);
          }
        }
        rec.free();
      }
      tmp.deleteSync(recursive: true);
    },
    skip: _dir == null ? 'set SPEECH_MODELS_DIR' : false,
    timeout: const Timeout(Duration(minutes: 15)),
  );
}
