import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pl_test_prep/app/exam_providers.dart';
import 'package:pl_test_prep/app/exam_screen.dart';
import 'package:pl_test_prep/app/listening_panel.dart';
import 'package:pl_test_prep/app/practice_screen.dart';
import 'package:pl_test_prep/app/levels.dart';
import 'package:pl_test_prep/app/results_screen.dart';
import 'package:path/path.dart' as p;
import 'package:pl_test_prep/exam/listening_content.dart';
import 'package:pl_test_prep/exam/packs.dart';
import 'package:pl_test_prep/exam/result.dart';
import 'package:pl_test_prep/exam/session.dart';
import 'package:pl_test_prep/exam/spec.dart';
import 'package:pl_test_prep/l10n/app_localizations.dart';
import 'package:pl_test_prep/storage/database.dart';
import 'package:pl_test_prep/storage/profile_store.dart';
import 'package:pl_test_prep/storage/providers.dart';

import '../ai/oral_test.dart' show validOral;
import '../exam/fixture.dart';

/// Records what the exam would play instead of using the audio plugin.
class _FakeOut implements ListeningOut {
  final calls = <String>[];

  @override
  Future<void> play(String path, Duration from) async =>
      calls.add('${p.basename(path)}@${from.inSeconds}');

  @override
  Future<void> stop() async => calls.add('stop');

  @override
  void dispose() {}
}

