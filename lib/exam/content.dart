// Generated written-test content: the contract between the generator (output),
// the UI (render) and scoring. Pure Dart (no Flutter imports).
//
// Answer values are always strings, compared after normalisation (scoring.dart):
//  - mc, choose_form, lexical_choice: zero-based index into [Item.options]
//  - matching, insert_fragments: zero-based index into [TaskContent.box]
//  - true_false: "TAK" or "NIE"
//  - fill_from_box, write_form, ask_question, transform: free text, [Item.answers]
//    lists every accepted answer
// For the index types [Item.answers] holds that one index as a string.

import 'spec.dart';
import 'writing_content.dart';

const taskTypes = [
  'mc',
  'true_false',
  'matching',
  'insert_fragments',
  'lexical_choice',
  'choose_form',
  'fill_from_box',
  'write_form',
  'ask_question',
  'transform',
];

class Item {
  Item({required this.prompt, required this.options, required this.answers});

  Item.fromJson(Json j)
    : prompt = j['prompt'] as String,
      options = List<String>.from(j['options'] as List),
      answers = List<String>.from(j['answers'] as List);

  /// Question, statement, sentence with a gap, or the text fragment to match.
  final String prompt;
  // Per-item choices; empty when the task uses [TaskContent.box] or the item is open.
  final List<String> options;
  final List<String> answers;

  Json toJson() => {'prompt': prompt, 'options': options, 'answers': answers};
}

class TaskContent {
  TaskContent({
    required this.type,
    required this.instruction,
    required this.passage,
    required this.box,
    required this.example,
    required this.items,
  });

  TaskContent.fromJson(Json j)
    : type = j['type'] as String,
      instruction = j['instruction'] as String,
      passage = j['passage'] as String,
      box = List<String>.from(j['box'] as List),
      example = Item.fromJson(j['example'] as Json),
      items = [for (final i in j['items'] as List) Item.fromJson(i as Json)];

  final String type;
  final String instruction; // Polish
  // The text the items refer to; gaps are marked [1], [2], ... Empty if none.
  final String passage;
  // Shared pool: fragments/titles (matching, insert_fragments, distractors
  // included) or the word box (fill_from_box). Empty for other types.
  final List<String> box;
  final Item example; // PRZYKŁAD
  final List<Item> items;

  Json toJson() => {
    'type': type,
    'instruction': instruction,
    'passage': passage,
    'box': box,
    'example': example.toJson(),
    'items': [for (final i in items) i.toJson()],
  };
}

class ModuleContent {
  ModuleContent({required this.id, required this.tasks});

  ModuleContent.fromJson(Json j)
    : id = j['id'] as String,
      tasks = [
        for (final t in j['tasks'] as List) TaskContent.fromJson(t as Json),
      ];

  final String id; // reading | grammar, as in the spec
  final List<TaskContent> tasks; // same order as the spec module's tasks

  Json toJson() => {
    'id': id,
    'tasks': [for (final t in tasks) t.toJson()],
  };
}

class WrittenContent {
  WrittenContent(this.modules, [this.writing = const []]);

  WrittenContent.fromJson(Json j)
    : modules = [
        for (final m in j['modules'] as List) ModuleContent.fromJson(m as Json),
      ],
      // Tests generated before the writing module have no such key.
      writing = [
        for (final s in (j['writing'] as List?) ?? const [])
          WritingSet.fromJson(s as Json),
      ];

  final List<ModuleContent> modules;
  final List<WritingSet> writing; // the sets to choose from; empty if none

  Json toJson() => {
    'modules': [for (final m in modules) m.toJson()],
    if (writing.isNotEmpty) 'writing': [for (final s in writing) s.toJson()],
  };
}

/// Key of an item's answer in the session: module / task index / item index.
String itemRef(String moduleId, int task, int item) => '$moduleId/$task/$item';

const _answerHelp = {
  'mc':
      'Each item: prompt (text fragment plus question), options (a, b, c '
      'texts), answers = [index of the correct option].',
  'true_false':
      'Each item: prompt (statement), options = [], '
      'answers = ["TAK"] or ["NIE"].',
  'matching':
      'box = titles or heads incl. distractors; each item: prompt (text '
      'fragment), options = [], answers = [index into box].',
  'insert_fragments':
      'passage has gaps [1], [2], ...; box = removed fragments '
      'plus distractors; item i: prompt "[i]", options = [], '
      'answers = [index into box].',
  'lexical_choice':
      'passage has gaps [1], [2], ...; item i: prompt "[i]", '
      'options = the word choices, answers = [index of the best one].',
  'choose_form':
      'Each item: prompt (sentence with the gap), options = the '
      'forms to choose from, answers = [index of the correct one].',
  'fill_from_box':
      'box = words incl. distractors; item i: prompt (sentence '
      'with the gap), options = [], answers = every accepted word.',
  'write_form':
      'Each item: prompt (sentence with the word in brackets), '
      'options = [], answers = every accepted form.',
  'ask_question':
      'Each item: prompt (sentence with the underlined part marked), '
      'options = [], answers = every accepted question.',
  'transform':
      'Each item: prompt (sentence plus the word to use), '
      'options = [], answers = every accepted transformation.',
};

const _itemSchema = {
  'type': 'object',
  'additionalProperties': false,
  'required': ['prompt', 'options', 'answers'],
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
  },
};

Json _taskSchema(String type) => {
  'type': 'object',
  'additionalProperties': false,
  'description': _answerHelp[type],
  'required': ['type', 'instruction', 'passage', 'box', 'example', 'items'],
  'properties': {
    'type': {
      'type': 'string',
      'enum': [type],
    },
    'instruction': {'type': 'string'},
    'passage': {'type': 'string'},
    'box': {
      'type': 'array',
      'items': {'type': 'string'},
    },
    'example': _itemSchema,
    'items': {'type': 'array', 'items': _itemSchema},
  },
};

/// JSON Schema per task type for LLM structured outputs.
final Map<String, Json> taskSchemas = {
  for (final t in taskTypes) t: _taskSchema(t),
};
