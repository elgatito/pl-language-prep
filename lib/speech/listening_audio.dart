// Renders listening recordings to one WAV each: TTS per segment, a voice per
// speaker, silence between segments. WAV handling is pure Dart (16-bit mono PCM).

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:drift/drift.dart';
import 'package:path/path.dart' as p;
import 'package:sherpa_onnx/sherpa_onnx.dart' as sherpa;

import '../exam/listening_content.dart';
import '../exam/spec.dart';
import '../storage/database.dart';
import 'offline_speech.dart';

class Clip {
  Clip(this.samples, this.rate);
  final Int16List samples;
  final int rate;

  Duration get duration =>
      Duration(microseconds: samples.length * 1000000 ~/ rate);
}

/// A TTS voice; [id] is a model folder (offline) or an OpenAI voice name.
class Voice {
  const Voice(this.id, [this.speed = 1.0]);
  final String id;
  final double speed;
}

/// Voices per gender; the n-th speaker of a gender in one recording takes the
/// n-th entry (wrapping around).
typedef VoicePools = Map<String, List<Voice>>;

// Two Piper voices only, so a second same-gender speaker gets the same voice
// at a different speed.
const offlineVoices = <String, List<Voice>>{
  'f': [
    Voice('vits-piper-pl_PL-gosia-medium-int8'),
    Voice('vits-piper-pl_PL-gosia-medium-int8', 0.9),
  ],
  'm': [
    Voice('vits-piper-pl_PL-darkman-medium-int8'),
    Voice('vits-piper-pl_PL-darkman-medium-int8', 0.9),
  ],
};

Map<String, Voice> assignVoices(List<Segment> segments, VoicePools pools) {
  final out = <String, Voice>{};
  final taken = {'f': 0, 'm': 0};
  for (final s in segments) {
    out.putIfAbsent(s.speaker, () {
      final pool = pools[s.gender]!;
      final n = taken[s.gender]!;
      taken[s.gender] = n + 1;
      return pool[n % pool.length];
    });
  }
  return out;
}

Uint8List encodeWav(Clip c) {
  final n = c.samples.length * 2;
  final b = ByteData(44 + n);
  void tag(int at, String s) {
    for (var i = 0; i < 4; i++) {
      b.setUint8(at + i, s.codeUnitAt(i));
    }
  }

  tag(0, 'RIFF');
  b.setUint32(4, 36 + n, Endian.little);
  tag(8, 'WAVE');
  tag(12, 'fmt ');
  b.setUint32(16, 16, Endian.little);
  b.setUint16(20, 1, Endian.little); // PCM
  b.setUint16(22, 1, Endian.little); // mono
  b.setUint32(24, c.rate, Endian.little);
  b.setUint32(28, c.rate * 2, Endian.little);
  b.setUint16(32, 2, Endian.little);
  b.setUint16(34, 16, Endian.little);
  tag(36, 'data');
  b.setUint32(40, n, Endian.little);
  for (var i = 0; i < c.samples.length; i++) {
    b.setInt16(44 + i * 2, c.samples[i], Endian.little);
  }
  return b.buffer.asUint8List();
}

/// Parses a 16-bit mono PCM WAV; anything else throws.
Clip decodeWav(Uint8List bytes) {
  final b = ByteData.sublistView(bytes);
  String tag(int at) => String.fromCharCodes(bytes.sublist(at, at + 4));
  if (bytes.length < 12 || tag(0) != 'RIFF' || tag(8) != 'WAVE') {
    throw const FormatException('not a WAV file');
  }
  int? rate;
  var at = 12;
  while (at + 8 <= bytes.length) {
    final id = tag(at);
    var size = b.getUint32(at + 4, Endian.little);
    final body = at + 8;
    if (id == 'fmt ') {
      if (b.getUint16(body, Endian.little) != 1 ||
          b.getUint16(body + 2, Endian.little) != 1 ||
          b.getUint16(body + 14, Endian.little) != 16) {
        throw const FormatException('WAV must be 16-bit mono PCM');
      }
      rate = b.getUint32(body + 4, Endian.little);
    } else if (id == 'data') {
      if (rate == null) throw const FormatException('WAV: data before fmt');
      // Streamed WAVs may carry a placeholder size; trust the actual length.
      if (body + size > bytes.length) size = bytes.length - body;
      final out = Int16List(size ~/ 2);
      for (var i = 0; i < out.length; i++) {
        out[i] = b.getInt16(body + i * 2, Endian.little);
      }
      return Clip(out, rate);
    }
    at = body + size + (size.isOdd ? 1 : 0);
  }
  throw const FormatException('WAV has no data chunk');
}

/// [gapsMs] has one entry per clip but the last (silence after clip i).
/// Differing sample rates throw: resampling would silently change the voices.
Clip joinClips(List<Clip> clips, List<int> gapsMs) {
  final rate = clips.first.rate;
  if (clips.any((c) => c.rate != rate)) {
    throw StateError('cannot join clips with different sample rates');
  }
  final parts = <Int16List>[];
  for (var i = 0; i < clips.length; i++) {
    parts.add(clips[i].samples);
    if (i < gapsMs.length) parts.add(Int16List(rate * gapsMs[i] ~/ 1000));
  }
  final out = Int16List(parts.fold(0, (n, s) => n + s.length));
  var at = 0;
  for (final s in parts) {
    out.setRange(at, at += s.length, s);
  }
  return Clip(out, rate);
}

