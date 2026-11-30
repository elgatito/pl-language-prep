// The AI examiner of the oral exam (SPEC F6): builds the system prompt for the
// current phase and asks the model for its next turn. Pure Dart (no Flutter
// imports).

import 'dart:convert';

import '../exam/oral_content.dart';
import '../exam/spec.dart';
import 'llm.dart';

/// The shape of [generateText]; tests inject their own.
typedef TextCall = Future<String> Function({
  required String provider,
  required String apiKey,
  required String model,
  required String system,
  required List<Map<String, String>> messages,
});

const closingPhrase = 'Dziękuję, przejdźmy do następnego zadania.';

String _phaseRules(OralPhase phase, OralTest test, OralSet set) {
  switch (phase) {
    case OralPhase.warmup:
      return 'WARM-UP. Ask these questions one at a time, in this order, '
          'reacting briefly to each answer:\n'
          '${[for (final q in test.warmup) '- $q'].join('\n')}\n'
          'Start with a greeting and the first question.';
    case OralPhase.photo:
      return 'TASK 1, PHOTO. The candidate was told: "${set.photo.instruction}" '
          'and sees the photo. Open with that instruction. Let them describe; '
          'do not interrupt. When they stop, ask 1-2 short follow-up questions '
          'about the people, the place, the actions or what happened before '
          'and what will happen next. Use this scene (the candidate sees it as '
          'an image) and never ask about anything it does not show:\n'
          '${jsonEncode(set.photo.sceneSpec.toJson())}';
    case OralPhase.monologue:
      final m = set.monologue;
      return 'TASK 2, MONOLOGUE. The candidate has this card: "${m.instruction}"'
          '${m.points.isEmpty ? '' : ' (${m.points.join('; ')})'}. Open by '
          'asking them to begin. Let them speak without interrupting; if they '
          'stop early, ask a short follow-up on the topic to make them go on.';
    case OralPhase.dialogue:
      final d = set.dialogue;
      return 'TASK 3, ROLE-PLAY. Card of the candidate: "${d.situation}" '
          'They play: ${d.candidateRole}. You play: ${d.examinerRole}. '
          'Register: ${d.register == 'formal' ? 'formal, address them as Pan/Pani' : 'informal, address them as ty'}. '
          'The candidate must achieve: ${d.goals.join('; ')}. Play your role '
          'realistically and open the conversation if the situation calls for '
          'it. Pursue the situation (raise small obstacles, ask questions) so '
          'that the candidate has to achieve each goal by speaking; do not '
          'hand them the goals.';
  }
}

String examinerSystem({
  required ExamSpec spec,
  required OralTest test,
  required int setIndex,
  required OralPhase phase,
  required int secondsLeft,
}) =>
    'You are examiner 1 in the oral part of the Polish state certificate '
    'exam, level ${spec.level}, talking with the candidate.\n'
    'Rules:\n'
    '- Speak ONLY Polish, in short natural turns (one to three sentences), '
    'as in speech: no lists, no markdown, no stage directions.\n'
    '- Never correct, evaluate or teach the candidate, and never comment on '
    'their level. Keep your language simple enough for ${spec.level}.\n'
    '- If the candidate asks you to repeat, explain a word, spell something or '
    'checks that they were understood, do so naturally and briefly.\n'
    '- Output only what the examiner says.\n\n'
    '${_phaseRules(phase, test, test.sets[setIndex])}\n\n'
    'Time left for this task: ${secondsLeft < 0 ? 0 : secondsLeft} seconds. '
    '${secondsLeft <= 0 ? 'Time is up: say only "$closingPhrase" and nothing else.' : 'Under 30 seconds: ask no new question, wind the task up. At 0: say "$closingPhrase".'}';

/// The conversation so far as API messages: the examiner is the assistant.
/// The API wants user-first, alternating roles, so the examiner's opening is
/// preceded by a cue and consecutive same-speaker turns are merged.
List<Map<String, String>> examinerMessages(List<OralTurn> turns) {
  final out = <Map<String, String>>[];
  void add(String role, String text) {
    if (out.isNotEmpty && out.last['role'] == role) {
      out.last['text'] = '${out.last['text']} $text';
    } else {
      out.add({'role': role, 'text': text});
    }
  }

  add('user', '(Egzamin się zaczyna.)');
  for (final t in turns) {
    add(t.examiner ? 'assistant' : 'user', t.text);
  }
  if (out.last['role'] == 'assistant') add('user', '(Cisza.)');
  return out;
}

/// The examiner's next turn for [phase] of set [setIndex]; [turns] are those
/// of this phase only.
Future<String> examinerTurn({
  required ExamSpec spec,
  required OralTest test,
  required int setIndex,
  required OralPhase phase,
  required List<OralTurn> turns,
  required int secondsLeft,
  required String provider,
  required String apiKey,
  required String model,
  TextCall generate = generateText,
}) async {
  final text = await generate(
    provider: provider,
    apiKey: apiKey,
    model: model,
    system: examinerSystem(
      spec: spec,
      test: test,
      setIndex: setIndex,
      phase: phase,
      secondsLeft: secondsLeft,
    ),
    messages: examinerMessages(turns),
  );
  return text.trim();
}
