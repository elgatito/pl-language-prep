import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pl_test_prep/ai/llm.dart';

const _key = 'sk-secret-123';
const _schema = {'type': 'object'};

String _claude(String stop, [String text = '{"a":1}']) => jsonEncode({
  'stop_reason': stop,
  'content': [
    {'type': 'thinking', 'thinking': '{"bad":true}'},
    {'type': 'text', 'text': text},
  ],
});

String _openai({
  String status = 'completed',
  Map<String, dynamic>? incomplete,
  String type = 'output_text',
  String text = '{"a":1}',
}) => jsonEncode({
  'status': status,
  'incomplete_details': incomplete,
  'output': [
    {'type': 'reasoning'},
    {
      'type': 'message',
      'content': [
        {'type': type, 'text': text, 'refusal': text},
      ],
    },
  ],
});

MockClient _ok(String body, void Function(http.Request) on) =>
    MockClient((r) async {
      on(r);
      return http.Response(body, 200);
    });

Future<Map<String, dynamic>> _gen(
  MockClient c, {
  String provider = 'claude',
  String model = 'claude-opus-5-5',
  List<Duration>? delays,
}) => generateJson(
  provider: provider,
  apiKey: _key,
  model: model,
  system: 'sys',
  prompt: 'p',
  schemaName: 'thing',
  schema: _schema,
  client: c,
  delay: (d) async => delays?.add(d),
);

Future<LlmException> _fail(MockClient c, {String provider = 'claude'}) async {
  try {
    await _gen(c, provider: provider);
  } on LlmException catch (e) {
    return e;
  }
  fail('expected LlmException');
}

void main() {
  test('claude request shape, fallback model, thinking ignored', () async {
    late http.Request req;
    final c = _ok(_claude('end_turn'), (r) => req = r);
    expect(await _gen(c), {'a': 1});
    expect(req.url.toString(), 'https://api.anthropic.com/v1/messages');
    expect(req.headers['x-api-key'], _key);
    expect(req.headers['anthropic-version'], '2026-10-21');
    expect(req.headers['anthropic-beta'], 'server-side-fallback-2026-07-01');
    expect(req.headers['content-type'], startsWith('application/json'));
    expect(jsonDecode(req.body), {
      'model': 'claude-opus-5-5',
      'max_tokens': 16000,
      'system': 'sys',
      'messages': [
        {'role': 'user', 'content': 'p'},
      ],
      'output_config': {
        'effort': 'medium',
        'format': {'type': 'json_schema', 'schema': _schema},
      },
      'fallbacks': 'default',
    });
  });

  test('claude non-fallback model has neither header nor field', () async {
    late http.Request req;
    await _gen(
      _ok(_claude('end_turn'), (r) => req = r),
      model: 'claude-haiku-4',
    );
    expect(req.headers.containsKey('anthropic-beta'), isFalse);
    final b = jsonDecode(req.body) as Map;
    for (final k in [
      'fallbacks',
      'temperature',
      'top_p',
      'top_k',
      'thinking',
    ]) {
      expect(b.containsKey(k), isFalse);
    }
  });

  test('claude refusal, truncation, bad json', () async {
    Future<LlmReason> f(String body) async =>
        (await _fail(MockClient((_) async => http.Response(body, 200)))).reason;
    expect(await f(_claude('refusal', 'not json')), LlmReason.refused);
    expect(await f(_claude('max_tokens', '{"a"')), LlmReason.truncated);
    expect(await f(_claude('end_turn', 'nope')), LlmReason.unexpected);
  });

  test('openai request shape and parse', () async {
    late http.Request req;
    final c = _ok(_openai(), (r) => req = r);
    expect(await _gen(c, provider: 'openai', model: 'gpt-5.5'), {'a': 1});
    expect(req.url.toString(), 'https://api.openai.com/v1/responses');
    expect(req.headers['Authorization'], 'Bearer $_key');
    expect(jsonDecode(req.body), {
      'model': 'gpt-5.5',
      'instructions': 'sys',
      'input': 'p',
      'max_output_tokens': 16000,
      'text': {
        'format': {
          'type': 'json_schema',
          'name': 'thing',
          'schema': _schema,
          'strict': true,
        },
      },
      'reasoning': {'effort': 'medium'},
    });
  });

  test('openai non-reasoning model omits reasoning', () async {
    late http.Request req;
    await _gen(
      _ok(_openai(), (r) => req = r),
      provider: 'openai',
      model: 'gpt-4.1',
    );
    expect((jsonDecode(req.body) as Map).containsKey('reasoning'), isFalse);
  });

  test('openai refusal, incomplete, bad json', () async {
    Future<LlmReason> f(String body) async => (await _fail(
      MockClient((_) async => http.Response(body, 200)),
      provider: 'openai',
    )).reason;
    expect(await f(_openai(type: 'refusal', text: 'no')), LlmReason.refused);
    expect(
      await f(
        _openai(
          status: 'incomplete',
          incomplete: {'reason': 'max_output_tokens'},
          text: '{"a"',
        ),
      ),
      LlmReason.truncated,
    );
    expect(await f(_openai(text: 'nope')), LlmReason.unexpected);
  });

  test('retries 529 then succeeds, honouring retry-after', () async {
    var n = 0;
    final delays = <Duration>[];
    final c = MockClient((_) async {
      n++;
      return n == 1
          ? http.Response('', 529, headers: {'retry-after': '7'})
          : n == 2
          ? http.Response('', 503)
          : http.Response(_claude('end_turn'), 200);
    });
    expect(await _gen(c, delays: delays), {'a': 1});
    expect(n, 3);
    expect(delays.first, const Duration(seconds: 7));
    expect(delays.last.inMilliseconds, inInclusiveRange(2000, 2499));
  });

  test('network error retried, gives up after 3 attempts', () async {
    var n = 0;
    final c = MockClient((_) async {
      n++;
      throw const SocketException('down');
    });
    expect((await _fail(c)).reason, LlmReason.network);
    expect(n, 3);
  });

  test('no retry on 400/401/403', () async {
    for (final (code, reason) in [
      (400, LlmReason.invalidRequest),
      (401, LlmReason.invalidKey),
      (403, LlmReason.forbidden),
    ]) {
      var n = 0;
      final c = MockClient((_) async {
        n++;
        return http.Response('', code);
      });
      expect((await _fail(c)).reason, reason);
      expect(n, 1);
    }
  });

  test('key never in exception text', () async {
    final e = await _fail(MockClient((_) async => http.Response(_key, 401)));
    expect(e.toString(), isNot(contains(_key)));
  });
}
