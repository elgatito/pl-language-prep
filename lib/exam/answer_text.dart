// Human-readable form of stored answers (content.dart conventions) for the
// exam UI, the review and the explanation prompt. Pure Dart.

import 'content.dart';

String letter(int i) => String.fromCharCode(65 + i);

const _byOption = {
  'mc',
  'choose_form',
  'lexical_choice',
  'mc_situation',
  'mc_dialogue',
};
const _byBox = {'matching', 'insert_fragments', 'match_columns'};

/// [value] as the user sees it: "B. text" for index answers, else as typed.
String answerText(TaskContent t, Item item, String value) {
  final i = int.tryParse(value);
  // The illustrations are named by their letter only.
  if (t.type == 'match_images' && i != null) return letter(i);
  final pool = _byOption.contains(t.type)
      ? item.options
      : _byBox.contains(t.type)
      ? t.box
      : null;
  if (pool == null || i == null || i < 0 || i >= pool.length) return value;
  return '${letter(i)}. ${pool[i]}';
}

/// Every accepted answer, joined.
String correctText(TaskContent t, Item item) =>
    item.answers.map((a) => answerText(t, item, a)).join(' / ');
