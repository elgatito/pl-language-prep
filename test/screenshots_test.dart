// Renders every screen to PNGs for visual review. Run: SCREENSHOTS=1 flutter test test/screenshots_test.dart
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:drift/drift.dart' show Value;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pl_test_prep/audio/audio.dart';
import 'package:pl_test_prep/storage/app_settings.dart';
import 'package:pl_test_prep/app/about_screen.dart';
import 'package:pl_test_prep/app/create_profile_screen.dart';
import 'package:image/image.dart' as img;
import 'package:pl_test_prep/ai/writing_grading.dart';
import 'package:pl_test_prep/app/examples_screen.dart';
import 'package:pl_test_prep/app/writing_screen.dart';
import 'package:pl_test_prep/exam/writing_content.dart';
import 'package:pl_test_prep/app/exam_providers.dart';
import 'package:pl_test_prep/app/exam_screen.dart';
import 'package:pl_test_prep/app/listening_panel.dart';
import 'package:pl_test_prep/app/practice_screen.dart';
import 'package:pl_test_prep/app/results_screen.dart';
import 'package:path/path.dart' as p;
import 'package:pl_test_prep/exam/content.dart';
import 'package:pl_test_prep/exam/result.dart';
import 'package:pl_test_prep/exam/session.dart';
import 'package:pl_test_prep/exam/spec.dart';
import 'package:pl_test_prep/app/history_screen.dart';
import 'package:pl_test_prep/app/home_screen.dart';
import 'package:pl_test_prep/app/profiles_screen.dart';
import 'package:pl_test_prep/app/models_section.dart';
import 'package:pl_test_prep/app/settings_screen.dart';
import 'package:pl_test_prep/app/speech_test_screen.dart';
import 'package:pl_test_prep/app/theme.dart';
import 'package:pl_test_prep/l10n/app_localizations.dart';
import 'package:pl_test_prep/storage/database.dart';
import 'package:pl_test_prep/storage/profile_store.dart';
import 'package:pl_test_prep/storage/providers.dart';

import 'package:pl_test_prep/ai/oral_grading.dart';
import 'package:pl_test_prep/app/oral_runner.dart';
import 'package:pl_test_prep/app/oral_screen.dart';
import 'package:pl_test_prep/exam/oral_content.dart';
import 'package:pl_test_prep/exam/oral_session.dart';

import 'ai/oral_test.dart' show validOral;
import 'package:pl_test_prep/speech/live_stt.dart';
import 'app/oral_fakes.dart';
import 'exam/fixture.dart';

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

class _Running extends GenerationNotifier {
  @override
  AsyncValue<void> build() => const AsyncLoading();
}

// Practice list: one test preparing its audio, one waiting for the voices.
class _Preparing extends AudioPrepNotifier {
  @override
  Map<String, AsyncValue<void>> build() => {
    't2': const AsyncLoading(),
    't5': AsyncError(AudioNeedsVoices(), StackTrace.empty),
  };
}

class _NoSound implements ListeningOut {
  @override
  Future<void> play(String path, Duration from) async {}
  @override
  Future<void> stop() async {}
  @override
  void dispose() {}
}

// Exam screenshots run on this fixed clock; the attempt starts at 09:00.
DateTime _t = DateTime.utc(2026, 3, 2, 9);
DateTime _clock() => _t;
void _at(int minutes) => _t = DateTime.utc(2026, 3, 2, 9, minutes);

WritingTaskContent _wt(String type, int words, String text, [String? photo]) =>
    WritingTaskContent(
      instruction: '$text $words słów.',
      textType: type,
      targetWords: words,
      photoSpec: photo,
    );

final _shotSets = [
  WritingSet(
    a: _wt(
      'zyczenia',
      40,
      'Twoja koleżanka z pracy wychodzi za mąż. Napisz do niej życzenia.',
    ),
    b: _wt(
      'list_nieformalny',
      160,
      'Twój przyjaciel z zagranicy pyta, jak spędzasz wolny czas. '
          'Napisz do niego list: opisz swoje hobby i zaproponuj wspólny wyjazd.',
    ),
  ),
  WritingSet(
    a: _wt(
      'zaproszenie',
      40,
      'Organizujesz urodziny. Napisz zaproszenie dla koleżanki: podaj '
          'miejsce, czas i poproś o odpowiedź.',
    ),
    b: _wt(
      'sprawozdanie',
      160,
      'Byłeś na wycieczce szkolnej do Krakowa. Napisz sprawozdanie dla '
          'nauczyciela: opisz program, atrakcje i swoje wrażenia.',
    ),
  ),
  WritingSet(
    a: _wt(
      'ogloszenie',
      40,
      'Chcesz sprzedać rower. Napisz ogłoszenie na tablicę w akademiku.',
    ),
    b: _wt(
      'opowiadanie',
      160,
      'Napisz opowiadanie o rodzinnych wakacjach. Proszę wykorzystać tę '
          'fotografię.',
      'Rodzina na statku: rodzice i dwoje dzieci stoją na pokładzie, za nimi morze i wyspa.',
    ),
  ),
];

