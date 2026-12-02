import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../ai/connection.dart';
import '../ai/model_catalog.dart';
import 'audio_section.dart';
import '../l10n/app_localizations.dart';
import '../storage/database.dart';
import '../storage/profile_store.dart';
import '../storage/providers.dart';
import 'languages.dart';
import 'layout.dart';
import 'levels.dart';
import 'model_settings.dart';
import 'models_section.dart';
import '../speech/live_stt.dart';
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
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.oralExemptTitle),
                subtitle: Text(l10n.oralExemptHint),
                value: p.oralExempt,
                onChanged: (v) =>
                    _save(ref, ProfileCompanion(oralExempt: Value(v))),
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
                    model: Value(
                      recommendedFor(s.first, ModelPurpose.text)!.id,
                    ),
                  ),
                ),
              ),
              _KeyField(
                profileId: p.id,
                provider: 'claude',
                isActive: p.provider == 'claude',
                onApply: (set) => _save(ref, recommendedCompanion(set)),
                label: l10n.claudeApiKey,
              ),
              _KeyField(
                profileId: p.id,
                provider: 'openai',
                isActive: p.provider == 'openai',
                onApply: (set) => _save(ref, recommendedCompanion(set)),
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
              const Divider(),
              ModelsSection(p, (c) => _save(ref, c)),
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
              if (ref.watch(systemSttSupportedProvider)) ...[
                Text(
                  l10n.liveTranscription,
                  style: Theme.of(context).textTheme.labelLarge,
                ),
                SegmentedButton<bool>(
                  segments: [
                    ButtonSegment(value: false, label: Text(l10n.liveWhisper)),
                    ButtonSegment(value: true, label: Text(l10n.liveSystem)),
                  ],
                  selected: {p.systemLiveStt},
                  onSelectionChanged: (s) => _save(
                    ref,
                    ProfileCompanion(systemLiveStt: Value(s.first)),
                  ),
                ),
                Text(
                  l10n.liveTranscriptionHint,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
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
    required this.onApply,
    this.onCleared,
  });

  final String profileId, provider, label;
  final bool isActive;
  final void Function(Map<ModelPurpose, String> set) onApply;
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
      ref.invalidate(modelListProvider((widget.profileId, widget.provider)));
      if (!mounted) return;
      final usable = [
        for (final m in models)
          if (purposeOf(widget.provider, m) != null) m,
      ];
      final set = recommendedSet(
        widget.provider,
        models,
        includeText: widget.isActive,
      );
      final apply = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          content: Text(l10n.connectedUsable(models.length, usable.length)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(l10n.close),
            ),
            if (set.isNotEmpty)
              FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(l10n.applyRecommended),
              ),
          ],
        ),
      );
      if (apply == true) widget.onApply(set);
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

/// Offline speech models; collapsed because the defaults suit most users.
class _Advanced extends StatelessWidget {
  const _Advanced(this.p, this.save);
  final ProfileData p;
  final Future<void> Function(ProfileCompanion) save;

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
