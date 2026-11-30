// Dev CLI: human QA of a bundled test pack.
//   dart run tool/review_pack.dart assets/packs/B1/b1-001.json
//   [--overlap reference/]   fail on any 12-word run shared with a .txt there
//   [--approve]              set "approved": true (only if valid, no overlap)

import 'dart:convert';
import 'dart:io';

import 'package:pl_test_prep/exam/packs.dart';
import 'package:pl_test_prep/exam/spec.dart';

const shingleWords = 12;

Iterable<String> _strings(dynamic v) sync* {
  if (v is String) {
    yield v;
  } else if (v is List) {
    for (final e in v) {
      yield* _strings(e);
    }
  } else if (v is Map) {
    for (final e in v.values) {
      yield* _strings(e);
    }
  }
}

List<String> _words(String s) => [
  for (final m in RegExp(r'[\p{L}\p{N}]+', unicode: true).allMatches(s))
    m[0]!.toLowerCase(),
];

Set<String> _shingles(Iterable<String> texts) => {
  for (final t in texts)
    for (final w in [_words(t)])
      for (var i = 0; i + shingleWords <= w.length; i++)
        w.sublist(i, i + shingleWords).join(' '),
};

/// The 12-word sequences of the pack's texts that also occur in any of
/// [references] (case, whitespace and punctuation insensitive).
List<String> findOverlap(Json packJson, Iterable<String> references) {
  // Each string is its own text: a run never spans two fields.
  final mine = _shingles(_strings(packJson));
  // A reference is one text: words continue across lines.
  final theirs = _shingles(references);
  return [...mine.intersection(theirs)]..sort();
}

List<String> referenceTexts(Directory dir) => [
  for (final f in dir.listSync(recursive: true).whereType<File>())
    if (f.path.endsWith('.txt')) f.readAsStringSync(),
];

/// Sets approved=true and writes the file; returns the reason it refused, or
/// null when approved.
String? approve(File file, List<String> references) {
  final Pack pack;
  try {
    pack = Pack.parse(file.readAsStringSync());
  } on FormatException catch (e) {
    return 'invalid: ${e.message}';
  }
  final overlap = findOverlap(pack.json, references);
  if (overlap.isNotEmpty) return '${overlap.length} overlapping sequence(s)';
  file.writeAsStringSync(
    const JsonEncoder.withIndent('  ')
        .convert({...pack.json, 'approved': true}),
  );
  return null;
}

String _key(Json item, List pool) {
  final a = (item['answers'] as List).cast<String>();
  final i = a.length == 1 ? int.tryParse(a[0]) : null;
  return i != null && i >= 0 && i < pool.length
      ? '${a[0]} (${pool[i]})'
      : a.join(' | ');
}

