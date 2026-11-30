import 'package:go_router/go_router.dart';

import 'create_profile_screen.dart';
import 'home_screen.dart';
import 'profiles_screen.dart';
import 'settings_screen.dart';
import 'speech_test_screen.dart';

final router = GoRouter(
  routes: [
    GoRoute(path: '/', builder: (context, state) => const HomeScreen()),
    GoRoute(
      path: '/create',
      builder: (context, state) => const CreateProfileScreen(),
    ),
    GoRoute(
      path: '/profiles',
      builder: (context, state) => const ProfilesScreen(),
    ),
    GoRoute(
      path: '/settings',
      builder: (context, state) => const SettingsScreen(),
    ),
    GoRoute(
      path: '/speech-test',
      builder: (context, state) => const SpeechTestScreen(),
    ),
  ],
);
