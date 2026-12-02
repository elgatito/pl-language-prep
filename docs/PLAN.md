# PL Test Preparation — Implementation Plan

v1 scope: B1 and B2 fully tuned; speech is a core feature (works offline, no OpenAI key needed); UI in EN, PL, UK, BE, RU; bundled human-reviewed tests plus on-demand generation.

Each phase ends in something runnable and testable. Phases 2 to 5 are vertical slices: each one adds a module end-to-end (generate → take → grade → review).

## Phase 0 — Exam facts and reference material for B1 and B2 (≈1–2 days, needs a human with a browser)
certyfikatpolski.pl blocks automated access. The files still to download, with their links, are in [REFERENCE_DOWNLOADS.md](REFERENCE_DOWNLOADS.md).
- [x] Official structure page → `reference/struktura-egzaminu.html`, transcribed into SPEC §1.1–1.2.
- [x] B1: the June 2021 exam paper, "Pisanie B1", and "Mówienie B1" → SPEC §1.3–1.5. The full task, points, and timing structure is known.
- [x] B2: "Pisanie B2" (older scheme: forms, text types, orthography).
- [ ] **B2 exam paper** (recent, like the 2021 B1 one). Needed for the B2 task, points, and timing tables, and the current B2 writing score card.
- [ ] **"Mówienie B2"**, and an **oral score card** for either level. Needed for the split of the 40 oral points.
- [ ] Optional: 1–2 more B1 papers from other years, to check whether the 2021 task structure is stable or varies between sessions.
- [x] Fill `assets/specs/b1.json` from SPEC §1.3–1.5, and `b2.json` once its paper is available.
- [x] Check the 2026 amendment (done 2026-12-02): no confirmed change to modules, points or thresholds yet. The new regulation (from 2027-01-01) is unpublished, so re-check before the 2027 sessions (SPEC §1 sources).
- [x] Write the B1/B2 style notes (done as Dart constants in `lib/ai/prompts.dart` and `lib/ai/writing_forms.dart`, so the pure-Dart tools can use them): text lengths, task types, register, topic inventory. Paraphrase only; do not copy test content.

## Phase 1 — Skeleton + speech spike (≈1.5 weeks) — code done 2026-11-30, device checks pending
- [x] Flutter 3.50 project (Android, Windows, Linux targets), Riverpod, go_router, l10n with 5 ARB files. EN is the source; PL, UK, BE, RU are machine-drafted and need a human check before release.
- [x] ProfileStore: one folder per profile, drift DB, create/switch/delete profile.
- [x] Settings: provider, API keys (secure storage), model, native language, target level, exam date, speech backend, generate photos. "Test connection" (lists models) for Claude and OpenAI.
- [x] Export/import `.pltp`. Import is hardened against zip-slip paths, zip bombs on disk and in memory, entry-count and size limits, and hostile SQLite files (triggers, views, newer `user_version`).
- [x] Model download with progress, SHA-256 + size check, resume (Range), and safe tar.bz2 extraction (Whisper: int8 files only).
- [x] Speech test screen: download models, TTS with voice picker, record → STT with timing, image picking.
- [ ] **Speech spike on real devices, the go/no-go gate for the speech design.** Use the Speech test screen on a mid-range Android phone, Windows, and Linux:
  - Polish Piper TTS (gosia, darkman; int8): are both voices understandable at B1/B2 listening speed?
  - Whisper tiny/base/small: word error rate on 5 recorded learner answers, and latency for a 30 s utterance.
  - Pass criteria: examiner turn starts ≤4 s on Android; the transcript is usable for grading.
  - If the Android latency fails: use the platform `SpeechRecognizer` for live turns. Built as a per-profile option (Settings > Speech > Live transcription, Android only; `lib/speech/live_stt.dart` + `MainActivity.kt`) so one device session can compare both engines in the speech test screen.
  - Desktop baseline (16-core WSL2, warm, int8, 2 threads):
    - TTS: ~2.3× faster than real time.
    - Whisper tiny: ~10× faster than real time, poor accuracy.
    - Whisper base: ~5× faster than real time, usable (12 s answer → 2.3 s).
    - Whisper small: ~1.5× faster than real time, near-perfect but too slow (12 s answer → 7.8 s), and a 640 MB download.
    - Likely choice: base, if a phone confirms the latency.
