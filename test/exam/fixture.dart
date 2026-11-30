// A small written test (4 tasks per module) shared by the UI tests and screenshots.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:path/path.dart' as p;
import 'package:pl_test_prep/exam/content.dart';
import 'package:pl_test_prep/exam/listening_content.dart';
import 'package:pl_test_prep/exam/spec.dart' show Json;
import 'package:pl_test_prep/exam/session.dart';
import 'package:pl_test_prep/speech/listening_audio.dart';
import 'package:pl_test_prep/storage/database.dart';

Item _i(
  String prompt,
  List<String> answers, [
  List<String> options = const [],
]) => Item(prompt: prompt, options: options, answers: answers);

TaskContent _t(
  String type,
  String instruction,
  Item example,
  List<Item> items, {
  String passage = '',
  List<String> box = const [],
}) => TaskContent(
  type: type,
  instruction: instruction,
  passage: passage,
  box: box,
  example: example,
  items: items,
);

final fixtureContent = WrittenContent([
  ModuleContent(
    id: 'reading',
    tasks: [
      _t(
        'mc',
        'Przeczytaj tekst i wybierz poprawną odpowiedź.',
        _i('Kim jest Anna?', ['0'], ['studentką', 'lekarką', 'nauczycielką']),
        [
          _i(
            'Gdzie mieszka Anna?',
            ['1'],
            ['w Łodzi', 'w Krakowie', 'w Gdańsku'],
          ),
          _i('Co lubi robić?', ['0'], ['czytać', 'biegać', 'gotować']),
        ],
        passage: 'Anna jest studentką. Mieszka w Krakowie i lubi czytać.',
      ),
      _t(
        'true_false',
        'Zdecyduj, czy zdania są zgodne z tekstem.',
        _i('Anna ma psa.', ['NIE']),
        [
          _i('Anna mieszka w Krakowie.', ['TAK']),
          _i('Anna nie lubi książek.', ['NIE']),
        ],
        passage: 'Anna jest studentką. Mieszka w Krakowie i lubi czytać.',
      ),
      _t(
        'insert_fragments',
        'Wstaw brakujące fragmenty zdań do tekstu.',
        _i('[0]', ['0']),
        [
          _i('[1]', ['1']),
          _i('[2]', ['2']),
        ],
        passage: 'Rano wstaję wcześnie. [0] Potem idę do pracy. [1] Wieczorem odpoczywam. [2]',
        box: [
          'Piję kawę.',
          'Pracuję do piątej.',
          'Czytam książkę.',
          'Idę na basen.',
        ],
      ),
      _t(
        'matching',
        'Dopasuj tytuły do tekstów.',
        _i('Jak zaparzyć dobrą herbatę.', ['0']),
        [
          _i('Pociąg do Gdyni odjechał.', ['2']),
          _i('Nowy sklep na rynku.', ['1']),
        ],
        box: ['Herbata', 'Zakupy', 'Podróże', 'Sport'],
      ),
    ],
  ),
  ModuleContent(
    id: 'grammar',
    tasks: [
      _t(
        'choose_form',
        'Wybierz poprawną formę.',
        _i('Mam dwa ...', ['1'], ['kot', 'koty', 'kotem']),
        [
          _i('Idę do ...', ['0'], ['szkoły', 'szkołą', 'szkołę']),
          _i('Widzę ...', ['2'], ['dom', 'domu', 'dom?']),
        ],
      ),
      _t(
        'fill_from_box',
        'Uzupełnij zdania wyrazami z ramki.',
        _i('Lubię swojego ... .', ['pies']),
        [
          _i('Mój ... jest czarny.', ['kot']),
          _i('Mieszkam w ... .', ['dom', 'domu']),
        ],
        box: ['dom', 'kot', 'pies', 'las'],
      ),
      _t(
        'choose_form',
        'Wybierz poprawną formę.',
        _i('Bez ...', ['0'], ['mleka', 'mleko', 'mlekiem']),
        [
          _i('Z ...', ['2'], ['brat', 'brata', 'bratem']),
          _i('O ...', ['1'], ['mama', 'mamie', 'mamą']),
        ],
      ),
      _t(
        'write_form',
        'Wpisz właściwą formę wyrazu w nawiasie.',
        _i('Nie ma (czas).', ['czasu']),
        [
          _i('Mieszkam w (miasto).', ['mieście']),
          _i('Widzę (kot).', ['kota']),
        ],
      ),
    ],
  ),
]);

