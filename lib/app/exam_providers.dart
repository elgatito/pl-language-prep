import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'dart:io';

import 'package:drift/drift.dart';
import 'package:flutter/services.dart' show AssetManifest, rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as path;
import 'package:uuid/uuid.dart';

import '../ai/generation.dart';
import '../ai/images.dart';
import '../ai/llm.dart';
import '../ai/photo_pack.dart';
import '../ai/transcription.dart';
import '../exam/content.dart';
import '../exam/generate_test.dart';
import '../exam/listening_content.dart';
import '../exam/oral_content.dart';
import '../exam/packs.dart';
import '../exam/test_images.dart';
import '../exam/spec.dart';
import '../speech/listening_audio.dart';
import '../speech/model_download.dart';
import '../speech/models.dart';
import '../speech/openai_tts.dart';
import '../storage/database.dart';
import '../storage/profile_store.dart';
import '../storage/providers.dart';
import 'levels.dart';

final activeDbProvider = FutureProvider<ProfileDatabase>((ref) async {
  final id = await ref.watch(activeIdProvider.future);
  return ref.read(profileStoreProvider).open(id!);
});

/// Overridden in tests so no request leaves the process.
final llmProvider = Provider<LlmCall>((ref) => generateJson);

/// Page transcription; overridden in tests like [llmProvider].
final visionProvider = Provider<VisionCall>((ref) => generateJson);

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

/// The sources of the packs shipped under `assets/packs/<level>/`. Overridden
/// in tests.
final bundledPackSourcesProvider = FutureProvider.family<List<String>, String>((
  ref,
  level,
) async {
  final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
  return [
    for (final k in manifest.listAssets())
      if (k.startsWith('assets/packs/$level/') && k.endsWith('.json'))
        await rootBundle.loadString(k),
  ];
});

/// Copies [pack] into the profile (once per bundledId); returns the test id.
Future<String> copyBundledTest(ProfileDatabase db, Pack pack) async {
  final have = await (db.select(
    db.test,
  )..where((t) => t.bundledId.equals(pack.bundledId))).getSingleOrNull();
  if (have != null) return have.id;
  final v = copyBundled(pack);
  final id = const Uuid().v4();
  await db
      .into(db.test)
      .insert(
        TestCompanion.insert(
          id: id,
          source: v['source'] as String,
          bundledId: Value(pack.bundledId),
          level: pack.level,
          specVersion: pack.specVersion,
          createdAt: DateTime.now(),
          status: v['status'] as String,
          topicsJson: v['topicsJson'] as String,
          contentJson: v['contentJson'] as String,
        ),
      );
  return id;
}

final attemptsProvider = StreamProvider<List<AttemptData>>((ref) async* {
  final db = await ref.watch(activeDbProvider.future);
  yield* (db.select(
    db.attempt,
  )..orderBy([(t) => OrderingTerm.desc(t.startedAt)])).watch();
});

/// The oral attempt that completes full-exam attempt [writtenId] (newest if
/// the user started it more than once); null if none was started.
final linkedOralProvider = Provider.family<AttemptData?, String>((
  ref,
  writtenId,
) {
  for (final a in ref.watch(attemptsProvider).value ?? const <AttemptData>[]) {
    if (a.mode == 'oral' &&
        (jsonDecode(a.stateJson) as Json)['writtenAttemptId'] == writtenId) {
      return a;
    }
  }
  return null;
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
      final id = await generateWrittenTest(
        db,
        spec,
        provider: p.provider,
        apiKey: key!,
        model: p.model,
        random: Random(),
        llm: ref.read(llmProvider),
      );
      state = const AsyncData(null);
      // Not awaited: the card shows its own "Preparing audio…" and "Preparing
      // images…". One after the other: both rewrite the test's content.
      unawaited(() async {
        await ref.read(audioPrepProvider.notifier).prepare(id);
        await ref.read(imagePrepProvider.notifier).prepare(id);
      }());
    } catch (e, st) {
      state = AsyncError(e, st);
    }
  }
}