// Confirmed texts of the feedback shot; the errors below quote them.
const _textA =
    'Warszawa, 12 maja\nCześć Kasiu!\nZapraszam Cię na moje urodziny. '
    'Impreza będzie w sobotę na godzinie 18.00 w moim domu przy ulicy Długiej 5. '
    'Przynieś dobry humor i ulubioną muzyke! Mam nadzieję, że przyjdziesz.\n'
    'Pozdrawiam,\nAnia';
const _textB =
    'W zeszłym roku pojechałem z rodziną na wakacje nad morze. Podróż statkiem '
    'trwała długo, ale wszyscy byli bardzo szczęśliwi. Mama robiła zdjęcia, a tata '
    'opowiadał dzieciom o swoim dzieciństwie. Kiedy dopłynęliśmy na wyspa, '
    'zobaczyliśmy piękną plażę i małe miasteczko. Zamieszkaliśmy w niewielkim '
    'hotelu niedaleko portu. Każdego dnia chodziliśmy na spacer po plaży i '
    'zbieraliśmy muszle. Pewnego wieczoru zerwała się burza i musieliśmy zostać '
    'w pokoju. Graliśmy w karty i jedliśmy pyszne kanapki. Następnego ranka '
    'pogoda była już ładna i znów poszliśmy nad morze. To były najlepsze wakacje '
    'w moim życiu, bo cała rodzina była razem i nikt się nie śpieszył. Chciałbym '
    'jeszcze raz tam wrócić w przyszłym roku, razem z przyjaciółmi.';

WritingError _e(String q, String cat, String fix, String why) =>
    WritingError(quote: q, category: cat, correction: fix, explanation: why);

Assessment _assessor(Map<String, double> scores, String comment) => Assessment(
  scores: scores,
  reasons: {
    'content': 'Усі пункти завдання виконано.',
    'form': 'Є місце й дата, привітання та підпис.',
    'length': 'Текст b коротший за потрібний.',
    'lexis': 'Лексика відповідна, але небагата.',
    'syntax': 'Переважно прості речення.',
    'style': 'Стиль відповідає неформальному листу.',
    'grammar': 'Кілька помилок у відмінках.',
    'orthography_punctuation': 'Одна орфографічна помилка.',
  },
  errors: [],
  missing: ['Wykonanie zadania: додайте, що ви принесете на свято (treść).'],
  comment: comment,
  commentTranslation: 'Робота добра: тема розкрита, форма дотримана, є кілька помилок у відмінках. Оцінка: dobra.',
);

final _grade = WritingGrade(
  a: _assessor(
    {
      'content': 2.25,
      'form': 1.25,
      'length': 0.75,
      'lexis': 1.5,
      'syntax': 1.5,
      'style': 0.75,
      'grammar': 2.5,
      'orthography_punctuation': 1.0,
    },
    'Praca spełnia wymagania co do formy i treści. Tekst jest spójny, '
    'zawiera nieliczne błędy fleksyjne. Ocena: dobra.',
  ),
  b: _assessor(
    {
      'content': 2.0,
      'form': 1.5,
      'length': 0.5,
      'lexis': 1.25,
      'syntax': 1.5,
      'style': 0.75,
      'grammar': 2.25,
      'orthography_punctuation': 1.25,
    },
    'Wypowiedź jest zrozumiała i dobrze zorganizowana. Błędy nie '
    'zakłócają komunikacji. Ocena: dobra.',
  ),
  errors: [
    _e(
      'na godzinie',
      'grammar',
      'o godzinie',
      'Godzinę podajemy przyimkiem «o» + miejscownik: «o godzinie 18.00».',
    ),
    _e(
      'muzyke',
      'orthography',
      'muzykę',
      'Samogłoska nosowa «ę» w bierniku: «muzykę».',
    ),
    _e(
      'na wyspa',
      'grammar',
      'na wyspę',
      'Po «dopłynąć na» używamy biernika: «na wyspę».',
    ),
    _e(
      'nikt się nie śpieszył',
      'style_minor',
      'nikt się nie spieszył',
      'Częściej pisze się «spieszyć się» bez «ś».',
    ),
    _e(
      'zrobiła zdjęcia mamie',
      'lexical',
      'mama robiła zdjęcia',
      'Błąd nie występuje w tekście: przykład cytatu, którego nie znaleziono.',
    ),
  ],
);

// Reordered so the interesting task types sit at the top of the viewport.
final _shotContent = WrittenContent([
  ModuleContent(
    id: 'reading',
    tasks: [
      for (final i in [2, 0, 3, 1]) fixtureContent.modules[0].tasks[i],
    ],
  ),
  ModuleContent(
    id: 'grammar',
    tasks: [
      for (final i in [3, 1, 0, 2]) fixtureContent.modules[1].tasks[i],
    ],
  ),
], _shotSets);