String render(Json j) {
  final out = StringBuffer(
    '== ${j['bundledId']}  ${j['level']}  approved: ${j['approved']}\n'
    'topics: ${(j['topics'] as List).join(', ')}\n',
  );
  void item(String label, Json it, List box) {
    final opts = (it['options'] as List?) ?? const [];
    out.writeln('  $label ${it['prompt']}');
    for (final (i, o) in opts.indexed) {
      out.writeln('      $i) $o');
    }
    out.writeln('      KEY: ${_key(it, opts.isNotEmpty ? opts : box)}');
  }

  void segments(Json? rec, String indent) {
    for (final s in (rec?['segments'] as List?) ?? const []) {
      out.writeln('$indent${s['speaker']} (${s['gender']}): ${s['text']}');
    }
  }

  for (final m in j['modules'] as List) {
    out.writeln('\n#### ${m['id']}');
    for (final (t, task) in (m['tasks'] as List).indexed) {
      out.writeln(
        '\n-- task ${t + 1} [${task['type']}] ${task['instruction']}',
      );
      if ((task['passage'] as String).isNotEmpty) out.writeln(task['passage']);
      final box = task['box'] as List;
      if (box.isNotEmpty) out.writeln('  BOX: ${box.join(' / ')}');
      for (final s in (task['imageSpecs'] as List?) ?? const []) {
        out.writeln('  IMAGE: $s');
      }
      for (final p in (task['imagePaths'] as List?) ?? const []) {
        if (p != null) out.writeln('  IMAGE FILE: $p');
      }
      if (m['id'] == 'listening') {
        out.writeln('  [script, task]');
        segments(task['recording'] as Json?, '    ');
      }
      item('EX', task['example'] as Json, box);
      for (final (i, it) in (task['items'] as List).indexed) {
        item('${i + 1}.', it as Json, box);
        if (m['id'] == 'listening') {
          segments(it['recording'] as Json?, '      > ');
        }
      }
    }
  }
  for (final (i, s) in ((j['writing'] as List?) ?? const []).indexed) {
    out.writeln('\n#### writing set ${i + 1}');
    for (final k in ['a', 'b']) {
      final t = s[k] as Json;
      out.writeln(
        '  $k [${t['textType']}, ${t['targetWords']} words] ${t['instruction']}',
      );
      if ((t['photoSpec'] as String?)?.isNotEmpty ?? false) {
        out.writeln('    PHOTO: ${t['photoSpec']}  file: ${t['photoPath']}');
      }
    }
  }
  final oral = j['oral'] as Json?;
  if (oral != null) {
    out.writeln('\n#### oral\nwarmup: ${(oral['warmup'] as List).join(' / ')}');
    for (final (i, s) in (oral['sets'] as List).indexed) {
      final ph = s['photo'] as Json;
      final m = s['monologue'] as Json;
      final d = s['dialogue'] as Json;
      out
        ..writeln('\n-- set ${i + 1}: ${s['topic']}')
        ..writeln('  PHOTO file: ${ph['imagePath']}')
        ..writeln(
          '  scene: ${const JsonEncoder.withIndent('    ').convert(ph['sceneSpec'])}',
        )
        ..writeln('  monologue [${m['variant']}]: ${m['instruction']}')
        ..writeln('    points: ${(m['points'] as List).join('; ')}')
        ..writeln(
          '  dialogue [${d['register']}] ${d['candidateRole']} / '
          '${d['examinerRole']}: ${d['situation']}',
        )
        ..writeln('    goals: ${(d['goals'] as List).join('; ')}');
    }
  }
  return out.toString();
}

Future<void> main(List<String> args) async {
  final flags = {'--approve'};
  final rest = [
    for (var i = 0; i < args.length; i++)
      if (!flags.contains(args[i]) &&
          args[i] != '--overlap' &&
          !(i > 0 && args[i - 1] == '--overlap'))
        args[i],
  ];
  final oi = args.indexOf('--overlap');
  final refDir = oi >= 0 && oi + 1 < args.length ? args[oi + 1] : null;
  if (rest.length != 1 || (oi >= 0 && refDir == null)) {
    stderr.writeln(
      'Usage: review_pack.dart <pack.json> [--overlap dir] [--approve]',
    );
    exit(64);
  }
  final file = File(rest.single);
  final Pack pack;
  try {
    pack = Pack.parse(file.readAsStringSync());
  } on FormatException catch (e) {
    stderr.writeln('INVALID: ${e.message}');
    exit(1);
  }
  stdout.writeln(render(pack.json));
  final refs = refDir == null ? <String>[] : referenceTexts(Directory(refDir));
  if (refDir != null) {
    final o = findOverlap(pack.json, refs);
    stdout.writeln(
      o.isEmpty
          ? 'OVERLAP: none (${refs.length} reference file(s))'
          : 'OVERLAP: ${o.length} shared $shingleWords-word sequence(s):\n  ${o.join('\n  ')}',
    );
  }
  if (args.contains('--approve')) {
    if (refDir == null) {
      stderr.writeln('--approve needs --overlap <dir>');
      exit(64);
    }
    final why = approve(file, refs);
    stdout.writeln(why == null ? 'APPROVED' : 'NOT approved: $why');
    if (why != null) exit(1);
  }
}