typedef Synth = FutureOr<Clip> Function(String text, Voice voice);

Future<Uint8List> renderRecording(
  List<Segment> segments,
  VoicePools pools,
  Synth synth, {
  int gapMs = 400,
}) async {
  final voices = assignVoices(segments, pools);
  return encodeWav(
    joinClips(
      [for (final s in segments) await synth(s.text, voices[s.speaker]!)],
      [
        for (final s in segments.take(segments.length - 1))
          s.pauseAfterMs > 0 ? s.pauseAfterMs : gapMs,
      ],
    ),
  );
}

class RenderJob {
  RenderJob(this.segments, this.outPath);
  final List<Segment> segments;
  final String outPath;
}

/// Renders every job to its file; one backend batch (offline or OpenAI).
typedef Renderer = Future<void> Function(List<RenderJob> jobs);

Future<void> writeWav(String path, Uint8List wav) async {
  final f = File(path);
  await f.parent.create(recursive: true);
  await f.writeAsBytes(wav);
}

/// Offline voices in one isolate; each engine is loaded once per batch.
Renderer offlineRenderer(Directory modelsDir) => (jobs) {
  final dir = modelsDir.path;
  return Isolate.run(() async {
    sherpa.initBindings();
    final engines = <String, sherpa.OfflineTts>{};
    try {
      Clip synth(String text, Voice v) {
        final e = engines.putIfAbsent(v.id, () => loadTts(dir, v.id));
        final a = e.generate(text: text, speed: v.speed);
        if (a.samples.isEmpty) throw StateError('TTS produced no audio');
        return Clip(
          Int16List.fromList([
            for (final x in a.samples) (x.clamp(-1.0, 1.0) * 32767).round(),
          ]),
          a.sampleRate,
        );
      }

      for (final j in jobs) {
        await writeWav(
          j.outPath,
          await renderRecording(j.segments, offlineVoices, synth),
        );
      }
    } finally {
      for (final e in engines.values) {
        e.free();
      }
    }
  });
};

/// Renders [content]'s recordings under `<mediaDir>/<testId>/listening/` and
/// stores each path (relative to [mediaDir]) in the recording.
Future<void> renderListening(
  ListeningContent content, {
  required Directory mediaDir,
  required String testId,
  required Renderer render,
}) async {
  final todo = <(Recording, String)>[];
  for (var n = 0; n < content.tasks.length; n++) {
    final t = content.tasks[n];
    todo.add((t.recording, 't${n + 1}_main'));
    todo.add((t.example.recording, 't${n + 1}_example'));
    for (var i = 0; i < t.items.length; i++) {
      todo.add((t.items[i].recording, 't${n + 1}_${i + 1}'));
    }
  }
  todo.removeWhere((e) => e.$1.segments.isEmpty);
  String rel(String name) => '$testId/listening/$name.wav';
  await render([
    for (final (r, name) in todo)
      RenderJob(r.segments, p.join(mediaDir.path, rel(name))),
  ]);
  for (final (r, name) in todo) {
    r.path = rel(name);
  }
}

/// Renders the listening module of stored test [testId] and saves the paths
/// into the test's contentJson.
Future<void> renderTestListening(
  ProfileDatabase db,
  String testId, {
  required Directory mediaDir,
  required Renderer render,
}) async {
  final row = await (db.select(
    db.test,
  )..where((t) => t.id.equals(testId))).getSingle();
  final json = jsonDecode(row.contentJson) as Json;
  final m = (json['modules'] as List).cast<Json>().firstWhere(
    (m) => m['id'] == 'listening',
  );
  final content = ListeningContent.fromJson(m);
  await renderListening(
    content,
    mediaDir: mediaDir,
    testId: testId,
    render: render,
  );
  // Field-scoped: re-read inside a transaction and copy only the recording
  // paths, so changes other jobs made meanwhile (image paths) survive.
  await db.transaction(() async {
    final fresh = await (db.select(
      db.test,
    )..where((t) => t.id.equals(testId))).getSingle();
    final out = jsonDecode(fresh.contentJson) as Json;
    final m = (out['modules'] as List).cast<Json>().firstWhere(
      (m) => m['id'] == 'listening',
    );
    final target = ListeningContent.fromJson(m);
    final from = _recordings(content), to = _recordings(target);
    for (var i = 0; i < to.length; i++) {
      to[i].path = from[i].path;
    }
    m['tasks'] = target.toJson()['tasks'];
    await (db.update(db.test)..where((t) => t.id.equals(testId))).write(
      TestCompanion(contentJson: Value(jsonEncode(out))),
    );
  });
}

List<Recording> _recordings(ListeningContent c) => [
  for (final t in c.tasks) ...[
    t.recording,
    t.example.recording,
    for (final i in t.items) i.recording,
  ],
];
