import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pl_test_prep/ai/connection.dart';

const _key = 'sk-secret-123';

MockClient _status(int code, [String body = '{"data":[]}']) =>
    MockClient((_) async => http.Response(body, code));

Future<FailureReason> _fail(MockClient c) async {
  try {
    await listModels('openai', _key, client: c);
  } on ConnectionException catch (e) {
    return e.reason;
  }
  fail('expected ConnectionException');
}

void main() {
  test('claude request and sorted ids', () async {
    late http.Request req;
    final c = MockClient((r) async {
      req = r;
      return http.Response('{"data":[{"id":"b"},{"id":"a"}]}', 200);
    });
    expect(await listModels('claude', _key, client: c), ['a', 'b']);
    expect(
      req.url.toString(),
      'https://api.anthropic.com/v1/models?limit=1000',
    );
    expect(req.headers['x-api-key'], _key);
    expect(req.headers['anthropic-version'], '2026-10-21');
    expect(req.headers.containsKey('Authorization'), isFalse);
  });

  test('openai request and sorted ids', () async {
    late http.Request req;
    final c = MockClient((r) async {
      req = r;
      return http.Response('{"data":[{"id":"z"},{"id":"m"}]}', 200);
    });
    expect(await listModels('openai', _key, client: c), ['m', 'z']);
    expect(req.url.toString(), 'https://api.openai.com/v1/models');
    expect(req.headers['Authorization'], 'Bearer $_key');
    expect(req.headers.containsKey('x-api-key'), isFalse);
  });

  test('status codes map to reasons', () async {
    expect(await _fail(_status(401)), FailureReason.invalidKey);
    expect(await _fail(_status(403)), FailureReason.forbidden);
    expect(await _fail(_status(429)), FailureReason.rateLimited);
    expect(await _fail(_status(500)), FailureReason.unavailable);
    expect(await _fail(_status(529)), FailureReason.unavailable);
    expect(await _fail(_status(418)), FailureReason.unexpected);
  });

  test('bad json is unexpected', () async {
    expect(await _fail(_status(200, 'nope')), FailureReason.unexpected);
    expect(await _fail(_status(200, '{"x":1}')), FailureReason.unexpected);
  });

  test('socket error is network and message has no key', () async {
    final c = MockClient((_) async => throw const SocketException(_key));
    expect(await _fail(c), FailureReason.network);
    try {
      await listModels('openai', _key, client: c);
    } on ConnectionException catch (e) {
      expect(e.toString(), isNot(contains(_key)));
    }
  });
}
