import 'package:flutter_test/flutter_test.dart';
import 'package:pl_test_prep/exam/content.dart';
import 'package:pl_test_prep/exam/scoring.dart';
import 'package:pl_test_prep/exam/spec.dart';

Item open(List<String> answers) =>
    Item(prompt: '', options: [], answers: answers);

void main() {
  group('normalize / isCorrect', () {
    test('diacritics are not ignored', () {
      expect(isCorrect(open(['łódź']), 'lodz'), isFalse);
      expect(isCorrect(open(['łódź']), 'łódź'), isTrue);
    });

    test('case is ignored', () {
      expect(isCorrect(open(['Ale']), 'ALE'), isTrue);
      expect(isCorrect(open(['żółć']), 'ŻÓŁĆ'), isTrue);
    });

    test('whitespace is trimmed and collapsed', () {
      expect(isCorrect(open(['w domu']), '  w \t domu\n'), isTrue);
    });

    test('decomposed input equals composed (NFC)', () {
      expect(isCorrect(open(['być']), 'býc'), isFalse); // by + ć split
      expect(isCorrect(open(['się']), 'się'), isTrue);
      expect(isCorrect(open(['ż']), 'ż'), isTrue);
    });

    test('any accepted answer counts; unanswered and wrong do not', () {
      final item = open(['pójdę', 'pójdę do kina']);
      expect(isCorrect(item, 'pójdę do kina'), isTrue);
      expect(isCorrect(item, 'poszedłem'), isFalse);
      expect(isCorrect(item, null), isFalse);
    });
  });

  group('scoreModule', () {
    final spec = Module.fromJson({
      'id': 'grammar',
      'minutes': 45,
      'maxPoints': 3,
      'tasks': [
        {'type': 'choose_form', 'items': 2, 'points': 0.5},
        {'type': 'transform', 'items': 2, 'points': 1},
      ],
    });
    TaskContent task(String type, int n) => TaskContent(
      type: type,
      instruction: '',
      passage: '',
      box: [],
      example: open(['x']),
      items: [
        for (var i = 0; i < n; i++) open(['a$i']),
      ],
    );
    final content = ModuleContent(
      id: 'grammar',
      tasks: [task('choose_form', 2), task('transform', 2)],
    );

    test('half and whole points add up; example is not scored', () {
      final s = scoreModule(spec, content, {
        'grammar/0/0': 'a0',
        'grammar/0/1': 'wrong',
        'grammar/1/0': 'A0',
        'grammar/1/1': 'a1',
      });
      expect(s.score, 2.5);
      expect(s.max, 3);
    });

    test('no answers score 0', () {
      expect(scoreModule(spec, content, {}).score, 0);
    });

    test('disputed items leave both score and max', () {
      final s = scoreModule(
        spec,
        content,
        {'grammar/0/0': 'a0', 'grammar/1/0': 'wrong'},
        {'grammar/0/1', 'grammar/1/0'},
      );
      expect(s.score, 0.5);
      expect(s.max, 1.5);
    });
  });

  group('evaluate', () {
    test('each_module: one failing module fails the exam', () {
      final v = evaluate('each_module', 0.5, [
        Part('listening', 'written', 15, 30),
        Part('reading', 'written', 14.5, 30),
        Part('oral', 'oral', 40, 40),
      ]);
      expect(v.map((e) => e.passed), [true, false, true]);
      expect(v[1].missing, 0.5);
      expect(v[0].missing, 0);
    });

    test('aggregate: written modules are summed, oral judged apart', () {
      final parts = [
        Part('listening', 'written', 5, 30),
        Part('reading', 'written', 25, 30),
        Part('oral', 'oral', 19, 40),
      ];
      final v = evaluate('aggregate', 0.5, parts);
      expect(v.map((e) => e.id), ['written', 'oral']);
      expect(v[0].passed, isTrue); // 30 of 60
      expect(v[1].passed, isFalse);
      expect(v[1].missing, 1);
    });

    test('0.6 threshold has no floating point surprise', () {
      final v = evaluate('each_module', 0.6, [Part('m', 'written', 18, 30)]);
      expect(v.single.passed, isTrue);
      final w = evaluate('each_module', 0.6, [Part('m', 'written', 17.5, 30)]);
      expect(w.single.passed, isFalse);
      expect(w.single.missing, 0.5);
    });
  });
}