- [ ] Mic recording, audio playback, and image picking confirmed on all three OSes.
- **Tests (done, 32 passing)**: export→import round trip; malicious zips and DBs rejected; download resume, hash mismatch, and unsafe tar rejected; spec JSON validation; connection errors; all 5 locales render.

## Phase 2 — Engine + reading & grammar (≈2 weeks) → first usable build

> **Status:** Implemented (engine, LLM client, reading and grammar generation, scoring, review with explanations, history). Verify: generation quality against the real APIs.
- [x] Spec loader and session state machine with deadlines, breaks, an injected clock, and resume after kill.
- [x] LlmClient for Claude and OpenAI: JSON schema output, retry, refusal and error handling.
- [x] Generation of the reading and grammar modules in pure Dart: self-check pass, topic "avoid" list, background job.
- [x] Test pool screen: bundled and generated tests, plus "Generate more". Exam screen for reading and grammar (multiple choice, matching, gap-fill, true/false, open forms).
- [x] Auto-scoring with normalisation. Review screen with on-demand explanations in the native language.
- [x] Basic history list.
- **Tests**: scoring normalisation (diacritics count, case ignored); timer expiry auto-submits; resume after a simulated kill; the topic "avoid" list reaches the prompt.

## Phase 3 — Listening (≈1.5 weeks)

> **Status:** Implemented (listening scripts, on-device audio rendering, exam player, picture task). Verify on devices: audio rendering and playback; real-API script quality.
- [x] Script generation with speaker, pause, and repeat markup.
- [x] SpeechClient TTS: offline Piper voices, plus OpenAI TTS as an option. Voice assignment per speaker.
- [x] Render audio and cache it: at generation time for generated tests, on first open for bundled tests.
- [x] Exam player: read-ahead time, plays set per task (B1 task I once, the others twice), fixed pauses, no seeking.
- [x] Picture-matching task (8 illustrations), using the image pipeline. This pulls the photo-pack and image-generation work from Phase 5 forward into this phase.
- **Tests**: playback schedule built from the spec (a pure function).

## Phase 4 — Writing (≈2 weeks)

> **Status:** Implemented (sets, capture with a 20 MB PDF / 25 MB request limit, transcription, two-assessor grading, feedback, model answers). Verify: camera on phones; grading and transcription quality with real API calls (grader calibration still to run).
- [x] Writing task sets (choose 1 of 3) under the module timer.
- [x] Capture: camera (Android) or file/PDF (desktop), several pages, reorder.
- [x] Vision transcription → confirm/fix screen with edit log → word count.
- [x] Two-assessor grading against the spec's score card (B1: t/f/o, l/s/st, g/o). Feedback screen: sub-scores, error list with highlights in the 6 official categories, an examiner comment in the official style, and "what's missing".
- [x] Text-type cards in `assets/prompts/forms/`, paraphrased from "Pisanie B1". The B2-only forms are written by us and checked by a teacher.
- [x] **Grader calibration** (`tool/eval_grader.dart`, developer only):
  - Grade the 7 annotated official samples (4 B1, 3 B2) from `reference/`.
  - Pass if, for every sample, the percentage is within 10 points of the official one and pass/fail agrees. The percentage is used because the samples were scored on the older 40-point scheme.
  - Re-run whenever the grading prompts change.
- [x] Model answer on demand; save to "My examples".
- **Tests**: word counter (Polish punctuation, hyphens, numbers); sub-scores clamped and summed (B1 total ≤ 30).

## Phase 5 — Speaking (≈3 weeks; core feature)

