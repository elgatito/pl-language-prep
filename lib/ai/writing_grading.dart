// Writing grading (SPEC F5 step 5): two independent assessor runs fill the
// spec's score card; Dart rounds, clamps and sums. Pure Dart (no Flutter
// imports).

import '../exam/spec.dart';
import '../exam/word_count.dart';
import '../exam/writing_content.dart';
import 'generation.dart';
import 'llm.dart';
import 'writing_forms.dart';

const _orthography = {
  'alphabet': 'the Polish alphabet and correct letter shapes',
  'voiced_voiceless': 'basic spelling of voiced and voiceless consonants',
  'hard_soft': 'basic spelling of hard and soft consonants',
  'capitals': 'basic use of capital and small letters',
  'punctuation_basic': 'basics of punctuation',
};

class WritingError {
  WritingError({
    required this.quote,
    required this.category,
    required this.correction,
    required this.explanation,
  });

  WritingError.fromJson(Json j)
    : quote = j['quote'] as String,
      category = j['category'] as String,
      correction = j['correction'] as String,
      explanation = j['explanation'] as String;

  final String quote;
  final String category;
  final String correction;
  final String explanation; // native language

  Json toJson() => {
    'quote': quote,
    'category': category,
    'correction': correction,
    'explanation': explanation,
  };
}

class Assessment {
  Assessment({
    required this.scores,
    required this.reasons,
    required this.errors,
    required this.missing,
    required this.comment,
    required this.commentTranslation,
  });

  /// Sub-score id -> points, already rounded to the step and clamped.
  final Map<String, double> scores;
  final Map<String, String> reasons;
  final List<WritingError> errors;
  // "criterion: what" lines, what in the native language.
  final List<String> missing;
  final String comment; // Polish, ends with a verbal grade
  final String commentTranslation;

  // Stored in the attempt's result; scores are already snapped.
  Assessment.fromJson(Json j)
    : scores = {
        for (final e in (j['scores'] as Json).entries)
          e.key: (e.value as num).toDouble(),
      },
      reasons = Map<String, String>.from(j['reasons'] as Map),
      errors = [
        for (final e in j['errors'] as List) WritingError.fromJson(e as Json),
      ],
      missing = List<String>.from(j['missing'] as List),
      comment = j['comment'] as String,
      commentTranslation = j['commentTranslation'] as String;

  Json toJson() => {
    'scores': scores,
    'reasons': reasons,
    'errors': [for (final e in errors) e.toJson()],
    'missing': missing,
    'comment': comment,
    'commentTranslation': commentTranslation,
  };
}

class WritingGrade {
  WritingGrade({required this.a, required this.b, required this.errors});

  WritingGrade.fromJson(Json j)
    : a = Assessment.fromJson(j['a'] as Json),
      b = Assessment.fromJson(j['b'] as Json),
      errors = [
        for (final e in j['errors'] as List) WritingError.fromJson(e as Json),
      ];

  Json toJson() => {
    'a': a.toJson(),
    'b': b.toJson(),
    'errors': [for (final e in errors) e.toJson()],
  };

  final Assessment a;
  final Assessment b;
  final List<WritingError> errors; // A + B, duplicates removed

  /// Criterion id -> A + B (B1: 3 x /10).
  Map<String, double> perCriterion(WritingSpec w) => {
    for (final c in w.rubric)
      c.id: [for (final s in c.sub.keys) a.scores[s]! + b.scores[s]!]
          .fold(0.0, (x, y) => x + y),
  };

  double total(WritingSpec w) =>
      perCriterion(w).values.fold(0.0, (x, y) => x + y);
}

Json _schema(WritingSpec w) {
  final subs = [for (final c in w.rubric) ...c.sub.keys];
  Json strings(List<String> keys) => {
    'type': 'object',
    'additionalProperties': false,
    'required': keys,
    'properties': {
      for (final k in keys) k: {'type': 'string'},
    },
  };
  return {
    'type': 'object',
    'additionalProperties': false,
    'required': [
      'scores',
      'reasons',
      'errors',
      'missing',
      'examinerComment',
      'commentTranslation',
    ],
    'properties': {
      'scores': {
        'type': 'object',
        'additionalProperties': false,
        'required': subs,
        'properties': {
          for (final k in subs) k: {'type': 'number'},
        },
      },
      'reasons': strings(subs),
      'errors': {
        'type': 'array',
        'items': {
          'type': 'object',
          'additionalProperties': false,
          'required': ['quote', 'category', 'correction', 'explanation'],
          'properties': {
            'quote': {'type': 'string'},
            'category': {'type': 'string', 'enum': w.errorCategories},
            'correction': {'type': 'string'},
            'explanation': {'type': 'string'},
          },
        },
      },
      'missing': {
        'type': 'array',
        'items': {
          'type': 'object',
          'additionalProperties': false,
          'required': ['criterion', 'what'],
          'properties': {
            'criterion': {'type': 'string'},
            'what': {'type': 'string'},
          },
        },
      },
      'examinerComment': {'type': 'string'},
      'commentTranslation': {'type': 'string'},
    },
  };
}

