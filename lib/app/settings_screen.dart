import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../ai/connection.dart';
import 'audio_section.dart';
import '../l10n/app_localizations.dart';
import '../storage/database.dart';
import '../storage/profile_store.dart';
import '../storage/providers.dart';
import 'languages.dart';
import 'layout.dart';
import 'levels.dart';
import 'model_settings.dart';
import '../speech/models.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  Future<void> _save(WidgetRef ref, ProfileCompanion changes) async {
    final id = ref.read(activeIdProvider).value!;
    final db = await ref.read(profileStoreProvider).open(id);
    await (db.update(db.profile)..where((t) => t.id.equals(id))).write(changes);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final p = ref.watch(activeProfileProvider).value;
    if (p == null) return const Scaffold();
    final hasOpenAi =
        ref.watch(apiKeyProvider((p.id, 'openai'))).value?.isNotEmpty ?? false;
    final exam = p.examDate;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.settingsTitle)),
      body: PageBody(
        children: [
          SectionCard(
            title: l10n.sectionProfile,
            children: [
              TextFormField(
                initialValue: p.name,
                decoration: InputDecoration(labelText: l10n.profileName),
                onChanged: (v) {
                  if (v.trim().isNotEmpty) {
                    _save(ref, ProfileCompanion(name: Value(v.trim())));
                  }
                },
              ),
              DropdownMenu<String>(
                expandedInsets: EdgeInsets.zero,
                label: Text(l10n.nativeLanguage),
                initialSelection: p.nativeLang,
                dropdownMenuEntries: [
                  for (final e in languageNames.entries)
                    DropdownMenuEntry(value: e.key, label: e.value),
                ],
                onSelected: (v) {
                  if (v != null) {
                    _save(ref, ProfileCompanion(nativeLang: Value(v)));
                  }
                },
              ),
              LevelPicker(
                value: p.targetLevel,
                onChanged: (v) =>
                    _save(ref, ProfileCompanion(targetLevel: Value(v))),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.examDate),
                subtitle: Text(
                  exam == null
                      ? l10n.examDateNotSet
                      : MaterialLocalizations.of(context)
                            .formatMediumDate(exam),
                ),
                leading: const Icon(Icons.event_outlined),
                onTap: () async {
                  final now = DateTime.now();
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: exam ?? now,
                    firstDate: DateTime(now.year - 1),
                    lastDate: DateTime(now.year + 5),
                  );
                  if (picked != null) {
                    _save(
                      ref,
                      ProfileCompanion(
                        examDate: Value(
                          DateTime(picked.year, picked.month, picked.day),
                        ),
                      ),
                    );
                  }
                },
                trailing: exam == null
                    ? null
                    : IconButton(
                        tooltip: l10n.clearDate,
                        icon: const Icon(Icons.clear),
                        onPressed: () => _save(
                          ref,
                          const ProfileCompanion(examDate: Value(null)),
                        ),
                      ),
              ),
            ],
          ),
          SectionCard(
            title: l10n.sectionAi,
            children: [
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'claude', label: Text('Claude')),
                  ButtonSegment(value: 'openai', label: Text('OpenAI')),
                ],
                selected: {p.provider},
                onSelectionChanged: (s) => _save(
                  ref,
                  ProfileCompanion(
                    provider: Value(s.first),
                    model: Value(s.first == 'claude' ? 'claude-opus-5-5' : ''),
                  ),
                ),
              ),
              _ModelField(
                model: p.model,
                onChanged: (v) => _save(ref, ProfileCompanion(model: Value(v))),
              ),
              _KeyField(
                profileId: p.id,
                provider: 'claude',
                isActive: p.provider == 'claude',
                onPick: (m) => _save(ref, ProfileCompanion(model: Value(m))),
                label: l10n.claudeApiKey,
              ),
              _KeyField(
                profileId: p.id,
                provider: 'openai',
                isActive: p.provider == 'openai',
                onPick: (m) => _save(ref, ProfileCompanion(model: Value(m))),
                label: l10n.openaiApiKey,
                // Speech and photos need the key; drop them when it is cleared.
                onCleared: () => _save(
                  ref,
                  const ProfileCompanion(
                    speechBackend: Value('offline'),
                    generatePhotos: Value(false),
                  ),
                ),
              ),
            ],
          ),
          const AudioSection(),
          SectionCard(
            title: l10n.sectionSpeech,
            children: [
              Text(
                l10n.speechBackend,
                style: Theme.of(context).textTheme.labelLarge,
              ),
              SegmentedButton<String>(
                segments: [
                  ButtonSegment(
                    value: 'offline',
                    label: Text(l10n.speechOffline),
                  ),
                  ButtonSegment(
                    value: 'openai',
                    label: const Text('OpenAI'),
                    enabled: hasOpenAi,
                  ),
                ],
                selected: {p.speechBackend},
                onSelectionChanged: (s) =>
                    _save(ref, ProfileCompanion(speechBackend: Value(s.first))),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.generatePhotos),
                subtitle: hasOpenAi ? null : Text(l10n.needsOpenAiKey),
                value: p.generatePhotos,
                onChanged: hasOpenAi
                    ? (v) =>
                          _save(ref, ProfileCompanion(generatePhotos: Value(v)))
                    : null,
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.graphic_eq),
                title: Text(l10n.speechTest),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push('/speech-test'),
              ),
            ],
          ),
          _Advanced(p, (c) => _save(ref, c)),
          ListTile(
            leading: const Icon(Icons.info_outline),
            title: Text(l10n.aboutTitle),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/about'),
          ),
        ],
      ),
    );
  }
}

