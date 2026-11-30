// Renders every screen to PNGs for visual review. Run: SCREENSHOTS=1 flutter test test/screenshots_test.dart
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:drift/drift.dart' show Value;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pl_test_prep/app/create_profile_screen.dart';
import 'package:pl_test_prep/app/exam_providers.dart';
import 'package:pl_test_prep/app/exam_screen.dart';
import 'package:pl_test_prep/app/listening_panel.dart';
import 'package:pl_test_prep/app/practice_screen.dart';
import 'package:pl_test_prep/app/results_screen.dart';
import 'package:path/path.dart' as p;
import 'package:pl_test_prep/exam/content.dart';
import 'package:pl_test_prep/exam/result.dart';
import 'package:pl_test_prep/exam/session.dart';
import 'package:pl_test_prep/exam/spec.dart';
import 'package:pl_test_prep/app/home_screen.dart';
import 'package:pl_test_prep/app/profiles_screen.dart';
import 'package:pl_test_prep/app/settings_screen.dart';
import 'package:pl_test_prep/app/speech_test_screen.dart';
import 'package:pl_test_prep/app/theme.dart';
import 'package:pl_test_prep/l10n/app_localizations.dart';
import 'package:pl_test_prep/storage/database.dart';
import 'package:pl_test_prep/storage/profile_store.dart';
import 'package:pl_test_prep/storage/providers.dart';

import 'exam/fixture.dart';

const _out =
    '/tmp/claude-1000/-home-elgato-Develop-pl-language-prep/dbf6c57f-4191-4d01-beec-2f74738900a6/scratchpad/screens';

Future<void> _loadFonts() async {
  final dir =
      '${Platform.environment['FLUTTER_ROOT'] ?? '${Platform.environment['HOME']}/development/flutter'}'
      '/bin/cache/artifacts/material_fonts';
  Future<void> load(String family, List<String> files) async {
    final l = FontLoader(family);
    for (final f in files) {
      l.addFont(
        File('$dir/$f').readAsBytes().then((b) => ByteData.sublistView(b)),
      );
    }
    await l.load();
  }

  await load('Roboto', [
    'Roboto-Regular.ttf',
    'Roboto-Medium.ttf',
    'Roboto-Bold.ttf',
  ]);
  await load('MaterialIcons', ['MaterialIcons-Regular.otf']);
}

class _Running extends GenerationNotifier {
  @override
  AsyncValue<void> build() => const AsyncLoading();
}

// Practice list: one test preparing its audio, one waiting for the voices.
class _Preparing extends AudioPrepNotifier {
  @override
  Map<String, AsyncValue<void>> build() => {
    't2': const AsyncLoading(),
    't5': AsyncError(AudioNeedsVoices(), StackTrace.empty),
  };
}

class _NoSound implements ListeningOut {
  @override
  Future<void> play(String path, Duration from) async {}
  @override
  Future<void> stop() async {}
  @override
  void dispose() {}
}

// Exam screenshots run on this fixed clock; the attempt starts at 09:00.
DateTime _t = DateTime.utc(2026, 3, 2, 9);
DateTime _clock() => _t;
void _at(int minutes) => _t = DateTime.utc(2026, 3, 2, 9, minutes);

// Reordered so the interesting task types sit at the top of the viewport.
final _shotContent = WrittenContent([
  ModuleContent(
    id: 'reading',
    tasks: [
      for (final i in [2, 0, 3, 1]) fixtureContent.modules[0].tasks[i],
    ],
  ),
  ModuleContent(
    id: 'grammar',
    tasks: [
      for (final i in [3, 1, 0, 2]) fixtureContent.modules[1].tasks[i],
    ],
  ),
]);

