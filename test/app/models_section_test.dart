import 'package:drift/drift.dart' show Value;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pl_test_prep/app/models_section.dart';
import 'package:pl_test_prep/l10n/app_localizations.dart';
import 'package:pl_test_prep/storage/database.dart';
import 'package:pl_test_prep/storage/providers.dart';

import 'model_settings_test.dart' show profile;

const _claudeList = ['claude-haiku-5-5', 'claude-opus-5-5', 'claude-old-1'];
const _openaiList = [
  'gpt-6.2-sol',
  'gpt-4o-mini',
  'gpt-4o-mini-tts',
  'gpt-image-1',
  'gpt-realtime',
  'text-embedding-3-small',
  'whisper-1',
];

Future<List<ProfileCompanion>> pump(
  WidgetTester tester,
  ProfileData p, {
  List<String>? claude = _claudeList,
  List<String>? openai = _openaiList,
}) async {
  tester.view.physicalSize = const Size(800, 3000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final saved = <ProfileCompanion>[];
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        apiKeyProvider.overrideWith(
          (ref, a) async =>
              (a.$2 == 'claude' ? claude : openai) == null ? null : 'k',
        ),
        modelListProvider.overrideWith(
          (ref, a) async => a.$2 == 'claude' ? claude : openai,
        ),
      ],
      child: MaterialApp(
        locale: const Locale('en'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Scaffold(
          body: SingleChildScrollView(
            child: ModelsSection(p, (c) async => saved.add(c)),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return saved;
}

void main() {
  final claude = profile().copyWith(model: 'claude-opus-5-5');

  testWidgets('recommended first, then only this purpose from the list', (
    tester,
  ) async {
    await pump(tester, claude);
    await tester.tap(find.text('claude-opus-5-5').first);
    await tester.pumpAndSettle();
    double y(String t) => tester.getTopLeft(find.text(t).last).dy;
    expect(y('claude-sonnet-5-5'), lessThan(y('Other available models')));
    expect(y('Other available models'), lessThan(y('claude-old-1')));
    expect(y('claude-old-1'), lessThan(y('Custom…')));
    // The row filters out ids of other purposes (OpenAI ids never leak in).
    expect(find.text('gpt-realtime'), findsNothing);
  });

  testWidgets('OpenAI-only rows list matching ids; others are hidden', (
    tester,
  ) async {
    final both = claude.copyWith(speechBackend: 'openai');
    await pump(tester, both);
    await tester.tap(find.text('gpt-4o-mini-tts').first);
    await tester.pumpAndSettle();
    expect(find.text('whisper-1'), findsNothing);
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    await tester.tap(find.text('gpt-4o-mini-transcribe').first);
    await tester.pumpAndSettle();
    expect(find.text('whisper-1'), findsWidgets);
    expect(find.text('text-embedding-3-small'), findsNothing);
  });

  testWidgets('no OpenAI key shows the offline alternatives', (tester) async {
    await pump(tester, claude, openai: null);
    expect(find.text('Uses offline Whisper — no key needed'), findsOneWidget);
    expect(find.byType(DropdownButtonFormField<String>), findsOneWidget);
  });

  testWidgets('a custom id is saved', (tester) async {
    final saved = await pump(tester, claude);
    await tester.tap(find.text('claude-opus-5-5').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Custom…'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '  claude-mine-9 ');
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(saved.single.model, const Value('claude-mine-9'));
  });

  testWidgets('warns when the saved id is not in the account list', (
    tester,
  ) async {
    await pump(tester, claude.copyWith(model: 'claude-gone-1'), openai: null);
    expect(find.text('claude-gone-1'), findsOneWidget);
    expect(find.text('Not in your account’s list of models'), findsOneWidget);
  });

  testWidgets('no warning when the list could not be fetched', (tester) async {
    await pump(
      tester,
      claude.copyWith(model: 'claude-gone-1'),
      claude: null,
      openai: null,
    );
    expect(find.text('Not in your account’s list of models'), findsNothing);
  });
}