// An oral test whose first set is real Polish and has a pack photo.
Json _shotOral() {
  final j = validOral();
  final sets = j['sets'] as List;
  for (final (i, set) in sets.indexed) {
    set['photo']['imagePath'] = 'asset:assets/photos/p0${i + 1}.jpg';
  }
  sets[0]['monologue'] = {
    'instruction':
        'Proszę opowiedzieć o tym, jak najchętniej spędza Pani/Pan wolny czas.',
    'variant': 'topic_plan',
    'points': [
      'co Pani/Pan robi w wolnym czasie',
      'z kim Pani/Pan spędza ten czas',
      'dlaczego lubi Pani/Pan takie zajęcia',
    ],
  };
  sets[0]['dialogue'] = {
    'situation':
        'Dzwoni Pani/Pan do szkoły językowej. Chce Pani/Pan zapisać się na '
        'kurs polskiego. Zapytaj o termin, cenę i godziny zajęć.',
    'candidateRole': 'klient',
    'examinerRole': 'pracownik sekretariatu',
    'register': 'formal',
    'goals': [
      'zapytać o termin kursu',
      'zapytać o cenę',
      'umówić się na lekcję',
    ],
  };
  return j;
}

OralTurn _ot(OralPhase p, bool ex, String text, int sec, [String? audio]) =>
    OralTurn(phase: p, examiner: ex, text: text, seconds: sec, audio: audio);

OralAssessment _oa(Map<String, double> sc, String comment) => OralAssessment(
  scores: sc,
  reasons: {
    'communication': 'Реагує на запитання, але робить довгі паузи.',
    'task_completion': 'Фото описано загалом, бракує деталей заднього плану.',
    'grammar': 'Кілька помилок у відмінках.',
    'vocabulary': 'Лексика достатня, але небагата.',
  },
  errors: [],
  missing: ['task_completion: опишіть погоду та пору року на фото.'],
  comment: comment,
  commentTranslation: 'Відповідь зрозуміла, тема розкрита, є помилки у відмінках. Оцінка: dobra.',
);

final _oralGrade = OralGrade(
  a: _oa({
    'communication': 3.0,
    'task_completion': 2.75,
    'grammar': 2.5,
    'vocabulary': 2.5,
  }, 'Wypowiedź jest zrozumiała i dobrze zorganizowana. Ocena: dobra.'),
  b: _oa(
    {
      'communication': 2.75,
      'task_completion': 2.5,
      'grammar': 2.25,
      'vocabulary': 2.5,
    },
    'Zdający radzi sobie z zadaniami, popełnia błędy fleksyjne. Ocena: dobra.',
  ),
  errors: [
    WritingError(
      quote: 'na zdjęcie widzę',
      category: 'grammar',
      correction: 'na zdjęciu widzę',
      explanation: 'Після «na» у місцевому відмінку: «na zdjęciu».',
    ),
    WritingError(
      quote: 'dwa kobiety',
      category: 'grammar',
      correction: 'dwie kobiety',
      explanation: 'Для жіночого роду: «dwie kobiety».',
    ),
  ],
);

/// Seeds the profile DB for a screen and returns nothing; see the cases below.
Future<void> rawAttempt(
  ProfileDatabase db,
  String id,
  String mode,
  DateTime at,
  Json result, {
  Json state = const {},
}) => db
    .into(db.attempt)
    .insert(
      AttemptCompanion.insert(
        id: id,
        testId: 't1',
        mode: mode,
        startedAt: at,
        stateJson: jsonEncode(state),
        finishedAt: Value(at.add(const Duration(hours: 3))),
        resultJson: Value(jsonEncode(result)),
      ),
    );

