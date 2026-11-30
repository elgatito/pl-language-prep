import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pl_test_prep/exam/content.dart';
import 'package:pl_test_prep/exam/spec.dart';

void main() {
  test('content round-trips through JSON', () {
    final c = WrittenContent([
      ModuleContent(
        id: 'grammar',
        tasks: [
          TaskContent(
            type: 'fill_from_box',
            instruction: 'Uzupełnij.',
            passage: '',
            box: ['i', 'ale'],
            example: Item(prompt: 'A [0] B', options: [], answers: ['i']),
            items: [
              Item(prompt: 'C [1] D', options: [], answers: ['ale']),
            ],
          ),
        ],
      ),
    ]);
    final back = WrittenContent.fromJson(
      jsonDecode(jsonEncode(c.toJson())) as Json,
    );
    expect(back.toJson(), c.toJson());
  });

  test('every B1 spec task type has a content type', () {
    final spec = jsonDecode(File('assets/specs/b1.json').readAsStringSync());
    // Spec names for the same shape as a content type.
    const alias = {'mc_fragments': 'mc', 'match_titles': 'matching'};
    for (final m in (spec['written']['modules'] as List).where(
      (m) => m['id'] == 'reading' || m['id'] == 'grammar',
    )) {
      for (final t in m['tasks'] as List) {
        final type = alias[t['type']] ?? t['type'];
        expect(taskTypes, contains(type));
      }
    }
  });

  test(
    'schemas fit structured outputs: closed objects, all fields required',
    () {
      void check(Object? node) {
        if (node is List) node.forEach(check);
        if (node is! Map) return;
        if (node['type'] == 'object') {
          expect(node['additionalProperties'], false);
          expect(
            (node['required'] as List).toSet(),
            (node['properties'] as Map).keys.toSet(),
          );
        }
        for (final banned in ['minItems', 'maxItems', 'minimum', 'maximum']) {
          expect(node.containsKey(banned), isFalse);
        }
        node.values.forEach(check);
      }

      expect(taskSchemas.keys, taskTypes);
      taskSchemas.forEach((type, schema) {
        check(schema);
        expect((schema['properties'] as Map)['type'], {
          'type': 'string',
          'enum': [type],
        });
      });
    },
  );
}
