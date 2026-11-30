import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:http/http.dart' as http;

enum LlmReason {
  invalidKey,
  forbidden,
  rateLimited,
  unavailable,
  network,
  invalidRequest,
  refused,
  truncated,
  unexpected,
}

/// Carries only the reason, never the request, so the key cannot leak.
class LlmException implements Exception {
  const LlmException(this.reason);
  final LlmReason reason;

  @override
  String toString() => 'LlmException(${reason.name})';
}

const _fallbackModels = {
  'claude-opus-5-5',
  'claude-opus-5',
  'claude-sonnet-5-5',
  'claude-fable-5-1',
  'claude-fable-5-2',
};

/// A page image or PDF sent with the prompt ([mediaType]: image/jpeg,
/// image/png or application/pdf).
class Attachment {
  const Attachment(this.bytes, this.mediaType);
  final List<int> bytes;
  final String mediaType;
}

/// One non-streaming JSON-schema generation. Failures throw
/// [LlmException]; the key is never part of any message.
/// [delay] is injectable so tests do not sleep during retry backoff.
Future<Map<String, dynamic>> generateJson({
  required String provider,
  required String apiKey,
  required String model,
  required String system,
  required String prompt,
  required String schemaName,
  required Map<String, dynamic> schema,
  String effort = 'medium',
  List<Attachment> attachments = const [],
  int maxTokens = 16000,
  http.Client? client,
  Future<void> Function(Duration) delay = Future.delayed,
}) async {
  final b64 = [for (final a in attachments) base64Encode(a.bytes)];
  Map<String, dynamic> claudeBlock(int i) => {
    'type': attachments[i].mediaType == 'application/pdf'
        ? 'document'
        : 'image',
    'source': {
      'type': 'base64',
      'media_type': attachments[i].mediaType,
      'data': b64[i],
    },
  };
  Map<String, dynamic> openAiPart(int i) {
    final url = 'data:${attachments[i].mediaType};base64,${b64[i]}';
    return attachments[i].mediaType == 'application/pdf'
        ? {
            'type': 'input_file',
            'filename': 'page${i + 1}.pdf',
            'file_data': url,
          }
        : {'type': 'input_image', 'image_url': url};
  }

  final text = await _send(
    provider: provider,
    apiKey: apiKey,
    model: model,
    effort: effort,
    maxTokens: maxTokens,
    client: client,
    delay: delay,
    system: system,
    claudeMessages: [
      {
        'role': 'user',
        'content': attachments.isEmpty
            ? prompt
            : [
                for (var i = 0; i < attachments.length; i++) claudeBlock(i),
                {'type': 'text', 'text': prompt},
              ],
      },
    ],
    openAiInput: attachments.isEmpty
        ? prompt
        : [
            {
              'role': 'user',
              'content': [
                for (var i = 0; i < attachments.length; i++) openAiPart(i),
                {'type': 'input_text', 'text': prompt},
              ],
            },
          ],
    claudeFormat: {'type': 'json_schema', 'schema': schema},
    openAiFormat: {
      'type': 'json_schema',
      'name': schemaName,
      'schema': schema,
      'strict': true,
    },
  );
  try {
    return jsonDecode(text) as Map<String, dynamic>;
  } catch (_) {
    throw const LlmException(LlmReason.unexpected);
  }
}

/// One non-streaming plain-text reply to a conversation ([messages] are
/// {role: user|assistant, text}); same errors and retries as [generateJson].
Future<String> generateText({
  required String provider,
  required String apiKey,
  required String model,
  required String system,
  required List<Map<String, String>> messages,
  String effort = 'low',
  int maxTokens = 1024,
  http.Client? client,
  Future<void> Function(Duration) delay = Future.delayed,
}) => _send(
  provider: provider,
  apiKey: apiKey,
  model: model,
  effort: effort,
  maxTokens: maxTokens,
  client: client,
  delay: delay,
  system: system,
  claudeMessages: [
    for (final m in messages) {'role': m['role'], 'content': m['text']},
  ],
  openAiInput: [
    for (final m in messages)
      {
        'role': m['role'],
        'content': [
          {
            'type': m['role'] == 'assistant' ? 'output_text' : 'input_text',
            'text': m['text'],
          },
        ],
      },
  ],
);

