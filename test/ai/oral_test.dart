import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:pl_test_prep/ai/examiner.dart';
import 'package:pl_test_prep/ai/generation.dart';
import 'package:pl_test_prep/ai/model_answer.dart';
import 'package:pl_test_prep/ai/oral_generation.dart';
import 'package:pl_test_prep/ai/oral_grading.dart';
import 'package:pl_test_prep/exam/oral_content.dart';
import 'package:pl_test_prep/exam/spec.dart';

final spec = ExamSpec.fromJson(
  jsonDecode(File('assets/specs/b1.json').readAsStringSync()) as Json,
);

class Stub {
  Stub(this.answer);
  final Json Function(int call, String schemaName) answer;
  final prompts = <String>[];
  final systems = <String>[];
  final schemas = <String>[];

  Future<Json> call({
    required String provider,
    required String apiKey,
    required String model,
    required String system,
    required String prompt,
    required String schemaName,
    required Json schema,
    String effort = 'low',
  }) async {
    prompts.add(prompt);
    systems.add(system);
    schemas.add(schemaName);
    return answer(prompts.length - 1, schemaName);
  }
}

Json scene() => {
  'place': 'park',
  'people': [
    for (var i = 0; i < 2; i++)
      {
        'appearance': 'młoda kobieta',
        'clothing': 'żółta kurtka',
        'emotion': 'radość',
        'relation': 'przyjaciółki',
        'profession': 'studentka',
      },
  ],
  'foreground': 'ławka',
  'background': 'drzewa',
  'leftRight': 'po lewej pies',
  'colours': 'zielony, żółty',
  'weather': 'słonecznie',
  'season': 'jesień',
  'timeOfDay': 'popołudnie',
  'mood': 'spokojny',
  'actions': ['siedzą na ławce', 'rozmawiają'],
  'before': 'spacer',
  'after': 'kawa',
  'description': 'Dwie kobiety siedzą w parku.',
};

Json validOral() {
  const variants = ['topic', 'topic_plan', 'opinion'];
  const roles = ['przyjaciel', 'klient', 'pacjent'];
  return {
    'warmup': ['Skąd Pani jest?', 'Co Pani robi?', 'Dlaczego Polski?'],
    'sets': [
      for (var i = 0; i < 3; i++)
        {
          'topic': spec.topics[i],
          'photo': {'instruction': photoInstruction, 'sceneSpec': scene()},
          'monologue': {
            'instruction': 'Proszę opowiedzieć o hobby.',
            'variant': variants[i],
            'points': variants[i] == 'topic_plan' ? ['kiedy', 'dlaczego'] : [],
          },
          'dialogue': {
            'situation': 'Dzwoni Pani do szkoły języka.',
            'candidateRole': roles[i],
            'examinerRole': 'sekretarka',
            'register': i == 0 ? 'informal' : 'formal',
            'goals': ['zapytać o cenę', 'umówić lekcję'],
          },
        },
    ],
  };
}

OralTest oral([void Function(Json j)? mutate]) {
  final j = validOral();
  mutate?.call(j);
  return OralTest.fromJson(j);
}

Json setAt(Json j, int i) => (j['sets'] as List)[i] as Json;

Future<({OralTest test, List<String> topics})> gen(
  Stub s, {
  List<String> avoid = const [],
}) => generateOralTest(
  spec: spec,
  provider: 'claude',
  apiKey: 'k',
  model: 'm',
  avoidTopics: avoid,
  random: Random(1),
  llm: s.call,
);

