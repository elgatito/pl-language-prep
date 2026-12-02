# PL Test Preparation — Architecture

## 1. Platform decision: Flutter (Android + Windows + Linux from one codebase)

| Need | Why it matters | Flutter answer |
|---|---|---|
| Photograph handwritten pages | Phone camera is the natural tool | `image_picker` / `camera` on Android; file or scanner import on desktop |
| Microphone + speaker for the oral exam | Both platforms | `record` + `just_audio` (Android, Windows, Linux) |
| Long timed sessions, offline | Local-first app | Local SQLite (`drift`), files on disk |
| Desktop **and** Android, unsure which | Don't pick twice | One Dart codebase, native builds for each |

Rejected options:
- **Native Android + a separate desktop app**: two codebases.
- **Electron/Tauri**: weak on Android, and mobile camera/audio is awkward.
- **Kotlin Multiplatform**: viable, but its desktop audio and camera plugin ecosystem is thinner.

Recommended usage: Android is the main device for the full simulation (camera, mic). Desktop is fine for reading, grammar, listening, and writing with scans from a phone or scanner.

## 2. High-level structure

```
┌──────────────────────────── UI (Flutter, Riverpod) ────────────────────────────┐
│ Profiles │ Dashboard/Stats │ Test pool │ Exam session │ Review │ Settings      │
└───────────────┬─────────────────────┬──────────────────────┬───────────────────┘
                │                     │                      │
        ┌───────▼───────┐     ┌───────▼────────┐     ┌───────▼────────┐
        │  Exam engine  │     │  Generation    │     │  Grading       │
        │ (spec, timer, │     │  pipeline      │     │ (auto + AI     │
        │  session FSM) │     │ (AI + TTS)     │     │  rubric)       │
        └───────┬───────┘     └───────┬────────┘     └───────┬────────┘
                │             ┌───────▼────────┐             │
                │             │  AI gateway    │◄────────────┘
                │             │  LlmClient     │  Claude | OpenAI  (raw HTTPS)
                │             │  SpeechClient  │  OpenAI | offline (sherpa-onnx)
                │             └────────────────┘
        ┌───────▼──────────────────────────────────────────┐
        │ Storage: one folder per profile                  │
        │   profile.db (drift/SQLite) + media/ (files)     │
        │ Secrets: flutter_secure_storage (API keys)       │
        └──────────────────────────────────────────────────┘
```

## 3. Project layout

```
lib/
  main.dart
  app/            router, theme, l10n setup
  storage/        drift schema + DAOs, ProfileStore (folders), export/import
  exam/           spec models (from JSON), session state machine, timers, scoring
  ai/             llm_client.dart (interface), claude.dart, openai.dart,
                  generation.dart, grading.dart, examiner.dart, schemas/
                  ← pure Dart (no Flutter imports) so tool/ can reuse it
  speech/         speech_client.dart, openai_speech.dart, offline_speech.dart,
                  model_download.dart
  features/       profiles/, dashboard/, pool/, session/, writing/, speaking/,
                  review/, settings/
assets/
  specs/          a1.json … c2.json        ← exam format (SPEC §1), data not code
  prompts/        generation & grading prompts per section (Markdown templates)
  packs/          b1/*.json, b2/*.json     ← bundled, human-reviewed tests
                  b1/img/*.webp, b2/img/*.webp  ← their pre-generated oral photos
  photos/         CC0/public-domain pack (*.webp) + photos.json
                  (per photo: tags, scene spec, source URL, licence)
l10n/             app_en.arb, app_pl.arb, app_uk.arb, app_be.arb, app_ru.arb
tool/
  generate_pack.dart   CLI: runs lib/ai/generation.dart with the developer's key
  review_pack.dart     CLI: prints a pack for human QA, marks items approved
  describe_photos.dart CLI: vision pass over photos/ → tags + scene spec in photos.json
reference/        official sample tests — git-ignored, never shipped (SPEC §1.6)
test/
```

## 4. Exam spec (data-driven)

Each level is one JSON file. The engine, generator, and grader read it, so nothing about a level is hard-coded.

