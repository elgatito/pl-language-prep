import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:pl_test_prep/ai/photo_pack.dart';

PackPhoto _p(String id, List<int> topics) => PackPhoto(
  id: id,
  file: '$id.jpg',
  topics: topics,
  tags: const [],
  sceneSpec: 's',
);

void main() {
  final photos = [
    _p('a', [1, 2]),
    _p('b', [2]),
    _p('c', [3]),
  ];
  final rnd = Random(1);

  test('prefers topic match that is not avoided', () {
    for (var i = 0; i < 20; i++) {
      expect(pickPackPhoto(photos, 2, {'a'}, rnd).id, 'b');
    }
  });

  test('falls back to any non-avoided, then any', () {
    expect(pickPackPhoto(photos, 2, {'a', 'b'}, rnd).id, 'c');
    expect(pickPackPhoto(photos, 3, {'c'}, rnd).id, isNot('c'));
    expect(pickPackPhoto(photos, 1, {'a', 'b', 'c'}, rnd), isNotNull);
  });

  test('assets/photos/photos.json is valid and licensed', () {
    final raw = File('assets/photos/photos.json').readAsStringSync();
    final list = (jsonDecode(raw) as Map)['photos'] as List;
    final parsed = parsePhotoPack(raw);
    expect(parsed.length, list.length);
    expect({for (final p in parsed) p.id}.length, parsed.length);
    final covered = <int>{};
    for (var i = 0; i < parsed.length; i++) {
      final p = parsed[i];
      final j = list[i] as Map;
      final f = File('assets/photos/${p.file}');
      expect(f.existsSync(), isTrue, reason: p.id);
      expect(f.lengthSync(), lessThan(300 * 1024), reason: p.id);
      expect(['CC0', 'Public domain'], contains(j['license']), reason: p.id);
      expect(p.sceneSpec.trim(), isNotEmpty, reason: p.id);
      expect(p.tags, isNotEmpty, reason: p.id);
      expect(p.topics, isNotEmpty, reason: p.id);
      expect(p.topics.every((t) => t >= 1 && t <= 17), isTrue, reason: p.id);
      for (final k in ['author', 'source']) {
        expect((j[k] as String).trim(), isNotEmpty, reason: '${p.id} $k');
      }
      covered.addAll(p.topics);
    }
    expect(covered.length, greaterThanOrEqualTo(17));
    expect(parsed.length, greaterThanOrEqualTo(60));
  });
}