/// A tiny listening module, one task per type, plays as in the B1 spec
/// (1, 2, 2, 2, 2). [rendered] false leaves the recordings without files;
/// [order] picks and orders the tasks (screenshots).
ListeningContent fixtureListening({
  bool rendered = true,
  List<int> order = const [0, 1, 2, 3, 4],
}) {
  Recording rec(String name, String text) => Recording([
    Segment(speaker: 'a', gender: 'f', text: text),
  ], path: rendered ? 't1/listening/$name.wav' : null);
  // [script] is what is said; the prompt is the stem on the answer sheet.
  ListeningItem own(
    String name,
    String script,
    List<String> answers, [
    List<String> options = const [],
    String prompt = '',
  ]) => ListeningItem(
    prompt: prompt.isEmpty ? 'Ta wypowiedź jest typowa' : prompt,
    options: options,
    answers: answers,
    recording: rec(name, script),
  );
  ListeningItem shared(
    String prompt,
    List<String> answers, [
    List<String> options = const [],
  ]) => ListeningItem(
    prompt: prompt,
    options: options,
    answers: answers,
    recording: Recording([]),
  );
  ListeningTask task(
    String type,
    int plays,
    String instruction, {
    required ListeningItem example,
    required List<ListeningItem> items,
    Recording? recording,
    List<String> box = const [],
    List<String> imageSpecs = const [],
  }) => ListeningTask(
    type: type,
    instruction: instruction,
    plays: plays,
    recording: recording ?? Recording([]),
    box: box,
    imageSpecs: imageSpecs,
    example: example,
    items: items,
  );
  const abc = ['dla ogłoszenia', 'dla rozmowy w sklepie', 'dla wiadomości'];
  final tasks = [
    task(
      'mc_situation',
      1,
      'Usłyszysz 14 wypowiedzi. Wybierz właściwą odpowiedź.',
      example: own('s_ex', 'Poproszę dwa bilety.', ['1'], abc),
      items: [
        own('s_1', 'Uwaga, pociąg do Gdyni.', ['0'], abc),
      ],
    ),
    task(
      'mc_dialogue',
      2,
      'Usłyszysz 8 dialogów. Wybierz właściwą odpowiedź.',
      example: own(
        'd_ex',
        'Gdzie jest dworzec?',
        ['2'],
        ['Dworzec jest blisko.', 'Dworzec jest zamknięty.', 'Nie wiadomo.'],
        'Z tego dialogu dowiadujemy się, że',
      ),
      items: [
        own(
          'd_1',
          'Kupiłam nowy płaszcz.',
          ['0'],
          [
            'Kobieta kupiła płaszcz.',
            'Kobieta sprzedała płaszcz.',
            'Kobieta zgubiła płaszcz.',
          ],
          'Z tego dialogu dowiadujemy się, że',
        ),
        own(
          'd_2',
          'Jutro będzie padać.',
          ['1'],
          ['Będzie słonecznie.', 'Będzie deszcz.', 'Będzie śnieg.'],
          'Z tego dialogu dowiadujemy się, że',
        ),
      ],
    ),
    task(
      'true_false',
      2,
      'Usłyszysz tekst. Zdecyduj, czy zdania są prawdziwe.',
      recording: rec('t_main', 'Audycja o Krakowie.'),
      example: shared('Kraków leży nad morzem.', ['NIE']),
      items: [
        shared('Kraków jest dawną stolicą Polski.', ['TAK']),
        shared('W Krakowie nie ma uniwersytetu.', ['NIE']),
      ],
    ),
    task(
      'match_columns',
      2,
      'Usłyszysz tekst. Dopasuj miejsca do opisów.',
      recording: rec('c_main', 'Przewodnik o mieście.'),
      box: ['Rynek', 'Dworzec', 'Park', 'Muzeum'],
      example: shared('Tu można kupić bilety.', ['1']),
      items: [
        shared('Tu spacerują turyści.', ['0']),
        shared('Tu oglądamy obrazy.', ['3']),
      ],
    ),
    task(
      'match_images',
      2,
      'Usłyszysz krótkie teksty. Dopasuj do nich ilustracje.',
      imageSpecs: [
        'Rodzina je obiad w kuchni.',
        'Mężczyzna czeka na przystanku autobusowym.',
        'Dziewczyna gra na gitarze w parku.',
        'Dwoje ludzi kupuje chleb w piekarni.',
        'Chłopiec jedzie na rowerze.',
        'Kobieta czyta książkę nad jeziorem.',
        'Turyści oglądają zamek.',
        'Lekarz rozmawia z pacjentem.',
        'Dzieci lepią bałwana.',
        'Kucharz przygotowuje zupę.',
        'Studenci uczą się w bibliotece.',
      ],
      example: own(
        'i_ex',
        'Rano gram w parku na gitarze.',
        ['2'],
        [],
        'Tekst 1',
      ),
      items: [
        own('i_1', 'Cała rodzina siada do stołu.', ['0'], [], 'Tekst 2'),
        own('i_2', 'Lubię czytać nad wodą.', ['5'], [], 'Tekst 3'),
      ],
    ),
  ];
  return ListeningContent([for (final i in order) tasks[i]]);
}

