import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:pl_test_prep/ai/llm.dart';
import 'package:pl_test_prep/app/exam_providers.dart';
import 'package:pl_test_prep/app/examples_screen.dart';
import 'package:pl_test_prep/app/exam_screen.dart';
import 'package:pl_test_prep/app/page_source.dart';
import 'package:pl_test_prep/app/practice_screen.dart';
import 'package:pl_test_prep/app/writing_screen.dart';
import 'package:pl_test_prep/exam/content.dart';
import 'package:pl_test_prep/exam/result.dart';
import 'package:pl_test_prep/exam/session.dart';
import 'package:pl_test_prep/exam/spec.dart';
import 'package:pl_test_prep/exam/writing_content.dart';
import 'package:pl_test_prep/l10n/app_localizations.dart';
import 'package:pl_test_prep/storage/database.dart';
import 'package:pl_test_prep/storage/profile_store.dart';
import 'package:pl_test_prep/storage/providers.dart';

import '../ai/writing_test.dart' show validSets;
import '../exam/fixture.dart';

class _Pages extends PageSource {
  _Pages(this.bytes);
  final Uint8List bytes;
  @override
  bool get hasCamera => false;
  @override
  Future<List<PickedPage>> files() async => [(name: 'p.png', bytes: bytes)];
}

const _subs = {
  'content': 2.0,
  'form': 1.0,
  'length': 1.0,
  'lexis': 1.5,
  'syntax': 1.5,
  'style': 0.5,
  'grammar': 2.0,
  'orthography_punctuation': 1.0,
};

Json _assessment() => {
  'scores': _subs,
  'reasons': {for (final k in _subs.keys) k: 'powód'},
  'errors': [
    {
      'quote': 'do kino',
      'category': 'grammar',
      'correction': 'do kina',
      'explanation': 'dopełniacz',
    },
  ],
  'missing': [
    {'criterion': 'form', 'what': 'brak daty'},
  ],
  'examinerComment': 'Praca dobra.',
  'commentTranslation': 'Good work.',
};

