// Oral grading (SPEC F6): two independent assessor runs score the transcript
// on the spec's criteria; Dart rounds, clamps and sums. Pure Dart (no Flutter
// imports).

import 'dart:convert';

import '../exam/oral_content.dart';
import '../exam/spec.dart';
import 'generation.dart';
import 'llm.dart';
import 'writing_grading.dart' show WritingError;

const _criterionNotes = {
  'communication':
      'interaction and fluency: keeps the conversation going, reacts to the '
      'examiner, copes with gaps (asks to repeat or explain), register fits '
      'the situation, coherent speech with linking phrases',
  'task_completion':
      'photo: people (appearance, clothing, emotions, relations, '
      'profession), place and positions, colours, weather/season/time, mood, '
      'actions, before/after, ordered from general to detail; monologue: '
      'introduction, several aspects, conclusion; dialogue: every goal of '
      'the card achieved',
  'grammar': 'range and correctness of grammatical forms and structures',
  'vocabulary': 'range and precision of vocabulary for the topics',
};

// shortcut: pronunciation is never assessed and is left out of the maximum.
// OpenAI's docs (Audio in Chat Completions) show input_audio {data: base64,
// format: "wav"} only with modalities ["text","audio"] on gpt-audio-1.5, and
// do not say text-only output is allowed with audio input; verify that, then
// add an audio path to gradeOral.
const _errorCategories = ['grammar', 'lexical', 'style'];

/// Criteria both assessors score; the audio-only ones are "not assessed".
List<OralCriterion> assessedCriteria(OralSpec o) => [
  for (final c in o.rubric)
    if (!c.needsAudio) c,
];

/// Points per criterion and assessor: the spec total split evenly (the
/// split is unverified, SPEC §1.5).
double criterionMax(OralSpec o) => (o.maxPoints ?? 40) / (o.rubric.length * 2);

class OralAssessment {
  OralAssessment({
    required this.scores,
    required this.reasons,
    required this.errors,
    required this.missing,
    required this.comment,
    required this.commentTranslation,
  });

  /// Criterion id -> points, rounded to the step and clamped.
  final Map<String, double> scores;
  final Map<String, String> reasons;
  final List<WritingError> errors;
  final List<String> missing; // "criterion: what", what in the native language
  final String comment; // Polish, ends with a verbal grade
  final String commentTranslation;

  OralAssessment.fromJson(Json j)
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

class OralGrade {
  OralGrade({required this.a, required this.b, required this.errors});

  final OralAssessment a;
  final OralAssessment b;
  final List<WritingError> errors; // A + B, duplicates removed

  OralGrade.fromJson(Json j)
    : a = OralAssessment.fromJson(j['a'] as Json),
      b = OralAssessment.fromJson(j['b'] as Json),
      errors = [
        for (final e in j['errors'] as List) WritingError.fromJson(e as Json),
      ];

  Json toJson() => {
    'a': a.toJson(),
    'b': b.toJson(),
    'errors': [for (final e in errors) e.toJson()],
  };

  /// Criterion id -> A + B, assessed criteria only.
  Map<String, double> perCriterion() => {
    for (final id in a.scores.keys) id: a.scores[id]! + b.scores[id]!,
  };

  double total() => perCriterion().values.fold(0.0, (x, y) => x + y);

  /// The maximum of what was assessed (pronunciation excluded without audio).
  double maxPoints(OralSpec o) =>
      assessedCriteria(o).length * 2 * criterionMax(o);

