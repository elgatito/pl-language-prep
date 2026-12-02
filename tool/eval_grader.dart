// Grader calibration (developer only): grades the official annotated writing
// samples with gradeWriting and compares with the examiners' scores. The
// sample texts are copyrighted and live only in the git-ignored reference/
// folder. See docs/DEVELOPMENT.md.
//   ANTHROPIC_API_KEY=... dart run tool/eval_grader.dart
//     [--samples reference/grader_samples.json] [--provider claude|openai]
//     [--model X] [--runs 1]
// Keys come from the environment only and are scrubbed from all output.

import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:pl_test_prep/ai/generation.dart';
import 'package:pl_test_prep/ai/llm.dart';
import 'package:pl_test_prep/ai/writing_grading.dart';
import 'package:pl_test_prep/exam/spec.dart';
import 'package:pl_test_prep/exam/writing_content.dart';

const maxDeltaPoints = 10.0;
const passThresholds = {'B1': 0.5, 'B2': 0.6};

const _usage =
    'Usage: dart run tool/eval_grader.dart [--samples FILE] '
    '[--provider claude|openai] [--model X] [--runs N]\n'
    '--model is required with --provider openai.';

class EvalArgs {
  EvalArgs(this.samples, this.provider, this.model, this.runs);
  final String samples;
  final String provider;
  final String? model;
  final int runs;
}

/// Throws [FormatException] (message = what is wrong) on bad input.
EvalArgs parseArgs(List<String> args) {
  final a = <String, String>{};
  for (var i = 0; i < args.length; i += 2) {
    final k = args[i];
    if (!k.startsWith('--') ||
        !{'samples', 'provider', 'model', 'runs'}.contains(k.substring(2)) ||
        i + 1 >= args.length) {
      throw FormatException('bad argument: $k');
    }
    a[k.substring(2)] = args[i + 1];
  }
  final provider = a['provider'] ?? 'claude';
  if (!{'claude', 'openai'}.contains(provider)) {
    throw const FormatException('--provider must be claude or openai');
  }
  if (provider == 'openai' && a['model'] == null) {
    throw const FormatException('--model is required with --provider openai');
  }
  final runs = int.tryParse(a['runs'] ?? '1');
  if (runs == null || runs < 1) {
    throw const FormatException('--runs must be a positive integer');
  }
  return EvalArgs(
    a['samples'] ?? 'reference/grader_samples.json',
    provider,
    a['model'],
    runs,
  );
}

class EvalSample {
  EvalSample({
    required this.id,
    required this.level,
    required this.set,
    required this.textA,
    required this.textB,
    required this.officialTotal,
    required this.officialScale,
    required this.officialPass,
  });

  /// Throws [FormatException] naming the sample and the problem.
  factory EvalSample.fromJson(Json j, int index) {
    final id = j['id'] is String ? j['id'] as String : '#$index';
    Never bad(String why) => throw FormatException('sample $id: $why');
    final level = j['level'];
    if (!passThresholds.containsKey(level)) bad('level must be B1 or B2');
    final total = j['officialTotal'];
    final scale = j['officialScale'];
    if (total is! num || scale is! num || scale <= 0 || total < 0) {
      bad('officialTotal/officialScale must be numbers');
    }
    if (total > scale) bad('officialTotal exceeds officialScale');
    for (final k in ['textA', 'textB']) {
      if (j[k] is! String || (j[k] as String).trim().isEmpty) bad('$k missing');
    }
    try {
      final set = WritingSet.fromJson({'a': j['taskA'], 'b': j['taskB']});
      return EvalSample(
        id: id,
        level: level as String,
        set: set,
        textA: j['textA'] as String,
        textB: j['textB'] as String,
        officialTotal: total.toDouble(),
        officialScale: scale.toDouble(),
        officialPass: j['officialPass'] is bool
            ? j['officialPass'] as bool
            : total / scale >= passThresholds[level]!,
      );
    } on FormatException {
      rethrow;
    } catch (_) {
      bad('taskA/taskB need instruction, textType, targetWords');
    }
  }

  final String id;
  final String level;
  final WritingSet set;
  final String textA;
  final String textB;
  final double officialTotal;
  final double officialScale;
  final bool officialPass;

  double get officialPercent => percent(officialTotal, officialScale);
}

List<EvalSample> loadSamples(String source) {
  final Object? j;
  try {
    j = jsonDecode(source);
  } on FormatException {
    throw const FormatException('samples file is not valid JSON');
  }
  final list = j is Map ? j['samples'] : null;
  if (list is! List || list.isEmpty) {
    throw const FormatException('samples file needs a non-empty "samples"');
  }
  return [
    for (var i = 0; i < list.length; i++)
      EvalSample.fromJson(list[i] as Json, i + 1),
  ];
}

double percent(double points, double scale) => 100 * points / scale;

bool passes(String level, double pct) => pct >= 100 * passThresholds[level]!;

/// Maximum of the two-assessor total of [w]'s score card.
double cardMax(WritingSpec w) =>
    2 * w.rubric.expand((c) => c.sub.values).fold(0.0, (x, y) => x + y);

class SampleResult {
  SampleResult(this.sample, this.percents, [this.error]);
  final EvalSample sample;
  final List<double> percents; // ours, one per successful run
  final String? error;