```jsonc
// assets/specs/b1.json (shape)
{
  "level": "B1", "specVersion": 1, "sources": ["arkusz B1 2021-06", "Pisanie B1", "Mówienie B1"],
  "written": {
    "breakMinutes": 10,
    "passRule": "each_module",            // "each_module" | "aggregate"
    "threshold": 0.5,
    "modules": [                          // every task also gets a worked example (PRZYKŁAD)
      { "id": "listening", "minutes": 30, "maxPoints": 30,
        "readAheadSeconds": 30, "pauseBetweenPlaysSeconds": 10,
        "tasks": [
          { "type": "mc_situation", "items": 14, "points": 0.5, "options": 3, "plays": 1 },
          { "type": "mc_dialogue",  "items": 8,  "points": 1,   "options": 3, "plays": 2 },
          { "type": "true_false",   "items": 5,  "points": 1,   "plays": 2 },
          { "type": "match_columns","items": 5,  "points": 1,   "plays": 2 },
          { "type": "match_images", "items": 10, "points": 0.5, "images": 8, "plays": 2 } ] },
      { "id": "reading", "minutes": 40, "maxPoints": 30, "tasks": [
          { "type": "mc_fragments", "items": 5, "points": 1 },
          { "type": "true_false", "items": 7, "points": 1 },
          { "type": "insert_fragments", "items": 7, "points": 1, "distractors": 1 },
          { "type": "match_titles", "items": 7, "points": 1 },
          { "type": "lexical_choice", "items": 8, "points": 0.5 } ] },
      { "id": "grammar", "minutes": 45, "maxPoints": 30, "tasks": [
          { "type": "choose_form", "area": "declension", "items": 10, "points": 0.5 },
          { "type": "fill_from_box", "area": "conjunctions", "items": 5, "points": 0.5, "distractors": 1 },
          { "type": "choose_form", "area": "comparison", "items": 5, "points": 0.5 },
          { "type": "write_form", "area": "present_future", "items": 10, "points": 0.5 },
          { "type": "ask_question", "items": 5, "points": 0.5 },
          { "type": "transform", "items": 5, "points": 1 },
          { "type": "choose_form", "area": "aspect_mood", "items": 10, "points": 0.5 },
          { "type": "choose_form", "area": "prepositions", "items": 5, "points": 0.5 } ] },
      { "id": "writing",   "minutes": 75, "maxPoints": 30, "setsToChooseFrom": 3,   // B2: 4
        "tasks": [ { "id": "a", "targetWords": [25, 50] },      // generator picks one number
                   { "id": "b", "targetWords": [150, 175], "photoPromptAllowed": true } ],
        "lengthTolerance": { "words": 20 },                      // B2: { "percent": 10 }
        "assessors": 2, "step": 0.25,                            // A + B = total
        "rubric": [                                              // max per assessor
          { "id": "task_completion", "sub": { "content": 2.5, "form": 1.5, "length": 1 } },
          { "id": "language_means",  "sub": { "lexis": 2, "syntax": 2, "style": 1 } },
          { "id": "correctness",     "sub": { "grammar": 3.5, "orthography_punctuation": 1.5 } } ],
        "errorCategories": [ "grammar", "lexical", "style", "punctuation", "orthography", "style_minor" ],
        "orthographyScope": [ "alphabet", "voiced_voiceless", "hard_soft", "capitals", "punctuation_basic" ],
        "textTypes": [ "zyczenia", "pozdrowienia", "zaproszenie", … ] }
    ]
  },
  "oral": {
    "threshold": 0.5, "maxPoints": 40, "setsToDraw": 3, "prepMinutes": 5, "warmupMinutes": 1,
    "tasks": [ { "id": "photo", "minutes": 5 }, { "id": "monologue", "minutes": 5 },
               { "id": "dialogue", "minutes": 5 } ],
    "rubric": [ { "id": "communication" }, { "id": "task_completion" }, { "id": "grammar" },
                { "id": "vocabulary" }, { "id": "pronunciation", "needsAudio": true } ],
    "rubricVerified": false               // only the total of 40 is official
  },
  "topics": ["…thematic inventory…"], "grammarScope": ["…"], "textTypes": ["…"]
}
```

