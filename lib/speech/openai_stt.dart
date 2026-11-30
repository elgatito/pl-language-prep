// OpenAI speech-to-text. Checked 2026 against developers.openai.com (create
// transcription): POST /v1/audio/transcriptions, multipart/form-data with
// file (wav among flac mp3 mp4 mpeg mpga m4a ogg wav webm) + model +
// optional language (ISO-639-1) + response_format (json default -> {"text"}).
// Models: whisper-1, gpt-transcribe, gpt-4o-transcribe, gpt-4o-mini-transcribe.
// The page states no file size limit.

import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

// shortcut: fixed model; it should become a setting, like the TTS model.
const openAiSttModel = 'gpt-4o-mini-transcribe';

/// Failures carry the status only, never the request, so the key cannot leak.
class OpenAiSttException implements Exception {
  OpenAiSttException(this.message);
  final String message;

  @override
  String toString() => 'OpenAiSttException: $message';
}

Future<String> openAiTranscribe({
  required String apiKey,
  required File wav,
  String model = openAiSttModel,
  http.Client? client,
}) async {
  final c = client ?? http.Client();
  try {
    final req =
        http.MultipartRequest(
            'POST',
            Uri.parse('https://api.openai.com/v1/audio/transcriptions'),
          )
          ..headers['Authorization'] = 'Bearer $apiKey'
          ..fields['model'] = model
          ..fields['language'] = 'pl'
          ..fields['response_format'] = 'json'
          ..files.add(
            http.MultipartFile.fromBytes(
              'file',
              await wav.readAsBytes(),
              filename: 'turn.wav',
            ),
          );
    final r = await http.Response.fromStream(await c.send(req));
    if (r.statusCode != 200) throw OpenAiSttException('HTTP ${r.statusCode}');
    return ((jsonDecode(utf8.decode(r.bodyBytes)) as Map)['text'] as String)
        .trim();
  } finally {
    if (client == null) c.close();
  }
}
