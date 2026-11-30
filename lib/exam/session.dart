// Written exam session state machine (ARCHITECTURE §6). Pure Dart (no Flutter
// imports). The owner persists toJson() after every call; fromJson + tick()
// restores a session after the app was killed.
//
//   module(0) -> rest -> module(1) -> rest -> ... -> module(n-1) -> done
//
// Section practice is a plan of one module: no rest, straight to done.
// There is no pause and no way back: deadlines are absolute and never move.

import 'spec.dart';

enum Phase { module, rest, done }

class ModulePlan {
  ModulePlan(this.id, this.minutes);
  ModulePlan.fromJson(Json j) : this(j['id'] as String, j['minutes'] as int);

  final String id;
  final int minutes;

  Json toJson() => {'id': id, 'minutes': minutes};
}

class ExamSession {
  ExamSession.start(this._now, {required this.plan, required this.breakMinutes})
    : _answers = {},
      _submitted = [] {
    _startModule(0, _now());
  }

  ExamSession.fromJson(Json j, this._now)
    : plan = [
        for (final m in j['plan'] as List) ModulePlan.fromJson(m as Json),
      ],
      breakMinutes = j['breakMinutes'] as int,
      _index = j['index'] as int,
      _phase = Phase.values.byName(j['phase'] as String),
      _deadline = j['deadline'] == null
          ? null
          : DateTime.parse(j['deadline'] as String),
      _answers = Map<String, String>.from(j['answers'] as Map),
      _submitted = List<String>.from(j['submitted'] as List);

  final DateTime Function() _now;
  final List<ModulePlan> plan;
  final int breakMinutes;
  final Map<String, String> _answers;
  final List<String> _submitted;
  int _index = 0;

  Phase _phase = Phase.module;
  DateTime? _deadline;

  Phase get phase => _phase;
  // End of the running module or break; null when done.
  DateTime? get deadline => _deadline;

  Map<String, String> get answers => Map.unmodifiable(_answers);
  List<String> get submitted => List.unmodifiable(_submitted);
  // Module running, or the one that starts after the current break; null when done.
  String? get moduleId => switch (_phase) {
    Phase.module => plan[_index].id,
    Phase.rest => plan[_index + 1].id,
    Phase.done => null,
  };
  Duration get remaining => _deadline?.difference(_now()) ?? Duration.zero;

  Json toJson() => {
    'plan': [for (final m in plan) m.toJson()],
    'breakMinutes': breakMinutes,
    'index': _index,
    'phase': _phase.name,
    'deadline': _deadline?.toUtc().toIso8601String(),
    'answers': _answers,
    'submitted': _submitted,
  };

  /// Applies every deadline that has passed. Call on a timer and after resume.
  void tick() {
    final now = _now();
    // Each step happens at its own deadline, not at [now], so a long gap
    // (app killed) replays the same timeline as an app that stayed open.
    while (_deadline != null && !now.isBefore(_deadline!)) {
      if (_phase == Phase.module) {
        _finishModule(_deadline!);
      } else {
        _startModule(_index + 1, _deadline!);
      }
    }
  }

  /// Records an answer; false (and nothing stored) if no module is running.
  bool answer(String itemRef, String value) {
    tick();
    if (_phase != Phase.module) return false;
    _answers[itemRef] = value;
    return true;
  }

  bool submitModule() {
    tick();
    if (_phase != Phase.module) return false;
    _finishModule(_now());
    return true;
  }

  /// Starts the next module now. The break can only be shortened.
  bool endBreakEarly() {
    tick();
    if (_phase != Phase.rest) return false;
    _startModule(_index + 1, _now());
    return true;
  }

  void _startModule(int i, DateTime at) {
    _index = i;
    _phase = Phase.module;
    _deadline = at.add(Duration(minutes: plan[i].minutes));
  }

  void _finishModule(DateTime at) {
    _submitted.add(plan[_index].id);
    if (_index == plan.length - 1) {
      _phase = Phase.done;
      _deadline = null;
    } else {
      _phase = Phase.rest;
      _deadline = at.add(Duration(minutes: breakMinutes));
    }
  }
}
