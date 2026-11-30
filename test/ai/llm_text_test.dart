import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pl_test_prep/ai/llm.dart';

const _messages = [
  {'role': 'user', 'text': 'Dzień dobry'},
  {'role': 'assistant', 'text': 'Dzień dobry, proszę usiąść.'},
  {'role': 'user', 'text': 'Dziękuję'},
];

Future<String> _text(MockClient c, String provider, {String model = 'm'}) =>
    generateText(
      provider: provider,
      apiKey: 'k',
      model: model,
      system: 'sys',
      messages: _messages,
      client: c,
      delay: (_) async {},
    );

void main() {
  test('claude: messages as given, no format, plain text back', () async {
    late http.Request req;
    final c = MockClient((r) async {
      req = r;
      return http.Response(
        jsonEncode({
          'stop_reason': 'end_turn',
          'content': [
            {'type': 'text', 'text': 'Proszę mówić.'},
          ],
        }),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    });
    expect(await _text(c, 'claude'), 'Proszę mówić.');
    expect(req.headers['x-api-key'], 'k');
    expect(jsonDecode(req.body), {
      'model': 'm',
      'max_tokens': 1024,
      'system': 'sys',
      'messages': [
        {'role': 'user', 'content': 'Dzień dobry'},
        {'role': 'assistant', 'content': 'Dzień dobry, proszę usiąść.'},
        {'role': 'user', 'content': 'Dziękuję'},
      ],
      'output_config': {'effort': 'low'},
    });
  });

  test('openai: role/content input array, no text format', () async {
    late http.Request req;
    final c = MockClient((r) async {
      req = r;
      return http.Response(
        jsonEncode({
          'status': 'completed',
          'output': [
            {
              'type': 'message',
              'content': [
                {'type': 'output_text', 'text': 'Proszę mówić.'},
              ],
            },
          ],
        }),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    });
    expect(await _text(c, 'openai', model: 'gpt-5.5'), 'Proszę mówić.');
    expect(req.headers['Authorization'], 'Bearer k');
    expect(jsonDecode(req.body), {
      'model': 'gpt-5.5',
      'instructions': 'sys',
      'input': [
        for (final m in _messages)
          {
            'role': m['role'],
            'content': [
              {
                'type': m['role'] == 'user' ? 'input_text' : 'output_text',
                'text': m['text'],
              },
            ],
          },
      ],
      'max_output_tokens': 1024,
      'reasoning': {'effort': 'low'},
    });
  });

  test('stop reasons and errors map as for generateJson', () async {
    Future<LlmReason> f(String provider, String body, [int code = 200]) async {
      try {
        await _text(
          MockClient((_) async => http.Response(body, code)),
          provider,
        );
      } on LlmException catch (e) {
        return e.reason;
      }
      fail('expected LlmException');
    }

    expect(
      await f(
        'claude',
        jsonEncode({'stop_reason': 'max_tokens', 'content': []}),
      ),
      LlmReason.truncated,
    );
    expect(
      await f('claude', jsonEncode({'stop_reason': 'refusal', 'content': []})),
      LlmReason.refused,
    );
    expect(
      await f(
        'openai',
        jsonEncode({
          'status': 'incomplete',
          'incomplete_details': {'reason': 'max_output_tokens'},
          'output': [],
        }),
      ),
      LlmReason.truncated,
    );
    expect(await f('claude', '{}', 401), LlmReason.invalidKey);
  });
}