Future<void> _seed(String screen, ProfileDatabase db, Directory media) async {
  // Listening shots start at the top of the paper; the clock is set per shot.
  final order = switch (screen) {
    'exam-listening-play' => [1, 0, 2, 3, 4],
    'exam-listening-images' => [4, 0, 1, 2, 3],
    _ => [0, 1, 2, 3, 4],
  };
  final listening = screen.startsWith('exam-listening')
      ? fixtureListening(order: order)
      : screen == 'practice'
      ? fixtureListening()
      : null;
  if (listening != null) {
    await writeFixtureAudio(media, listening);
  }
  await insertFixtureTest(
    db,
    content: _shotContent,
    listening: listening,
    oral: screen.startsWith('oral-') ? _shotOral() : null,
  );
  Future<void> extra(String id, String status, int day, {bool audio = true}) =>
      db
          .into(db.test)
          .insert(
            TestCompanion.insert(
              id: id,
              source: 'generated',
              level: 'B1',
              specVersion: 1,
              createdAt: DateTime(2026, 3, day),
              status: status,
              topicsJson: status == 'ready' ? '["Podróże","Sport"]' : '[]',
              contentJson: status == 'ready'
                  ? jsonEncode({
                      'modules': [
                        fixtureListening(rendered: audio).toJson(),
                        ..._shotContent.toJson()['modules'] as List,
                      ],
                    })
                  : '{}',
            ),
          );
  final plan = [ModulePlan('reading', 40), ModulePlan('grammar', 45)];
  ExamSession start() {
    _at(0);
    return ExamSession.start(_clock, plan: plan, breakMinutes: 10);
  }

  ExamSession finished() {
    final s = start()
      ..answer('reading/0/0', '1')
      ..answer('reading/0/1', '2')
      ..answer('reading/1/0', '1')
      ..answer('reading/1/1', '0')
      ..answer('reading/2/0', '2')
      ..answer('reading/3/0', 'TAK')
      ..answer('reading/3/1', 'TAK');
    _at(30);
    s.submitModule();
    _at(40);
    s.endBreakEarly();
    s
      ..answer('grammar/0/0', 'Mieście')
      ..answer('grammar/0/1', 'kotu')
      ..answer('grammar/1/0', 'kot')
      ..answer('grammar/1/1', 'dom')
      ..answer('grammar/2/0', '0')
      ..answer('grammar/3/0', '2');
    _at(80);
    s.submitModule();
    return s;
  }

  final spec = ExamSpec.fromJson(
    jsonDecode(File('assets/specs/b1.json').readAsStringSync()) as Json,
  );
  Future<void> attempt(String id, ExamSession s, {bool done = false}) {
    final result = done
        ? (buildResult(spec, _shotContent, s)
            ..['explanations'] = {
              'grammar/0/0|uk': 'Після «w» у місцевому відмінку іменник «miasto» має форму «mieście».',
            })
        : null;
    return insertAttempt(
      db,
      id,
      s,
      finished: done,
      resultJson: result == null ? null : jsonEncode(result),
    );
  }

  switch (screen) {
    case 'oral-draw' ||
        'oral-prep' ||
        'oral-photo' ||
        'oral-dialogue' ||
        'oral-feedback' ||
        'oral-feedback-transcript':
      _at(0);
      final o = spec.oral;
      final s = OralSession.start(
        _clock,
        minutes: {
          'prep': o.prepMinutes!,
          'warmup': o.warmupMinutes!,
          for (final t in o.tasks) t.id: t.minutes,
        },
      );
      String? result;
      if (screen != 'oral-draw') s.draw(0);
      if (screen == 'oral-prep') _at(2);
      if (screen != 'oral-draw' && screen != 'oral-prep') {
        for (final (m, ph) in [(5, OralPhase.warmup), (6, OralPhase.photo)]) {
          _at(m);
          s.advance();
          s.add(
            _ot(
              ph,
              true,
              ph == OralPhase.warmup
                  ? 'Dzień dobry. Proszę się krótko przedstawić. Skąd Pani/Pan jest?'
                  : 'Proszę opisać fotografię i przedstawioną na niej sytuację.',
              2,
            ),
          );
          s.add(
            _ot(
              ph,
              false,
              ph == OralPhase.warmup
                  ? 'Dzień dobry. Nazywam się Anna, jestem z Ukrainy, z Lwowa.'
                  : 'Na zdjęciu widzę dwie kobiety w parku. Siedzą na ławce i rozmawiają.',
              8,
              'a1/oral/turn_${s.turns.length}.wav',
            ),
          );
        }
        if (screen == 'oral-photo') {
          s.turns.removeLast(); // the candidate's description is still to come
          _at(8);
        } else {
          _at(11);
          s.advance();
          s.add(
            _ot(
              OralPhase.monologue,
              true,
              'Proszę opowiedzieć o tym, jak spędza Pani/Pan wolny czas.',
              2,
            ),
          );
          s.add(
            _ot(
              OralPhase.monologue,
              false,
              'W wolnym czasie lubię czytać książki i chodzić na spacery z przyjaciółmi.',
              20,
              'a1/oral/turn_${s.turns.length}.wav',
            ),
          );
          _at(16);
          s.advance();
          s.add(
            _ot(
              OralPhase.dialogue,
              true,
              'Szkoła językowa „Lingua”, dzień dobry. W czym mogę pomóc?',
              2,
            ),
          );
          if (screen == 'oral-dialogue') {
            _at(18);
          } else {
            s.add(
              _ot(
                OralPhase.dialogue,
                false,
                'Dzień dobry, chciałbym zapisać się na kurs polskiego. Kiedy zaczyna się następny?',
                9,
                'a1/oral/turn_${s.turns.length}.wav',
              ),
            );
            _at(21);
            s.advance();
            result = jsonEncode({
              'modules': [],
              'oral': {
                'status': 'graded',
                'set': 0,
                'grade': _oralGrade.toJson(),
                'score': _oralGrade.total(),
                'max': _oralGrade.maxPoints(o),
                'modelAnswers': {
                  'monologue':
                      'Na początku powiem, że w wolnym czasie najchętniej czytam książki. '
                      'Po drugie, często spotykam się z przyjaciółmi i chodzimy na spacery. '
                      'Na końcu dodam, że takie zajęcia pozwalają mi odpocząć.',
                },
              },
            });
          }
        }
      }
      await insertOralAttempt(db, 'a1', s.toJson(), resultJson: result);
    case 'practice':
      await extra('t2', 'ready', 2, audio: false);
      await extra('t3', 'failed', 3);
      await extra('t4', 'generating', 4);
      await extra('t5', 'ready', 5, audio: false);
      await attempt('a0', finished(), done: true);
      final s = start()..answer('reading/0/0', '1');
      await attempt('a1', s);
    case 'exam-listening-read' ||
        'exam-listening-play' ||
        'exam-listening-images':
      _at(0);
      final s = ExamSession.start(
        _clock,
        plan: [
          ModulePlan('listening', 30),
          ModulePlan('reading', 40),
          ModulePlan('grammar', 45),
        ],
        breakMinutes: 10,
      );
      await attempt('a1', s);
      // Seconds into the recordings: the first read-ahead, or 2nd play of item 1.
      _t = DateTime.utc(
        2026,
        3,
        2,
        9,
      ).add(Duration(seconds: screen == 'exam-listening-read' ? 12 : 100));
    case 'home':
      await attempt('a0', finished(), done: true);
      await attempt('a1', start()..answer('reading/0/0', '1'));
    case 'exam-reading':
      await attempt('a1', start()..answer('reading/0/0', '1'));
      _at(7);
    case 'break':
      final s = start();
      _at(31);
      s.submitModule();
      await attempt('a1', s);
      _at(36);
    case 'exam-grammar':
      final s = start();
      _at(30);
      s.submitModule();
      _at(40);
      s.endBreakEarly();
      s
        ..answer('grammar/0/0', 'Mieście')
        ..answer('grammar/1/0', 'kot');
      await attempt('a1', s);
      _at(82);
    case 'results':
      await attempt('a1', finished(), done: true);
    case 'review-disputed':
      final s = finished();
      final r = buildResult(spec, _shotContent, s)
        ..['disputed'] = ['reading/1/0', 'grammar/0/0'];
      applyDisputes(spec, _shotContent, s.answers, r);
      await insertAttempt(
        db,
        'a1',
        s,
        finished: true,
        resultJson: jsonEncode(r),
      );
    case 'review':
      await attempt('a1', finished(), done: true);
    case 'dashboard' || 'history':
      await attempt('a9', start()..answer('reading/0/0', '1'));
      // Percent per section and attempt, oldest first.
      const runs = [
        {'listening': 70, 'reading': 50, 'grammar': 40, 'writing': 60},
        {
          'listening': 65,
          'reading': 55,
          'grammar': 45,
          'writing': 55,
          'speaking': 70,
        },
        {'listening': 72, 'reading': 52, 'grammar': 42, 'writing': 62},
        {'listening': 75, 'reading': 58, 'speaking': 75},
      ];
      for (final (i, run) in runs.indexed) {
        await rawAttempt(
          db,
          'r$i',
          i == 1 ? 'full_exam' : 'section',
          DateTime(2026, 2, 2 + i * 9),
          {
            'modules': [
              for (final e in run.entries)
                if (e.key != 'speaking')
                  {
                    'id': e.key,
                    'score': (e.value * 0.6).round() / 2,
                    'max': 30.0,
                  },
            ],
            if (run.containsKey('speaking'))
              'oral': {
                'status': 'graded',
                'score': run['speaking']! * 0.4,
                'max': 40.0,
              },
          },
        );
      }
      await rawAttempt(db, 'rp', 'oral', DateTime(2026, 3, 1), {
        'modules': [],
        'oral': {'status': 'pending', 'set': 0},
      });
    case 'exam-result-pass' || 'exam-result-fail':
      final pass = screen == 'exam-result-pass';
      await rawAttempt(db, 'a1', 'full_exam', DateTime(2026, 3, 2), {
        'modules': [
          for (final (id, sc) in [
            ('listening', 22.0),
            ('reading', 18.0),
            ('grammar', pass ? 20.0 : 12.0),
            ('writing', 17.0),
          ])
            {'id': id, 'score': sc, 'max': 30.0},
        ],
        'writing': {'status': 'graded'},
      });
      await rawAttempt(
        db,
        'a2',
        'oral',
        DateTime(2026, 3, 3),
        {
          'modules': [],
          'oral': {
            'status': 'graded',
            'score': pass ? 28.0 : 18.0,
            'max': 40.0,
          },
        },
        state: {'writtenAttemptId': 'a1'},
      );
    case 'exam-result-exempt':
      await rawAttempt(db, 'a1', 'full_written', DateTime(2026, 3, 2), {
        'modules': [
          for (final (id, sc) in [
            ('listening', 22.0),
            ('reading', 18.0),
            ('grammar', 20.0),
            ('writing', 17.0),
          ])
            {'id': id, 'score': sc, 'max': 30.0},
        ],
        'writing': {'status': 'graded'},
      });
    case 'writing-sets' || 'writing-progress':
      _at(0);
      final s = ExamSession.start(
        _clock,
        plan: [ModulePlan('writing', 75)],
        breakMinutes: 10,
      );
      if (screen == 'writing-progress') s.answer(writingSetRef, '2');
      await attempt('a1', s);
      _at(screen == 'writing-sets' ? 4 : 23);
    case 'writing-capture' ||
        'writing-confirm' ||
        'writing-feedback' ||
        'writing-feedback-text' ||
        'writing-feedback-errors' ||
        'examples':
      _at(0);
      final s = ExamSession.start(
        _clock,
        plan: [ModulePlan('writing', 75)],
        breakMinutes: 10,
      )..answer(writingSetRef, '1');
      _at(70);
      s.submitModule();
      final r = buildResult(spec, _shotContent, s);
      final w = r['writing'] as Json;
      if (screen == 'writing-capture') {
        final dir = Directory(p.join(media.path, 'a1', 'writing'));
        await dir.create(recursive: true);
        for (final n in [1, 2]) {
          final page = img.Image(width: 300, height: 400);
          img.fill(page, color: img.ColorRgb8(250, 247, 238));
          for (var y = 40; y < 380; y += 22) {
            img.drawLine(
              page,
              x1: 24,
              y1: y,
              x2: 276,
              y2: y,
              color: img.ColorRgb8(150, 170, 200),
            );
            img.drawLine(
              page,
              x1: 30,
              y1: y - 6,
              x2: 30 + (n * 53 + y * 7) % 200 + 40,
              y2: y - 7,
              color: img.ColorRgb8(40, 50, 120),
              thickness: 2,
            );
          }
          await File(p.join(dir.path, 'page_$n.jpg'))
              .writeAsBytes(img.encodeJpg(page));
          (w['pages'] as List).add('a1/writing/page_$n.jpg');
        }
      } else {
        w['transcription'] = {
          'a': _textA,
          'b': _textB.replaceFirst('Chciałbym', '[nieczytelne]'),
          'notes': ['Słowo na początku ostatniego zdania było nieczytelne.'],
        };
        w['confirmed'] = {'a': _textA, 'b': _textB};
        if (screen == 'writing-confirm') w['status'] = 'confirm';
        if (screen.startsWith('writing-feedback')) {
          w
            ..['status'] = 'graded'
            ..['grade'] = _grade.toJson()
            ..['edits'] = [
              {
                'task': 'b',
                'original': (w['transcription'] as Json)['b'],
                'confirmed': _textB,
              },
            ]
            ..['modelAnswers'] = {
              'b':
                  'Wakacje nad morzem. Latem pojechałem z rodziną na wyspę. '
                  'Płynęliśmy statkiem, a mama robiła zdjęcia. Wieczorem '
                  'zerwała się burza, więc graliśmy w karty. Było cudownie!',
            };
          (r['modules'] as List).add({
            'id': 'writing',
            'score': _grade.total(spec.written.writing!),
            'max': 30.0,
          });
        }
      }
      await insertAttempt(
        db,
        'a1',
        s,
        finished: true,
        resultJson: jsonEncode(r),
      );
      if (screen == 'examples') {
        for (final (i, t) in [
          (
            'a',
            'Zapraszam Cię na moje urodziny w sobotę o godzinie 18.00 do mojego domu na ulicy Długiej 5. Będzie muzyka i pyszne jedzenie. Proszę o odpowiedź do czwartku.',
          ),
          (
            'b',
            'Wakacje nad morzem. Latem pojechałem z rodziną na wyspę. Płynęliśmy statkiem, a mama robiła zdjęcia.',
          ),
        ].indexed) {
          await db
              .into(db.savedExample)
              .insert(
                SavedExampleCompanion.insert(
                  id: 'e$i',
                  attemptId: 'a1',
                  taskRef: 'writing/${t.$1}',
                  kind: 'writing',
                  title: t.$1 == 'a'
                      ? _shotSets[1].a.instruction
                      : _shotSets[1].b.instruction,
                  content: t.$2,
                  createdAt: DateTime(2026, 3, 2, 12 + i),
                ),
              );
        }
      }
  }
}

