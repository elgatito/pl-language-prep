import 'dart:convert';
import 'dart:math';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../ai/generation.dart';
import '../ai/llm.dart';
import '../exam/content.dart';
import '../exam/generate_test.dart';
import '../exam/spec.dart';
import '../storage/database.dart';
import '../storage/providers.dart';
import 'levels.dart';

final activeDbProvider = FutureProvider<ProfileDatabase>((ref) async {
  final id = await ref.watch(activeIdProvider.future);
  return ref.read(profileStoreProvider).open(id!);
});

/// Overridden in tests so no request leaves the process.
final llmProvider = Provider<LlmCall>((ref) => generateJson);

/// The active profile's tests for its target level, newest first.
final testsProvider = StreamProvider<List<TestData>>((ref) async* {
  final level = ref.watch(
    activeProfileProvider.select((p) => p.value?.targetLevel),
  );
  final db = await ref.watch(activeDbProvider.future);
  yield* (db.select(db.test)
        ..where((t) => t.level.equals(level ?? ''))
        ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]))
      .watch();
});

final attemptsProvider = StreamProvider<List<AttemptData>>((ref) async* {
  final db = await ref.watch(activeDbProvider.future);
  yield* (db.select(
    db.attempt,
  )..orderBy([(t) => OrderingTerm.desc(t.startedAt)])).watch();
});

/// Runs in the app-wide container, so it keeps going while the user navigates.
class GenerationNotifier extends Notifier<AsyncValue<void>> {
  @override
  AsyncValue<void> build() => const AsyncData(null);

  Future<void> start() async {
    if (state.isLoading) return;
    state = const AsyncLoading();
    try {
      final p = ref.read(activeProfileProvider).value!;
      final db = await ref.read(activeDbProvider.future);
      final spec = (await ref.read(specsProvider.future))[p.targetLevel]!;
      final key = await ref.read(apiKeyProvider((p.id, p.provider)).future);
      await generateWrittenTest(
        db,
        spec,
        provider: p.provider,
        apiKey: key!,
        model: p.model,
        random: Random(),
        llm: ref.read(llmProvider),
      );
      state = const AsyncData(null);
    } catch (e, st) {
      state = AsyncError(e, st);
    }
  }
}

final generationProvider =
    NotifierProvider<GenerationNotifier, AsyncValue<void>>(
      GenerationNotifier.new,
    );

/// An attempt with the content and spec it was taken on.
class AttemptBundle {
  AttemptBundle(this.attempt, this.content, this.spec);
  final AttemptData attempt;
  final WrittenContent content;
  final ExamSpec spec;

  Json? get result => attempt.resultJson == null
      ? null
      : jsonDecode(attempt.resultJson!) as Json;
}

final attemptBundleProvider = FutureProvider.autoDispose
    .family<AttemptBundle, String>((ref, id) async {
      // Both before any await: a provider read once may be disposed mid-load.
      final dbF = ref.watch(activeDbProvider.future);
      final specsF = ref.watch(specsProvider.future);
      final db = await dbF, specs = await specsF;
      final a = await (db.select(
        db.attempt,
      )..where((t) => t.id.equals(id))).getSingle();
      final t = await (db.select(
        db.test,
      )..where((t) => t.id.equals(a.testId))).getSingle();
      return AttemptBundle(
        a,
        WrittenContent.fromJson(jsonDecode(t.contentJson) as Json),
        specs[t.level]!,
      );
    });
