import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pl_test_prep/app/dashboard.dart';
import 'package:pl_test_prep/audio/audio.dart';
import 'package:pl_test_prep/storage/app_settings.dart' show AudioDevice;
import 'package:pl_test_prep/app/results_screen.dart';
import 'package:pl_test_prep/app/settings_screen.dart';
import 'package:pl_test_prep/speech/live_stt.dart';
import 'package:pl_test_prep/exam/session.dart';
import 'package:pl_test_prep/l10n/app_localizations.dart';
import 'package:pl_test_prep/storage/database.dart';
import 'package:pl_test_prep/storage/profile_store.dart';
import 'package:pl_test_prep/storage/providers.dart';

import '../exam/fixture.dart';

class _NoDevices implements AudioBackend {
  @override
  bool get canChooseOutput => false;
  @override
  Future<List<AudioDevice>> inputs() async => const [];
  @override
  Future<List<AudioDevice>> outputs() async => const [];
}

void main() {
  late ProfileStore store;
  late ProfileDatabase db;

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    store = ProfileStore(
      Directory.systemTemp.createTempSync('progress'),
      const FlutterSecureStorage(),
    );
  });

  Future<void> prepare(WidgetTester tester) => tester.runAsync(() async {
    final id = await store.create(name: 'Anna', nativeLang: 'en');
    await store.setActive(id);
    db = await store.open(id);
    await insertFixtureTest(db);
    await (db.update(db.profile)).write(
      ProfileCompanion(
        examDate: Value(DateTime.now().add(const Duration(days: 10))),
      ),
    );
  });

  Future<void> attempt(
    WidgetTester tester,
    String id,
    String mode,
    int day,
    Map<String, dynamic> result, {
    Map<String, dynamic> state = const {},
  }) => tester.runAsync(
    () => db
        .into(db.attempt)
        .insert(
          AttemptCompanion.insert(
            id: id,
            testId: 't1',
            mode: mode,
            startedAt: DateTime(2026, 3, day),
            stateJson: jsonEncode(state),
            finishedAt: Value(DateTime(2026, 3, day, 12)),
            resultJson: Value(jsonEncode(result)),
          ),
        ),
  );

  Map<String, dynamic> mod(String id, double score) => {
    'modules': [
      {'id': id, 'score': score, 'max': 30.0},
    ],
  };

  Future<void> show(
    WidgetTester tester,
    Widget home, {
    List<Override> overrides = const [],
  }) async {
    if (home is Dashboard) {
      home = Scaffold(body: SingleChildScrollView(child: home));
    }
    tester.view.physicalSize = const Size(800, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          profileStoreProvider.overrideWithValue(store),
          audioBackendProvider.overrideWithValue(_NoDevices()),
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
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  testWidgets('dashboard: weak spots and readiness from the last 3', (
    tester,
  ) async {
    await prepare(tester);
    // B1 threshold 50%: listening 80% ready, reading avg 55% borderline,
    // grammar 40% not ready. The oldest reading attempt is outside the last 3.
    await attempt(tester, 'a1', 'section', 1, mod('reading', 3));
    await attempt(tester, 'a2', 'section', 2, mod('reading', 16.5));
    await attempt(tester, 'a3', 'section', 3, mod('reading', 16.5));
    await attempt(tester, 'a4', 'section', 4, mod('reading', 16.5));
    await attempt(tester, 'a5', 'section', 5, mod('listening', 24));
    await attempt(tester, 'a6', 'section', 6, mod('grammar', 12));
    // A pending oral grade counts for nothing.
    await attempt(tester, 'a7', 'oral', 7, {
      'modules': [],
      'oral': {'status': 'pending', 'set': 0},
    });
    await show(tester, const Dashboard());
    expect(find.text('Weak spots'), findsOneWidget);
    expect(find.text('Last 3 average: 55%'), findsOneWidget);
    expect(find.text('Last 3 average: 40%'), findsOneWidget);
    expect(find.text('Practise this'), findsNWidgets(2));
    expect(find.text('10 days left'), findsOneWidget);
    expect(find.text('Rozumienie ze słuchu: Ready'), findsOneWidget);
    expect(find.text('Poprawność gramatyczna: Not ready'), findsOneWidget);
    expect(find.text('Mówienie: No data'), findsOneWidget);
    expect(find.text('No attempts yet'), findsNWidgets(2)); // writing, speaking
    await close(tester);
  });

  testWidgets('dashboard counts only tests at the target level', (
    tester,
  ) async {
    await prepare(tester);
    await tester.runAsync(
      () => db
          .into(db.test)
          .insert(
            TestCompanion.insert(
              id: 't2',
              source: 'generated',
              level: 'B2',
              specVersion: 1,
              createdAt: DateTime(2026, 3, 1),
              status: 'ready',
              topicsJson: '[]',
              contentJson: '{"modules":[]}',
            ),
          ),
    );
    await attempt(tester, 'a1', 'section', 1, mod('listening', 24));
    await tester.runAsync(
      () => db
          .into(db.attempt)
          .insert(
            AttemptCompanion.insert(
              id: 'b2',
              testId: 't2',
              mode: 'section',
              startedAt: DateTime(2026, 3, 2),
              stateJson: '{}',
              resultJson: Value(jsonEncode(mod('reading', 3))),
            ),
          ),
    );
    await show(tester, const Dashboard());
    expect(find.text('Rozumienie ze słuchu: Ready'), findsOneWidget);
    expect(find.text('Rozumienie tekstów pisanych: No data'), findsOneWidget);
    expect(find.text('Weak spots'), findsNothing);
    await close(tester);
  });

  testWidgets('results name only what is not part of the attempt', (
    tester,
  ) async {
    await prepare(tester);
    await attempt(tester, 'r1', 'section', 1, {
      ...mod('reading', 3),
      'explanations': {},
      'disputed': ['reading/0/0', 'reading/0/1'],
    });
    await show(tester, const ResultsScreen(attemptId: 'r1'));
    expect(
      find.text(
        'Not part of this attempt: Rozumienie ze słuchu, '
        'Poprawność gramatyczna, Pisanie, Mówienie.',
      ),
      findsOneWidget,
    );
    expect(find.text('2 items excluded after your reports'), findsOneWidget);
    await close(tester);
  });

  testWidgets('dashboard without attempts is calm', (tester) async {
    await prepare(tester);
    await show(tester, const Dashboard());
    expect(find.text('No attempts yet'), findsNWidgets(5));
    expect(find.text('Weak spots'), findsNothing);
    expect(
      find.text('Take a few tests to see how ready you are.'),
      findsOneWidget,
    );
    await close(tester);
  });

  testWidgets('exam result: pending oral, then a negative verdict', (
    tester,
  ) async {
    await prepare(tester);
    await attempt(tester, 'w1', 'full_exam', 1, {
      'modules': [
        for (final id in ['listening', 'reading', 'grammar', 'writing'])
          {'id': id, 'score': 20.0, 'max': 30.0},
      ],
      'writing': {'status': 'graded'},
    });
    await show(tester, const ResultsScreen(attemptId: 'w1'));
    expect(find.text('Result pending'), findsOneWidget);
    expect(find.text('Oral part not taken yet'), findsOneWidget);
    expect(find.text('Take the oral part'), findsOneWidget);

    await attempt(
      tester,
      'o1',
      'oral',
      2,
      {
        'modules': [],
        'oral': {'status': 'graded', 'score': 10.0, 'max': 40.0},
      },
      state: {'writtenAttemptId': 'w1'},
    );
    await tester.pumpWidget(const SizedBox());
    await show(tester, const ResultsScreen(attemptId: 'w1'));
    expect(find.text('NEGATYWNY'), findsOneWidget);
    expect(find.text('10 points missing'), findsOneWidget);
    await close(tester);
  });

  testWidgets('review: reporting a wrong key removes the item from the score', (
    tester,
  ) async {
    await prepare(tester);
    final s = ExamSession.start(
      DateTime.now,
      plan: [ModulePlan('grammar', 45)],
      breakMinutes: 10,
    );
    await tester.runAsync(
      () => insertAttempt(
        db,
        'a1',
        s,
        finished: true,
        resultJson: jsonEncode({
          'modules': [
            {'id': 'grammar', 'score': 0.0, 'max': 7.5},
          ],
          'explanations': {},
        }),
      ),
    );
    await show(tester, const ReviewScreen(attemptId: 'a1'));
    await tester.tap(find.byType(PopupMenuButton<bool>).first);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(PopupMenuItem<bool>));
    for (var i = 0; i < 30; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('Disputed'), findsOneWidget);
    final row = await tester.runAsync(() => db.select(db.attempt).getSingle());
    final r = jsonDecode(row!.resultJson!) as Map;
    expect(r['disputed'], ['grammar/0/0']);
    expect(((r['modules'] as List).single as Map)['max'], lessThan(7.5));
    await close(tester);
  });

  Future<void> exempt(WidgetTester tester) => tester.runAsync(
    () => (db.update(
      db.profile,
    )).write(const ProfileCompanion(oralExempt: Value(true))),
  );

  testWidgets('exempt from the oral part: no speaking on the dashboard', (
    tester,
  ) async {
    await prepare(tester);
    await exempt(tester);
    await attempt(tester, 'a1', 'section', 1, mod('listening', 24));
    await show(tester, const Dashboard());
    expect(find.text('Mówienie: No data'), findsNothing);
    expect(find.text('Rozumienie ze słuchu: Ready'), findsOneWidget);
    expect(find.text('No attempts yet'), findsNWidgets(3)); // not 4
    await close(tester);
  });

  testWidgets('exempt: the full written exam is judged alone, with a note', (
    tester,
  ) async {
    await prepare(tester);
    await exempt(tester);
    await attempt(tester, 'w1', 'full_written', 1, {
      'modules': [
        for (final id in ['listening', 'reading', 'grammar', 'writing'])
          {'id': id, 'score': 20.0, 'max': 30.0},
      ],
      'writing': {'status': 'graded'},
    });
    await show(tester, const ResultsScreen(attemptId: 'w1'));
    expect(find.text('POZYTYWNY'), findsOneWidget);
    expect(find.text('Oral part: exempt'), findsOneWidget);
    expect(find.text('Take the oral part'), findsNothing);
    await close(tester);
  });

  testWidgets('settings: the exemption persists; live transcription is '
      'Android only', (tester) async {
    await prepare(tester);
    await show(tester, const SettingsScreen());
    expect(find.text('Live transcription'), findsNothing);
    final toggle = find.byType(SwitchListTile).first;
    await tester.ensureVisible(toggle);
    await tester.tap(toggle);
    await tester.pump();
    final row = await tester.runAsync(() => db.select(db.profile).getSingle());
    expect(row!.oralExempt, isTrue);
    await tester.pumpWidget(const SizedBox());

    await show(
      tester,
      const SettingsScreen(),
      overrides: [systemSttSupportedProvider.overrideWithValue(true)],
    );
    expect(find.text('Live transcription'), findsOneWidget);
    await tester.tap(find.text('Android system'));
    await tester.pump();
    final after = await tester.runAsync(() => db.select(db.profile).getSingle());
    expect(after!.systemLiveStt, isTrue);
    await close(tester);
  });
}
