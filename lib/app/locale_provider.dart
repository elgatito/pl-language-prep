import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../storage/providers.dart';
import 'languages.dart';

/// UI locale: the active profile's native language; before any profile, the device locale if supported.
final localeProvider = Provider<Locale>((ref) {
  final lang =
      ref.watch(activeProfileProvider).value?.nativeLang ??
      PlatformDispatcher.instance.locale.languageCode;
  return Locale(languageNames.containsKey(lang) ? lang : 'en');
});
