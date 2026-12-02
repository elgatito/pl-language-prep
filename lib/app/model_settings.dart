import '../ai/model_catalog.dart';
import '../storage/database.dart';

// A profile column left null means these defaults, taken from the catalog's
// recommendations. OpenAI shuts down gpt-4o-mini-tts on 2027-01-06 and has no
// successor on /v1/audio/speech yet.
final defaultTtsModel = recommendedFor('openai', ModelPurpose.tts)!.id;
final defaultSttModel = recommendedFor('openai', ModelPurpose.stt)!.id;
final defaultImageModel = recommendedFor('openai', ModelPurpose.image)!.id;
const defaultOralVoice = 'vits-piper-pl_PL-gosia-medium-int8';
const defaultOralWhisper = 'sherpa-onnx-whisper-base';

extension ModelSettings on ProfileData {
  String get ttsModel => openaiTtsModel ?? defaultTtsModel;
  String get sttModel => openaiSttModel ?? defaultSttModel;
  String get imageModel => openaiImageModel ?? defaultImageModel;
  String get oralVoice => offlineVoice ?? defaultOralVoice;
  String get oralWhisper => offlineWhisper ?? defaultOralWhisper;
}