/// Shared transport: headers, fallbacks, retry, error mapping. Returns the
/// reply text; a null format means plain text.
Future<String> _send({
  required String provider,
  required String apiKey,
  required String model,
  required String system,
  required String effort,
  required int maxTokens,
  required List<Map<String, dynamic>> claudeMessages,
  required Object openAiInput,
  Map<String, dynamic>? claudeFormat,
  Map<String, dynamic>? openAiFormat,
  http.Client? client,
  required Future<void> Function(Duration) delay,
}) async {
  final claude = provider == 'claude';
  final fallback = claude && _fallbackModels.contains(model);
  final url = Uri.parse(
    claude
        ? 'https://api.anthropic.com/v1/messages'
        : 'https://api.openai.com/v1/responses',
  );
  final headers = {
    'content-type': 'application/json',
    if (claude) ...{
      'x-api-key': apiKey,
      'anthropic-version': '2026-10-21',
      if (fallback) 'anthropic-beta': 'server-side-fallback-2026-07-01',
    } else
      'Authorization': 'Bearer $apiKey',
  };
  final body = jsonEncode(
    claude
        ? {
            'model': model,
            'max_tokens': maxTokens,
            'system': system,
            'messages': claudeMessages,
            'output_config': {'effort': effort, 'format': ?claudeFormat},
            if (fallback) 'fallbacks': 'default',
          }
        : {
            'model': model,
            'instructions': system,
            'input': openAiInput,
            'max_output_tokens': maxTokens,
            if (openAiFormat != null) 'text': {'format': openAiFormat},
            // reasoning.effort is only valid on reasoning families (o*, gpt-5*).
            if (model.startsWith('o') || model.startsWith('gpt-5'))
              'reasoning': {'effort': effort},
          },
  );

  final c = client ?? http.Client();
  try {
    for (var attempt = 1; ; attempt++) {
      LlmReason reason;
      Duration? retryAfter;
      try {
        final res = await c
            .post(url, headers: headers, body: body)
            .timeout(const Duration(minutes: 10));
        if (res.statusCode == 200) {
          return claude ? _claudeText(res.body) : _openAiText(res.body);
        }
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

String _claudeText(String body) {
  try {
    final r = jsonDecode(body) as Map;
    switch (r['stop_reason']) {
      case 'refusal':
        throw const LlmException(LlmReason.refused);
      case 'max_tokens':
        throw const LlmException(LlmReason.truncated);
      case 'end_turn':
        break;
      default:
        throw const LlmException(LlmReason.unexpected);
    }
    return [
      for (final b in r['content'] as List)
        if ((b as Map)['type'] == 'text') b['text'] as String,
    ].join();
  } on LlmException {
    rethrow;
  } catch (_) {
    throw const LlmException(LlmReason.unexpected);
  }
}

String _openAiText(String body) {
  try {
    final r = jsonDecode(body) as Map;
    final text = StringBuffer();
    for (final item in r['output'] as List) {
      if ((item as Map)['type'] != 'message') continue;
      for (final part in item['content'] as List) {
        final type = (part as Map)['type'];
        if (type == 'refusal') {
          throw const LlmException(LlmReason.refused);
        }
        if (type == 'output_text') text.write(part['text']);
      }
    }
    if (r['status'] == 'incomplete') {
      final why = (r['incomplete_details'] as Map?)?['reason'];
      throw LlmException(
        why == 'content_filter' ? LlmReason.refused : LlmReason.truncated,
      );
    }
    if (r['status'] != 'completed') {
      throw const LlmException(LlmReason.unexpected);
    }
    return text.toString();
  } on LlmException {
    rethrow;
  } catch (_) {
    throw const LlmException(LlmReason.unexpected);
  }
}