A unit test validates every spec file:
- items × points add up to each module's `maxPoints`
- the sub-scores add up to the rubric max
- there are no unknown task types
- the minutes fit the written-total limit

The B1 file must reproduce the 2021 paper exactly: 30/30/30/30/40.

## 5. Data model (per-profile `profile.db`)

| Table | Key fields |
|---|---|
| `profile` (1 row) | name, nativeLang, targetLevel, examDate?, provider, model, speechBackend, schemaVersion |
| `test` | id, source(bundled/generated), bundledId?, level, specVersion, createdAt, status(generating/ready/failed), audioStatus(pending/ready), topicsJson, contentJson |
| `attempt` | id, testId, mode(full_written/oral/section), moduleId?, startedAt, finishedAt? |
| `module_run` | id, attemptId, moduleId, deadlineAt, breakEndsAt?, submittedAt?, answersJson, score?, maxScore, gradingStatus(pending/done/failed), feedbackJson? |
| `media` | id, ownerType, ownerId, kind(scan/recording/tts/photo), path (relative to media/) |
| `explanation` | itemRef, lang, text — cache for "explain this" |
| `saved_example` | id, sourceRunId, taskRef, kind(writing/speaking), text, audioMediaId? |

- Large AI outputs (test content, feedback) are stored as JSON columns and validated against the same JSON Schemas the AI was asked to follow. This keeps the schema small. Stats queries only need the scalar columns.
- `answersJson` is written after every answer change (a debounced write), which covers SPEC "never lose data".

**One folder per profile** (`<appData>/profiles/<uuid>/profile.db` + `media/`). Profile isolation and export/import then come almost for free: export = zip the folder (without secrets), import = unzip into a new folder, after validation.

## 6. Exam session engine

A plain state machine that is persisted on every transition:

```
written: [module_1] → break → [module_2] → break → … → [module_n] → grading → done
oral:    draw_set → prep → warmup → task_1 → task_2 → task_3 → grading → done
```

- Each timed state stores an absolute `deadlineAt`. The UI shows `deadlineAt - now()`. When the app resumes, a deadline that has passed is processed: the module is auto-submitted, or the break ends.
- Breaks: `breakEndsAt` is fixed when the break starts. The only action is "start next module now".
- The clock is injected, so tests can use a fake clock.

## 7. AI gateway

There is no official Anthropic or OpenAI SDK for Dart, so both clients are thin raw-HTTPS clients (`http` package) behind one interface:

```dart
abstract class LlmClient {
  Future<T> json<T>(Prompt p, JsonSchema schema, T Function(Map) parse);  // generation, grading
  Future<T> vision<T>(Prompt p, List<File> images, JsonSchema schema, T Function(Map) parse);  // handwriting
  Stream<String> chat(List<Turn> history, String system);  // examiner turns
}
abstract class SpeechClient {
  Future<File> tts(String text, Voice voice);   // Polish voices
  Future<Transcript> stt(File audio);           // Polish
  bool get canAssessPronunciation;
}
```

**Claude** (`POST /v1/messages`):
- Default model `claude-opus-5-5`. The user can pick another in Settings.
- Structured JSON via `output_config.format` (JSON schema). Forced `tool_choice` returns a 400 on current models, and assistant prefill is not supported.
- Thinking cannot be disabled on Opus 5.5. Set `output_config.effort`: `medium` for generation and grading, `low` for examiner chat turns (latency).
- Streaming for long generations.
- Always check `stop_reason`, including `refusal` and `max_tokens`. Send the `fallbacks: "default"` server-side fallback (beta `server-side-fallback-2026-07-01`).
- Images are sent as base64 `image` blocks for handwriting.

**OpenAI**: chat/responses with a JSON schema response format, vision, TTS, and transcription. The default model is set at implementation time.

**Speech** is a core feature, so the offline backend is the **baseline**, not a fallback:
- **Offline (every user)**: `sherpa-onnx` runs on Android, Windows, and Linux with one API.
  - TTS uses Piper Polish voices; at least 2 are needed (male and female) for listening dialogues.
  - STT uses multilingual Whisper (the size is picked in the Phase 1 spike, for latency against accuracy).
  - The models are downloaded on first run from pinned URLs, each with a pinned SHA-256. A download that fails the hash check is deleted.
  - Models are stored app-wide, not per profile, so they are not in exports.
