import '../storage/database.dart';

// A profile column left null means these defaults. OpenAI announced the
// shutdown of gpt-4o-mini-tts for 2027-01-06; the user enters its successor
// in Settings > Advanced.
const defaultTtsModel = 'gpt-4o-mini-tts';
const defaultSttModel = 'gpt-4o-mini-transcribe';
const defaultImageModel = 'gpt-image-1-mini';
const defaultOralVoice = 'vits-piper-pl_PL-gosia-medium-int8';
const defaultOralWhisper = 'sherpa-onnx-whisper-base';

extension ModelSettings on ProfileData {
  String get ttsModel => openaiTtsModel ?? defaultTtsModel;
  String get sttModel => openaiSttModel ?? defaultSttModel;
  String get imageModel => openaiImageModel ?? defaultImageModel;
  String get oralVoice => offlineVoice ?? defaultOralVoice;
  String get oralWhisper => offlineWhisper ?? defaultOralWhisper;
}
