// Generated listening content. Stored as a module of the test's contentJson
// (id "listening"): every task/item also carries the keys of content.dart's
// TaskContent/Item, so WrittenContent and scoreModule read it unchanged.
// Answer conventions are content.dart's: mc and matching = zero-based index
// (into Item.options / the box), true_false = "TAK" | "NIE".
// Pure Dart (no Flutter imports).

import 'content.dart';
import 'spec.dart';

const listeningTypes = [
  'mc_situation',
  'mc_dialogue',
  'true_false',
  'match_columns',
  'match_images',
];

class Segment {
  Segment({
    required this.speaker,
    required this.gender,
    required this.text,
    this.pauseAfterMs = 0,
  });

  Segment.fromJson(Json j)
    : speaker = j['speaker'] as String,
      gender = j['gender'] as String,
      text = j['text'] as String,
      pauseAfterMs = j['pauseAfterMs'] as int? ?? 0;

  final String speaker; // id, unique within a recording
  final String gender; // f | m
  final String text;
  // Silence after this segment; 0 = the renderer's default gap.
  final int pauseAfterMs;

  Json toJson() => {
    'speaker': speaker,
    'gender': gender,
    'text': text,
    'pauseAfterMs': pauseAfterMs,
  };
}

class Recording {
  Recording(this.segments, {this.path});

  Recording.fromJson(Json j)
    : segments = [
        for (final s in j['segments'] as List) Segment.fromJson(s as Json),
      ],
      path = j['path'] as String?;

  final List<Segment> segments;

  /// The script, one line per segment with its speaker.
  String get transcript =>
      segments.map((s) => '${s.speaker}: ${s.text}').join('\n');

  // Rendered WAV, relative to the profile's media/ folder; null until rendered.
  String? path;

  Json toJson() => {
    'segments': [for (final s in segments) s.toJson()],
    if (path != null) 'path': path,
  };
}

class ListeningItem extends Item {
  ListeningItem({
    required super.prompt,
    required super.options,
    required super.answers,
    required this.recording,
  });

  // ignore: use_super_parameters
  ListeningItem.fromJson(Json j)
    : recording = Recording.fromJson(j['recording'] as Json),
      super.fromJson(j);

  /// The item's own recording; empty for tasks with one shared recording.
  final Recording recording;

  @override
  Json toJson() => {...super.toJson(), 'recording': recording.toJson()};
}

class ListeningTask {
  ListeningTask({
    required this.type,
    required this.instruction,
    required this.plays,
    required this.recording,
    required this.box,
    required this.imageSpecs,
    required this.example,
    required this.items,
    List<String?>? imagePaths,
  }) : imagePaths = imagePaths ?? List.filled(imageSpecs.length, null);

  ListeningTask.fromJson(Json j)
    : type = j['type'] as String,
      instruction = j['instruction'] as String,
      plays = j['plays'] as int,
      recording = Recording.fromJson(j['recording'] as Json),
      box = List<String>.from(j['box'] as List),
      imageSpecs = List<String>.from(j['imageSpecs'] as List),
      imagePaths = List<String?>.from(
        j['imagePaths'] ?? List.filled((j['imageSpecs'] as List).length, null),
      ),
      example = ListeningItem.fromJson(j['example'] as Json),
      items = [
        for (final i in j['items'] as List) ListeningItem.fromJson(i as Json),
      ];

  final String type; // a spec listening task type
  final String instruction; // Polish
  final int plays; // from the spec, never from the model
  /// One recording for the whole task (true_false, match_columns); empty
  /// when every item has its own.
  final Recording recording;
  // match_columns: column II entries incl. the example's and distractors.
  final List<String> box;
  // match_images: short Polish scene descriptions of illustrations, and
  // the image files (relative to media/) once the image pipeline made them.
  final List<String> imageSpecs;
  final List<String?> imagePaths;
  final ListeningItem example;
  final List<ListeningItem> items;

  Json toJson() => {
    'type': type,
    'instruction': instruction,
    'passage': '', // TaskContent compatibility
    'plays': plays,
    'recording': recording.toJson(),
    'box': box,
    'imageSpecs': imageSpecs,
    'imagePaths': imagePaths,
    'example': example.toJson(),
    'items': [for (final i in items) i.toJson()],
  };
}

class ListeningContent {
  ListeningContent(this.tasks);

  ListeningContent.fromJson(Json j)
    : tasks = [
        for (final t in j['tasks'] as List) ListeningTask.fromJson(t as Json),
      ];

  final List<ListeningTask> tasks; // spec order

  Json toJson() => {
    'id': 'listening',
    'tasks': [for (final t in tasks) t.toJson()],
  };
}

const _segment = {
  'type': 'object',
  'additionalProperties': false,
  'required': ['speaker', 'gender', 'text', 'pauseAfterMs'],
  'properties': {
    'speaker': {'type': 'string'},
    'gender': {
      'type': 'string',
      'enum': ['f', 'm'],
    },
    'text': {'type': 'string'},
    'pauseAfterMs': {'type': 'integer'},
  },
};

const _recording = {
  'type': 'object',
  'additionalProperties': false,
  'required': ['segments'],
  'properties': {
    'segments': {'type': 'array', 'items': _segment},
  },
};

const _item = {
  'type': 'object',
  'additionalProperties': false,
  'required': ['prompt', 'options', 'answers', 'recording'],
  'properties': {
    'prompt': {'type': 'string'},
    'options': {
      'type': 'array',
      'items': {'type': 'string'},
    },
    'answers': {
      'type': 'array',
      'items': {'type': 'string'},
    },
    'recording': _recording,
  },
};

const _help = {
  'mc_situation':
      'Every item and the example has its own one-utterance recording. '
      'Item: prompt = the stem (e.g. "Ta wypowiedź jest typowa"), options = '
      'three short endings, answers = [index]. Task recording has no segments.',
  'mc_dialogue':
      'Every item and the example has its own short dialogue (two speakers). '
      'Item: prompt = the question, options = three texts, answers = [index]. '
      'Task recording has no segments.',
  'true_false':
      'One recording for the task (task recording); item and example '
      'recordings have no segments. Item: prompt = statement, options = [], '
      'answers = ["TAK"] or ["NIE"].',
  'match_columns':
      'One recording for the task. box = column II entries (example included, '
      'shuffled); item: prompt = column I entry, options = [], answers = '
      '[index into box]. Item and example recordings have no segments.',
  'match_images':
      'imageSpecs = scene descriptions of the illustrations, in order; one per item plus one for the example, each used by exactly one recording. '
      'Every item and the example has its own short recording; item: prompt '
      '= "Tekst N", options = [], answers = [index into imageSpecs]. Task '
      'recording has no segments.',
};

Json _taskSchema(String type) => {
  'type': 'object',
  'additionalProperties': false,
  'description': _help[type],
  'required': [
    'type',
    'instruction',
    'recording',
    'box',
    'imageSpecs',
    'example',
    'items',
  ],
  'properties': {
    'type': {
      'type': 'string',
      'enum': [type],
    },
    'instruction': {'type': 'string'},
    'recording': _recording,
    'box': {
      'type': 'array',
      'items': {'type': 'string'},
    },
    'imageSpecs': {
      'type': 'array',
      'items': {'type': 'string'},
    },
    'example': _item,
    'items': {'type': 'array', 'items': _item},
  },
};

/// JSON Schema per listening task type for LLM structured outputs.
final Map<String, Json> listeningTaskSchemas = {
  for (final t in listeningTypes) t: _taskSchema(t),
};
