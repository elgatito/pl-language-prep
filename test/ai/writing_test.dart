import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:pl_test_prep/ai/generation.dart';
import 'package:pl_test_prep/ai/llm.dart';
import 'package:pl_test_prep/ai/model_answer.dart';
import 'package:pl_test_prep/ai/transcription.dart';
import 'package:pl_test_prep/ai/writing_forms.dart';
import 'package:pl_test_prep/ai/writing_generation.dart';
import 'package:pl_test_prep/ai/writing_grading.dart';
import 'package:pl_test_prep/exam/spec.dart';
import 'package:pl_test_prep/exam/writing_content.dart';

final spec = ExamSpec.fromJson(
  jsonDecode(File('assets/specs/b1.json').readAsStringSync()) as Json,
);

class Stub {
  Stub(this.answer);
  final Json Function(int call) answer;
  final prompts = <String>[];
  final efforts = <String>[];
  List<Attachment> attachments = [];

  Future<Json> call({
    required String provider,
    required String apiKey,
    required String model,
    required String system,
    required String prompt,
    required String schemaName,
    required Json schema,
    String effort = 'low',
    List<Attachment> attachments = const [],
  }) async {
    prompts.add(prompt);
    efforts.add(effort);
    this.attachments = attachments;
    return answer(prompts.length - 1);
  }
}

Json task(String type, int words, {String photo = ''}) => {
  'instruction': 'Proszę napisać tekst. $words słów',
  'textType': type,
  'targetWords': words,
  'photoSpec': photo,
};

const shorts = ['zyczenia', 'pozdrowienia', 'ogloszenie'];
const longs = ['list_nieformalny', 'sprawozdanie', 'opowiadanie'];

Json validSets() => {
  'sets': [
    for (var i = 0; i < 3; i++)
      {
        'a': task(shorts[i], 40),
        'b': task(longs[i], 160, photo: i == 2 ? 'Rodzina na statku.' : ''),
      },
  ],
};

List<WritingSet> parse(Json j) => [
  for (final s in j['sets'] as List) WritingSet.fromJson(s as Json),
];

Future<List<WritingSet>> gen(Stub s, {List<String> avoid = const []}) async =>
    (await generateWritingSets(
      spec: spec,
      provider: 'claude',
      apiKey: 'k',
      model: 'm',
      avoidTopics: avoid,
      random: Random(1),
      llm: s.call,
    )).sets;

