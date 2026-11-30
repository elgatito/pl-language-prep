// Oral exam state machine (SPEC §1.5). Pure Dart (no Flutter imports). The
// owner persists toJson() after every change; fromJson + catchUp() restores a
// session after the app was killed. Like the written session, every stage has
// an absolute deadline:
//
//   draw -> prep -> warmup -> photo -> monologue -> dialogue -> done

import 'oral_content.dart';
import 'spec.dart';

enum OralStage { draw, prep, warmup, photo, monologue, dialogue, done }

/// The oral phase of a speaking stage; null for draw, prep and done.
OralPhase? phaseOf(OralStage s) =>
    s.index >= OralStage.warmup.index && s != OralStage.done
    ? OralPhase.values[s.index - OralStage.warmup.index]
    : null;

class OralSession {
  OralSession.start(this._now, {required this.minutes, this.writtenAttemptId})
    : _start = _now(),
      turns = [];

  OralSession.fromJson(Json j, this._now)
    : minutes = Map<String, int>.from(j['minutes'] as Map),
      writtenAttemptId = j['writtenAttemptId'] as String?,
      _stage = OralStage.values.byName(j['stage'] as String),
      set = j['set'] as int?,
      _start = DateTime.parse(j['start'] as String),
      turns = [
        for (final t in j['turns'] as List) OralTurn.fromJson(t as Json),
      ];

  final DateTime Function() _now;
  // Minutes per stage name: prep, warmup, photo, monologue, dialogue.
  final Map<String, int> minutes;
  final List<OralTurn> turns;
  // Set when this is day 2 of a full exam: the written attempt it completes.
  final String? writtenAttemptId;
  OralStage _stage = OralStage.draw;
  DateTime _start;
  int? set; // the drawn set, fixed once drawn

  OralStage get stage => _stage;
  OralPhase? get phase => phaseOf(_stage);
  DateTime get start => _start;

  DateTime? get deadline => switch (_stage) {
    OralStage.draw || OralStage.done => null,
    _ => _start.add(Duration(minutes: minutes[_stage.name]!)),
  };

  int get secondsLeft =>
      deadline == null ? 0 : deadline!.difference(_now()).inSeconds;
  bool get expired => deadline != null && !_now().isBefore(deadline!);
  int get secondsIn => _now().difference(_start).inSeconds;

  List<OralTurn> turnsOf(OralPhase p) => [
    for (final t in turns)
      if (t.phase == p) t,
  ];

  Json toJson() => {
    'minutes': minutes,
    'stage': _stage.name,
    'set': set,
    'writtenAttemptId': writtenAttemptId,
    'start': _start.toUtc().toIso8601String(),
    'turns': [for (final t in turns) t.toJson()],
  };

  /// Fixes the set and starts the preparation.
  void draw(int i) {
    if (_stage != OralStage.draw) return;
    set = i;
    _begin(OralStage.prep, _now());
  }

  void advance({DateTime? at}) {
    if (_stage == OralStage.draw || _stage == OralStage.done) return;
    _begin(OralStage.values[_stage.index + 1], at ?? _now());
  }

  /// Applies the deadlines that passed while the app was closed: each step
  /// happens at its own deadline, and a speaking phase that ran out gets the
  /// examiner's closing words (text only; nothing is spoken any more).
  void catchUp() {
    while (expired) {
      final p = phase;
      if (p != null) {
        turns.add(
          OralTurn(
            phase: p,
            examiner: true,
            text: closingPhrase,
            seconds: minutes[_stage.name]! * 60,
          ),
        );
      }
      advance(at: deadline);
    }
  }

  void add(OralTurn t) => turns.add(t);

  void _begin(OralStage s, DateTime at) {
    _stage = s;
    _start = at;
  }
}
