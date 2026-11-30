import 'package:go_router/go_router.dart';

import 'about_screen.dart';
import 'create_profile_screen.dart';
import 'exam_screen.dart';
import 'history_screen.dart';
import 'home_screen.dart';
import 'practice_screen.dart';
import 'oral_screen.dart';
import 'profiles_screen.dart';
import 'results_screen.dart';
import 'examples_screen.dart';
import 'settings_screen.dart';
import 'speech_test_screen.dart';
import 'writing_screen.dart';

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
    GoRoute(path: '/about', builder: (context, state) => const AboutScreen()),
    GoRoute(
      path: '/practice',
      builder: (context, state) => const PracticeScreen(),
    ),
    GoRoute(
      path: '/history',
      builder: (context, state) => const HistoryScreen(),
    ),
    GoRoute(
      path: '/exam/:id',
      builder: (context, state) =>
          ExamScreen(attemptId: state.pathParameters['id']!),
    ),
    GoRoute(
      path: '/results/:id',
      builder: (context, state) =>
          ResultsScreen(attemptId: state.pathParameters['id']!),
    ),
    GoRoute(
      path: '/review/:id',
      builder: (context, state) =>
          ReviewScreen(attemptId: state.pathParameters['id']!),
    ),
    GoRoute(
      path: '/writing/:id',
      builder: (context, state) =>
          WritingScreen(attemptId: state.pathParameters['id']!),
    ),
    GoRoute(
      path: '/oral-start/:id',
      builder: (context, state) => OralStartScreen(
        testId: state.pathParameters['id']!,
        writtenId: state.uri.queryParameters['written'],
      ),
    ),
    GoRoute(
      path: '/oral/:id',
      builder: (context, state) =>
          OralScreen(attemptId: state.pathParameters['id']!),
    ),
    GoRoute(
      path: '/examples',
      builder: (context, state) => const ExamplesScreen(),
    ),
    GoRoute(
      path: '/speech-test',
      builder: (context, state) => const SpeechTestScreen(),
    ),
  ],
);
