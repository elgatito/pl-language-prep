// Real-API self-check: a few tiny requests per feature, so a developer with
// their own keys can see what works. See docs/DEVELOPMENT.md.
//   ANTHROPIC_API_KEY=... OPENAI_API_KEY=... dart run tool/smoke_api.dart
//     [--provider claude|openai] [--model X] [--only name,name]
//     [--openai-models tts=..,stt=..,image=..,audio=..]
// Keys come from the environment only and are scrubbed from all output.

import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:image/image.dart' as img;
import 'package:pl_test_prep/ai/connection.dart';
import 'package:pl_test_prep/ai/examiner.dart';
import 'package:pl_test_prep/ai/generation.dart';
import 'package:pl_test_prep/ai/images.dart';
import 'package:pl_test_prep/ai/llm.dart';
import 'package:pl_test_prep/ai/transcription.dart';
import 'package:pl_test_prep/ai/writing_grading.dart';
import 'package:pl_test_prep/app/model_settings.dart';
import 'package:pl_test_prep/exam/listening_content.dart';
import 'package:pl_test_prep/exam/oral_content.dart';
import 'package:pl_test_prep/exam/spec.dart';
import 'package:pl_test_prep/exam/writing_content.dart';
import 'package:pl_test_prep/speech/listening_audio.dart';
import 'package:pl_test_prep/speech/openai_stt.dart';
import 'package:pl_test_prep/speech/openai_tts.dart';

const checkNames = [
  'connection',
  'json',
  'tts',
  'stt',
  'pronunciation-probe',
  'examiner',
  'grading',
  'vision',
  'module',
  'image',
];

const _defaultAudioModel = 'gpt-audio-1.5';
final _usage =
    'Usage: dart run tool/smoke_api.dart [--provider claude|openai] '
    '[--model X] [--only name,name] '
    '[--openai-models tts=..,stt=..,image=..,audio=..]\n'
    'Checks: ${checkNames.join(', ')}\n'
    '--model is required with --provider openai; image runs only via '
    '--only image.';

enum Status { pass, fail, skip }

typedef Outcome = (Status, String);

class SmokeArgs {
  SmokeArgs(this.provider, this.model, this.only, this.openAiModels);
  final String provider;
  final String? model;
  final Set<String> only;
  final Map<String, String> openAiModels;
}