- **On Android**, if Whisper misses the 4 s turn target (SPEC F6), the platform `SpeechRecognizer` (Polish, on-device) can be selected per profile for the candidate's turns (MethodChannel `pl.prep/live_stt`, pl-PL, offline preferred, no partial results). No WAV is recorded for such a turn (one microphone, two consumers); its transcript is the one graded. On a recognizer error the turn falls back to Whisper if a WAV exists, else the candidate is asked to repeat.
- **OpenAI (optional)**: TTS and transcription have better quality. It can be used for speech even when Claude does the text.
- Pronunciation is assessed only by an audio-capable OpenAI model (SPEC F6).

**Prompts**: these are Markdown templates in `assets/prompts/`, filled with the spec data: level, topics, task types, lengths, rubric. A system preamble keeps every exam-facing output in Polish. Every explanation-facing output uses `{nativeLang}`.

`assets/prompts/forms/<textType>.md` holds one card per text type with its required elements. These are paraphrased from the official "Pisanie B1" form descriptions; the forms that appear only at B2 are written by us and checked by a Polish teacher. The same card is used by:
- the task generator, to write the task text
- the model-answer generator, so the example follows the form
- the grader, which checks criterion 1 "forma" against the card

**Validation**: every AI response is parsed against its schema. An invalid response is retried once with the validation error attached, then the operation fails and nothing is saved.

## 8. Generation pipeline (background)

```
spec(level) ─► per module: AI generate (schema) ─► self-check pass ─► assemble test
                                                     │ (AI: "is exactly one option correct
                                                     │  per item given the text?" → regen item)
listening scripts ─► TTS per segment/speaker ─► media files ─► test.status = ready
oral sets ─► AI: 3 task cards + 3 scene specs ─► photo per set (below) ─► media files
```

**Photo per oral set:**

```
scene spec ──► image generation enabled? ──yes──► OpenAI image model (prompt built from scene spec,
     │                │                              realistic photo, no text/logos/real people)
     │                no                                   │
     │                ▼                                    ▼
     │        pick from photos/ by tag            vision check vs scene spec
     │        (avoid recent; use that photo's        │ ok → save        │ fail → regenerate once
     │         stored scene spec instead)            │                  └ fail again → pick from photos/
     └────────────────────────────────────────────────┴──► store image + final scene spec in test
```

- Image generation uses an `ImageClient` interface with one implementation (OpenAI). The vision check uses the main `LlmClient.vision`, so either Claude or OpenAI can check.
- The CC0 pack's scene specs are written once, at build time, by a vision pass in `tool/`. No AI call is needed on the device to use a pack photo.
- Only CC0 or public-domain photos (for example Wikimedia Commons, Openverse with a CC0 filter). Source and licence are recorded per photo. Stock sites with "no compilations" terms are excluded.

- Modules are generated separately: this means smaller requests, partial retries, and a level spec that fits in the prompt.
- A test is written to the DB in one transaction when it is complete. Partial results stay in a temp folder and are discarded on failure.
- **Uniqueness**: the prompt gets a topic drawn at random from the spec's thematic inventory, plus the profile's `topicsJson` history as an "avoid" list.

**Two ways to run the same pipeline:**

| | In-app ("Generate more") | Developer pack (`tool/generate_pack.dart`) |
|---|---|---|
| Key | the user's | the developer's |
| Style reference | derived style notes in `assets/prompts/` | the same notes **plus** the official sample tests from `reference/` as reference input (never copied into output) |
| QA | automated self-check | self-check **plus** human review (`tool/review_pack.dart`); only approved tests are shipped |
| Photos | generated if the user has OpenAI and the setting is on, else the CC0 pack | always generated + checked; shipped as WebP |
| Output | profile DB + rendered audio + photos | `assets/packs/<level>/<id>.json` + `img/` (no audio) |

- A bundled pack JSON has the same shape as `test.contentJson`, plus a stable `bundledId`.
- When a bundled test is started, its JSON is copied into the profile DB, then its listening audio is rendered on the device (`audioStatus`).
- The pool lists each bundled test the profile hasn't copied yet as available.

