import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pl_test_prep/app/app.dart';
import 'package:pl_test_prep/l10n/app_localizations.dart';
import 'package:pl_test_prep/storage/profile_store.dart';
import 'package:pl_test_prep/storage/providers.dart';

void main() {
  late Directory root;
  late ProfileStore store;

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    root = Directory.systemTemp.createTempSync('app_test');
    store = ProfileStore(root, const FlutterSecureStorage());
  });

  // Real file IO does not progress under the fake clock, so give it real time between pumps.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 20; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> pumpApp(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [profileStoreProvider.overrideWithValue(store)],
        child: const App(),
      ),
    );
    await settle(tester);
  }

  testWidgets('first run: create a profile, then Home shows its name', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.enterText(find.byType(TextFormField), 'Anna');
    await tester.tap(find.text('Create'));
    await settle(tester);

    expect(find.text('Hello, Anna'), findsOneWidget);
    expect(find.text('Target level: B1'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await settle(tester);
  });

  testWidgets('every supported locale renders from the profile language', (
    tester,
  ) async {
    final ids = <String, String>{};
    await tester.runAsync(() async {
      for (final l in AppLocalizations.supportedLocales) {
        ids[l.languageCode] = await store.create(
          name: l.languageCode,
          nativeLang: l.languageCode,
        );
      }
      await store.setActive(ids['en']!);
    });
    await pumpApp(tester);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(App)),
    );
    for (final l in AppLocalizations.supportedLocales) {
      await tester.runAsync(
        () =>
            container.read(activeIdProvider.notifier).set(ids[l.languageCode]),
      );
      await settle(tester);
      expect(
        find.text(lookupAppLocalizations(l).homePlaceholder),
        findsOneWidget,
        reason: l.languageCode,
      );
    }
    await tester.pumpWidget(const SizedBox());
    await settle(tester);
  });
}