final generationProvider =
    NotifierProvider<GenerationNotifier, AsyncValue<void>>(
      GenerationNotifier.new,
    );

/// The listening module of a test's contentJson; null if it has none.
ListeningContent? listeningOf(String contentJson) {
  final m = ((jsonDecode(contentJson) as Json)['modules'] as List).firstWhere(
    (m) => m['id'] == 'listening',
    orElse: () => null,
  );
  return m == null ? null : ListeningContent.fromJson(m as Json);
}

/// The oral test of a test's contentJson; null if it has none.
OralTest? oralOf(String contentJson) {
  final o = (jsonDecode(contentJson) as Json)['oral'];
  return o == null ? null : OralTest.fromJson(o as Json);
}

/// Every oral photo is in place (generated or from the pack).
bool oralReady(OralTest o) => o.sets.every((s) => s.photo.imagePath != null);

final photoPackProvider = FutureProvider<List<PackPhoto>>(
  (ref) async =>
      parsePhotoPack(await rootBundle.loadString('assets/photos/photos.json')),
);

final _prepQueue = <String, Future<void>>{};

/// Runs prep jobs of one test one after the other (audio and images both
/// rewrite its content).
Future<void> serializedPrep(String testId, Future<void> Function() job) {
  final done = (_prepQueue[testId] ?? Future.value()).then((_) => job());
  final tail = done.then((_) {}, onError: (_) {});
  _prepQueue[testId] = tail;
  tail.whenComplete(() {
    if (_prepQueue[testId] == tail) _prepQueue.remove(testId);
  });
  return done;
}

/// Picture preparation per test id, like [audioPrepProvider]. Generates when
/// the profile has "Generate photos" on and an OpenAI key; else the oral
/// photos come from the pack and the other pictures stay text placeholders.
class ImagePrepNotifier extends Notifier<Map<String, AsyncValue<void>>> {
  @override
  Map<String, AsyncValue<void>> build() => {};

  Future<void> prepare(String testId) async {
    if (state[testId]?.isLoading ?? false) return;
    state = {...state, testId: const AsyncLoading()};
    try {
      await serializedPrep(testId, () async {
        final store = ref.read(profileStoreProvider);
        final prof = ref.read(activeProfileProvider).value!;
        final db = await ref.read(activeDbProvider.future);
        final test = await (db.select(
          db.test,
        )..where((t) => t.id.equals(testId))).getSingle();
        final spec = (await ref.read(specsProvider.future))[test.level]!;
        final openAi =
            await ref.read(apiKeyProvider((prof.id, 'openai')).future) ?? '';
        final llmKey =
            await ref.read(apiKeyProvider((prof.id, prof.provider)).future) ??
            '';
        MakeImage? make;
        if (prof.generatePhotos && openAi.isNotEmpty && llmKey.isNotEmpty) {
          make = (description, path) => producePhoto(
            generate: (prompt) => generateImage(
              apiKey: openAi,
              model: imageModel,
              prompt: prompt,
            ),
            check:
                ({
                  required system,
                  required prompt,
                  required schemaName,
                  required schema,
                  attachments = const [],
                }) => ref.read(visionProvider)(
                  provider: prof.provider,
                  apiKey: llmKey,
                  model: prof.model,
                  system: system,
                  prompt: prompt,
                  schemaName: schemaName,
                  schema: schema,
                  attachments: attachments,
                ),
            sceneDescription: description,
            path: path,
          );
        }
        await prepareTestImages(
          db,
          testId,
          spec: spec,
          media: profileMedia(store, prof.id),
          pack: await ref.read(photoPackProvider.future),
          random: Random(),
          make: make,
        );
      });
      state = {...state}..remove(testId);
    } catch (e, st) {
      state = {...state, testId: AsyncError(e, st)};
    }
  }
}

final imagePrepProvider =
    NotifierProvider<ImagePrepNotifier, Map<String, AsyncValue<void>>>(
      ImagePrepNotifier.new,
    );

/// The profile's media folder: recordings and illustrations.
Directory profileMedia(ProfileStore store, String profileId) =>
    Directory(path.join(store.profileDir(profileId).path, 'media'));

