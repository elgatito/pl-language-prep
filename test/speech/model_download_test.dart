import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:pl_test_prep/speech/model_download.dart';
import 'package:pl_test_prep/speech/models.dart';

List<int> _tarBz2(Map<String, String> files) {
  final a = Archive();
  for (final e in files.entries) {
    a.add(ArchiveFile.bytes(e.key, utf8.encode(e.value)));
  }
  return BZip2Encoder().encode(TarEncoder().encode(a));
}

void main() {
  late Directory dir;
  late HttpServer server;
  late List<int> body;
  var honorRange = true;

  SpeechModel model({String? sha, List<String>? keep}) => SpeechModel(
    id: 'm',
    kind: ModelKind.tts,
    label: 'm',
    url: 'http://localhost:${server.port}/m.tar.bz2',
    sha256: sha ?? sha256.convert(body).toString(),
    size: body.length,
    license: 'CC0',
    keep: keep,
  );

  setUp(() async {
    dir = Directory.systemTemp.createTempSync('dl');
    honorRange = true;
    body = _tarBz2({'m/a.txt': 'hello', 'm/sub/b.txt': 'world' * 5000});
    server = await HttpServer.bind('localhost', 0);
    server.listen((req) {
      final range = req.headers.value('range');
      if (range != null && honorRange) {
        final from = int.parse(RegExp(r'bytes=(\d+)-').firstMatch(range)![1]!);
        req.response.statusCode = 206;
        req.response.add(body.sublist(from));
      } else {
        req.response.add(body);
      }
      req.response.close();
    });
  });
  tearDown(() async {
    await server.close(force: true);
    dir.deleteSync(recursive: true);
  });

  void expectInstalled() {
    expect(File(p.join(dir.path, 'm', 'a.txt')).readAsStringSync(), 'hello');
    expect(File(p.join(dir.path, 'm', 'sub', 'b.txt')).existsSync(), isTrue);
    expect(File(p.join(dir.path, 'm.tar.bz2')).existsSync(), isFalse);
    expect(isModelInstalled(dir, model()), isTrue);
  }

  test('full download extracts, strips top folder, reports progress', () async {
    final progress = <double>[];
    await downloadModel(dir, model(), onProgress: progress.add);
    expectInstalled();
    expect(progress.last, 1.0);
  });

  test('keep filter extracts only matching files', () async {
    await downloadModel(dir, model(keep: ['a.txt']));
    expect(
      Directory(p.join(dir.path, 'm'))
          .listSync(recursive: true)
          .map((e) => p.basename(e.path)),
      ['a.txt'],
    );
  });

  test('resumes a partial .part with a Range request', () async {
    File(p.join(dir.path, 'm.tar.bz2.part'))
        .writeAsBytesSync(body.sublist(0, 40));
    await downloadModel(dir, model());
    expectInstalled();
  });

  test('server ignoring Range (200) restarts from zero', () async {
    honorRange = false;
    File(p.join(dir.path, 'm.tar.bz2.part'))
        .writeAsBytesSync(body.sublist(0, 40));
    await downloadModel(dir, model());
    expectInstalled();
  });

  test('hash mismatch deletes the file and throws', () async {
    await expectLater(
      downloadModel(dir, model(sha: '0' * 64)),
      throwsA(isA<ModelDownloadException>()),
    );
    expect(dir.listSync(), isEmpty);
  });

  test('unsafe tar entry is rejected and nothing is installed', () async {
    body = _tarBz2({'m/a.txt': 'x', 'm/../../evil.txt': 'x'});
    await expectLater(
      downloadModel(dir, model()),
      throwsA(isA<ModelDownloadException>()),
    );
    expect(Directory(p.join(dir.path, 'm')).existsSync(), isFalse);
    expect(File(p.join(dir.parent.path, 'evil.txt')).existsSync(), isFalse);
  });
}
