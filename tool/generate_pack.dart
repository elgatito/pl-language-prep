// Dev CLI: generates unapproved bundled test packs into assets/packs/<level>/.
//   ANTHROPIC_API_KEY=... dart run tool/generate_pack.dart --level B1 --count 10
//   [--provider claude|openai --model name] [--images openai --image-model name]
// Keys come from ANTHROPIC_API_KEY / OPENAI_API_KEY and are never printed.
// Resumable: ids (b1-001, ...) that already exist are skipped.

import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:pl_test_prep/ai/images.dart';
import 'package:pl_test_prep/ai/llm.dart';
import 'package:pl_test_prep/ai/photo_pack.dart';
import 'package:pl_test_prep/app/model_settings.dart';
import 'package:pl_test_prep/exam/generate_test.dart';
import 'package:pl_test_prep/exam/spec.dart';
import 'package:pl_test_prep/exam/test_images.dart';
import 'package:pl_test_prep/storage/database.dart';

typedef PackResult = ({Json content, List<String> topics});

/// Makes one test; its pictures go into [imgDir] and are referenced as assets.
typedef PackPipeline = Future<PackResult> Function(
  String bundledId,
  List<String> avoidTopics,
  Directory imgDir,
);

/// Writes up to [count] packs `<level>-NNN` into [root]/[level]; returns the
/// ids it generated (existing ones are skipped).
Future<List<String>> generatePacks({
  required String level,
  required int count,
  required int specVersion,
  required Directory root,
  required PackPipeline pipeline,
  void Function(String line)? log,
}) async {
  final dir = Directory(p.join(root.path, level))..createSync(recursive: true);
  final avoid = <String>[
    // Sorted: listSync order differs between filesystems (CI vs. local).
    for (final f
        in dir
            .listSync()
            .whereType<File>()
            .where((f) => f.path.endsWith('.json'))
            .toList()
          ..sort((a, b) => a.path.compareTo(b.path)))
      ...List<String>.from(
        (jsonDecode(f.readAsStringSync()) as Json)['topics'] as List,
      ),
  ];
  final made = <String>[];
  for (var n = 1; n <= count; n++) {
    final id = '${level.toLowerCase()}-${n.toString().padLeft(3, '0')}';
    final file = File(p.join(dir.path, '$id.json'));
    if (file.existsSync()) {
      log?.call('$id: exists, skipped');
      continue;
    }
    final imgDir = Directory(p.join(dir.path, 'img'))..createSync();
    final r = await pipeline(id, [...avoid], imgDir);
    avoid.addAll(r.topics);
    file.writeAsStringSync(
      const JsonEncoder.withIndent('  ').convert({
        'bundledId': id,
        'level': level,
        'specVersion': specVersion,
        'topics': r.topics,
        'approved': false,
        ...r.content,
      }),
    );
    made.add(id);
    log?.call('$id: ${r.topics.length} topics: ${r.topics.join(', ')}');
  }
  return made;
}

/// The app's pipeline in an in-memory DB (so generateWrittenTest and
/// prepareTestImages are reused as they are), then moves the pictures out.
PackPipeline appPipeline({
  required ExamSpec spec,
  required String provider,
  required String apiKey,
  required String model,
  String? openAiKey,
  String? imageModelName,
  required List<PackPhoto> photos,
}) => (bundledId, avoid, imgDir) async {
  final db = ProfileDatabase.forTesting(NativeDatabase.memory());
  final media = Directory.systemTemp.createTempSync('pack_media');
  try {
    if (avoid.isNotEmpty) {
      await db
          .into(db.test)
          .insert(
            TestCompanion.insert(
              id: 'seen',
              source: 'bundled',
              level: spec.level,
              specVersion: spec.specVersion,
              createdAt: DateTime.now(),
              status: 'ready',
              topicsJson: jsonEncode(avoid),
              contentJson: '{}',
            ),
          );
    }
    final random = Random();
    final id = await generateWrittenTest(
      db,
      spec,
      provider: provider,
      apiKey: apiKey,
      model: model,
      random: random,
    );
    await prepareTestImages(
      db,
      id,
      spec: spec,
      media: media,
      pack: photos,
      random: random,
      make: openAiKey == null
          ? null
          : (description, path) => producePhoto(
              generate: (prompt) => generateImage(
                apiKey: openAiKey,
                model: imageModelName ?? defaultImageModel,
                prompt: prompt,
              ),
              check:
                  ({
                    required system,
                    required prompt,
                    required schemaName,
                    required schema,
                    attachments = const [],
                  }) => generateJson(
                    provider: provider,
                    apiKey: apiKey,
                    model: model,
                    system: system,
                    prompt: prompt,
                    schemaName: schemaName,
                    schema: schema,
                    attachments: attachments,
                  ),
              sceneDescription: description,
              path: path,
            ),
    );
    final row = await (db.select(
      db.test,
    )..where((t) => t.id.equals(id))).getSingle();
    final content = jsonDecode(row.contentJson) as Json;
    return (
      content:
          _moveImages(content, bundledId, media, imgDir, spec.level) as Json,
      topics: List<String>.from(jsonDecode(row.topicsJson) as List),
    );
  } finally {
    await db.close();
    media.deleteSync(recursive: true);
  }
};

