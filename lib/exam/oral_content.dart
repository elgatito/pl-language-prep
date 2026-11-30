// One oral test as generated: warm-up plus 3 sets of photo, monologue and
// dialogue tasks (SPEC §1.5, F6); the contract between the generator, the
// examiner and grading. Pure Dart (no Flutter imports).

import 'spec.dart';

const photoInstruction =
    'Proszę opisać fotografię i przedstawioną na niej sytuację.';

/// What the examiner says when a task runs out of time.
const closingPhrase = 'Dziękuję, przejdźmy do następnego zadania.';

const monologueVariants = ['topic', 'topic_plan', 'topic_questions', 'opinion'];

const dialogueRegisters = ['formal', 'informal'];

/// Candidate roles of the role-play card (SPEC §1.5).
const dialogueRoles = [
  'przyjaciel',
  'znajomy',
  'członek rodziny',
  'turysta',
  'nieznajomy',
  'uczeń',
  'nauczyciel',
  'student',
  'profesor',
  'pracownik',
  'pracodawca',
  'pacjent',
  'klient',
];

const _personKeys = [
  'appearance',
  'clothing',
  'emotion',
  'relation',
  'profession',
];

const _sceneTexts = [
  'foreground',
  'background',
  'leftRight',
  'colours',
  'weather',
  'season',
  'timeOfDay',
  'mood',
];

/// The official description checklist (SPEC §1.5) as data; drives the image
/// prompt, the examiner's follow-ups and the grader's task-completion check.
class SceneSpec {
  SceneSpec.fromJson(Json j) : json = j {
    // Fail early on a wrong shape instead of at first use.
    toJson();
  }

  final Json json;

  String _s(String k) => json[k] as String;

  String get place => _s('place');
  // Each: appearance, clothing, emotion, relation (to the others), profession
  // (a guess, as the candidate would make).
  List<Map<String, String>> get people => [
    for (final p in json['people'] as List)
      {for (final k in _personKeys) k: (p as Json)[k] as String},
  ];
  String get foreground => _s('foreground');
  String get background => _s('background');
  String get leftRight => _s('leftRight');
  String get colours => _s('colours');
  String get weather => _s('weather');
  String get season => _s('season');
  String get timeOfDay => _s('timeOfDay');
  String get mood => _s('mood');
  List<String> get actions => List<String>.from(json['actions'] as List);
  String get before => _s('before');
  String get after => _s('after');
  String get description => _s('description'); // one Polish paragraph

  Json toJson() => {
    'place': place,
    'people': people,
    for (final k in _sceneTexts) k: _s(k),
    'actions': actions,
    'before': before,
    'after': after,
    'description': description,
  };
}

class PhotoTask {
  PhotoTask({
    this.instruction = photoInstruction,
    required this.sceneSpec,
    this.imagePath,
  });

  PhotoTask.fromJson(Json j)
    : instruction = j['instruction'] as String,
      sceneSpec = SceneSpec.fromJson(j['sceneSpec'] as Json),
      imagePath = j['imagePath'] as String?;

  final String instruction;
  final SceneSpec sceneSpec;
  String? imagePath; // filled by the image pipeline

  Json toJson() => {
    'instruction': instruction,
    'sceneSpec': sceneSpec.toJson(),
    'imagePath': imagePath,
  };
}

class MonologueTask {
  MonologueTask({
    required this.instruction,
    required this.variant,
    this.points = const [],
  });

  MonologueTask.fromJson(Json j)
    : instruction = j['instruction'] as String,
      variant = j['variant'] as String,
      points = List<String>.from(j['points'] as List);

  final String instruction;
  final String variant; // one of [monologueVariants]
  // The plan (topic_plan) or guiding questions (topic_questions); else empty.
  final List<String> points;

  Json toJson() => {
    'instruction': instruction,
    'variant': variant,
    'points': points,
  };
}

class DialogueTask {
  DialogueTask({
    required this.situation,
    required this.candidateRole,
    required this.examinerRole,
    required this.register,
    required this.goals,
  });

  DialogueTask.fromJson(Json j)
    : situation = j['situation'] as String,
      candidateRole = j['candidateRole'] as String,
      examinerRole = j['examinerRole'] as String,
      register = j['register'] as String,
      goals = List<String>.from(j['goals'] as List);