final _pack = jsonEncode({
  'bundledId': 'b1-001',
  'level': 'B1',
  'specVersion': 1,
  'topics': ['Praca', 'Dom'],
  'approved': true,
  'modules': [
    fixtureListening(rendered: false).toJson(),
    for (final m in fixtureContent.modules) m.toJson(),
  ],
});

const _b1 = {
  'practice-included',

  'oral-draw',
  'oral-prep',
  'oral-photo',
  'oral-dialogue',
  'oral-feedback',
  'oral-feedback-transcript',
  'practice',
  'exam-listening-read',
  'exam-listening-play',
  'exam-listening-images',
  'exam-reading',
  'exam-grammar',
  'break',
  'results',
  'review',
  'review-disputed',
  'dashboard',
  'dashboard-empty',
  'history',
  'exam-result-pass',
  'exam-result-fail',
  'exam-result-exempt',
  'writing-sets',
  'writing-progress',
  'writing-capture',
  'writing-confirm',
  'writing-feedback',
  'writing-feedback-text',
  'writing-feedback-errors',
  'examples',
};

class _Devices implements AudioBackend {
  @override
  bool get canChooseOutput => true;
  @override
  Future<List<AudioDevice>> inputs() async => const [
    AudioDevice('1', 'Built-in Microphone'),
    AudioDevice('2', 'USB Headset Microphone'),
  ];
  @override
  Future<List<AudioDevice>> outputs() async => const [
    AudioDevice('1', 'Built-in Speakers'),
    AudioDevice('2', 'USB Headset'),
  ];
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
    for (final c in ['com.llfbandit.record/messages']) {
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
    'practice': const PracticeScreen(),
    'practice-included': const PracticeScreen(),
    'about': const AboutScreen(),
    // Text scale 1.3 (accessibility): one screen per area.
    'x13-home': const HomeScreen(),
    'x13-exam-reading': ExamScreen(attemptId: 'a1', now: _clock),
    'x13-writing-feedback': const WritingScreen(attemptId: 'a1'),
    'x13-oral-dialogue': OralScreen(attemptId: 'a1', now: _clock),
    'exam-listening-read': ExamScreen(attemptId: 'a1', now: _clock),
    'exam-listening-play': ExamScreen(attemptId: 'a1', now: _clock),
    'exam-listening-images': ExamScreen(attemptId: 'a1', now: _clock),
    'exam-reading': ExamScreen(attemptId: 'a1', now: _clock),
    'exam-grammar': ExamScreen(attemptId: 'a1', now: _clock),
    'break': ExamScreen(attemptId: 'a1', now: _clock),
    'results': const ResultsScreen(attemptId: 'a1'),
    'review': const ReviewScreen(attemptId: 'a1'),
    'review-disputed': const ReviewScreen(attemptId: 'a1'),
    'dashboard': const HomeScreen(),
    'dashboard-empty': const HomeScreen(),
    'history': const HistoryScreen(),
    'exam-result-pass': const ResultsScreen(attemptId: 'a1'),
    'exam-result-fail': const ResultsScreen(attemptId: 'a1'),
    'exam-result-exempt': const ResultsScreen(attemptId: 'a1'),
    'writing-sets': ExamScreen(attemptId: 'a1', now: _clock),
    'writing-progress': ExamScreen(attemptId: 'a1', now: _clock),
    'writing-capture': const WritingScreen(attemptId: 'a1'),
    'writing-confirm': const WritingScreen(attemptId: 'a1'),
    'writing-feedback': const WritingScreen(attemptId: 'a1'),
    'writing-feedback-text': const WritingScreen(attemptId: 'a1'),
    'writing-feedback-errors': const WritingScreen(attemptId: 'a1'),
    'oral-draw': OralScreen(attemptId: 'a1', now: _clock),
    'oral-prep': OralScreen(attemptId: 'a1', now: _clock),
    'oral-photo': OralScreen(attemptId: 'a1', now: _clock),
    'oral-dialogue': OralScreen(attemptId: 'a1', now: _clock),
    'oral-feedback': OralScreen(attemptId: 'a1', now: _clock),
    'oral-feedback-transcript': OralScreen(attemptId: 'a1', now: _clock),
    'examples': const ExamplesScreen(),
    'profiles': const ProfilesScreen(),
    'settings': const SettingsScreen(),
    'settings-advanced': const SettingsScreen(),
    'settings-exempt': const SettingsScreen(),
    'settings-live': const SettingsScreen(),
    'speech': const SpeechTestScreen(),
    'home-en': const HomeScreen(),
    'settings-en': const SettingsScreen(),
    'models-claude': const SettingsScreen(),
    'models-claude-open': const SettingsScreen(),
    'models-both': const SettingsScreen(),
    'models-both-open': const SettingsScreen(),
  };
  final sizes = {
    'phone': const Size(360, 780),
    'desktop': const Size(1280, 800),
  };

