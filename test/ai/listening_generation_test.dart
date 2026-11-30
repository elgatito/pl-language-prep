import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:pl_test_prep/ai/generation.dart';
import 'package:pl_test_prep/ai/listening_generation.dart';
import 'package:pl_test_prep/exam/listening_content.dart';
import 'package:pl_test_prep/exam/spec.dart';

import 'generation_test.dart' show Stub, mod, noProblems, spec;
import 'listening_fixture.dart';

Future<ListeningContent> gen(Stub s) async => (await generateListening(
  spec: spec,
  provider: 'claude',
  apiKey: 'k',
  model: 'm',
  avoidTopics: const [],
  random: Random(1),
  llm: s.call,
)).content;

ListeningContent parse(Json json) {
  final m = mod('listening');
  return ListeningContent([
    for (var i = 1; i <= m.tasks.length; i++)
      ListeningTask.fromJson({
        ...json['t$i'] as Json,
        'plays': m.tasks[i - 1].plays,
      }),
  ]);
}

/// Errors from validating the valid module after [mutate] edited its JSON.
List<String> errorsAfter(void Function(Json m) mutate) {
  final m = mod('listening');
  final json = jsonDecode(jsonEncode(validListening(m))) as Json;
  mutate(json);
  return validateListening(m, parse(json));
}

void main() {
  final m = mod('listening');

  test('spec timings parse; b1 marks them unverified', () {
    expect(m.readAheadSeconds, 30);
    expect(m.pauseBetweenPlaysSeconds, 10);
    expect(m.timingVerified, false);
  });

  test('schema is ordered t1..tN with additionalProperties false', () async {
    final s = Stub(
      (n, _) => n == 'problems' ? noProblems() : validListening(m),
    );
    await gen(s);
    final schema = s.schemas.first;
    expect(schema['required'], [for (var i = 1; i <= 5; i++) 't$i']);
    expect((schema['properties'] as Json).keys.toList(), schema['required']);
    final t3 = (schema['properties'] as Json)['t3'] as Json;
    expect(t3['additionalProperties'], false);
    expect(((t3['properties'] as Json)['type'] as Json)['enum'], [
      'true_false',
    ]);
    expect(t3['required'], (t3['properties'] as Json).keys.toList());
  });

  test('a valid module has no errors and the content round-trips', () {
    expect(errorsAfter((_) {}), isEmpty);
    final c = ListeningContent.fromJson(parse(validListening(m)).toJson());
    expect(c.tasks.length, 5);
    expect(c.tasks[2].plays, 2);
    expect(c.tasks[4].imagePaths, everyElement(isNull));
  });

  final cases = <String, void Function(Json)>{
    'wrong item count': (j) => (j['t1']['items'] as List).removeLast(),
    'speaker without a valid gender': (j) =>
        j['t2']['items'][0]['recording']['segments'][1]['gender'] = 'x',
    'speaker changes gender': (j) =>
        j['t3']['recording']['segments'][1]['speaker'] = 's1',
    'empty segment text': (j) =>
        j['t3']['recording']['segments'][0]['text'] = ' ',
    'item without recording': (j) =>
        j['t1']['items'][2]['recording']['segments'] = [],
    'shared task without recording': (j) =>
        j['t4']['recording']['segments'] = [],
    'two answers': (j) => j['t2']['items'][0]['answers'] = ['0', '1'],
    'wrong option count': (j) => j['t1']['items'][0]['options'] = ['a', 'b'],
    'option index out of range': (j) => j['t2']['items'][0]['answers'] = ['3'],
    'true_false answer': (j) => j['t3']['items'][0]['answers'] = ['TRUE'],
    'box size': (j) => j['t4']['box'].removeLast(),
    'box entry used twice': (j) => j['t4']['items'][1]['answers'] = ['1'],
    'image count': (j) => j['t5']['imageSpecs'].removeLast(),
    'image index out of range': (j) => j['t5']['items'][0]['answers'] = ['11'],
    'image used twice': (j) => j['t5']['items'][1]['answers'] = ['1'],
    'prompt repeats the recording (case, spacing ignored)': (j) =>
        j['t1']['items'][0]['prompt'] = 'Ona mówi:  DZIEŃ   dobry.',
    'option repeats the recording': (j) =>
        j['t2']['items'][0]['options'][1] = 'Dzień dobry. Dzień dobry.',
    'statement repeats the shared recording': (j) =>
        j['t3']['items'][0]['prompt'] = 'Dzień dobry. Dzień dobry.',
    'dialogue with one speaker': (j) {
      final s = j['t2']['items'][0]['recording']['segments'] as List;
      s[1]['speaker'] = 's1';
      s[1]['gender'] = 'f';
    },
  };
  for (final e in cases.entries) {
    test('rejects: ${e.key}', () => expect(errorsAfter(e.value), isNotEmpty));
  }

  group('bounds', () {
    Stub flaky({required int badFirst, int problemRounds = 0}) {
      var generated = 0, checks = 0;
      return Stub((n, _) {
        if (n == 'problems') {
          return ++checks <= problemRounds
              ? {
                  'problems': [
                    {'task': 1, 'item': 1, 'problem': 'zły klucz'},
                  ],
                }
              : noProblems();
        }
        return ++generated <= badFirst ? {'t1': 5} : validListening(m);
      });
    }

    test('best case: generate + self-check', () async {
      final s = flaky(badFirst: 0);
      await gen(s);
      expect(s.prompts.length, 2);
    });

    test('one invalid answer is retried with its errors', () async {
      final s = flaky(badFirst: 1);
      await gen(s);
      expect(s.prompts.length, 3);
      expect(s.prompts[1], contains('fix these errors'));
    });

    test('two invalid answers throw', () async {
      await expectLater(
        gen(flaky(badFirst: 2)),
        throwsA(isA<GenerationException>()),
      );
    });

    test('self-check problems: one regeneration, then give up', () async {
      final once = flaky(badFirst: 0, problemRounds: 1);
      await gen(once);
      expect(once.prompts.length, 4);
      expect(once.prompts[2], contains('earlier draft'));
      final twice = flaky(badFirst: 0, problemRounds: 2);
      await expectLater(gen(twice), throwsA(isA<GenerationException>()));
      expect(twice.prompts.length, 4);
    });
  });
}
