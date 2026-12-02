import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pl_test_prep/speech/live_stt.dart';

class FakeRecognizer implements SystemRecognizer {
  FakeRecognizer(this.script, {this.isAvailable = true});
  final List<String> script; // a transcript, or '!code' for an error
  final bool isAvailable;
  int listens = 0;
  int stops = 0;

  @override
  Future<bool> get available async => isAvailable;

  @override
  Future<String> listen() async {
    await Future<void>.delayed(const Duration(milliseconds: 5));
    if (listens >= script.length) return ''; // silence until stopped
    final next = script[listens++];
    if (!next.startsWith('!')) return next;
    throw PlatformException(code: next.substring(1));
  }

  @override
  Future<void> stop() async => stops++;

  @override
  Future<void> cancel() async {}
}

void main() {
  test(
    'engine selection needs the setting, the platform and the service',
    () async {
      final r = FakeRecognizer(['x']);
      Future<bool> use(bool sel, bool sup, SystemRecognizer rec) =>
          useSystemStt(selected: sel, supported: sup, recognizer: rec);
      expect(await use(true, true, r), isTrue);
      expect(await use(false, true, r), isFalse);
      expect(await use(true, false, r), isFalse);
      expect(
        await use(true, true, FakeRecognizer([], isAvailable: false)),
        isFalse,
      );
    },
  );

  test(
    'a pause ends one utterance: it listens again and joins the pieces',
    () async {
      final r = FakeRecognizer([
        'dzień dobry',
        '!no_match',
        'jak się pan czuje',
      ]);
      final turn = LiveTurn.start(r);
      await Future<void>.delayed(const Duration(milliseconds: 40));
      expect(await turn.stop(), 'dzień dobry jak się pan czuje');
      expect(r.stops, 1);
    },
  );

  test('a non-silence error ends the turn: null, or what was heard', () async {
    expect(await LiveTurn.start(FakeRecognizer(['!network'])).stop(), isNull);
    final r = FakeRecognizer(['część', '!busy']);
    final turn = LiveTurn.start(r);
    await Future<void>.delayed(const Duration(milliseconds: 40));
    expect(await turn.stop(), 'część');
  });

  test('nothing heard is null', () async {
    expect(await LiveTurn.start(FakeRecognizer(['!no_match'])).stop(), isNull);
  });

  test(
    'channel call shape: pl-PL, offline preferred, partials not requested',
    () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      const ch = MethodChannel('test/live_stt');
      final calls = <MethodCall>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(ch, (c) async {
            calls.add(c);
            return switch (c.method) {
              'available' => true,
              'listen' => 'cześć',
              _ => null,
            };
          });
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(ch, null),
      );
      final r = ChannelRecognizer(ch);
      expect(await r.available, isTrue);
      expect(await r.listen(), 'cześć');
      await r.stop();
      await r.cancel();
      expect(calls.map((c) => c.method), [
        'available',
        'listen',
        'stop',
        'cancel',
      ]);
      expect(calls[1].arguments, {'locale': 'pl-PL', 'preferOffline': true});
      expect(liveSttChannel.name, 'pl.prep/live_stt'); // MainActivity.kt's name
    },
  );
}