  double percent(OralSpec o) => total() / maxPoints(o);
}

Json _schema(OralSpec o) {
  final ids = [for (final c in assessedCriteria(o)) c.id];
  Json strings(List<String> keys) => {
    'type': 'object',
    'additionalProperties': false,
    'required': keys,
    'properties': {
      for (final k in keys) k: {'type': 'string'},
    },
  };
  Json item(Map<String, Json> p) => {
    'type': 'object',
    'additionalProperties': false,
    'required': p.keys.toList(),
    'properties': p,
  };
  return item({
    'scores': item({
      for (final id in ids) id: {'type': 'number'},
    }),
    'reasons': strings(ids),
    'errors': {
      'type': 'array',
      'items': item({
        'quote': {'type': 'string'},
        'category': {'type': 'string', 'enum': _errorCategories},
        'correction': {'type': 'string'},
        'explanation': {'type': 'string'},
      }),
    },
    'missing': {
      'type': 'array',
      'items': item({
        'criterion': {'type': 'string'},
        'what': {'type': 'string'},
      }),
    },
    'examinerComment': {'type': 'string'},
    'commentTranslation': {'type': 'string'},
  });
}

String _system(ExamSpec spec, String native, double max) =>
    'You are an assessor of the oral exam for the ${spec.level} Polish state '
    'certificate. Another assessor scores independently; judge strictly on '
    'your own.\n'
    'Score each criterion from 0 to $max in steps of 0.25:\n'
    '${[for (final c in assessedCriteria(spec.oral)) '- ${c.id}: ${_criterionNotes[c.id] ?? c.id}'].join('\n')}\n'
    'Rules:\n'
    '- The input is an automatic transcript of speech: ignore punctuation, '
    'capitalisation, spelling and recognition glitches. Pronunciation and '
    'intonation cannot be judged and must not influence any score.\n'
    '- Turns are tagged with seconds since the start of the task; use them '
    'to judge how much the candidate spoke. Examiner turns are never '
    'assessed. Asking for repetition, clarification or spelling is good '
    'strategy, not a fault.\n'
    '- errors: quote the exact span of the candidate; category is one of '
    '${_errorCategories.join(', ')}; correction in Polish; explanation of the '
    'rule in $native.\n'
    '- missing: concrete things that would add points, naming the criterion, '
    'written in $native. For the photo, name checklist elements the '
    'description lacks, using the scene given.\n'
    '- reasons: one short sentence per criterion, in $native.\n'
    '- examinerComment: Polish, ending with a verbal grade. '
    'commentTranslation: the same in $native.\n'
    '- Do not reward length beyond the task and do not invent errors.';

String _prompt(OralSet set, List<OralTurn> turns) {
  String log(OralPhase p) => [
    for (final t in turns)
      if (t.phase == p)
        '[${t.seconds}s] ${t.examiner ? 'EXAMINER' : 'CANDIDATE'}: ${t.text}',
  ].join('\n');
  final m = set.monologue;
  final d = set.dialogue;
  return 'WARM-UP (not scored on its own; part of the overall impression):\n'
      '${log(OralPhase.warmup)}\n\n'
      'TASK 1, PHOTO. "${set.photo.instruction}" Scene shown to the '
      'candidate: ${jsonEncode(set.photo.sceneSpec.toJson())}\n'
      '${log(OralPhase.photo)}\n\n'
      'TASK 2, MONOLOGUE (${m.variant}). "${m.instruction}"'
      '${m.points.isEmpty ? '' : ' Points: ${m.points.join('; ')}'}\n'
      '${log(OralPhase.monologue)}\n\n'
      'TASK 3, ROLE-PLAY (${d.register}). Card: "${d.situation}" '
      'Candidate: ${d.candidateRole}; examiner: ${d.examinerRole}. Goals: '
      '${d.goals.join('; ')}\n'
      '${log(OralPhase.dialogue)}\n\n'
      'Score the whole exam on one card.';
}

double _snap(double v, double max) =>
    ((v / 0.25).round() * 0.25).clamp(0.0, max).toDouble();

OralAssessment _assess(OralSpec o, Json j) {
  final max = criterionMax(o);
  final raw = j['scores'] as Json;
  return OralAssessment(
    scores: {
      for (final c in assessedCriteria(o))
        c.id: _snap((raw[c.id] as num).toDouble(), max),
    },
    reasons: {
      for (final e in (j['reasons'] as Json).entries) e.key: e.value as String,
    },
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
Future<OralGrade> gradeOral({
  required ExamSpec spec,
  required OralTest test,
  required int setIndex,
  required List<OralTurn> turns,
  required String nativeLanguage,
  required String provider,
  required String apiKey,
  required String model,
  LlmCall llm = generateJson,
}) async {
  final o = spec.oral;
  final system = _system(spec, nativeLanguage, criterionMax(o));
  final prompt = _prompt(test.sets[setIndex], turns);
  final schema = _schema(o);
  Future<OralAssessment> run() async {
    final j = await llm(
      provider: provider,
      apiKey: apiKey,
      model: model,
      system: system,
      prompt: prompt,
      schemaName: 'oral_assessment',
      schema: schema,
      effort: 'medium',
    );
    try {
      return _assess(o, j);
    } catch (_) {
      throw GenerationException('assessment does not match the schema');
    }
  }

  final r = await Future.wait([run(), run()]);
  final seen = <String>{};
  return OralGrade(
    a: r[0],
    b: r[1],
    errors: [
      for (final e in [...r[0].errors, ...r[1].errors])
        if (seen.add('${e.quote.trim().toLowerCase()}|${e.category}')) e,
    ],
  );
}
