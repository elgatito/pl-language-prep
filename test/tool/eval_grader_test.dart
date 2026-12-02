import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pl_test_prep/ai/generation.dart';
import 'package:pl_test_prep/exam/spec.dart';

import '../../tool/eval_grader.dart';

const _key = 'sk-SECRET-KEY-123';
final _b1 = jsonDecode(File('assets/specs/b1.json').readAsStringSync()) as Json;
final _maxes = {
  for (final c in ExamSpec.fromJson(_b1).written.writing!.rubric) ...c.sub,
};

Json _task(int words) => {
  'instruction': 'x ($words słów)',
  'textType': 'esej',
  'targetWords': words,
};

Json _sample(
  String id, {
  String level = 'B1',
  num total = 30,
  num scale = 40,
}) => {
  'id': id,
  'level': level,
  'taskA': _task(30),
  'taskB': _task(170),
  'textA': 'Tekst a.',
  'textB': 'Tekst b.',
  'officialTotal': total,
  'officialScale': scale,
};

String _file(List<Json> s) => jsonEncode({'samples': s});

/// Stub grader: every sub-score at [f] of its maximum, for both assessors.
Future<Json> _stub(
  double f,
  List<String>? prompts, {
  required String prompt,
}) async {
  prompts?.add(prompt);
  return {
    'scores': {for (final e in _maxes.entries) e.key: e.value * f},
    'reasons': {for (final k in _maxes.keys) k: 'r'},
    'errors': [],
    'missing': [],
    'examinerComment': 'ok',
    'commentTranslation': 'ok',
  };
}

LlmCall _llm(double f, [List<String>? prompts]) =>
    ({
      required provider,
      required apiKey,
      required model,
      required system,
      required prompt,
      required schemaName,
      required schema,
      effort = 'medium',
    }) => _stub(f, prompts, prompt: prompt);

Future<(int, String, String)> _run(
  List<String> args,
  String file, {
  double f = 0.75,
  Map<String, String>? env,
  List<String>? prompts,
}) async {
  final out = StringBuffer();
  final err = StringBuffer();
  final code = await run(
    args,
    env: env ?? {'ANTHROPIC_API_KEY': _key},
    out: out,
    err: err,
    llm: _llm(f, prompts),
    b1Spec: _b1,
    readFile: (_) => file,
  );
  return (code, '$out', '$err');
}

