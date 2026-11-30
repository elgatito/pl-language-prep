// Word counting and length tolerance for handwritten answers (SPEC F5).

import 'spec.dart';

/// Whitespace-separated tokens containing a letter or digit: a hyphenated
/// word is one word, a lone dash or punctuation mark is none, numbers and
/// "[nieczytelne]" count.
int countWords(String text) => text
    .split(RegExp(r'\s+'))
    .where(RegExp(r'[\p{L}\p{N}]', unicode: true).hasMatch)
    .length;

/// Words [count] may differ from [target] by; null while the spec has none.
double? allowedDeviation(WritingSpec spec, int target) =>
    spec.lengthToleranceWords?.toDouble() ??
    (spec.lengthTolerancePercent == null
        ? null
        : target * spec.lengthTolerancePercent! / 100);

/// Whether [count] is within the spec's tolerance of [target].
bool withinTolerance(WritingSpec spec, int count, int target) {
  final allowed = allowedDeviation(spec, target);
  return allowed == null || (count - target).abs() <= allowed;
}