void main() {
  late Directory root;
  late ProfileStore store;
  late ProfileDatabase db;
  late String profileId;
  final now = DateTime.utc(2026, 3, 2, 9);
  final sets = [
    for (final s in validSets()['sets'] as List) WritingSet.fromJson(s as Json),
  ];
  final spec = ExamSpec.fromJson(
    jsonDecode(File('assets/specs/b1.json').readAsStringSync()) as Json,
  );
  final content = WrittenContent([], sets);

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    root = Directory.systemTemp.createTempSync('writing_flow');
    store = ProfileStore(root, const FlutterSecureStorage());
  });

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 12; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  // [set] null leaves the set unchosen; [submitted] ends the module first.
  Future<void> prepare(
    WidgetTester tester, {
    String? set,
    bool submitted = false,
  }) => tester.runAsync(() async {
    profileId = await store.create(name: 'Anna', nativeLang: 'en');
    await store.setActive(profileId);
    await store.secure.write(key: apiKeyName(profileId, 'claude'), value: 'k');
    db = await store.open(profileId);
    await insertFixtureTest(db, content: content);
    final s = ExamSession.start(
      () => now,
      plan: [ModulePlan('writing', 75)],
      breakMinutes: 10,
    );
    if (set != null) s.answer(writingSetRef, set);
    if (submitted) s.submitModule();
    await insertAttempt(
      db,
      'a1',
      s,
      finished: submitted,
      resultJson: submitted ? jsonEncode(buildResult(spec, content, s)) : null,
    );
  });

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

  Future<Json> writing(WidgetTester tester) async =>
      (await tester.runAsync(() async {
        final row = await db.select(db.attempt).getSingle();
        return (jsonDecode(row.resultJson!) as Json)['writing'] as Json;
      }))!;

  testWidgets('set choice: three sets, one confirmed choice, then locked', (
    tester,
  ) async {
    await prepare(tester);
    await show(tester, ExamScreen(attemptId: 'a1', now: () => now));
    expect(find.text('Wybieram zestaw nr 1'), findsOneWidget);
    expect(find.text('Wybieram zestaw nr 3'), findsOneWidget);
    // The photo task shows its description, as no image exists.
    expect(find.textContaining('Rodzina na statku.'), findsOneWidget);
    expect(find.textContaining('write by hand'), findsOneWidget);

    await tester.tap(find.text('Wybieram zestaw nr 2'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('Wybieram'));
    await settle(tester);

    expect(find.text('Wybieram zestaw nr 1'), findsNothing);
    expect(find.text('Zestaw nr 2'), findsOneWidget);
    expect(find.text('Zestaw nr 1'), findsNothing);
    await tester.runAsync(() async {
      final row = await db.select(db.attempt).getSingle();
      expect((jsonDecode(row.stateJson) as Map)['answers'], {
        writingSetRef: '1',
      });
    });
    await tester.pumpWidget(const SizedBox());
    await settle(tester);
  });

  testWidgets('submitting the module leaves writing waiting for pages', (
    tester,
  ) async {
    await prepare(tester, set: '0');
    await show(tester, ExamScreen(attemptId: 'a1', now: () => now));
    await tester.tap(find.text('Zakończ moduł'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('Finish'));
    await settle(tester);
    expect(find.text('Results'), findsOneWidget);
    expect(
      find.text('Writing: add the pages of your handwritten answer'),
      findsOneWidget,
    );
    expect(find.text('Continue'), findsOneWidget);
    expect(await writing(tester), {'status': 'capture', 'set': 0, 'pages': []});
    await tester.pumpWidget(const SizedBox());
    await settle(tester);
  });

  testWidgets('PDF limits: 20 MB each, 25 MB per transcription request', (
    tester,
  ) async {
    await prepare(tester, set: '0', submitted: true);
    Uint8List pdf(int mb) =>
        Uint8List(mb * 1024 * 1024)..setAll(0, '%PDF-1.7'.codeUnits);
    var sent = false;
    Future<Json> vision({
      required String provider,
      required String apiKey,
      required String model,
      required String system,
      required String prompt,
      required String schemaName,
      required Json schema,
      String effort = 'low',
      List<Attachment> attachments = const [],
    }) async {
      sent = true;
      return {'a': '', 'b': '', 'notes': []};
    }

    Future<void> run(Uint8List bytes) async {
      await show(
        tester,
        const WritingScreen(attemptId: 'a1'),
        overrides: [
          pageSourceProvider.overrideWithValue(_Pages(bytes)),
          visionProvider.overrideWithValue(vision),
        ],
      );
    }

    await run(pdf(21));
    await tester.tap(find.text('Choose images or PDF'));
    await settle(tester);
    expect(find.textContaining('larger than 20 MB'), findsOneWidget);
    expect((await writing(tester))['pages'], isEmpty);

    await tester.pumpWidget(const SizedBox());
    await run(pdf(9));
    for (var i = 0; i < 3; i++) {
      await tester.tap(find.text('Choose images or PDF'));
      await settle(tester);
    }
    expect((await writing(tester))['pages'], hasLength(3));
    await tester.tap(find.text('Read my handwriting'));
    await settle(tester);
    expect(find.textContaining('larger than 25 MB in total'), findsOneWidget);
    expect(sent, isFalse);
    await tester.pumpWidget(const SizedBox());
    await settle(tester);
  });

  testWidgets('capture, reorder, confirm with word counts, grade, retry', (
    tester,
  ) async {
    await prepare(tester, set: '0', submitted: true);
    final im = img.Image(width: 300, height: 200);
    var pageSeen = 0;
    final failures = <int>[];
    Future<Json> vision({
      required String provider,
      required String apiKey,
      required String model,
      required String system,
      required String prompt,
      required String schemaName,
      required Json schema,
      String effort = 'low',
      List<Attachment> attachments = const [],
    }) async {
      pageSeen = attachments.length;
      return {
        'a': 'Zapraszam Cię na urodziny w sobotę.',
        'b': 'Wczoraj poszedłem do kino. Było fajne.',
        'notes': ['słowo w linii 2 niepewne'],
      };
    }

    var calls = 0;
    Future<Json> llm({
      required String provider,
      required String apiKey,
      required String model,
      required String system,
      required String prompt,
      required String schemaName,
      required Json schema,
      String effort = 'low',
      List<Attachment> attachments = const [],
    }) async {
      calls++;
      if (failures.isNotEmpty) throw const LlmException(LlmReason.network);
      return _assessment();
    }

    await show(
      tester,
      const WritingScreen(attemptId: 'a1'),
      overrides: [
        pageSourceProvider.overrideWithValue(_Pages(img.encodePng(im))),
        visionProvider.overrideWithValue(vision),
        llmProvider.overrideWithValue(llm),
      ],
    );
    expect(find.text('No pages yet.'), findsOneWidget);

    Future<void> addPage() async {
      await tester.tap(find.text('Choose images or PDF'));
      await settle(tester);
    }

    await addPage();
    await addPage();
    expect(find.text('Page 2'), findsOneWidget);
    var w = await writing(tester);
    expect(w['pages'], ['a1/writing/page_1.jpg', 'a1/writing/page_2.jpg']);
    expect(
      File(
        p.join(
          root.path,
          'profiles',
          profileId,
          'media',
          'a1/writing/page_2.jpg',
        ),
      ).existsSync(),
      isTrue,
    );
    // Move page 2 up, remove the second one, add another (takes the free name).
    await tester.tap(find.byTooltip('Move up').at(1));
    await settle(tester);
    await tester.tap(find.byTooltip('Delete').last);
    await settle(tester);
    await addPage();
    w = await writing(tester);
    expect(w['pages'], ['a1/writing/page_2.jpg', 'a1/writing/page_1.jpg']);

    await tester.tap(find.text('Read my handwriting'));
    await settle(tester);
    expect(pageSeen, 2);
    expect(find.text('Check the transcription'), findsOneWidget);
    expect(find.textContaining('Fix only what the AI misread'), findsOneWidget);
    expect(find.text('słowo w linii 2 niepewne'), findsOneWidget);
    // Task a: 6 words vs 40 ± 20 is outside; task b has 6 words vs 160 ± 20.
    expect(find.text('6 words · required 40 ± 20'), findsOneWidget);
    expect(find.text('6 words · required 160 ± 20'), findsOneWidget);

    // Fix one misread word in task a: the count follows as you type.
    await tester.enterText(
      find.byType(TextField).first,
      'Zapraszam Cię na urodziny w [nieczytelne] sobotę.',
    );
    await settle(tester);
    expect(find.text('7 words · required 40 ± 20'), findsOneWidget);

    failures.add(1);
    await tester.tap(find.text('Confirm and grade'));
    await settle(tester);
    // Grading failed: the texts are kept and "Grade again" is offered.
    expect(find.textContaining('Grading failed'), findsOneWidget);
    expect(find.text('Grade again'), findsOneWidget);
    expect(find.textContaining('[nieczytelne]'), findsOneWidget);
    w = await writing(tester);
    expect(w['status'], 'pending');
    expect((w['confirmed'] as Json)['a'], contains('[nieczytelne]'));
    expect((w['transcription'] as Json)['a'], isNot(contains('[nieczytelne]')));
    expect((w['edits'] as List).single['task'], 'a');
    final resultRow = await tester.runAsync(
      () => db.select(db.attempt).getSingle(),
    );
    expect((jsonDecode(resultRow!.resultJson!) as Json)['modules'], isEmpty);

    failures.clear();
    final before = calls;
    await tester.tap(find.text('Grade again'));
    await settle(tester);
    expect(calls - before, 2); // two assessors
    w = await writing(tester);
    expect(w['status'], 'graded');
    // A and B give the same card: 2 x 10.5 = 21.
    expect(find.text('21 / 30'), findsOneWidget);
    expect(find.text('Passed'), findsOneWidget);
    expect(
      find.textContaining('Your edits to the transcription'),
      findsOneWidget,
    );
    final row = await tester.runAsync(() => db.select(db.attempt).getSingle());
    expect((jsonDecode(row!.resultJson!) as Json)['modules'], [
      {'id': 'writing', 'score': 21.0, 'max': 30.0},
    ]);
    await tester.pumpWidget(const SizedBox());
    await settle(tester);
  });

  testWidgets('model answer is cached, saved once, listed and deletable', (
    tester,
  ) async {
    await prepare(tester, set: '0', submitted: true);
    await tester.runAsync(() async {
      final row = await db.select(db.attempt).getSingle();
      final r = jsonDecode(row.resultJson!) as Json;
      (r['writing'] as Json)
        ..['status'] = 'graded'
        ..['confirmed'] = {'a': 'Zapraszam.', 'b': 'Wczoraj poszedłem do kino.'}
        ..['grade'] = {
          'a': {..._assessment(), 'comment': 'x', 'missing': <String>[]},
          'b': {..._assessment(), 'comment': 'x', 'missing': <String>[]},
          'errors': <Json>[],
        };
      await (db.update(db.attempt))
          .write(AttemptCompanion(resultJson: Value(jsonEncode(r))));
    });
    var asked = 0;
    Future<Json> llm({
      required String provider,
      required String apiKey,
      required String model,
      required String system,
      required String prompt,
      required String schemaName,
      required Json schema,
      String effort = 'low',
      List<Attachment> attachments = const [],
    }) async {
      asked++;
      return {'text': 'Zapraszam Cię na imprezę.'};
    }

    await show(
      tester,
      const WritingScreen(attemptId: 'a1'),
      overrides: [llmProvider.overrideWithValue(llm)],
    );
    await tester.tap(find.text('Show a model answer').first);
    await settle(tester);
    expect(find.text('Zapraszam Cię na imprezę.'), findsOneWidget);
    await tester.tap(find.text('Save to My examples'));
    await settle(tester);
    expect(find.text('Saved'), findsOneWidget);
    expect(asked, 1);
    final saved = await tester.runAsync(() => db.select(db.savedExample).get());
    expect(saved!.single.taskRef, 'writing/a');
    expect(saved.single.content, 'Zapraszam Cię na imprezę.');

    await show(
      tester,
      const ExamplesScreen(),
      overrides: [llmProvider.overrideWithValue(llm)],
    );
    expect(find.text('Zapraszam Cię na imprezę.'), findsOneWidget);
    await tester.tap(find.byTooltip('Delete'));
    await settle(tester);
    expect(find.text('Zapraszam Cię na imprezę.'), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await settle(tester);
  });

  test('a test with writing sets plans the module; one without does not', () {
    expect(presentModules(spec, content).map((m) => m.id), ['writing']);
    expect(presentModules(spec, WrittenContent([], [])), isEmpty);
  });
}
