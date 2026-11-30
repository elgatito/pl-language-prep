import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import 'llm.dart';

/// Matches [generateJson] so tests can stub the vision call.
typedef JsonGenerator = Future<Map<String, dynamic>> Function({
  required String system,
  required String prompt,
  required String schemaName,
  required Map<String, dynamic> schema,
  List<Attachment> attachments,
});

const imageSizeLandscape = '1536x1024';

String photoPrompt(String sceneDescription) =>
    'A realistic, documentary-style photograph of this everyday scene in '
    'Poland: $sceneDescription\n'
    'Natural light. The people are clearly visible, each with a distinct '
    'appearance, clothing and emotion. Clear foreground and background. '
    'Strictly no text, signs, logos, brands or watermarks anywhere in the '
    'image, and no recognizable real people.';

/// One GPT Image generation (POST /v1/images/generations); returns JPEG bytes.
/// GPT image models always answer with `b64_json`. Failures throw
/// [LlmException]; the key is never part of any message.
Future<Uint8List> generateImage({
  required String apiKey,
  required String model,
  required String prompt,
  String size = imageSizeLandscape,
  http.Client? client,
  Future<void> Function(Duration) delay = Future.delayed,
}) async {
  final body = jsonEncode({
    'model': model,
    'prompt': prompt,
    'n': 1,
    'size': size,
    'output_format': 'jpeg',
    'output_compression': 85,
  });
  final c = client ?? http.Client();
  try {
    for (var attempt = 1; ; attempt++) {
      LlmReason reason;
      Duration? retryAfter;
      try {
        final res = await c
            .post(
              Uri.parse('https://api.openai.com/v1/images/generations'),
              headers: {
                'content-type': 'application/json',
                'Authorization': 'Bearer $apiKey',
              },
              body: body,
            )
            .timeout(const Duration(minutes: 5));
        if (res.statusCode == 200) return _parse(res.body);
        final secs = int.tryParse(res.headers['retry-after'] ?? '');
        if (secs != null) retryAfter = Duration(seconds: min(secs, 60));
        reason = switch (res.statusCode) {
          400 => LlmReason.invalidRequest,
          401 => LlmReason.invalidKey,
          403 => LlmReason.forbidden,
          429 => LlmReason.rateLimited,
          >= 500 && < 600 => LlmReason.unavailable,
          _ => LlmReason.unexpected,
        };
      } on SocketException {
        reason = LlmReason.network;
      } on TimeoutException {
        reason = LlmReason.network;
      } on http.ClientException {
        reason = LlmReason.network;
      }
      final retryable = const {
        LlmReason.rateLimited,
        LlmReason.unavailable,
        LlmReason.network,
      }.contains(reason);
      if (!retryable || attempt >= 3) throw LlmException(reason);
      await delay(
        retryAfter ??
            Duration(
              milliseconds: 1000 * (1 << (attempt - 1)) + Random().nextInt(500),
            ),
      );
    }
  } finally {
    if (client == null) c.close();
  }
}

Uint8List _parse(String body) {
  try {
    final data = (jsonDecode(body) as Map)['data'] as List;
    return base64Decode((data.first as Map)['b64_json'] as String);
  } catch (_) {
    throw const LlmException(LlmReason.unexpected);
  }
}

const _checkSchema = {
  'type': 'object',
  'properties': {
    'matches': {'type': 'boolean'},
    'defects': {
      'type': 'array',
      'items': {'type': 'string'},
    },
  },
  'required': ['matches', 'defects'],
  'additionalProperties': false,
};

/// True when the vision model says the image fits [sceneDescription] and shows
/// no visible defects.
Future<bool> checkImage({
  required JsonGenerator check,
  required Uint8List image,
  required String sceneDescription,
}) async {
  final r = await check(
    system:
        'You inspect AI-generated photographs for an exam. Answer only with '
        'the JSON.',
    prompt:
        'Scene description: $sceneDescription\n'
        'matches = true only if the photo shows this scene (number of people, '
        'place, actions, before/after cues). List in defects any garbled or '
        'readable text, extra or missing limbs or fingers, deformed faces or '
        'hands, or other visible artefacts; matches must be false if there '
        'is any.',
    schemaName: 'image_check',
    schema: _checkSchema,
    attachments: [Attachment(image, 'image/jpeg')],
  );
  return r['matches'] == true && (r['defects'] as List? ?? const []).isEmpty;
}

/// Generate, check, regenerate once; saves to [path] and returns it, or null
/// so the caller falls back to the pack. [LlmException]s (key, network...) from
/// generation propagate; a failing vision check only counts as a bad image.
Future<String?> producePhoto({
  required Future<Uint8List> Function(String prompt) generate,
  required JsonGenerator check,
  required String sceneDescription,
  required String path,
}) async {
  for (var i = 0; i < 2; i++) {
    final image = await generate(photoPrompt(sceneDescription));
    if (await checkImage(
      check: check,
      image: image,
      sceneDescription: sceneDescription,
    )) {
      await File(path).writeAsBytes(image);
      return path;
    }
  }
  return null;
}
