import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pl_test_prep/speech/oral_worker.dart';

// Counts constructions inside the worker isolate.
int _created = 0;

class _Fake implements SpeechEngines {
  _Fake() : serial = ++_created;
  final int serial;

  @override
  Uint8List tts(String text) => Uint8List.fromList([serial, text.length]);

  @override
  String stt(String wavPath) => '$serial:$wavPath';

  @override
  void dispose() {}
}

SpeechEngines _factory(Object? arg) => _Fake();

void main() {
  test('one engine set serves every request of a session', () async {
    final w = await OralSpeechWorker.start(_factory, null);
    addTearDown(w.dispose);
    expect(await w.tts('abc'), [1, 3]);
    expect(await w.stt('x.wav'), '1:x.wav');
    expect(await w.tts('ab'), [1, 2]);
    expect(await w.stt('y.wav'), '1:y.wav');
    // The main isolate never built an engine itself.
    expect(_created, 0);
  });

  test('a new session starts a new worker', () async {
    final a = await OralSpeechWorker.start(_factory, null);
    expect(await a.stt('1'), '1:1');
    a.dispose();
    final b = await OralSpeechWorker.start(_factory, null);
    addTearDown(b.dispose);
    expect(await b.stt('2'), '1:2'); // its own isolate counts from 1
  });
}
