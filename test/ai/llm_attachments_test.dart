import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pl_test_prep/ai/llm.dart';

const _pages = [
  Attachment([1, 2, 3], 'image/jpeg'),
  Attachment([4, 5], 'application/pdf'),
];
const _b1 = 'AQID';
const _b2 = 'BAU=';

Future<Map<String, dynamic>> _request(String provider, String response) async {
  late http.Request req;
  final c = MockClient((r) async {
    req = r;
    return http.Response(response, 200);
  });
  await generateJson(
    provider: provider,
    apiKey: 'k',
    model: 'gpt-5',
    system: 's',
    prompt: 'p',
    schemaName: 'n',
    schema: const {'type': 'object'},
    attachments: _pages,
    client: c,
  );
  return jsonDecode(req.body) as Map<String, dynamic>;
}

void main() {
  test('claude: image and document blocks come before the text', () async {
    final body = await _request(
      'claude',
      jsonEncode({
        'stop_reason': 'end_turn',
        'content': [
          {'type': 'text', 'text': '{}'},
        ],
      }),
    );
    expect(body['messages'], [
      {
        'role': 'user',
        'content': [
          {
            'type': 'image',
            'source': {
              'type': 'base64',
              'media_type': 'image/jpeg',
              'data': _b1,
            },
          },
          {
            'type': 'document',
            'source': {
              'type': 'base64',
              'media_type': 'application/pdf',
              'data': _b2,
            },
          },
          {'type': 'text', 'text': 'p'},
        ],
      },
    ]);
  });

  test('openai: input_image and input_file parts before the text', () async {
    final body = await _request(
      'openai',
      jsonEncode({
        'status': 'completed',
        'output': [
          {
            'type': 'message',
            'content': [
              {'type': 'output_text', 'text': '{}'},
            ],
          },
        ],
      }),
    );
    expect(body['input'], [
      {
        'role': 'user',
        'content': [
          {'type': 'input_image', 'image_url': 'data:image/jpeg;base64,$_b1'},
          {
            'type': 'input_file',
            'filename': 'page2.pdf',
            'file_data': 'data:application/pdf;base64,$_b2',
          },
          {'type': 'input_text', 'text': 'p'},
        ],
      },
    ]);
  });
}
