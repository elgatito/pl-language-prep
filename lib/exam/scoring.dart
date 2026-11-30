// Auto-scoring for reading and grammar (SPEC F4) and pass/fail (SPEC §1.1).
// Pure Dart (no Flutter imports).

import 'content.dart';
import 'spec.dart';

// shortcut: composes only the Polish letters, no general NFC; swap in a
// Unicode package if answers in other scripts ever need it.
const _compose = {
  'ą': 'ą',
  'ć': 'ć',
  'ę': 'ę',
  'ń': 'ń',
  'ó': 'ó',
  'ś': 'ś',
  'ź': 'ź',
  'ż': 'ż',
};

/// Trim, collapse whitespace, NFC, lower case. Diacritics are kept: the exam
/// counts spelling.
String normalize(String s) {
  var r = s.trim().replaceAll(RegExp(r'\s+'), ' ').toLowerCase();
  _compose.forEach((k, v) => r = r.replaceAll(k, v));
  return r;
}

bool isCorrect(Item item, String? value) =>
    value != null && item.answers.any((a) => normalize(a) == normalize(value));

class ModuleScore {
  ModuleScore(this.score, this.max);
  final double score;
  final double max;
}

/// Scores [content] against [answers] (itemRef -> value); [spec] gives the
/// points per task. Unanswered items score 0. [disputed] items (itemRefs the
/// user reported as having a wrong key) count in neither score nor max.
ModuleScore scoreModule(
  Module spec,
  ModuleContent content,
  Map<String, String> answers, [
  Set<String> disputed = const {},
]) {
  var score = 0.0, max = 0.0;
  for (var t = 0; t < content.tasks.length; t++) {
    final points = spec.tasks[t].points;
    final items = content.tasks[t].items;
    for (var i = 0; i < items.length; i++) {
      final ref = itemRef(spec.id, t, i);
      if (disputed.contains(ref)) continue;
      max += points;
      if (isCorrect(items[i], answers[ref])) score += points;
    }
  }
  return ModuleScore(score, max);
}

/// One thing the pass rule judges: a written module, or the oral part.
class Part {
  Part(this.id, this.group, this.score, this.max);
  final String id;
  final String group; // written | oral; summed together under "aggregate"
  final double score;
  final double max;
}

class Verdict {
  Verdict(this.id, this.score, this.max, this.passed, this.missing);
  final String id;
  final double score;
  final double max;
  final bool passed;
  final double missing; // points short of the threshold, 0 when passed
}

/// Pass/fail per unit (each module, or each group under "aggregate"); the exam
/// is passed when every verdict is.
List<Verdict> evaluate(String passRule, double threshold, List<Part> parts) {
  final units = <String, (double, double)>{};
  for (final p in parts) {
    final key = passRule == 'aggregate' ? p.group : p.id;
    final (s, m) = units[key] ?? (0.0, 0.0);
    units[key] = (s + p.score, m + p.max);
  }
  final out = <Verdict>[];
  for (final e in units.entries) {
    final (s, m) = e.value;
    // Points are multiples of 0.25 but threshold * max is not always exact.
    final short = threshold * m - s;
    final passed = short <= 1e-9;
    out.add(
      Verdict(e.key, s, m, passed, passed ? 0 : (short * 100).round() / 100),
    );
  }
  return out;
}
