import 'package:pl_test_prep/exam/spec.dart';

Json seg(String speaker, String gender) => {
  'speaker': speaker,
  'gender': gender,
  'text': 'Dzień dobry.',
  'pauseAfterMs': 0,
};

Json rec(int speakers) => {
  'segments': [
    for (var i = 0; i < speakers; i++) seg('s${i + 1}', i.isEven ? 'f' : 'm'),
  ],
};

const emptyRec = {'segments': []};

/// A listening module JSON that satisfies every rule, built from the spec.
Json validListening(Module m) => {
  for (var n = 0; n < m.tasks.length; n++)
    't${n + 1}': () {
      final t = m.tasks[n];
      final shared = t.type == 'true_false' || t.type == 'match_columns';
      final choice = t.options != null;
      final boxed = t.type == 'match_columns';
      Json mk(int i) => {
        'prompt': 'p$i',
        'options': choice ? ['a', 'b', 'c'] : [],
        'answers': [
          choice
              ? '0'
              : t.type == 'true_false'
              ? 'TAK'
              : '$i',
        ],
        'recording': shared ? emptyRec : rec(t.type == 'mc_situation' ? 1 : 2),
      };
      return {
        'type': t.type,
        'instruction': 'Proszę wysłuchać nagrania.',
        'recording': shared ? rec(2) : emptyRec,
        'box': boxed
            ? List.generate(t.items + 1 + (t.distractors ?? 0), (i) => 'w$i')
            : [],
        'imageSpecs': t.type == 'match_images'
            ? List.generate(t.items + 1, (i) => 'scena $i')
            : [],
        'example': mk(0),
        'items': [for (var i = 1; i <= t.items; i++) mk(i)],
      };
    }(),
};
