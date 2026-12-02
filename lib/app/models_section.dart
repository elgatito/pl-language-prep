import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../ai/connection.dart';
import '../ai/model_catalog.dart';
import '../l10n/app_localizations.dart';
import '../storage/database.dart';
import '../storage/providers.dart';
import 'model_settings.dart';

/// The provider's model ids for (profileId, provider); null without a key or
/// when the request fails. Not watched per keystroke: refresh is explicit.
final modelListProvider = FutureProvider.autoDispose
    .family<List<String>?, (String, String)>((ref, arg) async {
      final key = await ref.read(apiKeyProvider(arg).future);
      if (key == null || key.isEmpty) return null;
      try {
        return await listModels(arg.$2, key);
      } on ConnectionException {
        return null;
      }
    });

ProfileCompanion companionFor(ModelPurpose p, String id) => switch (p) {
  ModelPurpose.text => ProfileCompanion(model: Value(id)),
  ModelPurpose.tts => ProfileCompanion(openaiTtsModel: Value(id)),
  ModelPurpose.stt => ProfileCompanion(openaiSttModel: Value(id)),
  ModelPurpose.image => ProfileCompanion(openaiImageModel: Value(id)),
};

ProfileCompanion recommendedCompanion(Map<ModelPurpose, String> set) =>
    ProfileCompanion(
      model: Value.absentIfNull(set[ModelPurpose.text]),
      openaiTtsModel: Value.absentIfNull(set[ModelPurpose.tts]),
      openaiSttModel: Value.absentIfNull(set[ModelPurpose.stt]),
      openaiImageModel: Value.absentIfNull(set[ModelPurpose.image]),
    );

const _custom = '\u0001custom';
const _othersHeader = '\u0001others';

class ModelsSection extends ConsumerWidget {
  const ModelsSection(this.p, this.save, {super.key});
  final ProfileData p;
  final Future<void> Function(ProfileCompanion) save;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    bool hasKey(String prov) =>
        ref.watch(apiKeyProvider((p.id, prov))).value?.isNotEmpty ?? false;
    final lists = {
      for (final prov in ['claude', 'openai'])
        prov: ref.watch(modelListProvider((p.id, prov))),
    };
    final loading = lists.values.any((l) => l.isLoading);
    final anyKey = hasKey('claude') || hasKey('openai');
    final theme = Theme.of(context);

    Widget row(ModelPurpose purpose) {
      final prov = purpose == ModelPurpose.text ? p.provider : 'openai';
      final value = switch (purpose) {
        ModelPurpose.text => p.model,
        ModelPurpose.tts => p.ttsModel,
        ModelPurpose.stt => p.sttModel,
        ModelPurpose.image => p.imageModel,
      };
      return _PurposeRow(
        purpose: purpose,
        provider: prov,
        value: value,
        available: lists[prov]!.value,
        hasKey: hasKey(prov),
        unused: switch (purpose) {
          ModelPurpose.tts || ModelPurpose.stt
              when p.speechBackend != 'openai' =>
            l10n.modelUnusedSpeech,
          ModelPurpose.image when !p.generatePhotos => l10n.modelUnusedPhotos,
          _ => null,
        },
        onChanged: (id) => save(companionFor(purpose, id)),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                l10n.sectionModels,
                style: theme.textTheme.titleSmall,
              ),
            ),
            if (loading)
              const SizedBox.square(
                dimension: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            else if (anyKey)
              IconButton(
                tooltip: l10n.modelsRefresh,
                icon: const Icon(Icons.refresh),
                onPressed: () {
                  ref.invalidate(modelListProvider((p.id, 'claude')));
                  ref.invalidate(modelListProvider((p.id, 'openai')));
                },
              ),
          ],
        ),
        for (final purpose in ModelPurpose.values) ...[
          const SizedBox(height: 12),
          row(purpose),
        ],
      ],
    );
  }
}

class _PurposeRow extends StatelessWidget {
  const _PurposeRow({
    required this.purpose,
    required this.provider,
    required this.value,
    required this.available,
    required this.hasKey,
    required this.unused,
    required this.onChanged,
  });

  final ModelPurpose purpose;
  final String provider, value;
  final List<String>? available; // null = not fetched
  final bool hasKey;
  final String? unused;
  final void Function(String) onChanged;