/// Seeds the profile DB for a screen and returns nothing; see the cases below.
Future<void> _seed(String screen, ProfileDatabase db, Directory media) async {
  // Listening shots start at the top of the paper; the clock is set per shot.
  final order = switch (screen) {
    'exam-listening-play' => [1, 0, 2, 3, 4],
    'exam-listening-images' => [4, 0, 1, 2, 3],
    _ => [0, 1, 2, 3, 4],
  };
  final listening = screen.startsWith('exam-listening')
      ? fixtureListening(order: order)
      : screen == 'practice'
      ? fixtureListening()
      : null;
  if (screen.startsWith('exam-listening')) {
    await writeFixtureAudio(media, listening!);
  }
  await insertFixtureTest(db, content: _shotContent, listening: listening);
  Future<void> extra(String id, String status, int day, {bool audio = true}) =>
      db
          .into(db.test)
          .insert(
            TestCompanion.insert(
              id: id,
              source: 'generated',
              level: 'B1',
              specVersion: 1,
              createdAt: DateTime(2026, 3, day),
              status: status,
              topicsJson: status == 'ready' ? '["Podróże","Sport"]' : '[]',
              contentJson: status == 'ready'
                  ? jsonEncode({
                      'modules': [
                        fixtureListening(rendered: audio).toJson(),
                        ..._shotContent.toJson()['modules'] as List,
                      ],
                    })
                  : '{}',
            ),
          );
  final plan = [ModulePlan('reading', 40), ModulePlan('grammar', 45)];
  ExamSession start() {
    _at(0);
    return ExamSession.start(_clock, plan: plan, breakMinutes: 10);
  }

  ExamSession finished() {
    final s = start()
      ..answer('reading/0/0', '1')
      ..answer('reading/0/1', '2')
      ..answer('reading/1/0', '1')
      ..answer('reading/1/1', '0')
      ..answer('reading/2/0', '2')
      ..answer('reading/3/0', 'TAK')
      ..answer('reading/3/1', 'TAK');
    _at(30);
    s.submitModule();
    _at(40);
    s.endBreakEarly();
    s
      ..answer('grammar/0/0', 'Mieście')
      ..answer('grammar/0/1', 'kotu')
      ..answer('grammar/1/0', 'kot')
      ..answer('grammar/1/1', 'dom')
      ..answer('grammar/2/0', '0')
      ..answer('grammar/3/0', '2');
    _at(80);
    s.submitModule();
    return s;
  }

  final spec = ExamSpec.fromJson(
    jsonDecode(File('assets/specs/b1.json').readAsStringSync()) as Json,
  );
  Future<void> attempt(String id, ExamSession s, {bool done = false}) {
    final result = done
        ? (buildResult(spec, _shotContent, s)
            ..['explanations'] = {
              'grammar/0/0|uk': 'Після «w» у місцевому відмінку іменник «miasto» має форму «mieście».',
            })
        : null;
    return insertAttempt(
      db,
      id,
      s,
      finished: done,
      resultJson: result == null ? null : jsonEncode(result),
    );
  }

  switch (screen) {
    case 'practice':
      await extra('t2', 'ready', 2, audio: false);
      await extra('t3', 'failed', 3);
      await extra('t4', 'generating', 4);
      await extra('t5', 'ready', 5, audio: false);
      await attempt('a0', finished(), done: true);
      final s = start()..answer('reading/0/0', '1');
      await attempt('a1', s);
    case 'exam-listening-read' ||
        'exam-listening-play' ||
        'exam-listening-images':
      _at(0);
      final s = ExamSession.start(
        _clock,
        plan: [
          ModulePlan('listening', 30),
          ModulePlan('reading', 40),
          ModulePlan('grammar', 45),
        ],
        breakMinutes: 10,
      );
      await attempt('a1', s);
      // Seconds into the recordings: the first read-ahead, or 2nd play of item 1.
      _t = DateTime.utc(
        2026,
        3,
        2,
        9,
      ).add(Duration(seconds: screen == 'exam-listening-read' ? 12 : 100));
    case 'home':
      await attempt('a0', finished(), done: true);
      await attempt('a1', start()..answer('reading/0/0', '1'));
    case 'exam-reading':
      await attempt('a1', start()..answer('reading/0/0', '1'));
      _at(7);
    case 'break':
      final s = start();
      _at(31);
      s.submitModule();
      await attempt('a1', s);
      _at(36);
    case 'exam-grammar':
      final s = start();
      _at(30);
      s.submitModule();
      _at(40);
      s.endBreakEarly();
      s
        ..answer('grammar/0/0', 'Mieście')
        ..answer('grammar/1/0', 'kot');
      await attempt('a1', s);
      _at(82);
    case 'results' || 'review':
      await attempt('a1', finished(), done: true);
  }
}

const _b1 = {
  'practice',
  'exam-listening-read',
  'exam-listening-play',
  'exam-listening-images',
  'exam-reading',
  'exam-grammar',
  'break',
  'results',
  'review',
};

