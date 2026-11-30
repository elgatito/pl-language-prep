import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pl_test_prep/exam/packs.dart';

import '../../tool/generate_pack.dart';
import '../../tool/review_pack.dart';

Map<String, dynamic> _rec(String text) => {
  'segments': [
    {'speaker': 'A', 'gender': 'f', 'text': text, 'pauseAfterMs': 0},
  ],
};

Map<String, dynamic> _item(String p) => {
  'prompt': p,
  'options': ['a', 'b'],
  'answers': ['1'],
};

Map<String, dynamic> content() => {
  'modules': [
    {
      'id': 'listening',
      'tasks': [
        {
          'type': 'mc_situation',
          'instruction': 'Posłuchaj.',
          'passage': '',
          'plays': 2,
          'recording': _rec(''),
          'box': [],
          'imageSpecs': ['scena'],
          'imagePaths': ['asset:assets/packs/B1/img/b1-001_x.jpg'],
          'example': {..._item('przykład'), 'recording': _rec('dzień dobry')},
          'items': [
            {..._item('pytanie'), 'recording': _rec('dobry wieczór')},
          ],
        },
      ],
    },
  ],
};

String pack({
  String id = 'b1-001',
  String level = 'B1',
  bool approved = true,
  Map<String, dynamic>? body,
}) => jsonEncode({
  'bundledId': id,
  'level': level,
  'specVersion': 1,
  'topics': ['dom'],
  'approved': approved,
  ...(body ?? content()),
});

void main() {
  test('parse and validate', () {
    final p = Pack.parse(pack());
    expect(p.bundledId, 'b1-001');
    expect(p.content.keys, ['modules']);
    expect(() => Pack.parse('{"bundledId":"x"}'), throwsFormatException);
    final noKey = content();
    (noKey['modules'][0]['tasks'][0]['items'][0]['answers'] as List).clear();
    expect(() => Pack.parse(pack(body: noKey)), throwsFormatException);
    final badImg = content();
    badImg['modules'][0]['tasks'][0]['imagePaths'][0] = 'tmp/x.jpg';
    expect(() => Pack.parse(pack(body: badImg)), throwsFormatException);
  });

  test('availableBundled: approved, level, not yet copied', () {
    final jsons = [
      pack(id: 'b1-001'),
      pack(id: 'b1-002', approved: false),
      pack(id: 'b2-001', level: 'B2'),
      pack(id: 'b1-003'),
    ];
    final got = availableBundled(jsons, ['b1-003', null], level: 'B1');
    expect([for (final p in got) p.bundledId], ['b1-001']);
  });

  test('copyBundled row shape', () {
    final row = copyBundled(Pack.parse(pack()));
    expect(row['source'], 'bundled');
    expect(row['bundledId'], 'b1-001');
    expect(row['status'], 'ready');
    expect(jsonDecode(row['topicsJson'] as String), ['dom']);
    final c = jsonDecode(row['contentJson'] as String) as Map;
    expect(c.keys, ['modules']);
  });

  test('overlap: 12-word shingles, case and whitespace insensitive', () {
    final j = jsonDecode(pack()) as Map<String, dynamic>;
    j['modules'][0]['tasks'][0]['instruction'] = 'Jeden dwa trzy cztery pięć sześć siedem osiem dziewięć dziesięć jedenaście dwanaście';
    const twelve =
        'jeden DWA trzy\ncztery  pięć sześć siedem osiem dziewięć dziesięć jedenaście dwanaście.';
    expect(findOverlap(j, [twelve]), hasLength(1));
    expect(
      findOverlap(j, [
        'jeden dwa trzy cztery pięć sześć siedem osiem dziewięć dziesięć jedenaście',
      ]),
      isEmpty,
    );
  });

  test('approve refuses on overlap, approves otherwise', () {
    final dir = Directory.systemTemp.createTempSync('packs_test');
    addTearDown(() => dir.deleteSync(recursive: true));
    final f = File('${dir.path}/b1-001.json');
    final j = jsonDecode(pack(approved: false)) as Map<String, dynamic>;
    j['modules'][0]['tasks'][0]['instruction'] = 'a b c d e f g h i j k l';
    f.writeAsStringSync(jsonEncode(j));
    expect(approve(f, ['A B C D E F G H I J K L']), isNotNull);
    expect(jsonDecode(f.readAsStringSync())['approved'], false);
    expect(approve(f, ['nothing shared']), isNull);
    expect(jsonDecode(f.readAsStringSync())['approved'], true);
  });

  test('generatePacks is resumable and avoids earlier topics', () async {
    final dir = Directory.systemTemp.createTempSync('packs_gen');
    addTearDown(() => dir.deleteSync(recursive: true));
    final seen = <List<String>>[];
    Future<PackResult> stub(
      String id,
      List<String> avoid,
      Directory img,
    ) async {
      seen.add(avoid);
      return (content: content(), topics: ['t-$id']);
    }

    Future<List<String>> run(int n) => generatePacks(
      level: 'B1',
      count: n,
      specVersion: 1,
      root: dir,
      pipeline: stub,
    );
    expect(await run(2), ['b1-001', 'b1-002']);
    expect(await run(3), ['b1-003']); // 001 and 002 skipped
    expect(seen.last, ['t-b1-001', 't-b1-002']);
    final p = Pack.parse(File('${dir.path}/B1/b1-003.json').readAsStringSync());
    expect(p.approved, false);
  });
}