  Future<void> _askCustom(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final c = TextEditingController(text: value);
    final id = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.modelCustomTitle),
        content: TextField(
          controller: c,
          autofocus: true,
          decoration: InputDecoration(labelText: l10n.modelIdLabel),
          onSubmitted: (v) => Navigator.pop(ctx, v.trim()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, c.text.trim()),
            child: Text(l10n.ok),
          ),
        ],
      ),
    );
    if (id != null && id.isNotEmpty) onChanged(id);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall!.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final (title, use) = switch (purpose) {
      ModelPurpose.text => (l10n.purposeText, l10n.purposeTextUse),
      ModelPurpose.tts => (l10n.purposeTts, l10n.purposeTtsUse),
      ModelPurpose.stt => (l10n.purposeStt, l10n.purposeSttUse),
      ModelPurpose.image => (l10n.purposeImage, l10n.purposeImageUse),
    };
    final alt = switch (purpose) {
      ModelPurpose.tts => l10n.altTts,
      ModelPurpose.stt => l10n.altStt,
      _ => l10n.altImage,
    };
    final head = [
      Text(title, style: theme.textTheme.titleSmall),
      Text(use, style: muted),
      const SizedBox(height: 8),
    ];
    // OpenAI-only purposes have a built-in alternative when there is no key.
    if (purpose != ModelPurpose.text && !hasKey) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ...head,
          Row(
            children: [
              Icon(Icons.offline_pin_outlined, size: 18, color: muted.color),
              const SizedBox(width: 8),
              Expanded(child: Text(alt, style: theme.textTheme.bodyMedium)),
            ],
          ),
        ],
      );
    }

    final choices = choicesFor(provider, purpose);
    final known = {for (final c in choices) c.id};
    final others = [
      for (final id in available ?? const <String>[])
        if (purposeOf(provider, id) == purpose && !known.contains(id)) id,
    ];
    final extra =
        value.isNotEmpty && !known.contains(value) && !others.contains(value);
    final missing =
        available != null && value.isNotEmpty && !available!.contains(value);

    DropdownMenuItem<String> plain(String id) => DropdownMenuItem(
      value: id,
      child: Text(id, overflow: TextOverflow.ellipsis),
    );
    final items = <DropdownMenuItem<String>>[
      for (final c in choices)
        DropdownMenuItem(value: c.id, child: _ChoiceTile(c)),
      if (others.isNotEmpty || extra)
        DropdownMenuItem(
          value: _othersHeader,
          enabled: false,
          child: Text(
            l10n.modelOthers,
            style: theme.textTheme.labelMedium!.copyWith(
              color: theme.colorScheme.primary,
            ),
          ),
        ),
      if (extra) plain(value),
      for (final id in others) plain(id),
      DropdownMenuItem(value: _custom, child: Text(l10n.modelCustom)),
    ];
    final current = choices.where((c) => c.id == value).firstOrNull;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ...head,
        DropdownButtonFormField<String>(
          isExpanded: true,
          itemHeight: null,
          initialValue: value.isEmpty ? null : value,
          // Rebuild when the value changes from outside (provider switch).
          key: ValueKey((purpose, provider, value)),
          hint: Text(l10n.chooseModel),
          items: items,
          selectedItemBuilder: (_) => [
            for (final it in items)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  it.value == _custom || it.value == _othersHeader
                      ? ''
                      : it.value!,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
          ],
          onChanged: (v) {
            if (v == _custom) {
              _askCustom(context);
            } else if (v != null && v != value) {
              onChanged(v);
            }
          },
        ),
        if (current != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: _ChoiceLine(current),
          ),
        if (missing) _Warning(l10n.modelNotInList),
        if (!hasKey && purpose == ModelPurpose.text)
          Text(
            l10n.modelNoKey(provider == 'claude' ? 'Claude' : 'OpenAI'),
            style: muted,
          ),
        if (unused != null) Text(unused!, style: muted),
      ],
    );
  }
}

String _tierLabel(AppLocalizations l10n, ModelTier t) => switch (t) {
  ModelTier.recommended => l10n.tierRecommended,
  ModelTier.premium => l10n.tierPremium,
  ModelTier.cheaper => l10n.tierCheaper,
  ModelTier.cheapest => l10n.tierCheapest,
  ModelTier.legacy => l10n.tierLegacy,
};

String? _note(AppLocalizations l10n, ModelChoice c) => switch (c.tier) {
  ModelTier.recommended when c.purpose == ModelPurpose.text => l10n.noteBest,
  ModelTier.cheaper => l10n.noteCheaper,
  ModelTier.cheapest => l10n.noteCheapest,
  _ => null,
};

/// Note, price and shutdown date of a catalog model, in muted lines.
class _ChoiceLine extends StatelessWidget {
  const _ChoiceLine(this.c);
  final ModelChoice c;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final note = _note(l10n, c);
    final info = [?note, ?c.price].join(' · ');
    final retires = c.retires;
    final gone =
        retires != null && DateTime.parse(retires).isBefore(DateTime.now());
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (info.isNotEmpty)
          Text(
            info,
            style: theme.textTheme.bodySmall!.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        if (retires != null)
          Text(
            gone ? l10n.modelRetired(retires) : l10n.modelRetires(retires),
            style: theme.textTheme.bodySmall!.copyWith(
              color: theme.colorScheme.error,
            ),
          ),
      ],
    );
  }
}

class _ChoiceTile extends StatelessWidget {
  const _ChoiceTile(this.c);
  final ModelChoice c;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final good = c.tier == ModelTier.recommended;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 2,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(c.id),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: BoxDecoration(
                  color: good
                      ? scheme.primaryContainer
                      : scheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  _tierLabel(l10n, c.tier),
                  style: theme.textTheme.labelSmall!.copyWith(
                    color: good
                        ? scheme.onPrimaryContainer
                        : scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
          _ChoiceLine(c),
        ],
      ),
    );
  }
}

class _Warning extends StatelessWidget {
  const _Warning(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.error;
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        children: [
          Icon(Icons.warning_amber_rounded, size: 16, color: color),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodySmall!
                  .copyWith(color: color),
            ),
          ),
        ],
      ),
    );
  }
}