void main() {
  late Directory root;
  late ProfileStore store;
  late ProfileDatabase db;
  late String profileId;
  var now = DateTime.utc(2026, 3, 2, 9);
  void at(int minutes) => now = DateTime.utc(2026, 3, 2, 9, minutes);
  final plan = [ModulePlan('reading', 40), ModulePlan('grammar', 45)];
  ExamSession start(List<ModulePlan> p) =>
      ExamSession.start(() => now, plan: p, breakMinutes: 10);

  setUp(() async {
    at(0);
    FlutterSecureStorage.setMockInitialValues({});
    root = Directory.systemTemp.createTempSync('exam_flow');
    store = ProfileStore(root, const FlutterSecureStorage());
    await Future<void>.delayed(Duration.zero);
  });

  Future<void> prepare(
    WidgetTester tester, {
    ListeningContent? listening,
    bool audioFiles = true,
    Json? oral,
    bool exempt = false,
  }) => tester.runAsync(() async {
    profileId = await store.create(name: 'Anna', nativeLang: 'en');
    await store.setActive(profileId);
    db = await store.open(profileId);
    await insertFixtureTest(db, listening: listening, oral: oral);
    if (exempt) {
      await (db.update(db.profile)).write(
        const ProfileCompanion(oralExempt: Value(true)),
      );
    }
    if (listening != null && audioFiles) {
      await writeFixtureAudio(
        Directory(p.join(store.profileDir(profileId).path, 'media')),
        listening,
      );
    }
  });

  // Real file IO does not progress under the fake clock.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  Future<void> show(
    WidgetTester tester,
    Widget home, {
    List overrides = const [],
  }) async {
    tester.view.physicalSize = const Size(800, 6000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          profileStoreProvider.overrideWithValue(store),
          ...overrides,
        ],
        child: MaterialApp(
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          home: home,
        ),
      ),
    );
    await settle(tester);
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await settle(tester);
  }

  Future<void> pick(WidgetTester tester, int dropdown, String text) async {
    await tester.tap(find.byType(DropdownButtonFormField<String>).at(dropdown));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text(text).last);
    await tester.pump(const Duration(milliseconds: 400));
  }

  Future<void> tick(WidgetTester tester, int minutes) async {
    at(minutes);
    await tester.pump(const Duration(seconds: 1));
  }

  testWidgets('readyLevels come from the spec files', (tester) async {
    final c = ProviderContainer();
    addTearDown(c.dispose);
    await tester.runAsync(() => c.read(specsProvider.future));
    expect(c.read(readyLevelsProvider), {'B1'});
  });

  testWidgets('full written exam: answer, break, next module, results', (
    tester,
  ) async {
    await prepare(tester);
    await tester.runAsync(() => insertAttempt(db, 'a1', start(plan)));
    await show(tester, ExamScreen(attemptId: 'a1', now: () => now));

    expect(find.text('Rozumienie tekstów pisanych'), findsOneWidget);
    expect(find.text('40:00'), findsOneWidget);
    expect(find.text('PRZYKŁAD'), findsNWidgets(4));
    expect(find.textContaining('[1]', findRichText: true), findsWidgets);

    // One right answer each in mc, true_false and insert_fragments.
    await tester.tap(find.text('B. w Krakowie'));
    await tester.tap(find.text('TAK').first);
    await tester.pump();
    await pick(tester, 0, 'B');
    await tick(tester, 1);
    expect(find.text('39:00'), findsOneWidget);

    // Persisted at once, no debounce for choices.
    await tester.runAsync(() async {
      final row = await db.select(db.attempt).getSingle();
      expect((jsonDecode(row.stateJson) as Map)['answers'], {
        'reading/0/0': '1',
        'reading/1/0': 'TAK',
        'reading/2/0': '1',
      });
    });

    await tester.tap(find.text('Zakończ moduł'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('Finish'));
    await settle(tester);
    expect(find.text('Przerwa'), findsOneWidget);
    expect(find.text('10:00'), findsOneWidget);

    await tester.tap(find.text('Rozpocznij następny moduł teraz'));
    await settle(tester);
    expect(find.text('Poprawność gramatyczna'), findsOneWidget);
    expect(find.text('45:00'), findsOneWidget);

    // One right answer each in choose_form, fill_from_box and write_form.
    await tester.tap(find.text('A. szkoły'));
    await pick(tester, 0, 'kot');
    await tester.enterText(find.byType(TextField).at(0), 'Mieście');
    await tester.enterText(find.byType(TextField).at(1), 'kotu');
    await tester.pump();
    // Typed text is saved after the debounce.
    await tester.pump(const Duration(milliseconds: 600));
    await settle(tester);
    await tester.runAsync(() async {
      final row = await db.select(db.attempt).getSingle();
      expect(
        (jsonDecode(row.stateJson) as Map)['answers']['grammar/3/0'],
        'Mieście',
      );
    });

    await tester.tap(find.text('Zakończ moduł'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('Finish'));
    await settle(tester);

    expect(find.text('Results'), findsOneWidget);
    // Pass mark is 50% per module: 3/8 and 1.5/4 both fall short.
    expect(find.text('3 / 8'), findsOneWidget);
    expect(find.text('1.5 / 4'), findsOneWidget);
    expect(find.text('Not passed'), findsNWidgets(2));
    expect(find.text('1 points missing'), findsOneWidget);
    expect(find.text('0.5 points missing'), findsOneWidget);
    expect(find.textContaining('Not part of this attempt'), findsOneWidget);
    await tester.runAsync(() async {
      final row = await db.select(db.attempt).getSingle();
      expect(row.finishedAt, isNotNull);
      expect((jsonDecode(row.resultJson!) as Map)['modules'], [
        {'id': 'reading', 'score': 3.0, 'max': 8.0},
        {'id': 'grammar', 'score': 1.5, 'max': 4.0},
      ]);
    });
    await close(tester);
  });

  testWidgets('resuming after the deadline passed auto-submits the module', (
    tester,
  ) async {
    await prepare(tester);
    final s = start(plan)..answer('reading/0/1', '0');
    await tester.runAsync(() => insertAttempt(db, 'a1', s));
    at(41);
    await show(tester, ExamScreen(attemptId: 'a1', now: () => now));

    expect(find.text('Przerwa'), findsOneWidget);
    expect(find.text('9:00'), findsOneWidget);
    await tester.runAsync(() async {
      final row = await db.select(db.attempt).getSingle();
      final state = jsonDecode(row.stateJson) as Map;
      expect(state['phase'], 'rest');
      expect(state['submitted'], ['reading']);
      expect(row.finishedAt, isNull);
    });
    await close(tester);
  });

  testWidgets('a section attempt past its deadline goes straight to results', (
    tester,
  ) async {
    await prepare(tester);
    final s = start([ModulePlan('grammar', 45)])..answer('grammar/0/0', '0');
    await tester.runAsync(() => insertAttempt(db, 'a1', s));
    at(46);
    await show(tester, ExamScreen(attemptId: 'a1', now: () => now));

    expect(find.text('Results'), findsOneWidget);
    // Only the module taken is judged: 0.5 of 4 points, 1.5 short.
    expect(find.text('0.5 / 4'), findsOneWidget);
    expect(find.text('1.5 points missing'), findsOneWidget);
    expect(find.text('Rozumienie tekstów pisanych'), findsNothing);
    await close(tester);
  });

  testWidgets('explanations are generated once and cached', (tester) async {
    await prepare(tester);
    final s = start([ModulePlan('grammar', 45)])..answer('grammar/0/0', '1');
    await tester.runAsync(() async {
      s.submitModule();
      await insertAttempt(
        db,
        'a1',
        s,
        finished: true,
        resultJson: jsonEncode(
          buildResult(
            // The spec only supplies points per task.
            ExamSpec.fromJson(
              jsonDecode(File('assets/specs/b1.json').readAsStringSync())
                  as Json,
            ),
            fixtureContent,
            s,
          ),
        ),
      );
      await store.secure.write(
        key: apiKeyName(profileId, 'claude'),
        value: 'k',
      );
    });
    var calls = 0;
    Future<Json> stub({
      required String provider,
      required String apiKey,
      required String model,
      required String system,
      required String prompt,
      required String schemaName,
      required Json schema,
      String effort = 'medium',
    }) async {
      calls++;
      expect(effort, 'low');
      expect(system, contains('English'));
      return {'explanation': 'Use the genitive after "do".'};
    }

    await show(
      tester,
      const ReviewScreen(attemptId: 'a1'),
      overrides: [llmProvider.overrideWithValue(stub)],
    );
    expect(find.text('Explain'), findsNWidgets(8));
    await tester.tap(find.text('Explain').first);
    await settle(tester);
    expect(calls, 1);
    expect(find.text('Use the genitive after "do".'), findsOneWidget);
    expect(find.text('Explain'), findsNWidgets(7));

    await close(tester);
    await show(
      tester,
      const ReviewScreen(attemptId: 'a1'),
      overrides: [llmProvider.overrideWithValue(stub)],
    );
    expect(find.text('Use the genitive after "do".'), findsOneWidget);
    expect(calls, 1);
    await tester.runAsync(() async {
      final row = await db.select(db.attempt).getSingle();
      expect((jsonDecode(row.resultJson!) as Map)['explanations'], {
        'grammar/0/0|en': 'Use the genitive after "do".',
      });
    });
    await close(tester);
  });

  testWidgets('listening cannot start before its audio is rendered', (
    tester,
  ) async {
    await prepare(
      tester,
      listening: fixtureListening(rendered: false),
      audioFiles: false,
    );
    await show(tester, const PracticeScreen());
    expect(find.text('Prepare audio'), findsOneWidget);

    await tester.tap(find.text('Start test'));
    await settle(tester);
    bool enabled(String title) => tester
        .widget<ListTile>(
          find.ancestor(of: find.text(title), matching: find.byType(ListTile)),
        )
        .enabled;
    expect(enabled('Full written exam'), isFalse);
    expect(enabled('Rozumienie ze słuchu'), isFalse);
    expect(enabled('Rozumienie tekstów pisanych'), isTrue);
    await tester.tapAt(const Offset(5, 5)); // dismiss
    await settle(tester);

    await tester.runAsync(() async {
      final test = await db.select(db.test).getSingle();
      final media = Directory(
        p.join(store.profileDir(profileId).path, 'media'),
      );
      final spec = ExamSpec.fromJson(
        jsonDecode(File('assets/specs/b1.json').readAsStringSync()) as Json,
      );
      expect(
        startAttempt(db, test, spec, null, media: media),
        throwsStateError,
      );
      expect(
        startAttempt(db, test, spec, 'listening', media: media),
        throwsStateError,
      );
      await startAttempt(db, test, spec, 'reading', media: media);
    });

    // The offline voices are not installed: say so, and offer the way out.
    await tester.tap(find.text('Prepare audio'));
    await settle(tester);
    expect(find.text('Audio needs the offline voices'), findsOneWidget);
    expect(find.text('Speech test'), findsOneWidget);
    await close(tester);
  });

  Json oralWithPhotos() {
    final j = validOral();
    for (final (i, s) in (j['sets'] as List).indexed) {
      s['photo']['imagePath'] = 'asset:assets/photos/p0${i + 1}.jpg';
    }
    return j;
  }

  for (final exempt in [false, true]) {
    testWidgets('full exam with oral is offered unless exempt (exempt=$exempt)', (
      tester,
    ) async {
      await prepare(tester, oral: oralWithPhotos(), exempt: exempt);
      await show(tester, const PracticeScreen());
      expect(find.text('Oral exam'), findsOneWidget); // oral practice stays
      await tester.tap(find.text('Start test'));
      await settle(tester);
      expect(find.text('Full written exam'), findsOneWidget);
      expect(
        find.text('Full exam (written + oral)'),
        exempt ? findsNothing : findsOneWidget,
      );
      await close(tester);
    });
  }

  testWidgets('an included test is offered once and copied into the profile', (
    tester,
  ) async {
    await prepare(tester);
    final pack = jsonEncode({
      'bundledId': 'b1-001',
      'level': 'B1',
      'specVersion': 1,
      'topics': ['dom'],
      'approved': true,
      'modules': [
        fixtureListening(rendered: false).toJson(),
        for (final m in fixtureContent.modules) m.toJson(),
      ],
    });
    await show(
      tester,
      const PracticeScreen(),
      overrides: [
        bundledPackSourcesProvider('B1').overrideWith((_) async => [pack]),
      ],
    );
    expect(find.text('Included test'), findsOneWidget);
    await tester.tap(find.text('Add to my tests'));
    await settle(tester);
    expect(find.text('Included test'), findsNothing);
    final rows = await tester.runAsync(() => db.select(db.test).get());
    final copy = rows!.singleWhere((t) => t.source == 'bundled');
    expect(copy.bundledId, 'b1-001');
    expect(copy.status, 'ready');
    expect(copy.contentJson, isNot(contains('bundledId')));
    expect(find.text('Prepare audio'), findsOneWidget); // needs on-device audio
    await tester.runAsync(() async {
      final again = Pack.parse(pack);
      expect(await copyBundledTest(db, again), copy.id);
      expect(await db.select(db.test).get(), hasLength(2));
    });
    await close(tester);
  });

  group('listening follows the schedule from the module start', () {
    final listening = fixtureListening();
    final listeningPlan = [
      ModulePlan('listening', 30),
      ModulePlan('reading', 40),
      ModulePlan('grammar', 45),
    ];
    // Task 1 (plays once): read-ahead 0-30 s, example 30-42, pause, item 52-64.
    void atSec(int s) =>
        now = DateTime.utc(2026, 3, 2, 9).add(Duration(seconds: s));

    Future<_FakeOut> run(WidgetTester tester, int seconds) async {
      await prepare(tester, listening: listening);
      await tester.runAsync(
        () => insertAttempt(db, 'a1', start(listeningPlan)),
      );
      atSec(seconds);
      final out = _FakeOut();
      await show(
        tester,
        ExamScreen(attemptId: 'a1', now: () => now),
        overrides: [listeningOutProvider.overrideWithValue(out)],
      );
      return out;
    }

    testWidgets('resume mid read-ahead: countdown, nothing playing', (
      tester,
    ) async {
      final out = await run(tester, 12);
      expect(
        find.text('Zadanie 1 · Czas na zapoznanie się z zadaniem'),
        findsOneWidget,
      );
      expect(find.text('0:18'), findsOneWidget);
      expect(out.calls, ['stop']);
      await close(tester);
    });

    testWidgets('resume mid play: seeks into the recording, then moves on', (
      tester,
    ) async {
      final out = await run(tester, 35);
      expect(find.text('Zadanie 1 · Odtwarzanie 1/1'), findsOneWidget);
      expect(out.calls, ['s_ex.wav@5']);
      // 42 s: the pause; 53 s: the item's recording from its start.
      atSec(43);
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Zadanie 1 · Przerwa'), findsOneWidget);
      atSec(53);
      await tester.pump(const Duration(seconds: 1));
      expect(out.calls, ['s_ex.wav@5', 'stop', 's_1.wav@1']);
      // Answering is allowed while it plays.
      await tester.tap(find.text('A. dla ogłoszenia').last);
      await tester.pump();
      await close(tester);
    });

    testWidgets('a missing recording shows an error, not a spinner', (
      tester,
    ) async {
      await prepare(tester, listening: listening);
      await tester.runAsync(() async {
        await insertAttempt(db, 'a1', start(listeningPlan));
        File(
          p.join(
            store.profileDir(profileId).path,
            'media/t1/listening/s_1.wav',
          ),
        ).deleteSync();
      });
      await show(
        tester,
        ExamScreen(attemptId: 'a1', now: () => now),
        overrides: [listeningOutProvider.overrideWithValue(_FakeOut())],
      );
      expect(find.textContaining('missing or damaged'), findsOneWidget);
      expect(find.textContaining('clock keeps running'), findsOneWidget);
      expect(find.text('30:00'), findsOneWidget);
      await close(tester);
    });

    testWidgets('resume after the last recording: end of recordings', (
      tester,
    ) async {
      final out = await run(tester, 600);
      expect(find.text('Koniec nagrań'), findsOneWidget);
      expect(out.calls, ['stop']);
      expect(find.text('Zakończ moduł'), findsOneWidget);
      await close(tester);
    });

    testWidgets('full exam: listening, break, reading, break, grammar', (
      tester,
    ) async {
      await prepare(tester, listening: listening);
      await tester.runAsync(
        () => insertAttempt(db, 'a1', start(listeningPlan)),
      );
      final out = _FakeOut();
      await show(
        tester,
        ExamScreen(attemptId: 'a1', now: () => now),
        overrides: [listeningOutProvider.overrideWithValue(out)],
      );
      expect(find.text('Rozumienie ze słuchu'), findsOneWidget);
      expect(find.text('30:00'), findsOneWidget);
      expect(find.text('PRZYKŁAD'), findsNWidgets(5));
      // Placeholder cards for the illustrations: letter and description.
      expect(find.text('K'), findsOneWidget);
      expect(find.text('Studenci uczą się w bibliotece.'), findsOneWidget);

      await tester.tap(find.text('A. dla ogłoszenia').last); // right
      await pick(tester, 3, 'F'); // images item 2, right
      await tick(tester, 1);
      await tester.runAsync(() async {
        final row = await db.select(db.attempt).getSingle();
        expect((jsonDecode(row.stateJson) as Map)['answers'], {
          'listening/0/0': '0',
          'listening/4/1': '5',
        });
      });

      for (final next in [
        'Rozumienie tekstów pisanych',
        'Poprawność gramatyczna',
      ]) {
        await tester.tap(find.text('Zakończ moduł'));
        await tester.pump(const Duration(milliseconds: 400));
        await tester.tap(find.text('Finish'));
        await settle(tester);
        expect(find.text('Przerwa'), findsOneWidget);
        expect(find.text(next), findsOneWidget);
        await tester.tap(find.text('Rozpocznij następny moduł teraz'));
        await settle(tester);
      }
      await tester.tap(find.text('Zakończ moduł'));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.text('Finish'));
      await settle(tester);

      expect(find.text('Results'), findsOneWidget);
      expect(find.text('Rozumienie ze słuchu'), findsOneWidget);
      // 1 of 7.5: 0.5 for the mc_situation item, 0.5 for the picture.
      expect(find.text('1 / 7.5'), findsOneWidget);
      await close(tester);
    });
  });
}