/// Throws [FormatException] (message = what is wrong) on bad input.
SmokeArgs parseArgs(List<String> args) {
  final a = <String, String>{};
  for (var i = 0; i < args.length; i += 2) {
    final k = args[i];
    if (!k.startsWith('--') ||
        !{
          'provider',
          'model',
          'only',
          'openai-models',
        }.contains(k.substring(2)) ||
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
  final only = {
    for (final n in (a['only'] ?? '').split(','))
      if (n.isNotEmpty) n,
  };
  for (final n in only) {
    if (!checkNames.contains(n)) throw FormatException('unknown check: $n');
  }
  final models = <String, String>{};
  for (final kv in (a['openai-models'] ?? '').split(',')) {
    if (kv.isEmpty) continue;
    final p = kv.split('=');
    if (p.length != 2 ||
        p[1].isEmpty ||
        !{'tts', 'stt', 'image', 'audio'}.contains(p[0])) {
      throw FormatException('bad --openai-models entry: $kv');
    }
    models[p[0]] = p[1];
  }
  return SmokeArgs(provider, a['model'], only, models);
}

Json _scene() => {
  'place': 'park',
  'people': [
    {
      'appearance': 'młoda kobieta',
      'clothing': 'żółta kurtka',
      'emotion': 'radość',
      'relation': 'przyjaciółki',
      'profession': 'studentka',
    },
  ],
  'foreground': 'ławka',
  'background': 'drzewa',
  'leftRight': 'po lewej pies',
  'colours': 'zielony',
  'weather': 'słonecznie',
  'season': 'jesień',
  'timeOfDay': 'popołudnie',
  'mood': 'spokojny',
  'actions': ['siedzi na ławce'],
  'before': 'spacer',
  'after': 'kawa',
  'description': 'Kobieta siedzi w parku.',
};

/// Black text on white; the built-in bitmap font has no Polish letters, so
/// the words are ASCII.
Uint8List _pagePng() {
  final im = img.Image(width: 520, height: 110);
  img.fill(im, color: img.ColorRgb8(255, 255, 255));
  img.drawString(
    im,
    'Ala ma kota',
    font: img.arial48,
    x: 20,
    y: 25,
    color: img.ColorRgb8(0, 0, 0),
  );
  return img.encodePng(im);
}

String _clip(String s, [int n = 80]) {
  final t = s.replaceAll(RegExp(r'\s+'), ' ').trim();
  return t.length <= n ? t : '${t.substring(0, n)}...';
}

/// Runs the checks; returns the exit code (0 ok, 1 a check failed, 64 usage).
Future<int> run(
  List<String> args, {
  required Map<String, String> env,
  required StringSink out,
  required StringSink err,
  http.Client? client,
}) async {
  final SmokeArgs a;
  try {
    a = parseArgs(args);
  } on FormatException catch (e) {
    err.writeln('${e.message}\n$_usage');
    return 64;
  }
  final claudeKey = env['ANTHROPIC_API_KEY'] ?? '';
  final openAiKey = env['OPENAI_API_KEY'] ?? '';
  final keys = [claudeKey, openAiKey].where((k) => k.isNotEmpty).toList();
  // The one place output leaves; no key can pass it.
  String clean(String s) {
    for (final k in keys) {
      s = s.replaceAll(k, '[key]');
    }
    return s;
  }

  final provider = a.provider;
  final llmKey = provider == 'claude' ? claudeKey : openAiKey;
  final llmEnv = provider == 'claude' ? 'ANTHROPIC_API_KEY' : 'OPENAI_API_KEY';
  final model = a.model ?? 'claude-sonnet-5-5';
  final ttsModel = a.openAiModels['tts'] ?? defaultTtsModel;
  final sttModel = a.openAiModels['stt'] ?? defaultSttModel;
  final imageModel = a.openAiModels['image'] ?? defaultImageModel;
  final audioModel = a.openAiModels['audio'] ?? _defaultAudioModel;
  final hc = client ?? http.Client();
  Future<void> noWait(Duration _) async {}

  // Fits LlmCall and VisionCall; shares the client and skips retry sleeps.
  Future<Json> llm({
    required String provider,
    required String apiKey,
    required String model,
    required String system,
    required String prompt,
    required String schemaName,
    required Json schema,
    String effort = 'medium',
    List<Attachment> attachments = const [],
  }) => generateJson(
    provider: provider,
    apiKey: apiKey,
    model: model,
    system: system,
    prompt: prompt,
    schemaName: schemaName,
    schema: schema,
    effort: effort,
    attachments: attachments,
    client: hc,
    delay: noWait,
  );

  final tmp = Directory.systemTemp.createTempSync('smoke_api');
  // One TTS WAV shared by tts, stt and the probe (also under --only stt).
  Future<File>? wavFuture;
  Future<File> wav() => wavFuture ??= () async {
    final f = File('${tmp.path}/tts.wav');
    await openAiRenderer(apiKey: openAiKey, model: ttsModel, client: hc)([
      RenderJob([
        Segment(speaker: 'a', gender: 'f', text: 'Dzień dobry, jak się masz?'),
      ], f.path),
    ]);
    return f;
  }();

  Future<ExamSpec> b1() async => ExamSpec.fromJson(
    jsonDecode(File('assets/specs/b1.json').readAsStringSync()) as Json,
  );

  final checks = <String, (String? needsKey, Future<Outcome> Function())>{
    'connection': (
      null,
      () async {
        final parts = <String>[];
        var ok = true;
        for (final (p, k) in [('claude', claudeKey), ('openai', openAiKey)]) {
          if (k.isEmpty) continue;
          try {
            final n = (await listModels(p, k, client: hc)).length;
            parts.add('$p: $n models');
          } catch (e) {
            ok = false;
            parts.add('$p: $e');
          }
        }
        return (ok ? Status.pass : Status.fail, parts.join('; '));
      },
    ),
    'json': (
      llmEnv,
      () async {
        final r = await llm(
          provider: provider,
          apiKey: llmKey,
          model: model,
          system: 'Answer with JSON only.',
          prompt: 'Return {"ok": true}.',
          schemaName: 'smoke',
          schema: {
            'type': 'object',
            'additionalProperties': false,
            'required': ['ok'],
            'properties': {
              'ok': {'type': 'boolean'},
            },
          },
          effort: 'low',
        );
        return r['ok'] is bool
            ? (Status.pass, 'ok=${r['ok']} ($provider $model)')
            : (Status.fail, 'unexpected reply: ${_clip('$r')}');
      },
    ),
    'tts': (
      'OPENAI_API_KEY',
      () async {
        final bytes = await (await wav()).readAsBytes();
        final c = decodeWav(bytes);
        final secs = (c.duration.inMilliseconds / 1000).toStringAsFixed(2);
        return (
          Status.pass,
          '${bytes.length} bytes, ${secs}s, ${c.rate} Hz ($ttsModel)',
        );
      },
    ),
    'stt': (
      'OPENAI_API_KEY',
      () async {
        final t = await openAiTranscribe(
          apiKey: openAiKey,
          wav: await wav(),
          model: sttModel,
          client: hc,
        );
        return (
          t.isEmpty ? Status.fail : Status.pass,
          '"${_clip(t)}" (said: Dzien dobry, jak sie masz?; $sttModel)',
        );
      },
    ),
    'pronunciation-probe': (
      'OPENAI_API_KEY',
      () async {
        final b64 = base64Encode(await (await wav()).readAsBytes());
        final res = await hc
            .post(
              Uri.parse('https://api.openai.com/v1/chat/completions'),
              headers: {
                'Authorization': 'Bearer $openAiKey',
                'Content-Type': 'application/json',
              },
              body: jsonEncode({
                'model': audioModel,
                'modalities': ['text'],
                'messages': [
                  {
                    'role': 'user',
                    'content': [
                      {
                        'type': 'text',
                        'text':
                            'Write what was said in this audio, nothing else.',
                      },
                      {
                        'type': 'input_audio',
                        'input_audio': {'data': b64, 'format': 'wav'},
                      },
                    ],
                  },
                ],
              }),
            )
            .timeout(const Duration(minutes: 2));
        String? text;
        String? error;
        try {
          final j = jsonDecode(utf8.decode(res.bodyBytes)) as Map;
          error = (j['error'] as Map?)?['message'] as String?;
          final msg =
              ((j['choices'] as List?)?.first as Map?)?['message'] as Map?;
          final c = msg?['content'];
          if (c is String && c.trim().isNotEmpty) text = c.trim();
        } catch (_) {}
        final code = res.statusCode;
        final head =
            'model $audioModel, HTTP $code, '
            '${error == null ? 'no error' : 'error: ${_clip(error, 300)}'}, '
            'text answer: ${text == null ? 'no' : 'yes ("${_clip(text)}")'}';
        String verdict(String s) =>
            '$head\n  text-only output with audio input: $s';
        if (code == 200 && text != null) {
          return (Status.pass, verdict('SUPPORTED'));
        }
        // A rejected request answers the question; auth, quota, outages do not.
        if (code == 200 || code == 400 || code == 404) {
          return (
            Status.pass,
            verdict(
              'NOT SUPPORTED (${error ?? 'HTTP $code, no text in reply'})',
            ),
          );
        }
        return (Status.fail, '$head\n  inconclusive: HTTP $code');
      },
    ),
    'examiner': (
      llmEnv,
      () async {
        final reply = await examinerTurn(
          spec: await b1(),
          test: OralTest(
            warmup: ['Jak masz na imię?', 'Skąd jesteś?'],
            sets: [
              OralSet.fromJson({
                'topic': 'x',
                'photo': {
                  'instruction': 'Opisz zdjęcie.',
                  'sceneSpec': _scene(),
                },
                'monologue': {
                  'instruction': 'Opowiedz o hobby.',
                  'variant': 'topic',
                  'points': [],
                },
                'dialogue': {
                  'situation': 'Dzwonisz do szkoły.',
                  'candidateRole': 'klient',
                  'examinerRole': 'sekretarka',
                  'register': 'formal',
                  'goals': ['zapytać o cenę'],
                },
              }),
            ],
          ),
          setIndex: 0,
          phase: OralPhase.warmup,
          turns: [],
          secondsLeft: 120,
          provider: provider,
          apiKey: llmKey,
          model: model,
          generate:
              ({
                required provider,
                required apiKey,
                required model,
                required system,
                required messages,
              }) => generateText(
                provider: provider,
                apiKey: apiKey,
                model: model,
                system: system,
                messages: messages,
                maxTokens: 300,
                client: hc,
                delay: noWait,
              ),
        );
        return (
          reply.isEmpty ? Status.fail : Status.pass,
          '"${_clip(reply, 200)}"',
        );
      },
    ),
    'grading': (
      llmEnv,
      () async {
        final spec = await b1();
        final w = spec.written.writing!;
        final g = await gradeWriting(
          spec: spec,
          set: WritingSet(
            a: WritingTaskContent(
              instruction: 'Napisz zaproszenie na urodziny. (25-50 słów)',
              textType: 'zaproszenie',
              targetWords: 40,
            ),
            b: WritingTaskContent(
              instruction: 'Napisz list do kolegi o wakacjach. (150-175 słów)',
              textType: 'list_nieformalny',
              targetWords: 160,
            ),
          ),
          textA:
              'Zapraszam Cię na moje urodziny w sobotę. Będzie tort i muzyka.',
          textB: 'Cześć Marek! W lipcu byłem nad morzem. Pogoda była bardzo ładna.',
          nativeLanguage: 'English',
          provider: provider,
          apiKey: llmKey,
          model: model,
          llm: llm,
        );
        double sum(Iterable<double> v) => v.fold(0.0, (p, q) => p + q);
        final max = 2 * sum(w.rubric.expand((c) => c.sub.values));
        return (
          Status.pass,
          'total ${g.total(w)}/$max (A ${sum(g.a.scores.values)}, '
              'B ${sum(g.b.scores.values)}), ${g.errors.length} errors',
        );
      },
    ),
    'vision': (
      llmEnv,
      () async {
        final r = await transcribePages(
          pages: [Attachment(_pagePng(), 'image/png')],
          provider: provider,
          apiKey: llmKey,
          model: model,
          llm: llm,
        );
        final text = '${r.a} ${r.b}'.toLowerCase();
        return (
          Status.pass,
          'read "${_clip('${r.a} | ${r.b}', 60)}" (drawn: Ala ma kota; '
              '${text.contains('kota') ? 'match' : 'NO match'})',
        );
      },
    ),
    'module': (
      llmEnv,
      () async {
        final r = await generateModule(
          spec: await b1(),
          moduleId: 'grammar',
          provider: provider,
          apiKey: llmKey,
          model: model,
          avoidTopics: const [],
          random: Random(),
          llm: llm,
        );
        final c = r.content;
        return (
          Status.pass,
          '${c.tasks.length} tasks, '
              '${c.tasks.fold(0, (n, t) => n + t.items.length)} items '
              '(${c.tasks.map((t) => '${t.type}:${t.items.length}').join(', ')}); '
              'topics ${r.topics}',
        );
      },
    ),
    'image': (
      'OPENAI_API_KEY',
      () async {
        final bytes = await generateImage(
          apiKey: openAiKey,
          model: imageModel,
          prompt: 'A red apple on a wooden table. No text.',
          size: '1024x1024',
          client: hc,
          delay: noWait,
        );
        return (Status.pass, '${bytes.length} bytes ($imageModel)');
      },
    ),
  };

  var failed = false;
  try {
    for (final name in checkNames) {
      if (a.only.isNotEmpty && !a.only.contains(name)) continue;
      final (needs, body) = checks[name]!;
      final sw = Stopwatch()..start();
      Outcome o;
      if (name == 'image' && !a.only.contains('image')) {
        o = (Status.skip, 'costs more; run with --only image');
      } else if (name == 'connection' && keys.isEmpty) {
        o = (Status.skip, 'no ANTHROPIC_API_KEY or OPENAI_API_KEY set');
      } else if (needs != null &&
          (needs == 'OPENAI_API_KEY' ? openAiKey : llmKey).isEmpty) {
        o = (Status.skip, '$needs not set');
      } else {
        try {
          o = await body();
        } catch (e) {
          o = (Status.fail, _clip('$e', 400));
        }
      }
      if (o.$1 == Status.fail) failed = true;
      final secs = (sw.elapsedMilliseconds / 1000).toStringAsFixed(1);
      out.writeln(
        clean(
          '${o.$1.name.toUpperCase().padRight(4)}  ${name.padRight(20)} '
          '${secs.padLeft(5)}s  ${o.$2}',
        ),
      );
    }
  } finally {
    if (client == null) hc.close();
    tmp.deleteSync(recursive: true);
  }
  return failed ? 1 : 0;
}

Future<void> main(List<String> args) async {
  exit(await run(args, env: Platform.environment, out: stdout, err: stderr));
}