/// Every recording with a script has its audio file under [media].
bool listeningRendered(ListeningContent c, Directory media) =>
    [
      for (final t in c.tasks)
        for (final r in [
          t.recording,
          t.example.recording,
          ...t.items.map((i) => i.recording),
        ])
          if (r.segments.isNotEmpty) r,
    ].every(
      (r) =>
          r.path != null && File(path.join(media.path, r.path!)).existsSync(),
    );

class AudioNeedsVoices implements Exception {}

/// shortcut: OpenAI announced the shutdown of this model for 2027-01-06;
/// it should become a setting (and move to a successor) before then.
const openAiTtsModel = 'gpt-4o-mini-tts';

/// Listening audio rendering per test id: loading while it runs, an error
/// afterwards if it failed; a finished test has no entry. In the app-wide
/// container, so it keeps going while the user navigates.
class AudioPrepNotifier extends Notifier<Map<String, AsyncValue<void>>> {
  @override
  Map<String, AsyncValue<void>> build() => {};

  Future<void> prepare(String testId) async {
    if (state[testId]?.isLoading ?? false) return;
    state = {...state, testId: const AsyncLoading()};
    try {
      await serializedPrep(testId, () async {
        final store = ref.read(profileStoreProvider);
        final prof = ref.read(activeProfileProvider).value!;
        final db = await ref.read(activeDbProvider.future);
        final Renderer render;
        if (prof.speechBackend == 'openai') {
          final key = await ref.read(
            apiKeyProvider((prof.id, 'openai')).future,
          );
          if (key == null || key.isEmpty) throw StateError('no OpenAI key');
          render = openAiRenderer(apiKey: key, model: openAiTtsModel);
        } else {
          final models = Directory(path.join(store.root.path, 'models'));
          final voices = {
            for (final v in offlineVoices.values.expand((v) => v)) v.id,
          };
          if (!voices.every((id) => isModelInstalled(models, modelById(id)))) {
            throw AudioNeedsVoices();
          }
          render = offlineRenderer(models);
        }
        await renderTestListening(
          db,
          testId,
          mediaDir: profileMedia(store, prof.id),
          render: render,
        );
      });
      state = {...state}..remove(testId);
    } catch (e, st) {
      state = {...state, testId: AsyncError(e, st)};
    }
  }
}

final audioPrepProvider =
    NotifierProvider<AudioPrepNotifier, Map<String, AsyncValue<void>>>(
      AudioPrepNotifier.new,
    );

/// An attempt with the content and spec it was taken on.
class AttemptBundle {
  AttemptBundle(
    this.attempt,
    this.content,
    this.spec,
    this.listening, [
    this.oral,
  ]);
  final AttemptData attempt;
  final OralTest? oral; // null if the test has none
  final WrittenContent content;
  final ListeningContent? listening; // recordings, images; null if none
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
        listeningOf(t.contentJson),
        oralOf(t.contentJson),
      );
    });

/// Read-modify-write of an attempt's result, so concurrent changes to other
/// keys are not lost; refreshes [attemptBundleProvider].
Future<void> patchResult(
  WidgetRef ref,
  String attemptId,
  void Function(Json result) change,
) async {
  final db = await ref.read(activeDbProvider.future);
  final row = await (db.select(
    db.attempt,
  )..where((t) => t.id.equals(attemptId))).getSingle();
  final r = jsonDecode(row.resultJson!) as Json;
  change(r);
  await (db.update(db.attempt)..where((t) => t.id.equals(attemptId))).write(
    AttemptCompanion(resultJson: Value(jsonEncode(r))),
  );
  ref.invalidate(attemptBundleProvider(attemptId));
}

final savedExamplesProvider = StreamProvider<List<SavedExampleData>>((
  ref,
) async* {
  final db = await ref.watch(activeDbProvider.future);
  yield* (db.select(
    db.savedExample,
  )..orderBy([(t) => OrderingTerm.desc(t.createdAt)])).watch();
});