void main() {
  final shoot = Platform.environment['SCREENSHOTS'] == '1';
  late Directory root;
  late ProfileStore store;

  setUpAll(() => shoot ? _loadFonts() : null);
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    root = Directory.systemTemp.createTempSync('shots');
    store = ProfileStore(root, const FlutterSecureStorage());
    // Plugins the Speech test screen creates; no platform side exists in tests.
    for (final c in [
      'com.llfbandit.record/messages',
      'xyz.luan/audioplayers',
      'xyz.luan/audioplayers.global',
      'xyz.luan/audioplayers.global/events',
    ]) {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(MethodChannel(c), (_) async => null);
    }
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (_) async => root.path,
        );
  });

  final screens = <String, Widget>{
    'create': const CreateProfileScreen(),
    'home': const HomeScreen(),
    'practice': const PracticeScreen(),
    'exam-listening-read': ExamScreen(attemptId: 'a1', now: _clock),
    'exam-listening-play': ExamScreen(attemptId: 'a1', now: _clock),
    'exam-listening-images': ExamScreen(attemptId: 'a1', now: _clock),
    'exam-reading': ExamScreen(attemptId: 'a1', now: _clock),
    'exam-grammar': ExamScreen(attemptId: 'a1', now: _clock),
    'break': ExamScreen(attemptId: 'a1', now: _clock),
    'results': const ResultsScreen(attemptId: 'a1'),
    'review': const ReviewScreen(attemptId: 'a1'),
    'profiles': const ProfilesScreen(),
    'settings': const SettingsScreen(),
    'speech': const SpeechTestScreen(),
    'home-en': const HomeScreen(),
    'settings-en': const SettingsScreen(),
  };
  final sizes = {
    'phone': const Size(360, 780),
    'desktop': const Size(1280, 800),
  };

  for (final s in screens.entries) {
    for (final sz in sizes.entries) {
      for (final b in Brightness.values) {
        testWidgets('${s.key}-${sz.key}-${b.name}', skip: !shoot, (
          tester,
        ) async {
          tester.view.physicalSize = sz.value * 2;
          tester.view.devicePixelRatio = 2;
          addTearDown(tester.view.reset);
          if (s.key != 'create') {
            await tester.runAsync(() async {
              final id = await store.create(
                name: 'Zażółć Анна',
                nativeLang: s.key.endsWith('-en') ? 'en' : 'uk',
                targetLevel: _b1.contains(s.key) ? 'B1' : 'C1',
              );
              await store.create(name: 'Bartek', nativeLang: 'pl');
              await store.setActive(id);
              final db = await store.open(id);
              await store.secure.write(
                key: apiKeyName(id, 'claude'),
                value: 'k',
              );
              await _seed(
                s.key,
                db,
                Directory(p.join(store.profileDir(id).path, 'media')),
              );
              await (db.update(db.profile)).write(
                ProfileCompanion(
                  examDate: Value(DateTime.now().add(const Duration(days: 42))),
                ),
              );
            });
          }
          if (s.key == 'speech') {
            // audioplayers opens per-player event channels with no platform side here.
            final old = FlutterError.onError;
            FlutterError.onError = (d) {
              if (d.exception is! MissingPluginException) old!(d);
            };
            addTearDown(() => FlutterError.onError = old);
          }
          final key = GlobalKey();
          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                profileStoreProvider.overrideWithValue(store),
                // A generation is running, so the 'generating' row is live.
                if (s.key == 'practice') ...[
                  generationProvider.overrideWith(_Running.new),
                  audioPrepProvider.overrideWith(_Preparing.new),
                ],
                listeningOutProvider.overrideWithValue(_NoSound()),
              ],
              child: RepaintBoundary(
                key: key,
                child: MaterialApp(
                  debugShowCheckedModeBanner: false,
                  locale: Locale(
                    s.key == 'create' || s.key.endsWith('-en') ? 'en' : 'uk',
                  ),
                  supportedLocales: AppLocalizations.supportedLocales,
                  localizationsDelegates: [
                    AppLocalizations.delegate,
                    ...GlobalMaterialLocalizations.delegates,
                  ],
                  theme: buildTheme(b),
                  home: s.value,
                ),
              ),
            ),
          );
          for (var i = 0; i < 30; i++) {
            await tester.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 50)),
            );
            await tester.pump(const Duration(milliseconds: 100));
          }
          await tester.runAsync(() async {
            final img =
                await (key.currentContext!.findRenderObject()!
                        as RenderRepaintBoundary)
                    .toImage(pixelRatio: 1);
            final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
            await Directory(_out).create(recursive: true);
            await File('$_out/${s.key}-${sz.key}-${b.name}.png')
                .writeAsBytes(bytes!.buffer.asUint8List());
          });
          await tester.pumpWidget(const SizedBox());
          for (var i = 0; i < 5; i++) {
            await tester.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 50)),
            );
            await tester.pump(const Duration(milliseconds: 100));
          }
        });
      }
    }
  }
}
