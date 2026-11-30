enum ModelKind { tts, stt }

class SpeechModel {
  const SpeechModel({
    required this.id,
    required this.kind,
    required this.label,
    required this.url,
    required this.sha256,
    required this.size,
    required this.license,
    this.keep,
  });

  /// Archive name without `.tar.bz2`; also the folder name under `models/`.
  final String id;
  final ModelKind kind;
  final String label;
  final String url;
  final String sha256;
  final int size;
  final String license;

  /// Only archive files ending in one of these are extracted; null = all.
  final List<String>? keep;
}

const _tts =
    'https://github.com/k2-fsa/sherpa-onnx/releases/download/tts-models';
const _asr =
    'https://github.com/k2-fsa/sherpa-onnx/releases/download/asr-models';

// Voice licences: the Piper model cards (rhasspy/piper-voices) list the
// dataset licence, CC0. Whisper weights are MIT (openai/whisper).
// The Whisper archives carry fp32 and int8 files; only the int8 ones are kept.
const _whisperKeep = ['-encoder.int8.onnx', '-decoder.int8.onnx', 'tokens.txt'];

const speechModels = <SpeechModel>[
  SpeechModel(
    id: 'vits-piper-pl_PL-gosia-medium-int8',
    kind: ModelKind.tts,
    label: 'Gosia (female)',
    url: '$_tts/vits-piper-pl_PL-gosia-medium-int8.tar.bz2',
    sha256: '72acac4c4b031725c41a61b3af0314a3d30e1ec2cd83ee410ea5f9e6d2d9d4fb',
    size: 21109262,
    license: 'CC0',
  ),
  SpeechModel(
    id: 'vits-piper-pl_PL-darkman-medium-int8',
    kind: ModelKind.tts,
    label: 'Darkman (male)',
    url: '$_tts/vits-piper-pl_PL-darkman-medium-int8.tar.bz2',
    sha256: '0ec47b7d591e48913da887ea7e81287f4ef621d9c5aa1848700d2d736ed3f99c',
    size: 21078264,
    license: 'CC0',
  ),
  SpeechModel(
    id: 'sherpa-onnx-whisper-tiny',
    kind: ModelKind.stt,
    label: 'Whisper tiny',
    url: '$_asr/sherpa-onnx-whisper-tiny.tar.bz2',
    sha256: 'c46116994e539aa165266d96b325252728429c12535eb9d8b6a2b10f129e66b1',
    size: 116204861,
    license: 'MIT',
    keep: _whisperKeep,
  ),
  SpeechModel(
    id: 'sherpa-onnx-whisper-base',
    kind: ModelKind.stt,
    label: 'Whisper base',
    url: '$_asr/sherpa-onnx-whisper-base.tar.bz2',
    sha256: '911b2083efd7c0dca2ac3b358b75222660dc09fb716d64fbfc417ba6c99ff3de',
    size: 207557382,
    license: 'MIT',
    keep: _whisperKeep,
  ),
  SpeechModel(
    id: 'sherpa-onnx-whisper-small',
    kind: ModelKind.stt,
    label: 'Whisper small',
    url: '$_asr/sherpa-onnx-whisper-small.tar.bz2',
    sha256: '486a46afbb7ba798507190ffe02fea2dd726049af212e774537efac6afb210a6',
    size: 639387718,
    license: 'MIT',
    keep: _whisperKeep,
  ),
];

SpeechModel modelById(String id) => speechModels.firstWhere((m) => m.id == id);

// shortcut: fixed models for the oral exam; both should become settings.
const oralVoiceId = 'vits-piper-pl_PL-gosia-medium-int8';
const oralWhisperId = 'sherpa-onnx-whisper-base';
