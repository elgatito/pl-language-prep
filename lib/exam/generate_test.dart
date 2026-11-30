// Generates a full written test (reading + grammar) into the profile DB.

import 'dart:convert';
import 'dart:math';

import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../ai/generation.dart';
import '../ai/llm.dart';
import '../storage/database.dart';
import 'content.dart';
import 'spec.dart';

/// Inserts a `generating` test row, fills it and marks it `ready`; on any
/// failure the row stays as `failed` for the UI to show or remove, and the
/// error is rethrown. Returns the test id.
Future<String> generateWrittenTest(
  ProfileDatabase db,
  ExamSpec spec, {
  required String provider,
  required String apiKey,
  required String model,
  required Random random,
  LlmCall llm = generateJson,
}) async {
  final id = const Uuid().v4();
  final seen = <String>[
    for (final row in await db.select(db.test).get())
      ...List<String>.from(jsonDecode(row.topicsJson) as List),
  ];
  await db
      .into(db.test)
      .insert(
        TestCompanion.insert(
          id: id,
          source: 'generated',
          level: spec.level,
          specVersion: spec.specVersion,
          createdAt: DateTime.now(),
          status: 'generating',
          topicsJson: '[]',
          contentJson: '{}',
        ),
      );
  try {
    final modules = <ModuleContent>[];
    final topics = <String>[];
    for (final moduleId in const ['reading', 'grammar']) {
      final r = await generateModule(
        spec: spec,
        moduleId: moduleId,
        provider: provider,
        apiKey: apiKey,
        model: model,
        avoidTopics: [...seen, ...topics],
        random: random,
        llm: llm,
      );
      modules.add(r.content);
      topics.addAll(r.topics);
    }
    await (db.update(db.test)..where((t) => t.id.equals(id))).write(
      TestCompanion(
        status: const Value('ready'),
        topicsJson: Value(jsonEncode(topics)),
        contentJson: Value(jsonEncode(WrittenContent(modules).toJson())),
      ),
    );
  } catch (_) {
    await (db.update(db.test)..where((t) => t.id.equals(id))).write(
      const TestCompanion(status: Value('failed')),
    );
    rethrow;
  }
  return id;
}