/// Writes every recording of [c] under [media] as a silent WAV of [seconds].
Future<void> writeFixtureAudio(
  Directory media,
  ListeningContent c, {
  int seconds = 12,
}) async {
  // 1 kHz keeps the files tiny.
  final wav = encodeWav(Clip(Int16List(1000 * seconds), 1000));
  for (final t in c.tasks) {
    for (final r in [
      t.recording,
      t.example.recording,
      ...t.items.map((i) => i.recording),
    ]) {
      if (r.path == null) continue;
      final f = File(p.join(media.path, r.path!));
      await f.parent.create(recursive: true);
      await f.writeAsBytes(wav);
    }
  }
}

Future<String> insertFixtureTest(
  ProfileDatabase db, {
  WrittenContent? content,
  ListeningContent? listening,
  Json? oral,
}) async {
  await db
      .into(db.test)
      .insert(
        TestCompanion.insert(
          id: 't1',
          source: 'generated',
          level: 'B1',
          specVersion: 1,
          createdAt: DateTime(2026, 3, 1),
          status: 'ready',
          topicsJson: jsonEncode(['Praca', 'Zdrowie']),
          contentJson: jsonEncode({
            'modules': [
              if (listening != null) listening.toJson(),
              for (final m in (content ?? fixtureContent).modules) m.toJson(),
            ],
            if (content != null && content.writing.isNotEmpty)
              'writing': [for (final w in content.writing) w.toJson()],
            'oral': ?oral,
          }),
        ),
      );
  return 't1';
}

Future<void> insertAttempt(
  ProfileDatabase db,
  String id,
  ExamSession session, {
  String? resultJson,
  bool finished = false,
}) => db
    .into(db.attempt)
    .insert(
      AttemptCompanion.insert(
        id: id,
        testId: 't1',
        mode: session.plan.length > 1 ? 'full_written' : 'section',
        startedAt: DateTime(2026, 3, 2),
        stateJson: jsonEncode(session.toJson()),
        finishedAt: Value(finished ? DateTime(2026, 3, 2, 10) : null),
        resultJson: Value(resultJson),
      ),
    );

Future<void> insertOralAttempt(
  ProfileDatabase db,
  String id,
  Json state, {
  String? resultJson,
}) => db
    .into(db.attempt)
    .insert(
      AttemptCompanion.insert(
        id: id,
        testId: 't1',
        mode: 'oral',
        startedAt: DateTime(2026, 3, 2),
        stateJson: jsonEncode(state),
        finishedAt: Value(resultJson == null ? null : DateTime(2026, 3, 2, 10)),
        resultJson: Value(resultJson),
      ),
    );