  for (final s in screens.entries) {
    final name = s.key.replaceFirst('x13-', '');
    for (final sz in sizes.entries) {
      for (final b in Brightness.values) {
        testWidgets('${s.key}-${sz.key}-${b.name}', skip: !shoot, (
          tester,
        ) async {
          tester.view.physicalSize =
              name.startsWith('dashboard') ||
                  name == 'settings-advanced' ||
                  name.startsWith('models')
              ? Size(
                      sz.value.width,
                      name == 'settings-advanced' ? 2500 : 1900,
                    ) *
                    2
              : sz.value * 2;
          tester.view.devicePixelRatio = 2;
          addTearDown(tester.view.reset);
          if (name != 'create') {
            await tester.runAsync(() async {
              final id = await store.create(
                name: 'Zażółć Анна',
                nativeLang: name.endsWith('-en') ? 'en' : 'uk',
                targetLevel: _b1.contains(name) ? 'B1' : 'C1',
              );
              await store.create(name: 'Bartek', nativeLang: 'pl');
              await store.setActive(id);
              final db = await store.open(id);
              await store.secure.write(
                key: apiKeyName(id, 'claude'),
                value: 'k',
              );
              if (name.startsWith('models')) {
                await db.update(db.profile).write(
                  const ProfileCompanion(model: Value('claude-opus-5-5')),
                );
              }
              if (name.startsWith('models-both')) {
                await store.secure.write(
                  key: apiKeyName(id, 'openai'),
                  value: 'k',
                );
              }
              await _seed(
                name,
                db,
                Directory(p.join(store.profileDir(id).path, 'media')),
              );
              await (db.update(db.profile)).write(
                ProfileCompanion(
                  examDate: Value(DateTime.now().add(const Duration(days: 42))),
                  oralExempt: Value(name.contains('exempt')),
                  systemLiveStt: Value(name == 'settings-live'),
                ),
              );
            });
          }
          final key = GlobalKey();
          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                profileStoreProvider.overrideWithValue(store),
                // A generation is running, so the 'generating' row is live.
                if (name == 'practice-included')
                  bundledPackSourcesProvider('B1')
                      .overrideWith((_) async => [_pack]),
                if (name == 'practice') ...[
                  generationProvider.overrideWith(_Running.new),
                  audioPrepProvider.overrideWith(_Preparing.new),
                ],
                if (name.startsWith('models'))
                  modelListProvider.overrideWith(
                    (ref, a) async => a.$2 == 'claude'
                        ? ['claude-opus-5-5', 'claude-sonnet-5-5', 'claude-haiku-5-5', 'claude-opus-4-1', 'claude-3-7-sonnet-latest']
                        : ['gpt-6.2-sol', 'gpt-6.2-astra', 'gpt-6.1-terra', 'gpt-4o-mini-tts', 'tts-1', 'gpt-transcribe', 'gpt-4o-transcribe', 'whisper-1', 'gpt-image-1', 'gpt-image-2.6-flare', 'text-embedding-3-small', 'gpt-realtime'],
                  ),
                if (name == 'settings-live')
                  systemSttSupportedProvider.overrideWithValue(true),
                audioBackendProvider.overrideWithValue(_Devices()),
                listeningOutProvider.overrideWithValue(_NoSound()),
                oralAudioProvider.overrideWithValue(FakeOralAudio()),
              ],
              child: RepaintBoundary(
                key: key,
                child: MaterialApp(
                  debugShowCheckedModeBanner: false,
                  locale: Locale(
                    name == 'create' || name.endsWith('-en') ? 'en' : 'uk',
                  ),
                  supportedLocales: AppLocalizations.supportedLocales,
                  localizationsDelegates: [
                    AppLocalizations.delegate,
                    ...GlobalMaterialLocalizations.delegates,
                  ],
                  theme: buildTheme(b),
                  builder: (c, w) => s.key.startsWith('x13-')
                      ? MediaQuery(
                          data: MediaQuery.of(
                            c,
                          ).copyWith(textScaler: const TextScaler.linear(1.3)),
                          child: w!,
                        )
                      : w!,
                  home: s.value,
                ),
              ),
            ),
          );
          for (var i = 0; i < 30; i++) {
            await tester.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 50)),
            );
            await tester.pump(const Duration(milliseconds: 100));
          }
          // The feedback is long: scroll to its texts or its error list.
          final scrollTo = {
            'writing-feedback-text': 'Ваш текст',
            'writing-feedback-errors': 'Помилки',
            'oral-feedback-transcript': 'Запис розмови',
            'settings': 'Звук',
            'settings-live': 'Транскрипція наживо',
            if (name.startsWith('models')) name: 'Моделі',
          }[name];
          if (scrollTo != null) {
            if (name == 'settings' ||
                name == 'settings-live' ||
                name.startsWith('models')) {
              // The list is lazy: the Audio card is not built until scrolled to.
              await tester.scrollUntilVisible(
                find.text(scrollTo),
                200,
                scrollable: find.byType(Scrollable).first,
              );
            }
            await Scrollable.ensureVisible(
              tester.element(find.textContaining(scrollTo).first),
              alignment: 0,
            );
            await tester.pump(const Duration(milliseconds: 100));
          }
          if (name.endsWith('-open')) {
            final dd = find.byType(DropdownButtonFormField<String>);
            await tester.ensureVisible(
              name.startsWith('models-both') ? dd.at(2) : dd.first,
            );
            await tester.pump(const Duration(milliseconds: 300));
            await tester.tap(
              name.startsWith('models-both') ? dd.at(2) : dd.first,
            );
            await tester.pump(const Duration(milliseconds: 500));
            await tester.pump(const Duration(milliseconds: 500));
          }
          if (name == 'settings-advanced') {
            await tester.tap(find.text('Додатково'));
            await tester.pump(const Duration(milliseconds: 500));
            await tester.pump(const Duration(milliseconds: 500));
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
