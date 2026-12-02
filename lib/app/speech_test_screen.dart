import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

import '../audio/audio.dart';
import '../l10n/app_localizations.dart';
import '../speech/live_stt.dart';
import '../speech/model_download.dart';
import '../speech/models.dart';
import '../speech/offline_speech.dart';
import 'layout.dart';

/// Developer spike screen: downloads models and times TTS / STT / pickers.
class SpeechTestScreen extends ConsumerStatefulWidget {
  const SpeechTestScreen({super.key});

  @override
  ConsumerState<SpeechTestScreen> createState() => _SpeechTestScreenState();
}

class _SpeechTestScreenState extends ConsumerState<SpeechTestScreen> {
  final _recorder = AudioRecorder();
  final _text = TextEditingController(text: 'Dzień dobry, jak się Pan czuje?');
  final _progress = <String, double>{};
  Directory? _models;
  Directory? _tmp;
  String? _voice, _whisper;
  bool _recording = false, _busy = false;
  int? _synthMs, _sttMs, _systemMs;
  LiveTurn? _system; // listening while non-null
  String? _systemText;
  final _recognizer = ChannelRecognizer();
  String? _transcript;
  String? _image;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final support = await getApplicationSupportDirectory();
    final tmp = await getTemporaryDirectory();
    setState(() {
      _models = Directory(p.join(support.path, 'models'));
      _tmp = tmp;
    });
  }

  @override
  void dispose() {
    _system?.cancel();
    _recorder.dispose();
    _text.dispose();
    super.dispose();
  }

  void _toast(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  Future<void> _download(SpeechModel m) async {
    final l10n = AppLocalizations.of(context);
    setState(() => _progress[m.id] = 0);
    try {
      await downloadModel(
        _models!,
        m,
        onProgress: (v) => setState(() => _progress[m.id] = v),
      );
    } catch (e) {
      if (mounted) _toast('${l10n.downloadFailed}: $e');
    }
    if (mounted) setState(() => _progress.remove(m.id));
  }

  Future<void> _speak() async {
    setState(() => _busy = true);
    try {
      final sw = Stopwatch()..start();
      final wav = await tts(
        _models!,
        _text.text,
        _voice!,
        File(p.join(_tmp!.path, 'tts.wav')),
      );
      setState(() => _synthMs = sw.elapsedMilliseconds);
      await ref.read(speakerProvider).play(wav.path);
    } catch (e) {
      if (mounted) _toast('$e');
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _toggleRecord() async {
    final l10n = AppLocalizations.of(context);
    if (!_recording) {
      if (!await _recorder.hasPermission()) return _toast(l10n.micDenied);
      // Whisper wants 16 kHz mono PCM16.
      await _recorder.start(
        await ref.read(audioRouteProvider).recordConfig(),
        path: p.join(_tmp!.path, 'answer.wav'),
      );
      setState(() => _recording = true);
      return;
    }
    final path = await _recorder.stop();
    setState(() {
      _recording = false;
      _busy = true;
    });
    try {
      final sw = Stopwatch()..start();
      final text = await stt(_models!, File(path!), _whisper!);
      setState(() {
        _transcript = text;
        _sttMs = sw.elapsedMilliseconds;
      });
    } catch (e) {
      if (mounted) _toast('$e');
    }
    if (mounted) setState(() => _busy = false);
  }

  // Android's own recognizer; the time runs from "stop" to the transcript,
  // like the Whisper row, so the two engines compare directly.
  Future<void> _toggleSystem() async {
    final l10n = AppLocalizations.of(context);
    final turn = _system;
    if (turn == null) {
      if (!await _recorder.hasPermission()) return _toast(l10n.micDenied);
      setState(() => _system = LiveTurn.start(_recognizer));
      return;
    }
    setState(() {
      _system = null;
      _busy = true;
    });
    final sw = Stopwatch()..start();
    final text = await turn.stop();
    if (!mounted) return;
    setState(() {
      _systemText = text ?? l10n.oralRepeat;
      _systemMs = sw.elapsedMilliseconds;
      _busy = false;
    });
  }

  Future<void> _pickImage() async {
    final f = await FilePicker.pickFile(type: FileType.image);
    if (f?.path != null) setState(() => _image = f!.path);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final models = _models;
    if (models == null) return const Scaffold();
    final installed = [
      for (final m in speechModels)
        if (isModelInstalled(models, m)) m,
    ];
    final voices = installed.where((m) => m.kind == ModelKind.tts);
    final whispers = installed.where((m) => m.kind == ModelKind.stt);
    final muted = Theme.of(context).textTheme.bodySmall
        ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant);
    String mb(int b) => '${(b / 1e6).round()} MB';

    return Scaffold(
      appBar: AppBar(title: Text(l10n.speechTest)),
      body: PageBody(
        children: [
          SectionCard(
            title: l10n.sectionModels,
            children: [
              for (final m in speechModels)
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            m.label,
                            style: Theme.of(context).textTheme.bodyLarge,
                          ),
                          Text('${mb(m.size)} · ${m.license}', style: muted),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    if (_progress.containsKey(m.id))
                      SizedBox(
                        width: 96,
                        child: LinearProgressIndicator(
                          value: _progress[m.id],
                          borderRadius: BorderRadius.circular(4),
                        ),
                      )
                    else if (installed.contains(m))
                      Chip(
                        avatar: const Icon(Icons.check, size: 18),
                        label: Text(l10n.installed),
                        side: BorderSide.none,
                      )
                    else
                      FilledButton.tonal(
                        onPressed: () => _download(m),
                        child: Text(l10n.download),
                      ),
                  ],
                ),
            ],
          ),
          SectionCard(
            title: l10n.textToSpeech,
            children: [
              TextField(
                controller: _text,
                decoration: InputDecoration(labelText: l10n.sampleText),
              ),
              DropdownMenu<String>(
                expandedInsets: EdgeInsets.zero,
                key: ValueKey(voices.length),
                label: Text(l10n.voice),
                initialSelection: voices.any((m) => m.id == _voice)
                    ? _voice
                    : null,
                dropdownMenuEntries: [
                  for (final m in voices)
                    DropdownMenuEntry(value: m.id, label: m.label),
                ],
                onSelected: (v) => setState(() => _voice = v),
              ),
              Row(
                children: [
                  FilledButton.icon(
                    icon: const Icon(Icons.volume_up_outlined),
                    onPressed: _busy || _voice == null ? null : _speak,
                    label: Text(l10n.speak),
                  ),
                  const SizedBox(width: 16),
                  if (_synthMs != null)
                    Flexible(
                      child: Text(l10n.synthTime(_synthMs!), style: muted),
                    ),
                ],
              ),
            ],
          ),
          SectionCard(
            title: l10n.speechToText,
            children: [
              DropdownMenu<String>(
                expandedInsets: EdgeInsets.zero,
                key: ValueKey('w${whispers.length}'),
                label: Text(l10n.whisperModel),
                initialSelection: whispers.any((m) => m.id == _whisper)
                    ? _whisper
                    : null,
                dropdownMenuEntries: [
                  for (final m in whispers)
                    DropdownMenuEntry(value: m.id, label: m.label),
                ],
                onSelected: (v) => setState(() => _whisper = v),
              ),
              Row(
                children: [
                  FilledButton.icon(
                    icon: Icon(_recording ? Icons.stop : Icons.mic_none),
                    onPressed:
                        (_busy || _whisper == null || _system != null) &&
                            !_recording
                        ? null
                        : _toggleRecord,
                    label: Text(_recording ? l10n.stopRecording : l10n.record),
                  ),
                  const SizedBox(width: 16),
                  if (_sttMs != null)
                    Flexible(
                      child: Text(l10n.recognitionTime(_sttMs!), style: muted),
                    ),
                ],
              ),
              if (_transcript != null)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Theme.of(context)
                        .colorScheme
                        .surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: SelectableText(_transcript!),
                ),
            ],
          ),
          if (ref.watch(systemSttSupportedProvider))
            SectionCard(
              title: l10n.systemRecognition,
              children: [
                Row(
                  children: [
                    FilledButton.icon(
                      icon: Icon(_system != null ? Icons.stop : Icons.mic_none),
                      onPressed: _busy || _recording ? null : _toggleSystem,
                      label: Text(
                        _system != null ? l10n.stopRecording : l10n.record,
                      ),
                    ),
                    const SizedBox(width: 16),
                    if (_systemMs != null)
                      Flexible(
                        child: Text(
                          l10n.recognitionTime(_systemMs!),
                          style: muted,
                        ),
                      ),
                  ],
                ),
                if (_systemText != null)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Theme.of(context)
                          .colorScheme
                          .surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: SelectableText(_systemText!),
                  ),
              ],
            ),
          SectionCard(
            title: l10n.sectionImage,
            children: [
              OutlinedButton.icon(
                icon: const Icon(Icons.image_outlined),
                onPressed: _pickImage,
                label: Text(l10n.pickImage),
              ),
              if (_image != null)
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.file(File(_image!), height: 240),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
