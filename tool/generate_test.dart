// Dev CLI: generates one module and prints it.
//   ANTHROPIC_API_KEY=... dart run tool/generate_test.dart --level B1 --module reading
// OpenAI: --provider openai with OPENAI_API_KEY.

import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:pl_test_prep/ai/generation.dart';
import 'package:pl_test_prep/exam/spec.dart';

Future<void> main(List<String> args) async {
  // Minimal "--name value" parsing; package:args is only transitive.
  final a = {
    'level': 'B1',
    'provider': 'claude',
    for (var i = 0; i + 1 < args.length; i += 2)
      args[i].replaceFirst('--', ''): args[i + 1],
  };
  if (!{'reading', 'grammar'}.contains(a['module']) ||
      !{'claude', 'openai'}.contains(a['provider']) ||
      (a['provider'] == 'openai' && a['model'] == null)) {
    stderr.writeln(
      'Usage: --module reading|grammar [--level B1] '
      '[--provider claude|openai] [--model name]\n(--model is required for openai)',
    );
    exit(64);
  }
  final provider = a['provider']!;
  final key =
      Platform.environment[provider == 'claude'
          ? 'ANTHROPIC_API_KEY'
          : 'OPENAI_API_KEY'];
  if (key == null || key.isEmpty) {
    stderr.writeln('Set the API key in the environment.');
    exit(2);
  }
  final spec = ExamSpec.fromJson(
    jsonDecode(
      File('assets/specs/${a['level']!.toLowerCase()}.json').readAsStringSync(),
    ) as Json,
  );
  final watch = Stopwatch()..start();
  final r = await generateModule(
    spec: spec,
    moduleId: a['module']!,
    provider: provider,
    apiKey: key,
    model: a['model'] ?? 'claude-opus-5-5',
    avoidTopics: const [],
    random: Random(),
  );
  stdout.writeln(
    const JsonEncoder.withIndent('  ').convert(r.content.toJson()),
  );
  stdout.writeln('topics: ${r.topics}');
  stdout.writeln('took ${watch.elapsed.inSeconds}s');
}