void main() {
  group('schema', () {
    void strict(Object? n) {
      if (n is Map) {
        if (n['type'] == 'object') {
          expect(n['additionalProperties'], false);
          expect(n['required'], n['properties'].keys.toList());
        }
        n.values.forEach(strict);
      } else if (n is List) {
        n.forEach(strict);
      }
    }

    test('objects are closed and fully required', () {
      strict(oralTestSchema(3));
    });

    test('content round-trips', () {
      final j = validOral();
      expect(OralTest.fromJson(j).toJson()['sets'], hasLength(3));
      expect(OralTest.fromJson(j).sets[0].photo.sceneSpec.toJson(), scene());
    });
  });

  group('validation', () {
    List<String> errs(void Function(Json j) m) =>
        validateOralTest(spec, oral(m));

    test('valid passes', () => expect(errs((_) {}), isEmpty));
    test('warm-up size', () {
      expect(errs((j) => (j['warmup'] as List).removeLast()), hasLength(1));
    });
    test('set count', () {
      expect(errs((j) => (j['sets'] as List).removeLast()), hasLength(1));
    });
    test('topic not in spec', () {
      expect(errs((j) => setAt(j, 0)['topic'] = 'x'), hasLength(1));
    });
    test('photo instruction fixed', () {
      expect(
        errs((j) => (setAt(j, 0)['photo'] as Json)['instruction'] = 'x'),
        hasLength(1),
      );
    });
    test('2-4 people', () {
      expect(
        errs(
          (j) =>
              ((setAt(j, 0)['photo'] as Json)['sceneSpec'] as Json)['people'] =
                  [scene()['people'][0]],
        ),
        hasLength(1),
      );
    });
    test('empty scene field', () {
      expect(
        errs(
          (j) => ((setAt(j, 0)['photo'] as Json)['sceneSpec'] as Json)['mood'] =
              ' ',
        ),
        hasLength(1),
      );
    });
    test('plan variant needs points', () {
      expect(
        errs((j) => (setAt(j, 1)['monologue'] as Json)['points'] = []),
        hasLength(1),
      );
    });
    test('topic variant must have no points', () {
      expect(
        errs((j) => (setAt(j, 0)['monologue'] as Json)['points'] = ['a', 'b']),
        hasLength(1),
      );
    });
    test('unknown role and register', () {
      expect(
        errs((j) => (setAt(j, 0)['dialogue'] as Json)['candidateRole'] = 'x'),
        hasLength(1),
      );
      expect(
        errs((j) => (setAt(j, 0)['dialogue'] as Json)['register'] = 'x'),
        hasLength(1),
      );
    });
    test('goals', () {
      expect(
        errs((j) => (setAt(j, 0)['dialogue'] as Json)['goals'] = ['a']),
        hasLength(1),
      );
    });
    test('variants, roles differ; both registers used', () {
      expect(
        errs(
          (j) => (setAt(j, 1)['monologue'] as Json)
            ..['variant'] = 'topic'
            ..['points'] = [],
        ),
        contains('monologue variant must differ between sets'),
      );
      expect(
        errs(
          (j) =>
              (setAt(j, 1)['dialogue'] as Json)['candidateRole'] = 'przyjaciel',
        ),
        contains('candidateRole must differ between sets'),
      );
      expect(
        errs((j) => (setAt(j, 0)['dialogue'] as Json)['register'] = 'formal'),
        contains('use both formal and informal dialogues'),
      );
    });
  });

  group('generation', () {
    Json problems(List<Json> p) => {'problems': p};

    test(
      '2 calls when everything is fine; distinct topics, avoid list',
      () async {
        final s = Stub((i, n) => n == 'problems' ? problems([]) : validOral());
        final avoid = spec.topics.skip(1).toList();
        final r = await gen(s, avoid: avoid);
        expect(s.prompts, hasLength(2));
        expect(s.schemas, ['oral_test', 'problems']);
        expect(s.systems[0], contains('ORAL task sets'));
        expect(s.systems[0], isNot(contains('PRZYKŁAD')));
        expect(r.topics, hasLength(3));
        expect(r.topics.toSet(), hasLength(3));
        expect(r.topics.first, spec.topics.first);
        expect(s.prompts[0], contains(r.topics[2]));
      },
    );

    test('invalid output is retried once with the errors', () async {
      final s = Stub((i, n) {
        if (n == 'problems') return problems([]);
        return i == 0 ? (validOral()..['warmup'] = ['x']) : validOral();
      });
      await gen(s);
      expect(s.prompts, hasLength(3));
      expect(s.prompts[1], contains('warmup needs 3-4'));
    });

    test('still invalid after the retry throws', () async {
      final s = Stub((i, n) => validOral()..['warmup'] = ['x']);
      await expectLater(gen(s), throwsA(isA<GenerationException>()));
      expect(s.prompts, hasLength(2));
    });

    test('self-check problems: one regeneration, then throws', () async {
      final s = Stub(
        (i, n) => n == 'problems'
            ? problems([
                {'task': 2, 'item': 0, 'problem': 'zła scena'},
              ])
            : validOral(),
      );
      await expectLater(gen(s), throwsA(isA<GenerationException>()));
      expect(s.prompts, hasLength(4));
      expect(s.prompts[2], contains('set 2: zła scena'));
    });

    test('regeneration that passes the second check succeeds', () async {
      var checks = 0;
      final s = Stub(
        (i, n) => n == 'problems'
            ? problems([
                if (++checks == 1) {'task': 1, 'item': 0, 'problem': 'p'},
              ])
            : validOral(),
      );
      await gen(s);
      expect(s.prompts, hasLength(4));
    });
  });

  group('examiner', () {
    final test0 = oral();
    String sys(OralPhase p, int left) => examinerSystem(
      spec: spec,
      test: test0,
      setIndex: 0,
      phase: p,
      secondsLeft: left,
    );

    test('prompt carries the phase rules', () {
      expect(sys(OralPhase.warmup, 60), contains('Skąd Pani jest?'));
      final photo = sys(OralPhase.photo, 200);
      expect(photo, contains(photoInstruction));
      expect(photo, contains('follow-up'));
      expect(photo, contains('żółta kurtka')); // the sceneSpec
      expect(
        sys(OralPhase.monologue, 200),
        contains('Proszę opowiedzieć o hobby.'),
      );
      final d = sys(OralPhase.dialogue, 200);
      expect(d, contains('sekretarka'));
      expect(d, contains('ty')); // informal set 0
      expect(d, contains('zapytać o cenę'));
      expect(d, contains('ONLY Polish'));
    });

    test('time left and closing phrase', () {
      expect(sys(OralPhase.photo, 120), contains('120 seconds'));
      expect(sys(OralPhase.photo, 120), isNot(contains('Time is up')));
      final up = sys(OralPhase.photo, -5);
      expect(up, contains('0 seconds'));
      expect(up, contains('Time is up'));
      expect(up, contains(closingPhrase));
    });

    OralTurn t(bool ex, String s) =>
        OralTurn(phase: OralPhase.photo, examiner: ex, text: s, seconds: 0);

    test('messages: user-first, alternating, merged', () {
      expect(examinerMessages([]).map((m) => m['role']), ['user']);
      expect(
        examinerMessages([
          t(true, 'a'),
          t(false, 'b'),
          t(false, 'c'),
          t(true, 'd'),
        ]).map((m) => '${m['role']}:${m['text']}'),
        [
          'user:(Egzamin się zaczyna.)',
          'assistant:a',
          'user:b c',
          'assistant:d',
          'user:(Cisza.)',
        ],
      );
    });

    test('turn calls the model and trims', () async {
      String? system_;
      List<Map<String, String>>? msgs;
      final r = await examinerTurn(
        spec: spec,
        test: test0,
        setIndex: 1,
        phase: OralPhase.monologue,
        turns: [],
        secondsLeft: 90,
        provider: 'claude',
        apiKey: 'k',
        model: 'm',
        generate:
            ({
              required provider,
              required apiKey,
              required model,
              required system,
              required messages,
            }) async {
              (system_, msgs) = (system, messages);
              return ' Proszę zaczynać. \n';
            },
      );
      expect(r, 'Proszę zaczynać.');
      expect(system_, contains('90 seconds'));
      expect(msgs, hasLength(1));
    });
  });

  group('grading', () {
    Json assessment(num v, {List<Json> errors = const []}) => {
      'scores': {
        for (final c in [
          'communication',
          'task_completion',
          'grammar',
          'vocabulary',
        ])
          c: v,
      },
      'reasons': {
        for (final c in [
          'communication',
          'task_completion',
          'grammar',
          'vocabulary',
        ])
          c: 'ok',
      },
      'errors': errors,
      'missing': [
        {'criterion': 'grammar', 'what': 'przypadki'},
      ],
      'examinerComment': 'Dobrze.',
      'commentTranslation': 'Good.',
    };
    Json err(String q) => {
      'quote': q,
      'category': 'grammar',
      'correction': 'c',
      'explanation': 'e',
    };

    Future<OralGrade> grade(Stub s) => gradeOral(
      spec: spec,
      test: oral(),
      setIndex: 0,
      turns: [
        OralTurn(
          phase: OralPhase.photo,
          examiner: false,
          text: 'Na zdjęciu widzę dwie kobiety.',
          seconds: 12,
        ),
      ],
      nativeLanguage: 'English',
      provider: 'claude',
      apiKey: 'k',
      model: 'm',
      llm: s.call,
    );

    test('rounds, clamps, sums; pronunciation not assessed', () async {
      final s = Stub((i, n) => i == 0 ? assessment(3.9) : assessment(-1));
      final g = await grade(s);
      expect(g.a.scores['grammar'], 4); // 3.9 -> 4.0 (step 0.25)
      expect(g.b.scores['grammar'], 0); // clamped
      expect(g.perCriterion().keys, hasLength(4));
      expect(g.perCriterion().containsKey('pronunciation'), isFalse);
      expect(g.total(), 16);
      expect(g.maxPoints(spec.oral), 32);
      expect(g.percent(spec.oral), 0.5);
    });

    test('snaps to quarter points and clamps above the maximum', () async {
      final s = Stub((i, n) => assessment(i == 0 ? 2.4 : 9));
      final g = await grade(s);
      expect(g.a.scores['vocabulary'], 2.5);
      expect(g.b.scores['vocabulary'], 4);
    });

    test(
      'prompt has the timed transcript, scene and no pronunciation',
      () async {
        final s = Stub((i, n) => assessment(2));
        await grade(s);
        expect(s.prompts, hasLength(2));
        expect(s.prompts[0], contains('[12s] CANDIDATE: Na zdjęciu'));
        expect(s.prompts[0], contains('żółta kurtka'));
        expect(s.systems[0], isNot(contains('- pronunciation')));
        expect(s.systems[0], contains('0 to 4.0'));
      },
    );

    test('errors are merged, duplicates removed', () async {
      final s = Stub(
        (i, n) =>
            assessment(2, errors: [err(i == 0 ? 'Ala' : 'ala'), err('x$i')]),
      );
      final g = await grade(s);
      expect(g.errors.map((e) => e.quote), ['Ala', 'x0', 'x1']);
    });

    test('malformed assessment throws', () async {
      final s = Stub((i, n) => {'scores': {}});
      await expectLater(grade(s), throwsA(isA<GenerationException>()));
    });
  });

  group('oral model answers', () {
    Future<String> answer(Stub s, OralPhase p) => generateOralModelAnswer(
      spec: spec,
      set: oral().sets[1],
      phase: p,
      provider: 'claude',
      apiKey: 'k',
      model: 'm',
      llm: s.call,
    );

    test('one call per task type with its pattern', () async {
      final s = Stub((i, n) => {'text': 'tekst'});
      expect(await answer(s, OralPhase.photo), 'tekst');
      await answer(s, OralPhase.monologue);
      await answer(s, OralPhase.dialogue);
      expect(s.prompts[0], contains('general to detail'));
      expect(s.prompts[0], contains('żółta kurtka'));
      expect(s.prompts[1], contains('Points: kiedy; dlaczego'));
      expect(s.prompts[1], contains('introduction'));
      expect(s.prompts[2], contains('Zdający:'));
      expect(s.prompts[2], contains('Register: formal'));
    });

    test('empty text and warm-up are rejected', () async {
      await expectLater(
        answer(Stub((i, n) => {'text': ' '}), OralPhase.photo),
        throwsA(isA<GenerationException>()),
      );
      await expectLater(
        answer(Stub((i, n) => {'text': 'x'}), OralPhase.warmup),
        throwsArgumentError,
      );
    });
  });
}
