import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pl_test_prep/app/model_settings.dart';
import 'package:pl_test_prep/app/oral_runner.dart';
import 'package:pl_test_prep/speech/models.dart';
import 'package:pl_test_prep/storage/database.dart';

ProfileData profile({
  String? tts,
  String? stt,
  String? image,
  String? voice,
  String? whisper,
}) => ProfileData(
  id: 'p',
  name: 'n',
  nativeLang: 'pl',
  targetLevel: 'B1',
  provider: 'claude',
  model: 'm',
  speechBackend: 'offline',
  generatePhotos: false,
  createdAt: DateTime(2026),
  oralExempt: false,
  systemLiveStt: false,
  openaiTtsModel: tts,
  openaiSttModel: stt,
  openaiImageModel: image,
  offlineVoice: voice,
  offlineWhisper: whisper,
);

void main() {
  test('null columns read as the defaults', () {
    final p = profile();
    expect(p.ttsModel, 'gpt-4o-mini-tts');
    expect(p.sttModel, 'gpt-transcribe');
    expect(p.imageModel, 'gpt-image-2.6-flare');
    expect(p.oralVoice, 'vits-piper-pl_PL-gosia-medium-int8');
    expect(p.oralWhisper, 'sherpa-onnx-whisper-base');
    // The defaults exist in the manifest.
    expect(modelById(p.oralVoice).kind, ModelKind.tts);
    expect(modelById(p.oralWhisper).kind, ModelKind.stt);
  });

  test('chosen values win', () {
    final p = profile(
      tts: 'a',
      stt: 'b',
      image: 'c',
      voice: 'vits-piper-pl_PL-darkman-medium-int8',
      whisper: 'sherpa-onnx-whisper-small',
    );
    expect([p.ttsModel, p.sttModel, p.imageModel], ['a', 'b', 'c']);
    expect(p.oralVoice, endsWith('darkman-medium-int8'));
    expect(p.oralWhisper, endsWith('small'));
  });

  test('the oral exam needs the chosen voice and Whisper, not the defaults', () {
    final models = Directory.systemTemp.createTempSync('models');
    addTearDown(() => models.deleteSync(recursive: true));
    final p = profile(whisper: 'sherpa-onnx-whisper-tiny');
    expect([for (final m in missingOralModels(p, models)) m.id], [
      defaultOralVoice,
      'sherpa-onnx-whisper-tiny',
    ]);
  });
}