String _system(ExamSpec spec, String native) {
  final w = spec.written.writing!;
  return 'You are an examiner for the ${spec.level} Polish state certificate '
      'exam, filling the official written-answer score card. Another '
      'examiner scores independently; judge strictly on your own.\n'
      'Score card (each sub-score from 0 to its maximum, in steps of '
      '${w.step ?? 0.25}):\n'
      '${[for (final c in w.rubric) '- ${c.id}: ${c.sub.entries.map((e) => '${e.key} (max ${e.value})').join(', ')}'].join('\n')}\n'
      '- content: topic covered, all points of the task addressed. form: the '
      'text-type requirements (below) are met. length: closeness to the '
      'required number of words, using the word counts given.\n'
      '- lexis, syntax, style: range and fit of vocabulary, sentence '
      'structures, register for the situation.\n'
      '- grammar; orthography_punctuation: only penalise orthography within '
      'this level\'s scope: ${w.orthographyScope.map((s) => _orthography[s] ?? s).join('; ')}.\n'
      'Rules:\n'
      '- The texts are transcriptions of handwriting; [nieczytelne] marks a '
      'word the examiner could not read and cannot credit.\n'
      '- errors: quote the exact span from the text; category is one of '
      '${w.errorCategories.join(', ')} (style_minor = minor style flaw); '
      'correction in Polish; explanation of the rule in $native.\n'
      '- missing: concrete changes that would add points, naming the '
      'criterion; written in $native.\n'
      '- reasons: one short sentence per sub-score, in $native.\n'
      '- examinerComment: Polish, in the official style (form and '
      'composition, topic, length, errors by category), ending with a verbal '
      'grade. commentTranslation: the same in $native.\n'
      '- Do not reward length beyond the task and do not invent errors.';
}

String _lengthLine(WritingSpec w, String id, int target, String text) {
  final n = countWords(text);
  final ok = withinTolerance(w.step == null ? w : w, n, target);
  return 'task $id: $n words, required $target, '
      '${ok ? 'within' : 'OUTSIDE'} tolerance';
}

String _prompt(ExamSpec spec, WritingSet set, String textA, String textB) {
  final w = spec.written.writing!;
  String task(String id, WritingTaskContent t, String text) =>
      'TASK $id (${t.textType}): ${t.instruction}\n'
      'Form requirements: ${writingForms[t.textType]}\n'
      '${t.photoSpec == null ? '' : 'Photo shown to the candidate: ${t.photoSpec}\n'}'
      'CANDIDATE TEXT $id:\n$text';
  return '${task('a', set.a, textA)}\n\n${task('b', set.b, textB)}\n\n'
      'Word counts: ${_lengthLine(w, 'a', set.a.targetWords, textA)}; '
      '${_lengthLine(w, 'b', set.b.targetWords, textB)}.\n'
      'Score both texts together on one card.';
}

double _snap(double v, double max, double step) =>
    ((v / step).round() * step).clamp(0.0, max).toDouble();

Assessment _assess(WritingSpec w, Json j) {
  final step = w.step ?? 0.25;
  final raw = j['scores'] as Json;
  final reasons = j['reasons'] as Json;
  return Assessment(
    scores: {
      for (final c in w.rubric)
        for (final s in c.sub.entries)
          s.key: _snap((raw[s.key] as num).toDouble(), s.value, step),
    },
    reasons: {for (final e in reasons.entries) e.key: e.value as String},
    errors: [
      for (final e in j['errors'] as List) WritingError.fromJson(e as Json),
    ],
    missing: [
      for (final m in j['missing'] as List)
        '${(m as Json)['criterion']}: ${m['what']}',
    ],
    comment: j['examinerComment'] as String,
    commentTranslation: j['commentTranslation'] as String,
  );
}

/// Two parallel assessor calls (A and B) with the same prompt.
Future<WritingGrade> gradeWriting({
  required ExamSpec spec,
  required WritingSet set,
  required String textA,
  required String textB,
  required String nativeLanguage,
  required String provider,
  required String apiKey,
  required String model,
  LlmCall llm = generateJson,
}) async {
  final w = spec.written.writing!;
  final system = _system(spec, nativeLanguage);
  final prompt = _prompt(spec, set, textA, textB);
  final schema = _schema(w);
  Future<Assessment> run() async {
    final j = await llm(
      provider: provider,
      apiKey: apiKey,
      model: model,
      system: system,
      prompt: prompt,
      schemaName: 'writing_assessment',
      schema: schema,
      effort: 'medium',
    );
    try {
      return _assess(w, j);
    } catch (_) {
      throw GenerationException('assessment does not match the schema');
    }
  }

  final r = await Future.wait([run(), run()]);
  final seen = <String>{};
  return WritingGrade(
    a: r[0],
    b: r[1],
    errors: [
      for (final e in [...r[0].errors, ...r[1].errors])
        if (seen.add('${e.quote.trim().toLowerCase()}|${e.category}')) e,
    ],
  );
}