> **Status:** Implemented (oral sets, photo pack with attributions, session, AI examiner turn loop, recording and offline STT, feedback). Verify on devices: recording, playback, Whisper speed. The OpenAI audio pronunciation path is deferred.
- [x] Oral set generation: task cards + scene specs.
- [x] Photos:
  - OpenAI image generation from the scene spec, with a vision check and one regeneration
  - CC0 pack fallback, picked by tag while avoiding recently used photos
  - the "Generate photos" setting
- [x] Build the CC0 photo pack (60 photos, all 17 topics; topic 6 has 1 photo and topic 12 only barbershops — the pack is only the fallback behind generated photos): about 100 photos from Wikimedia Commons or Openverse (CC0/PD only) covering the B1/B2 topic list. `tool/describe_photos.dart` writes the tags and scene specs, and a human checks them.
- [x] Session: draw a set → prep timer → warm-up → 3 timed tasks.
- [x] Turn loop: record → STT (Android live-turn engine as picked in Phase 1) → examiner (Polish-only system prompt with task card and time left) → TTS.
- [x] Transcript and audio stored. A final Whisper transcript is used for grading. Rubric grading; pronunciation only when the backend can assess audio.
- [x] Model answers and saved examples.
- **Tests**: examiner turn assembly (with a stubbed LLM); oral state machine timings. Manual: 10 full oral sessions per level.

## Phase 6 — Full simulation + progress (≈1.5 weeks)

> **Status:** Implemented (full written exam, oral as its own session, verdicts, dashboard limited to the target level, readiness, history).
- [x] Full written exam: all modules in order with breaks. Oral as a separate session.
- [x] Overall result using the level's pass rule.
- [x] Dashboard: per-section trend charts with the threshold line, weak spots, readiness, and exam-date countdown.
- **Tests**: pass rules (B1 50% per module; B2 60% per module); readiness calculation.

## Phase 7 — Bundled test packs (≈1 week + 1 week review)

> **Status:** Tooling implemented and the app lists approved packs from `assets/packs/<level>/` in Practice as "Included test". No packs exist yet: still to generate with keys (`tool/generate_pack.dart`), review by a human and approve. B2/C1/A2/C2 specs are pending the reference downloads.
- [x] `tool/generate_pack.dart`: runs the same pipeline with the developer's key and the `reference/` samples as style input.
- [x] `tool/review_pack.dart`:
  - prints each test for human QA (answer keys, level fit, naturalness)
  - checks for long verbatim overlaps with `reference/`
  - writes approved tests only
- [ ] Generate and review **10 B1 + 10 B2** tests (20 full written + oral tests). Each has 3 generated oral photos, checked by a human as well. Ship them in `assets/packs/`.
- [ ] Review budget: about 1–2 h per test, so 20–40 h of human QA. Topics must be spread across the inventory, with no repeats within a level.
- **Tests**: every pack JSON validates against the content schema; `bundledId`s are unique; starting a bundled test copies it into the profile once.

## Phase 8 — Release (≈1 week)

> **Status:** Implemented: About and privacy screen, accessibility pass (tooltips, 1.3x text scale checked), split-per-ABI APKs in the release workflow, site update. Still open: human check of the PL/UK/BE/RU strings, Windows MSIX and Linux packaging, and everything under "Testing status" in the README.
- [ ] Human check of the PL, UK, BE, and RU UI strings; accessibility pass (font scaling, screen reader labels).
- [ ] Packaging: APKs (universal + per-ABI), Linux AppImage and signed Windows MSIX are done; still open: Android AAB for Google Play, Flatpak. The speech models are downloaded, not bundled, which keeps the APK small.
- [x] Privacy note (data goes only to the chosen AI provider).

**Total: about 15–16 weeks for one developer.** The first usable build comes after Phase 2 (about 3.5 weeks). Speech is de-risked in Phase 1.

## App size estimate
- Each bundled test is about 100 KB of JSON plus 3 photos (about 150 KB each as WebP), so 20 tests come to about 11 MB.
- The CC0 photo pack is about 15 MB.
- Together they add about 26 MB to the app. Speech models (100–300 MB) are downloaded, not bundled.
