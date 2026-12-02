/// What each AI model id is for. Recommendations come from the providers'
/// docs (OpenAI: developers.openai.com models + deprecations, checked
/// 2026-12-02); the app cannot discover them from the list-models endpoints.
enum ModelPurpose { text, tts, stt, image }

enum ModelTier { recommended, premium, cheaper, cheapest, legacy }

class ModelChoice {
  const ModelChoice(
    this.purpose,
    this.provider,
    this.id,
    this.tier, {
    this.price,
    this.retires,
  });

  final ModelPurpose purpose;
  final String provider; // 'claude' | 'openai'
  final String id;
  final ModelTier tier;

  /// USD, as the provider states it (per million tokens unless it says more).
  final String? price;

  /// Shutdown date (ISO) announced by the provider.
  final String? retires;
}

const _t = ModelPurpose.text;
const _s = ModelPurpose.tts;
const _r = ModelPurpose.stt;
const _i = ModelPurpose.image;

// First entry of a (provider, purpose) is the recommended one. OpenAI has no
// supported successor for gpt-4o-mini-tts on /audio/speech, so it stays,
// flagged with its shutdown date.
const modelCatalog = <ModelChoice>[
  ModelChoice(
    _t,
    'claude',
    'claude-opus-5-5',
    ModelTier.recommended,
    price: r'$4 / $20',
  ),
  ModelChoice(
    _t,
    'claude',
    'claude-sonnet-5-5',
    ModelTier.cheaper,
    price: r'$2 / $10',
  ),
  ModelChoice(
    _t,
    'claude',
    'claude-haiku-5-5',
    ModelTier.cheapest,
    price: r'$0.10 / $0.50',
  ),
  ModelChoice(
    _t,
    'openai',
    'gpt-6.2-sol',
    ModelTier.recommended,
    price: r'$2 / $10',
  ),
  ModelChoice(_t, 'openai', 'gpt-6.2-astra', ModelTier.premium),
  ModelChoice(
    _s,
    'openai',
    'gpt-4o-mini-tts',
    ModelTier.recommended,
    retires: '2027-01-06',
  ),
  ModelChoice(
    _r,
    'openai',
    'gpt-transcribe',
    ModelTier.recommended,
    price: r'$0.0045 / min',
  ),
  ModelChoice(
    _r,
    'openai',
    'gpt-4o-mini-transcribe',
    ModelTier.legacy,
    retires: '2027-02-26',
  ),
  ModelChoice(_i, 'openai', 'gpt-image-2.6-flare', ModelTier.recommended),
  ModelChoice(_i, 'openai', 'gpt-image-2.6-sunburst', ModelTier.premium),
  ModelChoice(
    _i,
    'openai',
    'gpt-image-1-mini',
    ModelTier.legacy,
    retires: '2026-12-01',
  ),
];

List<ModelChoice> choicesFor(String provider, ModelPurpose purpose) => [
  for (final c in modelCatalog)
    if (c.provider == provider && c.purpose == purpose) c,
];

ModelChoice? recommendedFor(String provider, ModelPurpose purpose) {
  final l = choicesFor(provider, purpose);
  return l.isEmpty ? null : l.first;
}

// Not usable with the endpoints the app calls (chat, speech, transcription,
// images): embeddings, moderation, realtime/live voice, audio chat, search.
final _hidden = RegExp(
  r'embedding|moderation|realtime|audio|search|live|diarize|sora',
);

/// Purpose of a provider's model id, or null when the app cannot use it.
/// shortcut: id patterns only, a new naming scheme lands in text; extend here.
ModelPurpose? purposeOf(String provider, String id) {
  if (provider == 'claude') return ModelPurpose.text;
  if (_hidden.hasMatch(id)) return null;
  if (id.contains('tts')) return ModelPurpose.tts;
  if (id.contains('transcribe') || id.startsWith('whisper')) {
    return ModelPurpose.stt;
  }
  if (id.contains('image') || id.startsWith('dall-e')) {
    return ModelPurpose.image;
  }
  return ModelPurpose.text;
}

/// The recommended id per purpose that the account actually lists. Text is
/// included only for the provider the profile uses for text.
Map<ModelPurpose, String> recommendedSet(
  String provider,
  Iterable<String> available, {
  required bool includeText,
}) => {
  for (final p in ModelPurpose.values)
    if (p != ModelPurpose.text || includeText)
      if (recommendedFor(provider, p) case final r?)
        if (available.contains(r.id)) p: r.id,
};
