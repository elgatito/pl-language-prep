import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pl_test_prep/app/about_screen.dart';
import 'package:pl_test_prep/l10n/app_localizations.dart';

void main() {
  testWidgets('about: privacy, disclaimer, license, models and photo credits', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 6000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final photo = await tester.runAsync(
      () => rootBundle.loadString('assets/photos/photos.json'),
    );
    expect(photo, contains('"author"'));
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          home: const AboutScreen(),
        ),
      ),
    );
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.textContaining('no telemetry'), findsOneWidget);
    expect(find.textContaining('not affiliated'), findsOneWidget);
    expect(find.text(repoUrl), findsOneWidget);
    expect(find.text('Gosia (female) · CC0'), findsOneWidget);
    expect(find.text('Whisper base · MIT'), findsOneWidget);
    expect(find.textContaining('Fons Heijnsbroek'), findsWidgets);
    await tester.pumpWidget(const SizedBox());
  });
}