/// Copies every media-relative `.jpg` into [imgDir] as `<bundledId>_*.jpg` and
/// rewrites it to its asset path; `asset:` references stay as they are.
dynamic _moveImages(
  dynamic v,
  String bundledId,
  Directory media,
  Directory imgDir,
  String level,
) {
  if (v is String && v.endsWith('.jpg') && !v.startsWith('asset:')) {
    // media-relative: <testId>/<part>/<name>.jpg
    final name = '${bundledId}_${v.split('/').skip(1).join('_')}';
    File(p.join(media.path, v)).copySync(p.join(imgDir.path, name));
    return 'asset:assets/packs/$level/img/$name';
  }
  if (v is List) {
    return [for (final e in v) _moveImages(e, bundledId, media, imgDir, level)];
  }
  if (v is Map) {
    return {
      for (final e in v.entries)
        e.key: _moveImages(e.value, bundledId, media, imgDir, level),
    };
  }
  return v;
}

Future<void> main(List<String> args) async {
  final a = {
    'provider': 'claude',
    for (var i = 0; i + 1 < args.length; i += 2)
      args[i].replaceFirst('--', ''): args[i + 1],
  };
  final provider = a['provider']!;
  final level = a['level'];
  final count = int.tryParse(a['count'] ?? '');
  if (level == null ||
      count == null ||
      !{'claude', 'openai'}.contains(provider) ||
      (provider == 'openai' && a['model'] == null) ||
      !{null, 'openai'}.contains(a['images'])) {
    stderr.writeln(
      'Usage: --level B1 --count 10 [--provider claude|openai --model name] '
      '[--images openai --image-model name]\n(--model is required for openai)',
    );
    exit(64);
  }
  String? key(String name) {
    final v = Platform.environment[name];
    return v == null || v.isEmpty ? null : v;
  }

  final apiKey = key(
    provider == 'claude' ? 'ANTHROPIC_API_KEY' : 'OPENAI_API_KEY',
  );
  final openAi = a['images'] == null ? null : key('OPENAI_API_KEY');
  if (apiKey == null || (a['images'] != null && openAi == null)) {
    stderr.writeln('Set the API key(s) in the environment.');
    exit(2);
  }
  final spec = ExamSpec.fromJson(
    jsonDecode(
      File('assets/specs/${level.toLowerCase()}.json').readAsStringSync(),
    ) as Json,
  );
  final made = await generatePacks(
    level: level,
    count: count,
    specVersion: spec.specVersion,
    root: Directory('assets/packs'),
    log: stdout.writeln,
    pipeline: appPipeline(
      spec: spec,
      provider: provider,
      apiKey: apiKey,
      model: a['model'] ?? 'claude-opus-5-5',
      openAiKey: openAi,
      imageModelName: a['image-model'],
      photos: parsePhotoPack(
        File('assets/photos/photos.json').readAsStringSync(),
      ),
    ),
  );
  stdout.writeln('generated ${made.length}; review with tool/review_pack.dart');
}
