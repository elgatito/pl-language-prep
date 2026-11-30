// A small written test (4 tasks per module) shared by the UI tests and screenshots.
import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:pl_test_prep/exam/content.dart';
import 'package:pl_test_prep/exam/session.dart';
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

Future<String> insertFixtureTest(
  ProfileDatabase db, {
  WrittenContent? content,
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
          contentJson: jsonEncode((content ?? fixtureContent).toJson()),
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
