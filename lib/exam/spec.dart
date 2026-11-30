// Exam spec model parsed from assets/specs/*.json. Pure Dart (no Flutter imports).

typedef Json = Map<String, dynamic>;

List<T> _list<T>(Object? v, T Function(Json) f) => [
  for (final e in v! as List) f(e as Json),
];

class Task {
  Task.fromJson(Json j)
    : type = j['type'] as String,
      items = j['items'] as int,
      points = (j['points'] as num).toDouble(),
      area = j['area'] as String?,
      options = j['options'] as int?,
      plays = j['plays'] as int?,
      images = j['images'] as int?,
      distractors = j['distractors'] as int?;

  final String type;
  final int items;
  final double points;
  final String? area;
  final int? options;
  final int? plays;
  final int? images;
  final int? distractors;
}

class Module {
  Module.fromJson(Json j)
    : id = j['id'] as String,
      minutes = j['minutes'] as int?,
      maxPoints = (j['maxPoints'] as num?)?.toDouble(),
      tasks = j['tasks'] == null ? const [] : _list(j['tasks'], Task.fromJson),
      readAheadSeconds = j['readAheadSeconds'] as int?,
      pauseBetweenPlaysSeconds = j['pauseBetweenPlaysSeconds'] as int?,
      timingVerified = j['timingVerified'] as bool? ?? false;

  final String id;
  // Null where SPEC §1.1 gives no figure (incomplete specs).
  final int? minutes;
  final double? maxPoints;
  // Empty for writing, which is described by [WritingSpec].
  final List<Task> tasks;
  // Listening only. Not stated in the official paper while timingVerified is false.
  final int? readAheadSeconds;
  final int? pauseBetweenPlaysSeconds;
  final bool timingVerified;
}

class WritingTask {
  WritingTask.fromJson(Json j)
    : id = j['id'] as String,
      minWords = (j['targetWords'] as List)[0] as int,
      maxWords = (j['targetWords'] as List)[1] as int,
      photoPromptAllowed = j['photoPromptAllowed'] as bool? ?? false;

  final String id;
  final int minWords;
  final int maxWords;
  final bool photoPromptAllowed;
}

class RubricCriterion {
  RubricCriterion.fromJson(Json j)
    : id = j['id'] as String,
      sub = {
        for (final e in (j['sub'] as Json).entries)
          e.key: (e.value as num).toDouble(),
      };

  final String id;
  final Map<String, double> sub;
}

class WritingSpec {
  WritingSpec.fromJson(Json j)
    : setsToChooseFrom = j['setsToChooseFrom'] as int,
      tasks = _list(j['tasks'] ?? const [], WritingTask.fromJson),
      lengthToleranceWords = j['lengthToleranceWords'] as int?,
      lengthTolerancePercent = j['lengthTolerancePercent'] as int?,
      assessors = j['assessors'] as int?,
      step = (j['step'] as num?)?.toDouble(),
      rubric = _list(j['rubric'] ?? const [], RubricCriterion.fromJson),
      errorCategories = List<String>.from(j['errorCategories'] ?? const []),
      orthographyScope = List<String>.from(j['orthographyScope'] ?? const []);

  final int setsToChooseFrom;
  final List<WritingTask> tasks;
  // One of the two tolerances is set; both null while the spec is incomplete.
  final int? lengthToleranceWords;
  final int? lengthTolerancePercent;
  final int? assessors;
  final double? step;
  final List<RubricCriterion> rubric;
  final List<String> errorCategories;
  final List<String> orthographyScope;
}

class WrittenSpec {
  WrittenSpec.fromJson(Json j)
    : breakMinutes = j['breakMinutes'] as int,
      maxMinutes = j['maxMinutes'] as int,
      passRule = j['passRule'] as String,
      threshold = (j['threshold'] as num).toDouble(),
      modules = _list(j['modules'], Module.fromJson),
      writing = j['writing'] == null
          ? null
          : WritingSpec.fromJson(j['writing'] as Json);

  final int breakMinutes;
  final int maxMinutes;
  final String passRule; // each_module | aggregate
  final double threshold;
  final List<Module> modules;
  final WritingSpec? writing;
}

class OralTask {
  OralTask.fromJson(Json j)
    : id = j['id'] as String,
      minutes = j['minutes'] as int;

  final String id;
  final int minutes;
}

class OralCriterion {
  OralCriterion.fromJson(Json j)
    : id = j['id'] as String,
      needsAudio = j['needsAudio'] as bool? ?? false;

  final String id;
  final bool needsAudio;
}

class OralSpec {
  OralSpec.fromJson(Json j)
    : maxMinutes = j['maxMinutes'] as int,
      threshold = (j['threshold'] as num).toDouble(),
      maxPoints = (j['maxPoints'] as num?)?.toDouble(),
      setsToDraw = j['setsToDraw'] as int?,
      prepMinutes = j['prepMinutes'] as int?,
      warmupMinutes = j['warmupMinutes'] as int?,
      tasks = _list(j['tasks'] ?? const [], OralTask.fromJson),
      rubric = _list(j['rubric'] ?? const [], OralCriterion.fromJson),
      rubricVerified = j['rubricVerified'] as bool? ?? false;

  final int maxMinutes;
  final double threshold;
  final double? maxPoints;
  final int? setsToDraw;
  final int? prepMinutes;
  final int? warmupMinutes;
  final List<OralTask> tasks;
  final List<OralCriterion> rubric;
  final bool rubricVerified;
}

class ExamSpec {
  ExamSpec.fromJson(Json j)
    : level = j['level'] as String,
      specVersion = j['specVersion'] as int,
      complete = j['complete'] as bool,
      sources = List<String>.from(j['sources'] as List),
      written = WrittenSpec.fromJson(j['written'] as Json),
      oral = OralSpec.fromJson(j['oral'] as Json),
      topics = List<String>.from(j['topics'] ?? const []),
      textTypes = List<String>.from(j['textTypes'] ?? const []);

  final String level;
  final int specVersion;
  // False while tasks/points/timing are not filled from an official paper.
  final bool complete;
  final List<String> sources;
  final WrittenSpec written;
  final OralSpec oral;
  final List<String> topics;
  final List<String> textTypes;
}