## 9. Grading

| Module | How |
|---|---|
| Listening, reading, grammar (closed) | Pure Dart: compare with the key. Normalisation per SPEC F4. |
| Grammar (open), gap-fill | Pure Dart against accepted-answer lists. "Ask AI" in review only flags disputes. |
| Writing | 1) vision transcription (keeps errors, `[nieczytelne]` for illegible words) → 2) user confirms/fixes OCR → 3) word count + tolerance check in Dart → 4) **two independent AI grader runs** (examiner A and B, run in parallel, same prompt, separate requests). Each fills the spec's score card (B1: 8 sub-scores, 15 per assessor), with reasons, error spans and the "missing" list → 5) Dart rounds each sub-score to the nearest 0.25, clamps it to the sub-score max, and sums A + B per criterion and in total (B1: /30). The error lists are merged, with duplicates removed by span. |
| Speaking | Transcript (+ audio if supported) → AI rubric grading, same JSON shape as writing |

Pass/fail and thresholds are always computed in Dart from the spec. The AI only gives points per criterion and never decides pass/fail.

## 10. Export / import format (`.pltp`)

```
manifest.json   { "format": 1, "appVersion": "…", "schemaVersion": n, "profileName": "…", "createdAt": "…" }
profile.db
media/…
```

- Import checks: manifest present and `format` known; every zip entry path is relative with no `..` (zip-slip); total size under a limit; the DB opens; then schema migration. Anything that fails stops the import and leaves no half-imported profile.

## 11. Localisation

- UI uses Flutter `intl` + ARB files: English, Polish, Ukrainian, Belarusian, Russian. English is the source.- AI explanations work in any language through the `{nativeLang}` prompt variable, so a language without UI strings still gets explanations.
- Exam content is always Polish, whatever the UI language.

## 12. Key packages

`material_ui` (Flutter 3.47+ replaces `flutter/material.dart`), `flutter_riverpod`, `go_router`, `drift` + `sqlite3_flutter_libs`, `flutter_secure_storage`, `http`, `record`, `flutter_soloud` (MIT; plays local WAVs with seek on Android, Windows and Linux, and is the only candidate that can choose the output device on Windows and Linux; `audioplayers` cannot), `file_picker` (+ `image_picker` for the camera, Phase 4), `archive`, `crypto`, `sherpa_onnx`, `fl_chart`, `intl`, `path_provider`, `uuid`.

**`sherpa_onnx` is pinned to 1.13.8.**
- 2.x removed the bundled espeak-ng phonemizer, and Piper voices can't speak Polish without it.
- 1.13.8 bundles espeak-ng, which is GPL-3.0, so **the app is licensed GPL-3.0** (see LICENSE).
- Moving to 2.x would need our own Polish phonemizer (grapheme-to-phoneme rules).

**Licence:** GPL-3.0 for the whole app. The speech models' licences are recorded in `lib/speech/models.dart`: the Piper Polish voices are CC0, and the Whisper weights are MIT.

## 13. Risks

| Risk | Mitigation |
|---|---|
| Exam format numbers unverified or changed by the 2026 regulation | Data-driven specs; Phase 0 verification; `specVersion` stored on each test |
| AI answer keys wrong → user loses trust | Self-check pass; "report a wrong key" in review marks the item and excludes it from the score |
| Handwriting OCR misreads counted as user errors | Mandatory confirm step; OCR edits logged |
| Offline STT quality/latency for accented Polish (core feature) | Phase 1 spike with pass/fail criteria; Android `SpeechRecognizer` for live turns; OpenAI speech option; show transcript in review |
| Bundled test with a wrong key ships to everyone | Human review gate in `review_pack.dart`; packs are fixed in the next app release |
| Official samples leak into the app | Kept in a git-ignored `reference/`; used only by the developer tool; output checked for long verbatim overlaps before approval |
| Cost on user's key | Generate per module, cache everything, explanations on demand, model choice in Settings |
| Linux desktop audio/camera plugins | Desktop path uses file import for scans; audio via `record`/`just_audio` Linux support, verified in Phase 1 |