class _KeyField extends ConsumerStatefulWidget {
  const _KeyField({
    required this.profileId,
    required this.provider,
    required this.label,
    required this.isActive,
    required this.onPick,
    this.onCleared,
  });

  final String profileId, provider, label;
  final bool isActive;
  final void Function(String model) onPick;
  final VoidCallback? onCleared;

  @override
  ConsumerState<_KeyField> createState() => _KeyFieldState();
}

class _KeyFieldState extends ConsumerState<_KeyField> {
  bool _hidden = true;
  bool _testing = false;

  Future<void> _test(String key) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _testing = true);
    try {
      final models = await listModels(widget.provider, key);
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.connectedModels(models.length))),
      );
      if (widget.isActive) {
        final picked = await showDialog<String>(
          context: context,
          builder: (_) => SimpleDialog(
            title: Text(l10n.chooseModel),
            children: [
              for (final m in models)
                SimpleDialogOption(
                  onPressed: () => Navigator.pop(context, m),
                  child: Text(m),
                ),
            ],
          ),
        );
        if (picked != null) widget.onPick(picked);
      }
    } on ConnectionException catch (e) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(switch (e.reason) {
            FailureReason.invalidKey => l10n.errInvalidKey,
            FailureReason.forbidden => l10n.errForbidden,
            FailureReason.rateLimited => l10n.errRateLimited,
            FailureReason.unavailable => l10n.errUnavailable,
            FailureReason.network => l10n.errNetwork,
            FailureReason.unexpected => l10n.errUnexpected,
          }),
        ),
      );
    } finally {
      if (mounted) setState(() => _testing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final arg = (widget.profileId, widget.provider);
    final stored = ref.watch(apiKeyProvider(arg));
    if (!stored.hasValue) return const SizedBox.shrink();
    final key = stored.value ?? '';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextFormField(
          initialValue: stored.value ?? '',
          obscureText: _hidden,
          decoration: InputDecoration(
            labelText: widget.label,
            suffixIcon: IconButton(
              tooltip: _hidden ? l10n.showKey : l10n.hideKey,
              icon: Icon(_hidden ? Icons.visibility : Icons.visibility_off),
              onPressed: () => setState(() => _hidden = !_hidden),
            ),
          ),
          onChanged: (v) async {
            final secure = ref.read(profileStoreProvider).secure;
            final name = apiKeyName(widget.profileId, widget.provider);
            v.trim().isEmpty
                ? await secure.delete(key: name)
                : await secure.write(key: name, value: v.trim());
            ref.invalidate(apiKeyProvider(arg));
            if (v.trim().isEmpty) widget.onCleared?.call();
          },
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            FilledButton.tonal(
              onPressed: key.isEmpty || _testing ? null : () => _test(key),
              child: Text(l10n.testConnection),
            ),
            if (_testing) ...[
              const SizedBox(width: 12),
              const SizedBox.square(
                dimension: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

class _ModelField extends StatefulWidget {
  const _ModelField({required this.model, required this.onChanged});

  final String model;
  final void Function(String) onChanged;

  @override
  State<_ModelField> createState() => _ModelFieldState();
}

class _ModelFieldState extends State<_ModelField> {
  late final _c = TextEditingController(text: widget.model);

  @override
  void didUpdateWidget(_ModelField old) {
    super.didUpdateWidget(old);
    // Model changed from outside (provider switch, picker), not by typing.
    if (widget.model != old.model && widget.model != _c.text.trim()) {
      _c.text = widget.model;
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return TextField(
      controller: _c,
      decoration: InputDecoration(
        labelText: l10n.model,
        helperText: widget.model.isEmpty ? l10n.modelHelper : null,
      ),
      onChanged: (v) {
        if (v.trim().isNotEmpty) widget.onChanged(v.trim());
      },
    );
  }
}

/// Model choices; collapsed because the defaults suit most accounts.
class _Advanced extends StatelessWidget {
  const _Advanced(this.p, this.save);
  final ProfileData p;
  final Future<void> Function(ProfileCompanion) save;

  Widget _field(
    String label,
    String? value,
    String def,
    ProfileCompanion Function(Value<String?>) change, {
    String? helper,
    required AppLocalizations l10n,
  }) => TextFormField(
    initialValue: value ?? '',
    decoration: InputDecoration(
      labelText: label,
      hintText: def,
      helperText: helper ?? l10n.modelDefaultHelper(def),
      helperMaxLines: 3,
    ),
    // Empty goes back to the default.
    onChanged: (v) => save(change(Value(v.trim().isEmpty ? null : v.trim()))),
  );

  Widget _picker(
    String label,
    ModelKind kind,
    String selected,
    ProfileCompanion Function(Value<String?>) change, {
    String? helper,
  }) => DropdownMenu<String>(
    expandedInsets: EdgeInsets.zero,
    label: Text(label),
    helperText: helper,
    initialSelection: selected,
    dropdownMenuEntries: [
      for (final m in speechModels)
        if (m.kind == kind) DropdownMenuEntry(value: m.id, label: m.label),
    ],
    onSelected: (v) {
      if (v != null) save(change(Value(v)));
    },
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final hints = {
      'sherpa-onnx-whisper-tiny': l10n.whisperTinyHint,
      'sherpa-onnx-whisper-base': l10n.whisperBaseHint,
      'sherpa-onnx-whisper-small': l10n.whisperSmallHint,
    };
    final fields = [
      _field(
        l10n.openaiTtsModelLabel,
        p.openaiTtsModel,
        defaultTtsModel,
        (v) => ProfileCompanion(openaiTtsModel: v),
        helper: l10n.openaiTtsModelHelper,
        l10n: l10n,
      ),
      _field(
        l10n.openaiSttModelLabel,
        p.openaiSttModel,
        defaultSttModel,
        (v) => ProfileCompanion(openaiSttModel: v),
        l10n: l10n,
      ),
      _field(
        l10n.openaiImageModelLabel,
        p.openaiImageModel,
        defaultImageModel,
        (v) => ProfileCompanion(openaiImageModel: v),
        l10n: l10n,
      ),
      _picker(
        l10n.examinerVoice,
        ModelKind.tts,
        p.oralVoice,
        (v) => ProfileCompanion(offlineVoice: v),
      ),
      _picker(
        l10n.whisperModel,
        ModelKind.stt,
        p.oralWhisper,
        (v) => ProfileCompanion(offlineWhisper: v),
        helper: hints[p.oralWhisper],
      ),
    ];
    return Card(
      child: ExpansionTile(
        backgroundColor: Colors.transparent,
        shape: const Border(),
        collapsedShape: const Border(),
        title: Text(
          l10n.advancedSection,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [
          for (final f in fields) ...[f, const SizedBox(height: 16)],
        ],
      ),
    );
  }
}
