// Renders every screen to PNGs for visual review. Run: SCREENSHOTS=1 flutter test test/screenshots_test.dart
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
import 'package:pl_test_prep/app/home_screen.dart';
import 'package:pl_test_prep/app/profiles_screen.dart';
import 'package:pl_test_prep/app/settings_screen.dart';
import 'package:pl_test_prep/app/speech_test_screen.dart';
import 'package:pl_test_prep/app/theme.dart';
import 'package:pl_test_prep/l10n/app_localizations.dart';
import 'package:pl_test_prep/storage/database.dart';
import 'package:pl_test_prep/storage/profile_store.dart';
import 'package:pl_test_prep/storage/providers.dart';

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
                targetLevel: 'C1',
              );
              await store.create(name: 'Bartek', nativeLang: 'pl');
              await store.setActive(id);
              final db = await store.open(id);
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
              overrides: [profileStoreProvider.overrideWithValue(store)],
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
          for (var i = 0; i < 10; i++) {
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
