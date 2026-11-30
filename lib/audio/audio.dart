import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_soloud/flutter_soloud.dart';
import 'package:record/record.dart';

import '../storage/app_settings.dart';
import '../storage/providers.dart';

/// What the platform can enumerate; a fake in tests.
abstract class AudioBackend {
  /// False where the output device cannot be chosen (Android).
  bool get canChooseOutput;
  Future<List<AudioDevice>> inputs();
  Future<List<AudioDevice>> outputs();
}

class PlatformAudioBackend implements AudioBackend {
  // flutter_soloud: only desktop can select among several outputs.
  @override
  bool get canChooseOutput => Platform.isWindows || Platform.isLinux;

  @override
  Future<List<AudioDevice>> inputs() async {
    final r = AudioRecorder();
    try {
      return [
        for (final d in await r.listInputDevices()) AudioDevice(d.id, d.label),
      ];
    } catch (_) {
      return []; // e.g. no pactl on Linux: the control stays hidden
    } finally {
      await r.dispose();
    }
  }

  @override
  Future<List<AudioDevice>> outputs() async => canChooseOutput
      ? [
          for (final d in SoLoud.instance.listPlaybackDevices())
            AudioDevice('${d.id}', d.name),
        ]
      : [];
}

final audioBackendProvider = Provider<AudioBackend>(
  (ref) => PlatformAudioBackend(),
);

final appSettingsFileProvider = Provider(
  (ref) => AppSettingsFile(ref.read(profileStoreProvider).root),
);

class AudioSettingsNotifier extends Notifier<AppSettings> {
  @override
  AppSettings build() => ref.read(appSettingsFileProvider).load();

  void setInput(AudioDevice? d) =>
      _set(AppSettings(input: d, output: state.output));
  void setOutput(AudioDevice? d) =>
      _set(AppSettings(input: state.input, output: d));

  void _set(AppSettings s) {
    ref.read(appSettingsFileProvider).save(s);
    state = s;
  }
}

final audioSettingsProvider =
    NotifierProvider<AudioSettingsNotifier, AppSettings>(
      AudioSettingsNotifier.new,
    );

/// Saved device if still reported, else null (= system default) and [missing].
({AudioDevice? device, bool missing}) resolveDevice(
  AudioDevice? saved,
  List<AudioDevice> available,
) {
  if (saved == null) return (device: null, missing: false);
  final hit = available.where((d) => d == saved);
  return hit.isEmpty
      ? (device: null, missing: true)
      : (device: hit.first, missing: false);
}

/// Labels of vanished devices waiting for the one-time notice.
class AudioNoticeNotifier extends Notifier<String?> {
  @override
  String? build() => null;
  void show(String label) => state = label;
  void clear() => state = null;
}

final audioNoticeProvider = NotifierProvider<AudioNoticeNotifier, String?>(
  AudioNoticeNotifier.new,
);

/// The one place that answers "which microphone / speaker now?".
class AudioRoute {
  AudioRoute(this._ref);
  final Ref _ref;
  final _noticed = <String>{};

  Future<AudioDevice?> _resolve(
    AudioDevice? saved,
    Future<List<AudioDevice>> Function() list,
  ) async {
    if (saved == null) return null;
    final r = resolveDevice(saved, await list());
    if (r.missing && _noticed.add(saved.id)) {
      _ref.read(audioNoticeProvider.notifier).show(saved.label);
    }
    return r.device;
  }

  Future<AudioDevice?> output() {
    final b = _ref.read(audioBackendProvider);
    return b.canChooseOutput
        ? _resolve(_ref.read(audioSettingsProvider).output, b.outputs)
        : Future.value(null);
  }

  /// Speech recording settings (16 kHz mono WAV) on the chosen microphone.
  Future<RecordConfig> recordConfig() async {
    final b = _ref.read(audioBackendProvider);
    final d = await _resolve(_ref.read(audioSettingsProvider).input, b.inputs);
    return RecordConfig(
      encoder: AudioEncoder.wav,
      sampleRate: 16000,
      numChannels: 1,
      device: d == null ? null : InputDevice(id: d.id, label: d.label),
    );
  }
}

final audioRouteProvider = Provider((ref) => AudioRoute(ref));

/// The only player: one SoLoud engine, one voice at a time, on the chosen speaker.
class Speaker {
  Speaker(this._ref);
  final Ref _ref;
  static String? _deviceId; // engine state is process-wide
  SoundHandle? _handle;
  int _gen = 0;

  Future<void> _prepare() async {
    final d = await _ref.read(audioRouteProvider).output();
    final solo = SoLoud.instance;
    final dev = d == null
        ? null
        : solo
              .listPlaybackDevices()
              .where((x) => '${x.id}' == d.id)
              .firstOrNull;
    if (!solo.isInitialized) {
      await solo.init(device: dev);
    } else if (_deviceId != d?.id) {
      await solo.changeDevice(newDevice: dev);
    }
    _deviceId = d?.id;
  }

  /// Plays a local WAV from [from]; with [untilDone] returns when it ends.
  Future<void> play(
    String path, {
    Duration from = Duration.zero,
    bool untilDone = false,
  }) async {
    await stop();
    final gen = _gen;
    await _prepare();
    final solo = SoLoud.instance;
    final src = await solo.loadFile(path, autoDispose: true);
    if (gen != _gen) return solo.disposeSource(src); // stopped while loading
    final seek = from > Duration.zero;
    final h = _handle = solo.play(src, paused: seek);
    if (seek) {
      solo.seek(h, from);
      solo.pauseSwitch(h);
    }
    if (untilDone) {
      await src.allInstancesFinished.first.timeout(
        solo.getLength(src) + const Duration(seconds: 2),
        onTimeout: () {},
      );
    }
  }

  Future<void> stop() async {
    _gen++;
    final h = _handle;
    _handle = null;
    if (h == null || !SoLoud.instance.isInitialized) return;
    try {
      await SoLoud.instance.stop(h);
    } catch (_) {} // already ended
  }
}

final speakerProvider = Provider((ref) {
  final s = Speaker(ref);
  ref.onDispose(s.stop);
  return s;
});
