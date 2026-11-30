import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pl_test_prep/ai/images.dart';
import 'package:pl_test_prep/ai/llm.dart';

Future<void> _noDelay(Duration _) async {}

Future<Map<String, dynamic>> _verdict(
  bool matches, [
  List<String> defects = const [],
]) async => {'matches': matches, 'defects': defects};

void main() {
  test('request and b64_json response', () async {
    late http.Request req;
    final c = MockClient((r) async {
      req = r;
      return http.Response(
        jsonEncode({
          'data': [
            {
              'b64_json': base64Encode([1, 2, 3]),
            },
          ],
        }),
        200,
      );
    });
    final bytes = await generateImage(
      apiKey: 'sk-secret',
      model: 'gpt-image-2',
      prompt: 'p',
      client: c,
    );
    expect(bytes, [1, 2, 3]);
    expect(req.url.toString(), 'https://api.openai.com/v1/images/generations');
    expect(req.headers['Authorization'], 'Bearer sk-secret');
    final body = jsonDecode(req.body) as Map;
    expect(body['model'], 'gpt-image-2');
    expect(body['size'], '1536x1024');
    expect(body['n'], 1);
  });

  Future<LlmReason> failWith(int status, int times) async {
    var calls = 0;
    final c = MockClient((_) async {
      calls++;
      return http.Response('{"error":"sk-secret"}', status);
    });
    try {
      await generateImage(
        apiKey: 'sk-secret',
        model: 'm',
        prompt: 'p',
        client: c,
        delay: _noDelay,
      );
    } on LlmException catch (e) {
      expect(e.toString(), isNot(contains('sk-secret')));
      expect(calls, times);
      return e.reason;
    }
    fail('no exception');
  }

  test('error mapping and retry', () async {
    expect(await failWith(401, 1), LlmReason.invalidKey);
    expect(await failWith(400, 1), LlmReason.invalidRequest);
    expect(await failWith(429, 3), LlmReason.rateLimited);
    expect(await failWith(503, 3), LlmReason.unavailable);
  });

  test('malformed success body is unexpected', () {
    final c = MockClient((_) async => http.Response('{"data":[]}', 200));
    expect(
      () => generateImage(apiKey: 'k', model: 'm', prompt: 'p', client: c),
      throwsA(
        isA<LlmException>().having(
          (e) => e.reason,
          'reason',
          LlmReason.unexpected,
        ),
      ),
    );
  });

  test('photoPrompt forbids text and real people', () {
    final p = photoPrompt('Dwie kobiety na targu');
    expect(p, contains('Dwie kobiety na targu'));
    expect(p, contains('no text'));
    expect(p, contains('no recognizable real people'));
  });

  group('producePhoto', () {
    late String path;
    setUp(() {
      path = '${Directory.systemTemp.createTempSync().path}/p.jpg';
    });

    Future<String?> run(List<bool> verdicts) {
      var i = 0;
      return producePhoto(
        generate: (_) async => Uint8List.fromList([i]),
        check:
            ({
              required system,
              required prompt,
              required schemaName,
              required schema,
              attachments = const [],
            }) {
              expect(attachments.single.mediaType, 'image/jpeg');
              return _verdict(verdicts[i++]);
            },
        sceneDescription: 's',
        path: path,
      );
    }

    test('first pass saves', () async {
      expect(await run([true]), path);
      expect(File(path).existsSync(), isTrue);
    });

    test(
      'fail then pass regenerates once and saves the second image',
      () async {
        expect(await run([false, true]), path);
        expect(File(path).readAsBytesSync(), [1]);
      },
    );

    test('fail twice returns null and saves nothing', () async {
      expect(await run([false, false]), isNull);
      expect(File(path).existsSync(), isFalse);
    });

    test('defects fail the check even when matches is true', () async {
      final ok = await checkImage(
        check: ({
          required system,
          required prompt,
          required schemaName,
          required schema,
          attachments = const [],
        }) => _verdict(true, ['six fingers']),
        image: Uint8List(1),
        sceneDescription: 's',
      );
      expect(ok, isFalse);
    });
  });
}
