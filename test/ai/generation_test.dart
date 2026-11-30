import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pl_test_prep/ai/generation.dart';
import 'package:pl_test_prep/app/exam_providers.dart' show oralOf, oralReady;
import 'package:pl_test_prep/exam/content.dart';
import 'package:pl_test_prep/exam/generate_test.dart';
import 'package:pl_test_prep/exam/spec.dart';
import 'package:pl_test_prep/storage/database.dart';

import 'listening_fixture.dart';
import 'oral_test.dart' show validOral;
import 'writing_test.dart' show validSets;

final spec = ExamSpec.fromJson(
  jsonDecode(File('assets/specs/b1.json').readAsStringSync()) as Json,
);

Module mod(String id) => spec.written.modules.firstWhere((m) => m.id == id);

const alias = {'mc_fragments': 'mc', 'match_titles': 'matching'};

Json item(String prompt, List<String> options, List<String> answers) => {
  'prompt': prompt,
  'options': options,
  'answers': answers,
};

/// A module JSON that satisfies every rule, built from the spec.
Json valid(String id) {
  final m = mod(id);
  return {
    for (var n = 0; n < m.tasks.length; n++)
      't${n + 1}': () {
        final t = m.tasks[n];
        final type = alias[t.type] ?? t.type;
        final choice = {'mc', 'lexical_choice', 'choose_form'}.contains(type);
        final index = {'matching', 'insert_fragments'}.contains(type);
        final boxSize = t.items + 1 + (t.distractors ?? 0);
        Json mk(int i) => item(
          '[$i]',
          choice ? ['a', 'b', 'c'] : [],
          choice
              ? ['0']
              : index
              ? ['$i']
              : [type == 'true_false' ? 'TAK' : 'odpowiedź'],
        );
        return {
          'type': type,
          'instruction': 'Proszę – zgodnie z przykładem – wykonać zadanie.',
          'passage': List.generate(t.items + 1, (i) => '[$i]').join(' '),
          'box': type == 'fill_from_box' || index
              ? List.generate(boxSize, (i) => 'w$i')
              : [],
          'example': mk(0),
          'items': [for (var i = 1; i <= t.items; i++) mk(i)],
        };
      }(),
  };
}

Json noProblems() => {'problems': <Json>[]};

class Stub {
  Stub(this.answer);
  // Called with the schema name ('reading', 'grammar' or 'problems').
  final Json Function(String name, String prompt) answer;
  final prompts = <String>[];
  final schemas = <Json>[];
  final efforts = <String>[];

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
    schemas.add(schema);
    efforts.add(effort);
    return answer(schemaName, prompt);
  }
}

Future<({ModuleContent content, List<String> topics})> gen(
  Stub s, {
  String id = 'reading',
  List<String> avoid = const [],
  int seed = 1,
}) => generateModule(
  spec: spec,
  moduleId: id,
  provider: 'claude',
  apiKey: 'k',
  model: 'm',
  avoidTopics: avoid,
  random: Random(seed),
  llm: s.call,
);

