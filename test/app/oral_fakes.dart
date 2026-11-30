import 'dart:io';

import 'package:pl_test_prep/app/oral_runner.dart';

/// Sound without devices: records one byte per recording, "transcribes" it.
class FakeOralAudio implements OralAudio {
  final said = <String>[];
  int recorded = 0;
  bool failTranscribe = false;

  @override
  Future<void> close() async {}

  @override
  Future<void> say(String text) async => said.add(text);

  @override
  Future<bool> record(String path) async {
    await File(path).parent.create(recursive: true);
    await File(path).writeAsBytes([recorded++]);
    return true;
  }

  @override
  Future<void> stopRecording() async {}

  @override
  Future<void> play(String path) async {}

  @override
  Future<String> transcribe(File wav) async {
    if (failTranscribe) throw StateError('stt down');
    return 'odpowiedź ${wav.readAsBytesSync().first}';
  }
}

