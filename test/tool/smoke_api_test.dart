import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pl_test_prep/speech/listening_audio.dart';

import '../../tool/smoke_api.dart';

const _key = 'sk-SECRET-KEY-123';
final _wav = encodeWav(Clip(Int16List(2400), 24000));

http.Response _json(Object o, [int code = 200]) => http.Response(
  jsonEncode(o),
  code,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

/// Routes by path; [probe] answers the chat completions request.
MockClient _api({
  http.Response Function(http.Request)? probe,
  List<http.Request>? seen,
}) => MockClient((r) async {
  seen?.add(r);
  switch (r.url.path) {
    case '/v1/models':
      return _json({
        'data': [
          {'id': 'm1'},
          {'id': 'm2'},
        ],
      });
    case '/v1/messages':
      return _json({
        'stop_reason': 'end_turn',
        'content': [
          {'type': 'text', 'text': '{"ok": true}'},
        ],
      });
    case '/v1/audio/speech':
      return http.Response.bytes(_wav, 200);
    case '/v1/audio/transcriptions':
      return _json({'text': 'Dzień dobry, jak się masz?'});
    case '/v1/chat/completions':
      return probe!(r);
  }
  return http.Response('?', 404);
});

Future<({int code, String out, String err})> _run(
  List<String> args,
  Map<String, String> env,
  http.Client client,
) async {
  final out = StringBuffer(), err = StringBuffer();
  final code = await run(args, env: env, out: out, err: err, client: client);
  return (code: code, out: '$out', err: '$err');
}

http.Response _text(String t) => _json({
  'choices': [
    {
      'message': {'content': t},
    },
  ],
});

void main() {
  group('parseArgs', () {
    test('defaults and values', () {
      final a = parseArgs([
        '--only',
        'json,tts',
        '--openai-models',
        'tts=a,audio=b',
      ]);
      expect(a.provider, 'claude');
      expect(a.only, {'json', 'tts'});
      expect(a.openAiModels, {'tts': 'a', 'audio': 'b'});
    });

    test('rejects bad input', () {
      for (final bad in [
        ['--only', 'nope'],
        ['--provider', 'x'],
        ['--provider', 'openai'], // needs --model
        ['--openai-models', 'foo=1'],
        ['--wat', '1'],
        ['--only'],
      ]) {
        expect(() => parseArgs(bad), throwsFormatException, reason: '$bad');
      }
    });

    test('usage error exits 64 on stderr', () async {
      final r = await _run(['--only', 'nope'], {}, _api());
      expect(r.code, 64);
      expect(r.err, contains('unknown check: nope'));
      expect(r.out, isEmpty);
    });
  });

  test('no keys: everything SKIPs, exit 0, image says --only', () async {
    final r = await _run([], {}, _api());
    expect(r.code, 0);
    expect(RegExp('^SKIP', multiLine: true).allMatches(r.out), hasLength(10));
    expect(r.out, contains('run with --only image'));
  });

  test('pass lines: connection, json (claude), tts, stt', () async {
    final r = await _run(
      ['--only', 'connection,json,tts,stt'],
      {'ANTHROPIC_API_KEY': _key, 'OPENAI_API_KEY': '$_key-o'},
      _api(),
    );
    expect(r.code, 0, reason: r.out);
    expect(r.out, contains('claude: 2 models; openai: 2 models'));
    expect(r.out, contains('ok=true'));
    expect(r.out, contains('4844 bytes, 0.10s, 24000 Hz'));
    expect(r.out, contains('Dzień dobry'));
    expect(RegExp('^PASS', multiLine: true).allMatches(r.out), hasLength(4));
  });

  test('a failing check gives exit 1 and never prints the key', () async {
    final client = MockClient((r) async => http.Response('bad key $_key', 401));
    final r = await _run(
      ['--only', 'connection,json'],
      {'ANTHROPIC_API_KEY': _key},
      client,
    );
    expect(r.code, 1);
    expect(r.out, contains('FAIL'));
    expect(r.out, contains('invalidKey'));
    expect('${r.out}${r.err}', isNot(contains(_key)));
  });

  test('missing key only skips what needs it', () async {
    final r = await _run(
      ['--only', 'json,tts'],
      {'ANTHROPIC_API_KEY': _key},
      _api(),
    );
    expect(r.code, 0);
    expect(r.out, contains('PASS  json'));
    expect(r.out, contains('SKIP  tts'));
    expect(r.out, contains('OPENAI_API_KEY not set'));
  });

  test('vision sends a rendered PNG', () async {
    final seen = <http.Request>[];
    final client = MockClient((r) async {
      seen.add(r);
      return _json({
        'stop_reason': 'end_turn',
        'content': [
          {'type': 'text', 'text': '{"a":"Ala ma kota","b":"","notes":[]}'},
        ],
      });
    });
    final r = await _run(
      ['--only', 'vision'],
      {'ANTHROPIC_API_KEY': _key},
      client,
    );
    expect(r.out, contains('PASS  vision'));
    expect(r.out, contains('match'));
    final src =
        (jsonDecode(seen.single.body)['messages'][0]['content'][0]
                as Map)['source']
            as Map;
    expect(src['media_type'], 'image/png');
    expect(base64Decode(src['data']).take(4), [0x89, 0x50, 0x4e, 0x47]);
  });

  group('pronunciation-probe', () {
    final env = {'OPENAI_API_KEY': _key};
    const args = ['--only', 'pronunciation-probe'];

    test('request shape and SUPPORTED', () async {
      final seen = <http.Request>[];
      final r = await _run(
        [...args, '--openai-models', 'audio=my-audio'],
        env,
        _api(seen: seen, probe: (_) => _text('Dzień dobry')),
      );
      final req = seen.singleWhere((q) => q.url.path.endsWith('completions'));
      expect(req.headers['Authorization'], 'Bearer $_key');
      final b = jsonDecode(req.body) as Map;
      expect(b['model'], 'my-audio');
      expect(b['modalities'], ['text']);
      final parts = ((b['messages'] as List).single as Map)['content'] as List;
      expect((parts[0] as Map)['type'], 'text');
      final audio = parts[1] as Map;
      expect(audio['type'], 'input_audio');
      expect(audio['input_audio']['format'], 'wav');
      expect(base64Decode(audio['input_audio']['data']), _wav);
      expect(r.code, 0);
      expect(r.out, contains('HTTP 200'));
      expect(r.out, contains('text answer: yes'));
      expect(r.out, contains('text-only output with audio input: SUPPORTED'));
    });

    test('default model', () async {
      final seen = <http.Request>[];
      await _run(args, env, _api(seen: seen, probe: (_) => _text('x')));
      final req = seen.singleWhere((q) => q.url.path.endsWith('completions'));
      expect((jsonDecode(req.body) as Map)['model'], 'gpt-audio-1.5');
    });

    test('NOT SUPPORTED shows the error, scrubs the key, exit 0', () async {
      final r = await _run(
        args,
        env,
        _api(
          probe: (_) => _json({
            'error': {'message': "modalities ['text'] invalid for $_key"},
          }, 400),
        ),
      );
      expect(r.code, 0);
      expect(r.out, contains('HTTP 400'));
      expect(r.out, contains('text answer: no'));
      expect(r.out, contains('NOT SUPPORTED (modalities'));
      expect(r.out, isNot(contains(_key)));
    });

    test('200 without text is NOT SUPPORTED', () async {
      final r = await _run(args, env, _api(probe: (_) => _text('')));
      expect(r.out, contains('NOT SUPPORTED (HTTP 200, no text in reply)'));
    });

    test('auth failure is inconclusive: FAIL, exit 1', () async {
      final r = await _run(
        args,
        env,
        _api(
          probe: (_) => _json({
            'error': {'message': 'bad key'},
          }, 401),
        ),
      );
      expect(r.code, 1);
      expect(r.out, contains('inconclusive: HTTP 401'));
      expect(r.out, isNot(contains('SUPPORTED')));
    });
  });
}