void main() {
  Stub good() => Stub(
    (n, _) => n == 'problems'
        ? noProblems()
        : n == 'listening'
        ? validListening(mod('listening'))
        : n == 'writing_sets'
        ? validSets()
        : n == 'oral_test'
        ? validOral()
        : valid(n),
  );

  test(
    'schema has t1..tN in spec order with the content task schemas',
    () async {
      for (final id in ['reading', 'grammar']) {
        final s = good();
        final r = await gen(s, id: id);
        final m = mod(id);
        final schema = s.schemas.first;
        expect(schema['required'], [
          for (var i = 1; i <= m.tasks.length; i++) 't$i',
        ]);
        final props = schema['properties'] as Json;
        expect(props.keys.toList(), schema['required']);
        for (var i = 0; i < m.tasks.length; i++) {
          final type = alias[m.tasks[i].type] ?? m.tasks[i].type;
          expect(props['t${i + 1}'], taskSchemas[type]);
        }
        expect(r.content.tasks.length, m.tasks.length);
        expect(s.efforts, ['medium', 'medium']);
        if (id == 'grammar') {
          expect(s.prompts.first, contains('area: declension'));
        }
        expect(s.prompts.length, 2, reason: 'generate + self-check');
      }
    },
  );

  test(
    'topics come from the spec, avoid list respected and in prompt',
    () async {
      final avoid = spec.topics.sublist(2);
      for (var seed = 0; seed < 20; seed++) {
        final s = good();
        final r = await gen(s, avoid: avoid, seed: seed);
        expect(r.topics, isNotEmpty);
        expect(r.topics.length, lessThanOrEqualTo(2));
        expect(
          r.topics.toSet().difference(spec.topics.sublist(0, 2).toSet()),
          isEmpty,
        );
        for (final t in r.topics) {
          expect(s.prompts.first, contains(t));
        }
      }
      final r = await gen(good(), avoid: spec.topics);
      expect(spec.topics, containsAll(r.topics));
    },
  );

  group('validation', () {
    // Each case breaks one rule of the reading/grammar module.
    final cases = <String, (String, void Function(Json))>{
      'item count': ('reading', (j) => (j['t1']['items'] as List).removeLast()),
      'option count': (
        'reading',
        (j) => j['t1']['items'][0]['options'].removeLast(),
      ),
      'box size': ('reading', (j) => j['t3']['box'].removeLast()),
      'answer out of range': (
        'reading',
        (j) => j['t1']['items'][0]['answers'] = ['3'],
      ),
      'two correct options': (
        'reading',
        (j) => j['t1']['items'][0]['answers'] = ['0', '1'],
      ),
      'true/false value': (
        'reading',
        (j) => j['t2']['items'][0]['answers'] = ['TRUE'],
      ),
      'box entry reused': (
        'reading',
        (j) => j['t4']['items'][1]['answers'] = ['1'],
      ),
      'missing gap marker': (
        'reading',
        (j) => j['t3']['passage'] = '[0] [1] [2]',
      ),
      'empty accepted answers': (
        'grammar',
        (j) => j['t4']['items'][0]['answers'] = [],
      ),
      'blank accepted answer': (
        'grammar',
        (j) => j['t4']['items'][0]['answers'] = [' '],
      ),
      'example missing': (
        'grammar',
        (j) => j['t1']['example'] = item('', [], []),
      ),
      'task type': ('grammar', (j) => j['t1']['type'] = 'mc'),
    };

    test('valid modules pass', () {
      for (final id in ['reading', 'grammar']) {
        expect(
          validateModule(
            mod(id),
            ModuleContent(
              id: id,
              tasks: [
                for (var i = 1; i <= mod(id).tasks.length; i++)
                  TaskContent.fromJson(valid(id)['t$i'] as Json),
              ],
            ),
          ),
          isEmpty,
        );
      }
    });

    cases.forEach((name, c) {
      test(name, () {
        final (id, mutate) = c;
        final j = valid(id);
        mutate(j);
        final errors = validateModule(
          mod(id),
          ModuleContent(
            id: id,
            tasks: [
              for (var i = 1; i <= mod(id).tasks.length; i++)
                TaskContent.fromJson(j['t$i'] as Json),
            ],
          ),
        );
        expect(errors, isNotEmpty, reason: name);
      });
    });

    test('retry carries the errors once, then succeeds', () async {
      var n = 0;
      final s = Stub((name, _) {
        if (name == 'problems') return noProblems();
        final j = valid(name);
        if (n++ == 0) j['t1']['items'].removeLast();
        return j;
      });
      await gen(s);
      expect(s.prompts.length, 3);
      expect(s.prompts[1], contains('t1: expected 5 items, got 4'));
    });

    test('persistent invalid output throws after one retry', () async {
      final s = Stub((name, _) => valid(name)..['t1']['items'].removeLast());
      await expectLater(gen(s), throwsA(isA<GenerationException>()));
      expect(s.prompts.length, 2);
    });
  });

  group('self-check', () {
    test('problems trigger exactly one regeneration', () async {
      var checks = 0;
      final s = Stub((name, _) {
        if (name != 'problems') return valid(name);
        return checks++ == 0
            ? {
                'problems': [
                  {'task': 2, 'item': 3, 'problem': 'dwie poprawne odpowiedzi'},
                ],
              }
            : noProblems();
      });
      await gen(s);
      expect(s.prompts.length, 4);
      expect(s.prompts[2], contains('t2 item 3: dwie poprawne odpowiedzi'));
    });

    test('persistent problems throw', () async {
      final s = Stub(
        (name, _) => name != 'problems'
            ? valid(name)
            : {
                'problems': [
                  {'task': 1, 'item': 1, 'problem': 'zły klucz'},
                ],
              },
      );
      await expectLater(gen(s), throwsA(isA<GenerationException>()));
      expect(s.prompts.length, 4);
    });
  });

  group('generateWrittenTest', () {
    late ProfileDatabase db;
    setUp(() => db = ProfileDatabase.forTesting(NativeDatabase.memory()));
    tearDown(() => db.close());

    test('writes ready with the three modules and their topics', () async {
      final s = good();
      final id = await generateWrittenTest(
        db,
        spec,
        provider: 'claude',
        apiKey: 'k',
        model: 'm',
        random: Random(3),
        llm: s.call,
      );
      final row = await db.select(db.test).getSingle();
      expect(row.id, id);
      expect(row.status, 'ready');
      expect(row.source, 'generated');
      expect(row.level, 'B1');
      final content = WrittenContent.fromJson(
        jsonDecode(row.contentJson) as Json,
      );
      expect(content.modules.map((m) => m.id), [
        'listening',
        'reading',
        'grammar',
      ]);
      expect(jsonDecode(row.topicsJson) as List, isNotEmpty);
      // The sets are kept under their own key; their topics are avoided later.
      expect(content.writing, hasLength(3));
      expect(content.writing.first.a.textType, 'zyczenia');
      expect((jsonDecode(row.contentJson) as Json).keys, [
        'modules',
        'writing',
        'oral',
      ]);
      // The oral test is stored without photos; the image pipeline adds them.
      expect(oralOf(row.contentJson)!.sets, hasLength(3));
      expect(oralReady(oralOf(row.contentJson)!), isFalse);
    });

    test('a test stored without writing has no writing module', () {
      final c = WrittenContent.fromJson({'modules': []});
      expect(c.writing, isEmpty);
      expect(c.toJson().containsKey('writing'), isFalse);
    });

    test('avoids topics of existing tests', () async {
      final seen = spec.topics.sublist(1);
      await db
          .into(db.test)
          .insert(
            TestCompanion.insert(
              id: 'old',
              source: 'generated',
              level: 'B1',
              specVersion: 1,
              createdAt: DateTime(2026),
              status: 'ready',
              topicsJson: jsonEncode(seen),
              contentJson: '{}',
            ),
          );
      await generateWrittenTest(
        db,
        spec,
        provider: 'claude',
        apiKey: 'k',
        model: 'm',
        random: Random(3),
        llm: good().call,
      );
      final row = await (db.select(
        db.test,
      )..where((t) => t.id.isNotValue('old'))).getSingle();
      // Listening, generated first, takes the only unseen topic.
      expect((jsonDecode(row.topicsJson) as List).first, spec.topics.first);
    });

    test('marks the row failed and rethrows on error', () async {
      final s = Stub((name, _) => throw StateError('boom'));
      await expectLater(
        generateWrittenTest(
          db,
          spec,
          provider: 'claude',
          apiKey: 'k',
          model: 'm',
          random: Random(1),
          llm: s.call,
        ),
        throwsStateError,
      );
      final row = await db.select(db.test).getSingle();
      expect(row.status, 'failed');
    });
  });
}
