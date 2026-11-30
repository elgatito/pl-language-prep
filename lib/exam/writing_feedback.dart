// Pure helpers behind the writing review and feedback screens (SPEC F5, F7).

import '../ai/writing_grading.dart';
import 'scoring.dart';
import 'spec.dart';

/// A graded error located in a confirmed text.
class Highlight {
  Highlight(this.start, this.end, this.error);
  final int start, end; // [start, end) in the text
  final WritingError error;
}

/// Places each error's quote in [text] (first free occurrence, exact case
/// first, then ignoring case). Errors whose quote is not found, or only
/// overlaps another one, are returned as unmatched. Spans are sorted.
({List<Highlight> spans, List<WritingError> unmatched}) matchErrors(
  String text,
  List<WritingError> errors,
) {
  final spans = <Highlight>[];
  final unmatched = <WritingError>[];
  final lower = text.toLowerCase();
  // Lower-casing keeps indices only when it keeps the length.
  final foldable = lower.length == text.length;
  int? find(String haystack, String q) {
    for (var i = haystack.indexOf(q); i >= 0; i = haystack.indexOf(q, i + 1)) {
      if (spans.every((s) => i >= s.end || i + q.length <= s.start)) return i;
    }
    return null;
  }

  for (final e in errors) {
    final q = e.quote.trim();
    final i = q.isEmpty
        ? null
        : find(text, q) ?? (foldable ? find(lower, q.toLowerCase()) : null);
    if (i == null) {
      unmatched.add(e);
    } else {
      spans.add(Highlight(i, i + q.length, e));
    }
  }
  spans.sort((a, b) => a.start.compareTo(b.start));
  return (spans: spans, unmatched: unmatched);
}

/// The module verdict for a graded writing total.
Verdict writingVerdict(ExamSpec spec, double total, double max) => evaluate(
  'each_module',
  spec.written.threshold,
  [Part('writing', 'written', total, max)],
).single;

/// Tasks whose confirmed text differs from the transcription: the edit log.
List<Json> editLog(Json original, Json confirmed) => [
  for (final t in const ['a', 'b'])
    if (original[t] != confirmed[t])
      {'task': t, 'original': original[t], 'confirmed': confirmed[t]},
];