  double get mean => percents.reduce((x, y) => x + y) / percents.length;
  double get spread => percents.reduce(max) - percents.reduce(min);
  double get delta => mean - sample.officialPercent;
  bool get passAgrees => passes(sample.level, mean) == sample.officialPass;
  bool get ok => error == null && delta.abs() <= maxDeltaPoints && passAgrees;
}

/// B1 uses the b1 spec. B2 has no complete spec yet, so b1's score card is
/// used with B2's 10 % length tolerance; ours is a percentage either way.
ExamSpec specFor(String level, Json b1) {
  if (level == 'B1') return ExamSpec.fromJson(b1);
  final j = jsonDecode(jsonEncode(b1)) as Json;
  j['level'] = level;
  final w = (j['written'] as Json)['writing'] as Json;
  w.remove('lengthToleranceWords');
  w['lengthTolerancePercent'] = 10;
  return ExamSpec.fromJson(j);
}

String _row(List<String> c) {
  const widths = [8, 9, 9, 9, 7, 10, 8];
  return [for (var i = 0; i < c.length; i++) c[i].padLeft(widths[i])]
      .join('  ');
}

String _pct(double v) => v.toStringAsFixed(1);

/// Runs the calibration; returns the exit code (0 pass, 1 fail, 64 usage).
Future<int> run(
  List<String> args, {
  required Map<String, String> env,
  required StringSink out,
  required StringSink err,
  LlmCall llm = generateJson,
  Json? b1Spec,
  String Function(String path)? readFile,
}) async {
  final EvalArgs a;
  try {
    a = parseArgs(args);
  } on FormatException catch (e) {
    err.writeln('${e.message}\n$_usage');
    return 64;
  }
  final keyName = a.provider == 'claude'
      ? 'ANTHROPIC_API_KEY'
      : 'OPENAI_API_KEY';
  final key = env[keyName] ?? '';
  // The one place output leaves; the key cannot pass it.
  String clean(String s) => key.isEmpty ? s : s.replaceAll(key, '[key]');
  if (key.isEmpty) {
    err.writeln('$keyName is not set\n$_usage');
    return 64;
  }
  final List<EvalSample> samples;
  try {
    final src = (readFile ?? (p) => File(p).readAsStringSync())(a.samples);
    samples = loadSamples(src);
  } on FileSystemException {
    err.writeln(
      'cannot read ${a.samples}; the official samples are copyrighted and '
      'are not in the repository (see docs/DEVELOPMENT.md, Grader calibration)',
    );
    return 64;
  } on FormatException catch (e) {
    err.writeln(clean('${a.samples}: ${e.message}'));
    return 64;
  }
  final b1 =
      b1Spec ??
      jsonDecode(File('assets/specs/b1.json').readAsStringSync()) as Json;
  final model = a.model ?? 'claude-opus-5-5';

  out.writeln(
    'Grader calibration: ${samples.length} samples x ${a.runs} run(s), '
    '${a.provider} $model',
  );
  if (samples.any((s) => s.level == 'B2')) {
    out.writeln(
      'Note: B2 has no complete spec; B2 samples are graded with the B1 '
      'score card (percentage based), B2 length tolerance and the B2 '
      'pass line (60 %).',
    );
  }
  out.writeln(
    _row(['sample', 'official', 'ours', 'delta', 'pass', 'spread', 'verdict']),
  );

  final results = <SampleResult>[];
  for (final s in samples) {
    final spec = specFor(s.level, b1);
    final w = spec.written.writing!;
    final percents = <double>[];
    String? error;
    for (var r = 0; r < a.runs; r++) {
      try {
        final g = await gradeWriting(
          spec: spec,
          set: s.set,
          textA: s.textA,
          textB: s.textB,
          nativeLanguage: 'English',
          provider: a.provider,
          apiKey: key,
          model: model,
          llm: llm,
        );
        percents.add(percent(g.total(w), cardMax(w)));
      } catch (e) {
        error = '$e';
        break;
      }
    }
    final res = SampleResult(
      s,
      percents,
      error ?? (percents.isEmpty ? 'no result' : null),
    );
    results.add(res);
    if (res.error != null) {
      out.writeln(clean('${s.id.padLeft(8)}  ERROR: ${res.error}'));
      continue;
    }
    final ourPass = passes(s.level, res.mean);
    out.writeln(
      _row([
        s.id,
        _pct(s.officialPercent),
        _pct(res.mean),
        '${res.delta >= 0 ? '+' : ''}${_pct(res.delta)}',
        res.passAgrees ? 'agree' : 'DIFFER',
        a.runs > 1 ? _pct(res.spread) : '-',
        res.ok ? 'ok' : 'FAIL',
      ]),
    );
    if (!res.passAgrees) {
      out.writeln(
        '          official ${s.officialPass ? 'pass' : 'fail'}, '
        'ours ${ourPass ? 'pass' : 'fail'}',
      );
    }
  }
  final bad = results.where((r) => !r.ok).length;
  out.writeln(
    bad == 0
        ? 'PASS: every sample within ${maxDeltaPoints.toStringAsFixed(0)} '
              'points and pass/fail agrees'
        : 'FAIL: $bad of ${results.length} samples outside '
              '${maxDeltaPoints.toStringAsFixed(0)} points, pass/fail '
              'disagreeing or errored',
  );
  return bad == 0 ? 0 : 1;
}

Future<void> main(List<String> args) async {
  exit(await run(args, env: Platform.environment, out: stdout, err: stderr));
}
