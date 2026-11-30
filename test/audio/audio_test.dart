import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:pl_test_prep/audio/audio.dart';
import 'package:pl_test_prep/storage/app_settings.dart';
import 'package:pl_test_prep/storage/profile_store.dart';
import 'package:pl_test_prep/storage/providers.dart';

class _Backend implements AudioBackend {
  _Backend(this.ins, this.outs, {this.canChooseOutput = true});
  List<AudioDevice> ins, outs;
  @override
  final bool canChooseOutput;
  @override
  Future<List<AudioDevice>> inputs() async => ins;
  @override
  Future<List<AudioDevice>> outputs() async => outs;
}

const _usb = AudioDevice('usb', 'USB mic');
const _spk = AudioDevice('3', 'Headset');

void main() {
  late Directory root;
  setUp(() => root = Directory.systemTemp.createTempSync('audio'));

  ProviderContainer container(_Backend b) {
    final c = ProviderContainer(
      overrides: [
        profileStoreProvider.overrideWithValue(
          ProfileStore(root, const FlutterSecureStorage()),
        ),
        audioBackendProvider.overrideWithValue(b),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  test('settings file round trip', () {
    final f = AppSettingsFile(root);
    expect(f.load().input, isNull);
    f.save(const AppSettings(input: _usb, output: _spk));
    final s = AppSettingsFile(root).load();
    expect((s.input!.id, s.input!.label), ('usb', 'USB mic'));
    expect(s.output, _spk);
    f.save(const AppSettings());
    expect(f.load().output, isNull);
  });

  test('corrupted or odd settings file gives defaults', () {
    final file = File(p.join(root.path, 'settings.json'));
    for (final bad in [
      '{not json',
      '[1,2]',
      '{"input": 5, "output": {"id": 3}}',
    ]) {
      file.writeAsStringSync(bad);
      final s = AppSettingsFile(root).load();
      expect((s.input, s.output), (null, null));
    }
  });

  test('resolveDevice: present used, missing falls back and flags', () {
    expect(resolveDevice(null, [_usb]), (device: null, missing: false));
    expect(resolveDevice(_usb, [_spk, _usb]), (device: _usb, missing: false));
    expect(resolveDevice(_usb, [_spk]), (device: null, missing: true));
  });

  test('route: record config uses the saved microphone', () async {
    final c = container(_Backend([_usb], []));
    expect((await c.read(audioRouteProvider).recordConfig()).device, isNull);
    c.read(audioSettingsProvider.notifier).setInput(_usb);
    final cfg = await c.read(audioRouteProvider).recordConfig();
    expect(cfg.device!.id, 'usb');
    expect(cfg.sampleRate, 16000);
    expect(c.read(audioNoticeProvider), isNull);
  });

  test('route: missing device falls back and notifies once', () async {
    final b = _Backend([_usb], [_spk]);
    final c = container(b);
    c.read(audioSettingsProvider.notifier)
      ..setInput(_usb)
      ..setOutput(_spk);
    b
      ..ins = []
      ..outs = [];
    final route = c.read(audioRouteProvider);
    expect((await route.recordConfig()).device, isNull);
    expect(c.read(audioNoticeProvider), 'USB mic');
    c.read(audioNoticeProvider.notifier).clear();
    await route.recordConfig(); // same device again: no second notice
    expect(c.read(audioNoticeProvider), isNull);
    expect(await route.output(), isNull);
    expect(c.read(audioNoticeProvider), 'Headset');
    // The saved choice survives, so re-plugging brings it back.
    expect(c.read(audioSettingsProvider).input, _usb);
  });

  test(
    'route: output ignored where it cannot be chosen; choice persists',
    () async {
      final c = container(_Backend([], [_spk], canChooseOutput: false));
      c.read(audioSettingsProvider.notifier).setOutput(_spk);
      expect(await c.read(audioRouteProvider).output(), isNull);
      expect(AppSettingsFile(root).load().output, _spk);
      final c2 = container(_Backend([], [_spk]));
      expect(await c2.read(audioRouteProvider).output(), _spk);
    },
  );
}
