import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pl_test_prep/speech/openai_stt.dart';

void main() {
  final wav = File('${Directory.systemTemp.createTempSync('stt').path}/t.wav')
    ..writeAsBytesSync([1, 2, 3]);

  test('multipart request: model, language pl, wav file, bearer key', () async {
    late http.BaseRequest seen;
    String? body;
    final c = MockClient.streaming((req, stream) async {
      seen = req;
      body = String.fromCharCodes(await stream.toBytes());
      return http.StreamedResponse(
        Stream.value(utf8.encode('{"text":" Dzień dobry. "}')),
        200,
      );
    });
    expect(await openAiTranscribe(apiKey: 'sk-x', wav: wav, model: 'stt-x', client: c), 'Dzień dobry.');
    expect(seen.url.toString(), 'https://api.openai.com/v1/audio/transcriptions');
    expect(seen.method, 'POST');
    expect(seen.headers['Authorization'], 'Bearer sk-x');
    expect(seen.headers['content-type'], startsWith('multipart/form-data'));
    expect(body, contains('name="model"'));
    expect(body, contains('stt-x'));
    expect(body, contains('name="language"\r\n\r\npl'));
    expect(body, contains('name="file"; filename="turn.wav"'));
  });

  test('errors carry the status, not the key', () async {
    final c = MockClient((_) async => http.Response('nope sk-x', 401));
    await expectLater(
      openAiTranscribe(apiKey: 'sk-x', wav: wav, model: 'm', client: c),
      throwsA(
        isA<OpenAiSttException>().having(
          (e) => e.toString(),
          'message',
          allOf(contains('401'), isNot(contains('sk-x'))),
        ),
      ),
    );
  });
}
