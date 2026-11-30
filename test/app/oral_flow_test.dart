import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pl_test_prep/ai/generation.dart' show LlmCall;
import 'package:pl_test_prep/ai/llm.dart';
import 'package:pl_test_prep/app/exam_providers.dart';
import 'package:pl_test_prep/app/oral_runner.dart';
import 'package:pl_test_prep/app/oral_screen.dart';
import 'package:pl_test_prep/exam/oral_content.dart';
import 'package:pl_test_prep/exam/oral_session.dart';
import 'package:pl_test_prep/exam/spec.dart';
import 'package:pl_test_prep/l10n/app_localizations.dart';
import 'package:pl_test_prep/storage/database.dart';
import 'package:pl_test_prep/storage/profile_store.dart';
import 'package:pl_test_prep/storage/providers.dart';

import '../ai/oral_test.dart' show validOral;
import '../exam/fixture.dart';
import 'oral_fakes.dart';

Json _oralWithPhotos() {
  final j = validOral();
  for (final (i, s) in (j['sets'] as List).indexed) {
    s['photo']['imagePath'] = 'asset:assets/photos/p0${i + 1}.jpg';
  }
  return j;
}

Json _assessment() => {
  'scores': {
    'communication': 3.0,
    'task_completion': 3.0,
    'grammar': 2.5,
    'vocabulary': 2.5,
  },
  'reasons': {
    for (final k in ['communication', 'task_completion', 'grammar', 'vocabulary'])
      k: 'powód $k',
  },
  'errors': [
    {
      'quote': 'do kino',
      'category': 'grammar',
      'correction': 'do kina',
      'explanation': 'dopełniacz',
    },
  ],
  'missing': [
    {'criterion': 'task_completion', 'what': 'brak opisu tła'},
  ],
  'examinerComment': 'Wypowiedź dobra.',
  'commentTranslation': 'Good speech.',
};

void main() {
  late Directory root;
  late ProfileStore store;
  late ProfileDatabase db;
  final now = DateTime.utc(2026, 3, 2, 9);
  var clock = now;
  final minutes = {
    'prep': 5,
    'warmup': 1,
    'photo': 5,
    'monologue': 5,
    'dialogue': 5,
  };

  setUp(() {
    clock = now;
    FlutterSecureStorage.setMockInitialValues({});
    root = Directory.systemTemp.createTempSync('oral_flow');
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

  Future<void> prepare(
    WidgetTester tester,
    Json state, {
    String? result,
  }) => tester.runAsync(() async {
    final id = await store.create(name: 'Anna', nativeLang: 'en');
    await store.setActive(id);
    await store.secure.write(key: apiKeyName(id, 'claude'), value: 'k');
    db = await store.open(id);
    await insertFixtureTest(db, oral: _oralWithPhotos());
    await insertOralAttempt(db, 'o1', state, resultJson: result);
  });

  Future<void> show(
    WidgetTester tester, {
    LlmCall? llm,
    FakeOralAudio? audio,
  }) async {
    tester.view.physicalSize = const Size(800, 6000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          profileStoreProvider.overrideWithValue(store),
          if (llm != null) llmProvider.overrideWithValue(llm),
          oralAudioProvider.overrideWithValue(audio ?? FakeOralAudio()),
          examinerTextProvider.overrideWithValue(
            ({
              required provider,
              required apiKey,
              required model,
              required system,
              required messages,
            }) async => 'Proszę opisać fotografię.',
          ),
        ],
        child: MaterialApp(
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          home: OralScreen(attemptId: 'o1', now: () => clock),
        ),
      ),
    );
    await settle(tester);
  }

  Json drawState() => OralSession.start(() => now, minutes: minutes).toJson();

  testWidgets('draw a set, prepare, start; the first turn is persisted', (
    tester,
  ) async {
    await prepare(tester, drawState());
    final audio = FakeOralAudio();
    await show(tester, audio: audio);
    expect(find.text('Zestaw I'), findsOneWidget);
    expect(find.text('Zestaw III'), findsOneWidget);

    await tester.tap(find.text('Zestaw II'));
    await settle(tester);
    expect(find.textContaining('Preparation'), findsOneWidget);
    expect(find.text('Zadanie 2 · Monolog'), findsOneWidget);
    expect(find.text('Zadanie 3 · Sytuacja komunikacyjna'), findsOneWidget);

    await tester.tap(find.text('Start now'));
    await settle(tester);
    expect(find.text('Your turn'), findsOneWidget);
    await tester.tap(find.text('Mów'));
    await settle(tester);
    expect(find.text('Recording…'), findsOneWidget);
    await tester.tap(find.text('Gotowe'));
    await settle(tester);

    await tester.runAsync(() async {
      final row = await db.select(db.attempt).getSingle();
      final st = jsonDecode(row.stateJson) as Json;
      expect(st['set'], 1);
      expect(st['stage'], 'warmup');
      final turns = st['turns'] as List;
      expect(turns[0]['text'], 'Proszę opisać fotografię.');
      expect(turns[1]['text'], 'odpowiedź 0');
      expect(turns[1]['audio'], 'o1/oral/turn_1.wav');
    });
    await tester.pumpWidget(const SizedBox());
    await settle(tester);
  });

  testWidgets('leaving a running exam asks first; the draw can be left', (
    tester,
  ) async {
    final s = OralSession.fromJson(drawState(), () => now)..draw(0);
    await prepare(tester, s.toJson());
    await show(tester);
    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(find.text('Leave the exam?'), findsOneWidget);
    await tester.tap(find.text('Stay'));
    await settle(tester);
    expect(find.text('Leave the exam?'), findsNothing);
    expect(find.text('Start now'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await settle(tester);
  });

  testWidgets('grading pending: failure keeps the transcript, retry grades', (
    tester,
  ) async {
    final s = OralSession.fromJson(drawState(), () => now)
      ..draw(0)
      ..advance();
    s.add(OralTurn(phase: OralPhase.warmup, examiner: false, text: 'Cześć', seconds: 3));
    final done = s.toJson()..['stage'] = 'done';
    await prepare(
      tester,
      done,
      result: jsonEncode({
        'modules': [],
        'oral': {'status': 'pending', 'set': 0},
      }),
    );
    var calls = 0;
    await show(
      tester,
      llm: ({
        required provider,
        required apiKey,
        required model,
        required system,
        required prompt,
        required schemaName,
        required schema,
        effort = 'medium',
      }) async {
        if (++calls <= 2) throw const LlmException(LlmReason.network);
        return _assessment();
      },
    );
    expect(find.text('Speaking: grading pending'), findsOneWidget);
    await tester.tap(find.text('Grade again'));
    await settle(tester);
    expect(find.textContaining('Grading failed'), findsOneWidget);
    expect(find.text('Oral feedback'), findsOneWidget);

    await tester.tap(find.text('Grade again'));
    await settle(tester);
    expect(find.text('Mówienie'), findsOneWidget);
    expect(find.text('Komunikacja'), findsOneWidget);
    expect(find.textContaining('not assessed'), findsOneWidget);
    expect(find.text('22 / 32'), findsOneWidget); // 2 x (3+3+2.5+2.5) of 4 x 2 x 4
    await tester.runAsync(() async {
      final row = await db.select(db.attempt).getSingle();
      final o = (jsonDecode(row.resultJson!) as Json)['oral'] as Json;
      expect(o['status'], 'graded');
      expect(o['score'], 22.0);
    });
    await tester.pumpWidget(const SizedBox());
    await settle(tester);
  });
}
