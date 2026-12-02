import 'package:flutter_test/flutter_test.dart';
import 'package:pl_test_prep/ai/model_catalog.dart';

void main() {
  test('sorts a realistic OpenAI list into purposes', () {
    const expected = {
      'gpt-6.2-sol': ModelPurpose.text,
      'gpt-4o-mini': ModelPurpose.text,
      'o3': ModelPurpose.text,
      'gpt-4o-mini-tts': ModelPurpose.tts,
      'tts-1-hd': ModelPurpose.tts,
      'gpt-4o-transcribe': ModelPurpose.stt,
      'gpt-transcribe': ModelPurpose.stt,
      'whisper-1': ModelPurpose.stt,
      'gpt-image-1': ModelPurpose.image,
      'gpt-image-2.6-flare': ModelPurpose.image,
      'dall-e-3': ModelPurpose.image,
      'text-embedding-3-small': null,
      'omni-moderation-latest': null,
      'gpt-realtime': null,
      'gpt-realtime-whisper': null,
      'gpt-live-transcribe': null,
      'gpt-4o-audio-preview': null,
      'gpt-4o-search-preview': null,
      'gpt-4o-transcribe-diarize': null,
    };
    for (final e in expected.entries) {
      expect(purposeOf('openai', e.key), e.value, reason: e.key);
    }
  });

  test('every Claude id is text', () {
    expect(purposeOf('claude', 'claude-3-haiku-20240307'), ModelPurpose.text);
  });

  test(
    'each provider and purpose with a verified default has a recommendation',
    () {
      expect(
        recommendedFor('claude', ModelPurpose.text)!.id,
        'claude-opus-5-5',
      );
      for (final p in ModelPurpose.values) {
        final r = recommendedFor('openai', p)!;
        expect(r.tier, ModelTier.recommended);
        expect(purposeOf('openai', r.id), p, reason: r.id);
      }
      expect(recommendedFor('claude', ModelPurpose.tts), isNull);
      for (final c in modelCatalog) {
        expect(purposeOf(c.provider, c.id), c.purpose, reason: c.id);
      }
    },
  );

  test('the recommended set only has ids the account lists', () {
    final set = recommendedSet('openai', [
      'gpt-6.2-sol',
      'gpt-transcribe',
    ], includeText: false);
    expect(set, {ModelPurpose.stt: 'gpt-transcribe'});
    expect(recommendedSet('claude', ['claude-opus-5-5'], includeText: true), {
      ModelPurpose.text: 'claude-opus-5-5',
    });
  });
}
