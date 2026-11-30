import 'dart:async';
import 'dart:io';
import 'dart:isolate';

import 'package:archive/archive_io.dart';
import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;

import 'models.dart';

class ModelDownloadException implements Exception {
  const ModelDownloadException(this.message);
  final String message;

  @override
  String toString() => 'ModelDownloadException($message)';
}

bool isModelInstalled(Directory modelsDir, SpeechModel m) =>
    Directory(p.join(modelsDir.path, m.id)).existsSync();

/// Downloads [m] into `<modelsDir>/<id>/`. [onProgress] gets 0..1 while the
/// archive downloads. Resumes a leftover `.part` file.
Future<void> downloadModel(
  Directory modelsDir,
  SpeechModel m, {
  http.Client? client,
  void Function(double)? onProgress,
}) async {
  final c = client ?? http.Client();
  try {
    modelsDir.createSync(recursive: true);
    final archive = File(p.join(modelsDir.path, '${m.id}.tar.bz2'));
    final part = File('${archive.path}.part');
    var have = part.existsSync() ? part.lengthSync() : 0;

    final req = http.Request('GET', Uri.parse(m.url));
    if (have > 0) req.headers['Range'] = 'bytes=$have-';
    final res = await c.send(req);
    if (res.statusCode != 200 && res.statusCode != 206) {
      throw ModelDownloadException('HTTP ${res.statusCode}');
    }
    // A 200 to a Range request means the server ignored it: start over.
    final resumed = res.statusCode == 206;
    if (!resumed) have = 0;
    final sink = part.openWrite(
      mode: resumed ? FileMode.append : FileMode.write,
    );
    try {
      await for (final chunk in res.stream) {
        sink.add(chunk);
        have += chunk.length;
        onProgress?.call((have / m.size).clamp(0, 1));
      }
    } finally {
      await sink.close();
    }

    if (part.lengthSync() != m.size ||
        (await sha256.bind(part.openRead()).first).toString() != m.sha256) {
      part.deleteSync();
      throw const ModelDownloadException('checksum mismatch');
    }
    part.renameSync(archive.path);
    try {
      await _extract(archive, Directory(p.join(modelsDir.path, m.id)), m.keep);
    } finally {
      archive.deleteSync();
    }
  } finally {
    if (client == null) c.close();
  }
}

/// Streams a tar.bz2 to disk (the Whisper archives are ~1 GB unpacked, so no
/// in-memory decode), dropping its single top-level folder, into [dest].
Future<void> _extract(File archive, Directory dest, List<String>? keep) =>
    Isolate.run(() {
      final tmp = Directory('${dest.path}.tmp');
      if (tmp.existsSync()) tmp.deleteSync(recursive: true);
      tmp.createSync(recursive: true);
      final input = InputFileStream(archive.path);
      try {
        TarDecoder().decodeStream(
          BZip2Decoder().decodeLazy(input, verify: true),
          verify: true,
          keepEntries: false,
          callback: (e) {
            final parts = p.posix.split(e.name).where((s) => s != '.').toList();
            if (p.posix.isAbsolute(e.name) ||
                p.windows.isAbsolute(e.name) ||
                parts.contains('..')) {
              throw ModelDownloadException('unsafe path ${e.name}');
            }
            final rel = p.joinAll(parts.skip(1));
            if (rel.isEmpty) return;
            if (keep != null && (e.isDirectory || !keep.any(rel.endsWith))) {
              return;
            }
            final out = p.join(tmp.path, rel);
            if (e.isDirectory) {
              Directory(out).createSync(recursive: true);
            } else if (e.isFile) {
              Directory(p.dirname(out)).createSync(recursive: true);
              final o = OutputFileStream(out);
              e.writeContent(o);
              o.closeSync();
            }
          },
        );
        if (dest.existsSync()) dest.deleteSync(recursive: true);
        tmp.renameSync(dest.path);
      } finally {
        input.closeSync();
        if (tmp.existsSync()) tmp.deleteSync(recursive: true);
      }
    });
