import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:record/record.dart';

import '../audio/audio.dart';
import '../l10n/app_localizations.dart';
import '../speech/listening_audio.dart';
import '../speech/model_download.dart';
import '../speech/models.dart';
import '../speech/offline_speech.dart';
import '../storage/app_settings.dart';
import '../storage/providers.dart';
import 'layout.dart';
import 'model_settings.dart';

/// Settings > Audio: pick microphone and speaker, with a short test of each.
class AudioSection extends ConsumerStatefulWidget {
  const AudioSection({super.key});

  @override
  ConsumerState<AudioSection> createState() => _AudioSectionState();
}

class _AudioSectionState extends ConsumerState<AudioSection> {
  List<AudioDevice> _inputs = [], _outputs = [];
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    final b = ref.read(audioBackendProvider);
    final i = await b.inputs();
    final o = b.canChooseOutput ? await b.outputs() : <AudioDevice>[];
    if (mounted) {
      setState(() {
        _inputs = i;
        _outputs = o;
      });
    }
  }

  Future<void> _run(Future<void> Function() job) async {
    setState(() => _busy = true);
    try {
      await job();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).audioTestFailed)),
        );
      }
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _testMic() => _run(() async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final rec = AudioRecorder();
    final path = p.join(Directory.systemTemp.path, 'mic_test.wav');
    try {
      if (!await rec.hasPermission()) {
        messenger.showSnackBar(SnackBar(content: Text(l10n.micDenied)));
        return;
      }
      await rec.start(
        await ref.read(audioRouteProvider).recordConfig(),
        path: path,
      );
      messenger.showSnackBar(
        SnackBar(
          content: Text(l10n.recordingNow),
          duration: const Duration(seconds: 3),
        ),
      );
      await Future<void>.delayed(const Duration(seconds: 3));
      await rec.stop();
    } finally {
      await rec.dispose();
    }
    await ref.read(speakerProvider).play(path, untilDone: true);
  });

  Future<void> _testSpeaker() => _run(() async {
    final out = File(p.join(Directory.systemTemp.path, 'speaker_test.wav'));
    final models = Directory(
      p.join(ref.read(profileStoreProvider).root.path, 'models'),
    );
    final voice = ref.read(activeProfileProvider).value?.oralVoice;
    if (voice != null && isModelInstalled(models, modelById(voice))) {
      await tts(
        models,
        'Dzień dobry, to jest test głośnika.',
        voice,
        out,
      );
    } else {
      await out.writeAsBytes(encodeWav(_tone()));
    }
    await ref.read(speakerProvider).play(out.path, untilDone: true);
  });

  // No voice installed: two short beeps (440 Hz, then 660 Hz).
  static Clip _tone() {
    const rate = 16000;
    final s = Int16List(rate);
    for (var i = 0; i < s.length; i++) {
      final t = i / rate;
      final on = t < 0.4 || (t > 0.5 && t < 0.9);
      if (on) s[i] = (8000 * sin(2 * pi * (t < 0.5 ? 440 : 660) * t)).round();
    }
    return Clip(s, rate);
  }

  Widget _dropdown({
    required String label,
    required List<AudioDevice> devices,
    required AudioDevice? saved,
    required void Function(AudioDevice?) onChanged,
  }) {
    final l10n = AppLocalizations.of(context);
    return DropdownButtonFormField<String?>(
      isExpanded: true,
      decoration: InputDecoration(labelText: label),
      // A saved but unplugged device shows as the default it falls back to.
      initialValue: devices.any((d) => d == saved) ? saved!.id : null,
      key: ValueKey('$label${devices.length}${saved?.id}'),
      onTap: _refresh,
      items: [
        DropdownMenuItem(value: null, child: Text(l10n.systemDefault)),
        for (final d in devices)
          DropdownMenuItem(
            value: d.id,
            child: Text(d.label, overflow: TextOverflow.ellipsis),
          ),
      ],
      onChanged: (id) =>
          onChanged(id == null ? null : devices.firstWhere((d) => d.id == id)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final s = ref.watch(audioSettingsProvider);
    final n = ref.read(audioSettingsProvider.notifier);
    return SectionCard(
      title: l10n.sectionAudio,
      children: [
        if (_inputs.isNotEmpty)
          _dropdown(
            label: l10n.microphone,
            devices: _inputs,
            saved: s.input,
            onChanged: n.setInput,
          ),
        if (_outputs.isNotEmpty)
          _dropdown(
            label: l10n.speakerDevice,
            devices: _outputs,
            saved: s.output,
            onChanged: n.setOutput,
          ),
        Wrap(
          spacing: 12,
          runSpacing: 8,
          children: [
            OutlinedButton.icon(
              icon: const Icon(Icons.mic_none),
              onPressed: _busy ? null : _testMic,
              label: Text(l10n.testMicrophone),
            ),
            OutlinedButton.icon(
              icon: const Icon(Icons.volume_up_outlined),
              onPressed: _busy ? null : _testSpeaker,
              label: Text(l10n.testSpeaker),
            ),
          ],
        ),
      ],
    );
  }
}