void main() {
  test('every spec text type has a form card', () {
    expect(writingForms.keys.toSet(), spec.textTypes.toSet());
    expect(writingForms['zyczenia'], contains('signature'));
  });

  group('set validation', () {
    List<String> errs(void Function(Json j) mutate) {
      final j = validSets();
      mutate(j);
      return validateWritingSets(spec, parse(j));
    }

    Json at(Json j, int set, String k) =>
        ((j['sets'] as List)[set] as Json)[k] as Json;

    test('valid sets pass', () => expect(errs((_) {}), isEmpty));
    test('wrong number of sets', () {
      expect(errs((j) => (j['sets'] as List).removeLast()), hasLength(1));
    });
    test('unknown text type', () {
      expect(errs((j) => at(j, 0, 'a')['textType'] = 'wiersz'), hasLength(1));
    });
    test('short/long form mixed up', () {
      expect(
        errs((j) => at(j, 0, 'b')['textType'] = 'zaproszenie'),
        anyElement(contains('short form')),
      );
    });
    test('words outside the spec range', () {
      expect(
        errs((j) {
          at(j, 0, 'a')
            ..['targetWords'] = 80
            ..['instruction'] = 'Napisz. 80 słów';
        }),
        ['set 1a: targetWords must be 25-50'],
      );
    });
    test('instruction lacks the number', () {
      expect(errs((j) => at(j, 1, 'b')['instruction'] = 'Napisz.'), [
        'set 2b: instruction must end with "160 słów"',
      ]);
    });
    test('photo on task a', () {
      expect(errs((j) => at(j, 0, 'a')['photoSpec'] = 'Scena'), [
        'set 1a: photoSpec is not allowed',
      ]);
    });
    test('repeated text type across sets', () {
      expect(errs((j) => at(j, 1, 'b')['textType'] = longs[0]), [
        'task b: text types must differ between sets',
      ]);
    });
  });

  group('set generation', () {
    test('one call, medium effort, topics avoided, photo kept', () async {
      final s = Stub((_) => validSets());
      final avoid = spec.topics.sublist(2);
      final sets = await gen(s, avoid: avoid);
      expect(s.prompts, hasLength(1));
      expect(s.efforts, ['medium']);
      expect(sets[2].b.photoSpec, 'Rodzina na statku.');
      expect(sets[0].b.photoSpec, isNull);
      for (final t in avoid) {
        expect(s.prompts.first, isNot(contains(t)));
      }
    });

    test('retries once with the errors, then succeeds', () async {
      final s = Stub((n) {
        final j = validSets();
        if (n == 0) (j['sets'] as List).removeLast();
        return j;
      });
      expect(await gen(s), hasLength(3));
      expect(s.prompts[1], contains('expected 3 sets, got 2'));
    });

    test('persistent invalid output and schema mismatch throw', () async {
      final bad = Stub((_) => {'sets': []});
      await expectLater(gen(bad), throwsA(isA<GenerationException>()));
      expect(bad.prompts, hasLength(2));
      final junk = Stub((_) => {'x': 1});
      await expectLater(gen(junk), throwsA(isA<GenerationException>()));
    });
  });

  group('grading', () {
    final set = parse(validSets()).first;
    const subs = {
      'content': 2.5,
      'form': 1.5,
      'length': 1.0,
      'lexis': 2.0,
      'syntax': 2.0,
      'style': 1.0,
      'grammar': 3.5,
      'orthography_punctuation': 1.5,
    };

    Json assessor(Map<String, num> scores, List<Json> errors) => {
      'scores': scores,
      'reasons': {for (final k in subs.keys) k: 'powód'},
      'errors': errors,
      'missing': [
        {'criterion': 'form', 'what': 'brak daty'},
      ],
      'examinerComment': 'Praca dobra.',
      'commentTranslation': 'Good work.',
    };
    Json err(String q, String c) => {
      'quote': q,
      'category': c,
      'correction': 'x',
      'explanation': 'y',
    };

    Future<WritingGrade> grade(Stub s) => gradeWriting(
      spec: spec,
      set: set,
      textA: 'Kochana Haniu! Pozdrawiam cię.',
      textB: 'To jest [nieczytelne] tekst.',
      nativeLanguage: 'Russian',
      provider: 'claude',
      apiKey: 'k',
      model: 'm',
      llm: s.call,
    );

    test('rounds to 0.25, clamps, sums A+B, merges and dedupes', () async {
      final s = Stub(
        (n) => n == 0
            ? assessor(
                {
                  ...subs,
                  'content': 2.6,
                  'form': 9,
                  'length': -1,
                  'style': 0.4,
                },
                [err('cię', 'orthography'), err('Cię', 'orthography')],
              )
            : assessor(
                {...subs, 'content': 2.0, 'grammar': 3.1},
                [err('cię', 'orthography'), err('cię', 'grammar')],
              ),
      );
      final g = await grade(s);
      expect(g.a.scores['content'], 2.5); // 2.6 -> 2.5
      expect(g.a.scores['form'], 1.5); // clamped to max
      expect(g.a.scores['length'], 0); // clamped to 0
      expect(g.a.scores['style'], 0.5); // 0.4 -> 0.5
      expect(g.b.scores['grammar'], 3.0); // 3.1 -> 3.0
      final w = spec.written.writing!;
      final per = g.perCriterion(w);
      expect(per['task_completion'], (2.5 + 2.0) + (1.5 + 1.5) + (0 + 1));
      expect(per['language_means'], (2 + 2) + (0.5 + 2) + (2 + 1));
      expect(per['correctness'], (3.5 + 3.0) + (1.5 + 1.5));
      expect(g.total(w), per.values.reduce((a, b) => a + b));
      // A has two quotes differing only in case, B repeats one: 2 remain.
      expect(g.errors.map((e) => e.category), ['orthography', 'grammar']);
      expect(g.a.missing, ['form: brak daty']);
    });

    test('two parallel calls, same prompt with counts and tolerance', () async {
      final s = Stub((_) => assessor(subs, []));
      await grade(s);
      expect(s.prompts, hasLength(2));
      expect(s.prompts[0], s.prompts[1]);
      expect(s.efforts, ['medium', 'medium']);
      expect(s.prompts[0], contains('task a: 4 words, required 40'));
      expect(s.prompts[0], contains('task b: 4 words, required 160, OUTSIDE'));
      expect(s.prompts[0], contains(writingForms['zyczenia']!));
    });

    test('malformed assessment throws', () async {
      final s = Stub((_) => {'scores': {}});
      await expectLater(grade(s), throwsA(isA<GenerationException>()));
    });
  });

  group('transcription', () {
    Future<({String a, String b, List<String> notes})> run(Stub s) =>
        transcribePages(
          pages: const [
            Attachment([1], 'image/png'),
          ],
          provider: 'claude',
          apiKey: 'k',
          model: 'm',
          llm: s.call,
        );

    test('passes pages at medium effort and returns the parts', () async {
      final s = Stub(
        (_) => {
          'a': 'Cześć!',
          'b': 'Ala [nieczytelne]',
          'notes': ['page 2 blurry'],
        },
      );
      final r = await run(s);
      expect(r.a, 'Cześć!');
      expect(r.b, 'Ala [nieczytelne]');
      expect(r.notes, ['page 2 blurry']);
      expect(s.attachments, hasLength(1));
      expect(s.efforts, ['medium']);
    });

    test('schema mismatch and empty pages throw', () async {
      await expectLater(
        run(Stub((_) => {'a': 'x'})),
        throwsA(isA<GenerationException>()),
      );
      await expectLater(
        transcribePages(
          pages: const [],
          provider: 'claude',
          apiKey: 'k',
          model: 'm',
        ),
        throwsA(isA<GenerationException>()),
      );
    });
  });

  group('model answer', () {
    final t = parse(validSets()).first.a;
    Future<String> run(Stub s) => generateModelAnswer(
      spec: spec,
      task: t,
      provider: 'claude',
      apiKey: 'k',
      model: 'm',
      llm: s.call,
    );

    test('one call with form card and length', () async {
      final s = Stub((_) => {'text': 'Kraków, 1.05.\nDrodzy!'});
      expect(await run(s), startsWith('Kraków'));
      expect(s.prompts.single, contains(writingForms['zyczenia']!));
      expect(s.prompts.single, contains('40 words'));
    });

    test('empty text throws', () async {
      await expectLater(
        run(Stub((_) => {'text': ' '})),
        throwsA(isA<GenerationException>()),
      );
    });
  });
}