  final String situation; // the card, Polish
  final String candidateRole; // one of [dialogueRoles]
  final String examinerRole;
  final String register; // one of [dialogueRegisters]
  final List<String> goals; // what the candidate must achieve

  Json toJson() => {
    'situation': situation,
    'candidateRole': candidateRole,
    'examinerRole': examinerRole,
    'register': register,
    'goals': goals,
  };
}

class OralSet {
  OralSet({
    required this.topic,
    required this.photo,
    required this.monologue,
    required this.dialogue,
  });

  OralSet.fromJson(Json j)
    : topic = j['topic'] as String,
      photo = PhotoTask.fromJson(j['photo'] as Json),
      monologue = MonologueTask.fromJson(j['monologue'] as Json),
      dialogue = DialogueTask.fromJson(j['dialogue'] as Json);

  final String topic; // a spec topic
  final PhotoTask photo;
  final MonologueTask monologue;
  final DialogueTask dialogue;

  Json toJson() => {
    'topic': topic,
    'photo': photo.toJson(),
    'monologue': monologue.toJson(),
    'dialogue': dialogue.toJson(),
  };
}

class OralTest {
  OralTest({required this.warmup, required this.sets});

  OralTest.fromJson(Json j)
    : warmup = List<String>.from(j['warmup'] as List),
      sets = [for (final s in j['sets'] as List) OralSet.fromJson(s as Json)];

  final List<String> warmup; // Polish questions
  final List<OralSet> sets;

  Json toJson() => {
    'warmup': warmup,
    'sets': [for (final s in sets) s.toJson()],
  };
}

enum OralPhase { warmup, photo, monologue, dialogue }

/// One spoken turn of the session; [seconds] is the time since the start of
/// its phase.
class OralTurn {
  OralTurn({
    required this.phase,
    required this.examiner,
    required this.text,
    required this.seconds,
    this.audio,
  });

  OralTurn.fromJson(Json j)
    : phase = OralPhase.values.byName(j['phase'] as String),
      examiner = j['examiner'] as bool,
      text = j['text'] as String,
      seconds = j['seconds'] as int,
      audio = j['audio'] as String?;

  final OralPhase phase;
  final bool examiner; // else the candidate
  final String text;
  final int seconds;
  // The candidate's recording, relative to media/; an empty [text] with an
  // audio path is a recording still to be transcribed.
  final String? audio;

  Json toJson() => {
    'phase': phase.name,
    'examiner': examiner,
    'text': text,
    'seconds': seconds,
    if (audio != null) 'audio': audio,
  };
}

Json _str() => {'type': 'string'};
Json _strs([int? min, int? max]) => {
  'type': 'array',
  'items': _str(),
  'minItems': ?min,
  'maxItems': ?max,
};
Json _obj(Map<String, Json> props) => {
  'type': 'object',
  'additionalProperties': false,
  'required': props.keys.toList(),
  'properties': props,
};

final sceneSpecSchema = _obj({
  'place': _str(),
  'people': {
    'type': 'array',
    'items': _obj({for (final k in _personKeys) k: _str()}),
  },
  for (final k in _sceneTexts) k: _str(),
  'actions': _strs(),
  'before': _str(),
  'after': _str(),
  'description': _str(),
});

// imagePath is not generated: the image pipeline fills it later.
Json oralTestSchema(int sets) => _obj({
  'warmup': _strs(3, 4),
  'sets': {
    'type': 'array',
    'minItems': sets,
    'maxItems': sets,
    'items': _obj({
      'topic': _str(),
      'photo': _obj({'instruction': _str(), 'sceneSpec': sceneSpecSchema}),
      'monologue': _obj({
        'instruction': _str(),
        'variant': {'type': 'string', 'enum': monologueVariants},
        'points': _strs(),
      }),
      'dialogue': _obj({
        'situation': _str(),
        'candidateRole': {'type': 'string', 'enum': dialogueRoles},
        'examinerRole': _str(),
        'register': {'type': 'string', 'enum': dialogueRegisters},
        'goals': _strs(),
      }),
    }),
  },
});