void main() {
  group('loadSamples', () {
    test('reads samples and defaults pass from the level threshold', () {
      final s = loadSamples(
        _file([_sample('a', total: 20), _sample('b', level: 'B2', total: 23)]),
      );
      expect(s.map((e) => e.id), ['a', 'b']);
      expect(s[0].officialPass, isTrue); // 50 % at B1
      expect(s[1].officialPass, isFalse); // 57.5 % at B2
      expect(s[1].set.b.targetWords, 170);
    });

    test('rejects bad input with the sample named', () {
      void bad(Object j, String part) => expect(
        () => loadSamples(j is String ? j : jsonEncode(j)),
        throwsA(
          isA<FormatException>().having((e) => e.message, 'm', contains(part)),
        ),
      );
      bad('not json', 'not valid JSON');
      bad({'samples': []}, 'non-empty');
      bad({
        'samples': [_sample('x', level: 'C1')],
      }, 'sample x');
      bad({
        'samples': [_sample('x', total: 41)],
      }, 'exceeds');
      bad({
        'samples': [_sample('x', scale: 0)],
      }, 'numbers');
      bad({
        'samples': [_sample('x')..['textB'] = ' '],
      }, 'textB');
      bad({
        'samples': [
          _sample('x')..['taskA'] = {'instruction': 'i'},
        ],
      }, 'taskA');
    });
  });

  group('math', () {
    test('percentage is scale independent', () {
      expect(percent(30, 40), 75);
      expect(percent(22.5, 30), 75);
      expect(cardMax(ExamSpec.fromJson(_b1).written.writing!), 30);
    });

    test('pass lines per level', () {
      expect(passes('B1', 50), isTrue);
      expect(passes('B1', 49.9), isFalse);
      expect(passes('B2', 59.9), isFalse);
      expect(passes('B2', 60), isTrue);
    });

    test('delta and agreement', () {
      final s = loadSamples(_file([_sample('a', total: 28)])).single; // 70 %
      expect(SampleResult(s, [78]).ok, isTrue);
      expect(SampleResult(s, [80.5]).ok, isFalse); // 10.5 away
      expect(SampleResult(s, [60, 70]).delta, -5); // mean 65
      expect(SampleResult(s, [60, 70]).spread, 10);
      final edge = loadSamples(_file([_sample('e', total: 20)])).single; // 50 %
      expect(SampleResult(edge, [45]).ok, isFalse); // close, but fail vs pass
      expect(SampleResult(edge, [55]).ok, isTrue);
      expect(SampleResult(edge, [], 'boom').ok, isFalse);
    });

    test('B2 spec keeps the card, switches to a 10 % tolerance', () {
      final w = specFor('B2', _b1).written.writing!;
      expect(specFor('B2', _b1).level, 'B2');
      expect(w.lengthToleranceWords, isNull);
      expect(w.lengthTolerancePercent, 10);
      expect(specFor('B1', _b1).written.writing!.lengthToleranceWords, 20);
    });
  });

  group('run', () {
    final file = _file([_sample('a', total: 30), _sample('b', total: 30)]);

    test('exit 0 when all samples agree; grader sees the sample', () async {
      final prompts = <String>[];
      final (code, out, _) = await _run([], file, prompts: prompts);
      expect(code, 0);
      expect(out, contains('PASS'));
      expect(out, contains('75.0'));
      expect(prompts, hasLength(4)); // 2 assessors x 2 samples
      expect(prompts.first, contains('Tekst a.'));
    });

    test('exit 1 when a sample is off by more than 10 points', () async {
      final (code, out, _) = await _run([], file, f: 0.5);
      expect(code, 1);
      expect(out, contains('FAIL'));
      expect(out, contains('-25.0'));
    });

    test('exit 1 when pass/fail differs although close', () async {
      final f = _file([_sample('a', total: 20)]); // official 50 % = pass
      final (code, out, _) = await _run([], f, f: 0.45);
      expect(code, 1);
      expect(out, contains('DIFFER'));
    });

    test('B2 note and 60 % line; --runs repeats', () async {
      final prompts = <String>[];
      final f = _file([_sample('b2', level: 'B2', total: 24)]); // 60 %
      final (code, out, _) = await _run(
        ['--runs', '3'],
        f,
        f: 0.62,
        prompts: prompts,
      );
      expect(code, 0);
      expect(out, contains('B2 has no complete spec'));
      expect(prompts, hasLength(6));
    });

    test('usage errors exit 64; missing key and bad file too', () async {
      expect((await _run(['--runs', '0'], file)).$1, 64);
      expect((await _run(['--provider', 'openai'], file)).$1, 64);
      expect((await _run([], file, env: {})).$1, 64);
      expect((await _run([], 'garbage')).$1, 64);
    });

    test('LLM errors are reported, scrubbed, and fail the run', () async {
      final out = StringBuffer();
      final err = StringBuffer();
      final code = await run(
        [],
        env: {'ANTHROPIC_API_KEY': _key},
        out: out,
        err: err,
        llm: ({
          required provider,
          required apiKey,
          required model,
          required system,
          required prompt,
          required schemaName,
          required schema,
          effort = 'medium',
        }) async => throw Exception('bad key $apiKey'),
        b1Spec: _b1,
        readFile: (_) => file,
      );
      expect(code, 1);
      expect(out.toString(), contains('ERROR'));
      expect('$out$err', isNot(contains(_key)));
    });

    test('the key never appears in the output', () async {
      final (_, out, err) = await _run([], file);
      expect('$out$err', isNot(contains(_key)));
    });
  });
}
