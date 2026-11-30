// OpenAI text-to-speech as a listening renderer. Checked 2026 against
// developers.openai.com (create speech): POST /v1/audio/speech, JSON body
// model + input (<= 4096 chars) + voice + response_format (wav), models
// tts-1, tts-1-hd, gpt-4o-mini-tts, voices alloy ash ballad coral echo fable
// onyx nova sage shimmer verse marin cedar. The page does not state the WAV
// sample rate, so it is read from the header (joinClips fails on mixed rates).

import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import 'listening_audio.dart';

const openAiVoices = <String, List<Voice>>{
  'f': [Voice('nova'), Voice('shimmer')],
  'm': [Voice('onyx'), Voice('echo')],
};

/// Failures carry the status only, never the request, so the key cannot leak.
class OpenAiTtsException implements Exception {
  OpenAiTtsException(this.message);
  final String message;

  @override
  String toString() => 'OpenAiTtsException: $message';
}

Renderer openAiRenderer({
  required String apiKey,
  required String model,
  http.Client? client,
}) => (jobs) async {
  final c = client ?? http.Client();
  try {
    Future<Clip> synth(String text, Voice v) async {
      if (text.length > 4096) throw OpenAiTtsException('segment too long');
      final r = await c.post(
        Uri.parse('https://api.openai.com/v1/audio/speech'),
        headers: {
          'Authorization': 'Bearer $apiKey',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'model': model,
          'input': text,
          'voice': v.id,
          'response_format': 'wav',
        }),
      );
      if (r.statusCode != 200) {
        throw OpenAiTtsException('HTTP ${r.statusCode}');
      }
      return decodeWav(Uint8List.fromList(r.bodyBytes));
    }

    for (final j in jobs) {
      await writeWav(
        j.outPath,
        await renderRecording(j.segments, openAiVoices, synth),
      );
    }
  } finally {
    if (client == null) c.close();
  }
};
