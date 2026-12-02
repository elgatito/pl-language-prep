# PL Test Preparation — Functional Spec

Goal: prepare a learner for the Polish state certificate exam (*Państwowy egzamin certyfikatowy z języka polskiego jako obcego*) by simulating the real exam: same sections, task types, timing, breaks, and scoring rules, with AI-generated content and AI feedback.

**v1 priorities**:
- **All six levels, A1–C2**, can be chosen as the target level.
  - A level becomes fully usable when its spec file is complete, i.e. its task, points, and timing tables are filled from an official paper.
  - Until then, the app shows the level as "format data pending" and can't generate tests for it.
  - Order of completion: B1 (done), B2, C1, A2, C2, A1.
  - A1 is listed by the commission, but its exams are not run at the moment (§1.1).
- **Speech (listening + speaking) is a core feature.** It must work for every user, including users who only have a Claude key.

## 1. Exam reference (source data for `assets/specs/*.json`)

> **Sources.**
> - **Official**: certyfikatpolski.pl "Struktura egzaminu", saved 2026-11-30 in `reference/struktura-egzaminu.html`. It gives the modules, the written and oral time limits, and the pass rules per level.
> - **B1 module minutes, tasks, and points**: the official exam paper of June 2021 (`reference/arkusz-2021-06-B1.pdf`). **This source wins over everything else for B1.**
> - **Other levels' module minutes**: the Uniwersytet Łódzki exam centre. Its B1 figures differ from the 2021 paper, so treat them as approximate until a real paper for that level is available.
> - Older official materials ("Pisanie B1/B2", "Mówienie B1", the NAWA guide) describe the forms and requirements well, but **their point schemes are older than the 2021 paper**. Details in §1.3–1.5.
> - **Regulation in force:** Dz.U. 2025 poz. 217 (14 Feb 2025, in force since 22 Feb 2025). It was checked on 2026-12-02 and confirms the written and oral time limits per level, the pass rules in §1.1 (§23), and a break of **at least 10 minutes** between modules (§17). Scoring keys and criteria are not in the regulation; they arrive in sealed envelopes for each session. So the oral points split stays unverified.
> - **From 1 Jan 2027 (Dz.U. 2026 poz. 676):**
>   - Age groups become "16 or over" (A1–C2) and "under 16" (A1–B2).
>   - The result is given as a percentage in a certificate supplement.
>   - Candidates with a documented hearing or speech impairment can be exempt from the oral part; the result then comes from the written part alone.
>   - Modules, durations, points and thresholds move to a new regulation. It was not yet published on 2026-12-02 (a draft is reported). Re-check before the 2027 sessions; until then the 2025 values above stand.
>
> All values below live in data files, not code, so a fix is a JSON edit.

### 1.1 Structure and timing — adults (official)

| Level | Written modules (official) | Written max | Oral max | Pass rule |
|---|---|---|---|---|
| A1 ¹ | listening · reading · writing | 120 min | 10 min | ≥50% of written part **and** ≥50% of oral (aggregate) |
| A2 | listening · reading **with grammar recognition** · writing | 160 min | 10 min | ≥50% of written part **and** ≥50% of oral (aggregate) |
| **B1** | listening · reading · grammar · writing | 190 min | 15 min | ≥50% in **each** part |
| **B2** | listening · reading · grammar · writing | 250 min | 15 min | ≥60% in **each** part |
| C1 | listening · reading · grammar · writing | 250 min | 20 min | ≥60% in **each** part |
| C2 | listening · reading · grammar · writing | 290 min | 30 min | ≥60% in **each** part |

¹ The official page lists A1, but its footnote says exams currently run only at A2–C2 (adults) and B1–B2 (youth).

Per-module minutes (B1 from the 2021 paper; the other levels from exam-centre data):

| Level | Listening | Reading | Grammar | Writing | Sum |
|---|---|---|---|---|---|
| B1 | up to 30 | 40 | 45 | 75 | 190 |
| B2 | 30 | 60 | 60 | 90 | 240 (limit 250) |
| C1 | 30 | 60 | 60 | 90 | 240 (limit 250) |
| C2 | 30 | 90 | 60 | 90 | 270 (limit 290) |

Youth variants (out of scope for v1):
- A1, A2, and B1 youth use 3 modules, with reading combined with grammar for A2 and B1.
- B2 youth uses 4 modules.
- All youth variants pass at ≥50% of the written part and ≥50% of the oral part (aggregate).

Rules that apply to the whole exam:
- The written part is done on day 1 and the oral part on day 2. The app runs them as two separate sessions.
- There is a break after each written module ("Po zakończonym module podpisane testy zostaną zebrane i nastąpi przerwa"). Its length is not published; the default is 10 min, set in the spec JSON.
- "Each part" means every written module and the oral part. Failing any one of them fails the exam. The app shows pass/fail per section and for the whole exam, plus "points missing to threshold".

### 1.2 What each part tests (official descriptions)

- **Listening**: each recording is played **once or twice** (the spec sets this per task). Answers are given by marking the correct option, filling gaps, or answering questions.
- **Reading**: texts of one sentence, paragraphs, and longer texts. The tasks check both general and selective understanding.
- **Grammar**: choose the correct form, or produce and write it. The items are mostly short texts that form a logical whole, not isolated sentences.
- **Writing**: choose one of the task sets and write the texts it asks for. Topics need no specialist knowledge; only writing skill is graded.
- **Oral**: the candidate draws one of three sets. Each set has **2 or 3 tasks** (the number depends on the level), based on text and picture materials.

### 1.3 B1 exam paper (official, June 2021) — the template for every generated B1 test

**Points**: listening **30** · reading **30** · grammar **30** · writing **30** · speaking **40**. The pass mark is 50% of each, so 15 / 15 / 15 / 15 / 20.

Every task starts with a worked example (PRZYKŁAD), and a generated test does the same. In box tasks the example uses its own box entry, so the box holds items + 1 + distractors (reading III and IV: no distractors; grammar II: one unused word). Texts are adapted from real media (radio, TV, press), with a "Na podstawie: …" line. Generated texts are original but imitate those genres: a radio report, an announcement, a guide's talk, a press article.

**Listening** (5 tasks, up to 30 min, 30 pts):

| # | Format | Plays | Points |
|---|---|---|---|
| I | 14 short utterances → choose a), b) or c): where it takes place, who is speaking, what the intention is | **1** | 14 × 0.5 = 7 |
| II | 8 short dialogues → a)/b)/c) "Z tego dialogu dowiadujemy się, że…" | 2 | 8 × 1 = 8 |
| III | an informational text (e.g. a radio report) → TAK/NIE | 2 | 5 × 1 = 5 |
| IV | a text (e.g. a guide about a town) → match column I to column II | 2 | 5 × 1 = 5 |
| V | several short texts → match each text to an **illustration** (A–K: 10 items + 1 for the example, one-to-one) | 2 | 10 × 0.5 = 5 |

**Reading** (5 tasks, 40 min, 30 pts):

| # | Format | Points |
|---|---|---|
| I | short text fragments → choose the right answer | 5 × 1 = 5 |
| II | one text → TAK/NIE statements | 7 × 1 = 7 |
| III | one text with removed fragments → insert fragments A–H (7 items + 1 for the example; no extra) | 7 × 1 = 7 |
| IV | match titles (column I) to text fragments (column II) | 7 × 1 = 7 |
| V | a text with lexical choices in brackets → underline the best one | 8 × 0.5 = 4 |

**Grammar** (8 tasks, 45 min, 30 pts). The items are short connected texts:

| # | Format (grammar area) | Points |
|---|---|---|
| I | underline the correct form (declension of nouns, adjectives, pronouns) | 10 × 0.5 = 5 |
| II | fill in conjunctions from a box (one word is extra) | 5 × 0.5 = 2.5 |
| III | underline the correct form (comparison of adjectives and adverbs) | 5 × 0.5 = 2.5 |
| IV | write the correct form of the verb in brackets (present and future tense) | 10 × 0.5 = 5 |
| V | ask about the underlined part of a sentence | 5 × 0.5 = 2.5 |
| VI | transform a sentence using the given word, keeping the same meaning | 5 × 1 = 5 |
| VII | underline the correct form (aspect and moods) | 10 × 0.5 = 5 |
| VIII | choose the correct preposition | 5 × 0.5 = 2.5 |

Open items (IV, V, VI) are written answers. A form that is understandable but ungrammatical scores 0.

**Writing** and **speaking**: see §1.4 and §1.5.

**B2** needs a recent B2 exam paper to fill in the same tables. The older "Pisanie B2" document gives form requirements only (§1.4).

### 1.4 Writing — B1 and B2

Sources: the 2021 B1 exam paper, which has the **current scoring**, and the older "Pisanie B1 / B2" documents (`reference/pisanie-B1.pdf`, `pisanie-B2.pdf`), which have the forms, text types, orthography scope, and annotated samples.

| | B1 (2021 paper) | B2 (older "Pisanie B2") |
|---|---|---|
| Sets to choose from | **3** | **4** |
| Tasks per set | a (short form) + b (long form) | a (short form) + b (long form) |
| Required length | one number in the task text, e.g. "40 słów" | one number, e.g. "(260 wyrazów)" |
| Lengths seen | a: 25 / 40 / 50 words · b: 150 / 160 / 175 words | a: 30–100 words · b: 200–270 words |
| Length tolerance | about ±20 words (older document) | ±10% |
| Max points | **30** | 40 (older scheme; current unknown) |

A long task may include a photo prompt (2021 example: "Proszę napisać opowiadanie… Proszę wykorzystać tę fotografię."). Generated writing tasks can do the same, using the photo pipeline from F6.

**Current scoring (B1, 2021 "Karta oceny wypowiedzi pisemnej")**:
- Two assessors (A and B) each score out of 15, with fixed sub-scores. The total is A + B = **30**.
- The subdivision is official: the app's grader must return exactly these sub-scores.

| # | Criterion | Sub-scores per assessor | Per assessor | A + B |
|---|---|---|---|---|
| 1 | Wykonanie zadania (treść, forma, objętość) | treść (t) 2.5 · forma (f) 1.5 · objętość (o) 1 | 5 | 10 |
| 2 | Środki językowe (leksyka i frazeologia, składnia, styl) | leksyka (l) 2 · składnia (s) 2 · styl (st) 1 | 5 | 10 |
| 3 | Poprawność językowa (gramatyka, ortografia i interpunkcja) | gramatyka (g) 3.5 · ortografia/interpunkcja (o) 1.5 | 5 | 10 |

The step size is not stated; the app uses 0.25.

**Older scheme ("Pisanie B1/B2", used for B2 until a current B2 paper is available)**: 5 criteria (task completion, grammar, vocabulary, style, orthography & punctuation), each scored 0–4 by each of 2 examiners, for a total of 40.

The older documents' annotated samples are still useful for **grader calibration**. The percentages are comparable across the two schemes:
- **B1**: 37.75/40 ("spełnia wszystkie kryteria"), 34.5 ("dość dobra"), 27.75 ("poprawna"), 22 ("nie spełnia wymagań dla poziomu B1").
- **B2**: high, "bardzo dobra"; 33.25, "dobra"; 22.75, "nie spełnia kryteriów".

The examiner comment summarises form and composition, topic coverage, length, originality, and each error category, and ends with a verbal grade.

**Error categories (official legend)**: grammatical, lexical, stylistic, punctuation, orthographic, and *usterka stylistyczna* (a minor style flaw, underlined). The app uses exactly these 6 categories.

**Form matters.** Each text type has required elements. For example, *życzenia* need a place and date, a vocative address with "!", the body, and a signature on the right. A text that ignores the genre loses points under criterion 1 (e.g. the B2 sample "nie wykazuje się znajomością cech gatunkowych recenzji").

**Text types** (spec `textTypes`):
- **B1**: życzenia, pozdrowienia, zaproszenie, zawiadomienie, ogłoszenie, list prywatny formalny / nieformalny, opis (osoby, przedmiotu, miejsca), charakterystyka, opowiadanie, sprawozdanie (= an account of a trip or holiday), recenzja (= an opinion about a film or book), esej.
- **B2** adds: odpowiedź na ogłoszenie, e-mail formalny / nieformalny, opis krajobrazu, opis ilustracji (z sytuacją), podanie, życiorys, list urzędowy, list motywacyjny, reklama, tekst argumentacyjny (rozprawka). At B2, *charakterystyka* also covers groups and phenomena, and *esej* means a school essay.

**Orthography scope** (the grader may only penalise what the level requires):
- **B1**: alphabet; voiced/voiceless consonants; hard/soft consonants; capital letters; basics of punctuation.
- **B2**: everything in B1, plus ji/ii/i, ę/en/em and ą/on/om, ó/u, rz/ż, h/ch, joint/separate spelling, and full punctuation. At B2, mastery "may be incomplete".

**Handwriting** must be legible and follow Polish norms. An illegible word cannot be credited.

### 1.5 Speaking — B1 (official: Państwowa Komisja, "Mówienie B1")

Source: `reference/mowienie-B1.pdf`. Where noted, details come from the NAWA guide. The B2 speaking document is still needed.

**Flow**:
- 3 examiners: one interacts with the candidate, two assess (NAWA).
- The candidate draws 1 of 3 sets and has "a few minutes" to prepare (NAWA: about 5 min).
- A warm-up of about 1 min follows ("Proszę się krótko przedstawić. Skąd Pani/Pan jest?"), then 3 tasks of about 5 min each.
- The total is up to 15 min.

**Task 1 — Opis ilustracji** ("Proszę opisać fotografię i przedstawioną na niej sytuację."):
- The topic stays within the thematic catalogue of 9 blocks in the Standards.
- The description must cover three elements, ordered from general to detail:
  - **People**: appearance and clothing; facial expression and emotions; their likely relationships; their possible profession.
  - **Place and situation**: positions (*na pierwszym / drugim planie, z prawej strony, w głębi*); colours; landscape or interior; weather, season, time of day; the mood the scene creates.
  - **Actions**: what each person is doing (*kobieta siedzi…, dzieci bawią się…*).
- Per NAWA, what happened before and what will happen next should also be covered.

**Task 2 — Monolog**:
- One continuous speech on a topic, with an introduction, a development covering several aspects, and a conclusion, joined by linking phrases (*na początku…, kolejną sprawą…, na końcu…*).
- The task card can be just a topic ("Proszę opowiedzieć o filmie…"), a topic with a plan, or a topic with guiding questions. It can also be an opinion question that asks for a justification ("Czy zgadza się Pan/i z opinią, że… Proszę uzasadnić").
- B1 monologue types:
  - one's own interests, experiences, plans, or dreams
  - a summary of a press article with a short comment
  - an account of an event, or a simple story
  - a description, or a characterisation
  - an opinion with a short justification

**Task 3 — Sytuacja komunikacyjna**: a role-play with the interacting examiner, either formal (Pan/Pani) or informal.
- Card examples: phone a language school to book a lesson; persuade a roommate who doesn't want to rearrange furniture; persuade a friend to go skiing with you.
- Candidate roles: friend, acquaintance, family member, tourist, stranger, pupil, teacher, student, professor, employee, employer, patient, customer.
- What the candidate must show:
  - opening, joining, sustaining, and closing a conversation
  - getting information and reacting to questions
  - introducing oneself or someone else, greeting and saying goodbye
  - wishes, thanks, apologies, and invitations
  - giving an opinion, justifying it, and persuading
  - simple phone-call conventions
- Candidates may ask for repetition, clarification, or spelling, and may check that they were understood. The AI examiner must handle such requests naturally, and they must not count against the candidate.

**Pronunciation requirements (B1)**:
- Tempo: not too slow.
- Intonation that matches the sentence type: statement, question, exclamation ("Pana tam nie było. / …? / …!"), and the intonation of requests.
- Stress groups: clitics attach to the next or previous word (*nie wiem, ze mną, kocham ją*).
- Stress in foreign words (*gramatyka*) and in past and conditional forms (*poszliśmy, zrobilibyśmy*).
- Sound contrasts: y vs i/e; ą, ę; sz/ż/rz/cz/dż vs ś/ź/ć/dź (*wiesz : wieś*); r vs l; ł vs l (*były : byli*); consonant clusters.
- An L1 accent is acceptable as long as it doesn't block understanding.

These are the checklist for the audio-based pronunciation assessment, and for its explanations.

**Assessment criteria** (NAWA): communicative ability, task completion, grammatical correctness, vocabulary, pronunciation & intonation. The 2021 paper fixes the oral total at **40 points** (pass at 20). The split across criteria is not published. Until an oral score card is found, the spec uses 5 criteria × 2 assessors × 0–4 = 40, flagged `"verified": false`.

### 1.6 Official sample tests: reference only
- The official sample tests (*przykładowe testy*) are used **only as reference** for the format, difficulty, text lengths, and style of the generated tests.
- They are never shown to users, never bundled, and never committed to the repo. They are kept locally in a git-ignored `reference/` folder.
- What the app ships is derived from them: structured specs and paraphrased style notes.
- Every test a user takes is original: either from a bundled pack (F1) or generated on demand.

## 2. Users and profiles

- Several local profiles share one device. Each profile has: name, native language (used for UI and explanations), target level, optional exam date, AI provider, and model choice.
- UI languages: **English, Polish, Ukrainian, Belarusian, Russian**. The native language picked for a profile sets both the UI and the language of AI explanations.
- No passwords. Profiles are a convenience, not a security boundary.
- API keys are per profile and kept in OS secure storage. They are never exported.

## 3. Features

### F1 Test pool
- The pool has two sources:
  - **Bundled tests.** These are pre-generated by the developers with the app's own generation pipeline. A human checks each one (answer keys, level fit). They ship with the app as data, so starting with them costs the user **no AI tokens**. There are **at least 10 per level** (60 for all six). Each level's pack is produced once its spec is complete.
  - **User-generated tests.** "Generate more" works at any time on the user's own key. Generation runs in the background, and a test is listed once it is ready.
- Uniqueness: the generator gets the topics and text titles the profile has already seen (bundled and generated) and must avoid them. Topics are drawn at random from the level's thematic inventory.
- A test has the full written part (all modules) and an oral set (3 drawable sets, as in the real exam).
- Bundled tests are read-only in the app assets. When a user starts one, it is copied into the profile. History therefore survives app updates, and exported profiles stay self-contained.
- Each test shows its status: *new / in progress / completed (score)*. A test can be retaken. Each attempt is kept separately.

### F2 Exam simulation
- **Full written exam**: the modules run in the official order. Each module has a countdown with the official duration and auto-submits when time runs out. Fixed breaks come between modules. **A break cannot be extended; it can be ended early.**
- **Oral exam**: a separate session (draw a set → prep timer → warm-up → 3 tasks).
- **Section practice**: one module, with the same timer and scoring, for targeted training.
- Timers use wall-clock deadlines, so a backgrounded app or a crash does not pause or reset the exam. On resume, the remaining time is recomputed. If time has run out, the module is submitted.
- Everything in the exam is in Polish (instructions, examiner, audio). The UI around it uses the native language.
- No pausing, no going back to a submitted module, no dictionary. These are the real exam rules.

### F3 Listening
- The AI writes listening scripts (dialogues, announcements, monologues) with speaker tags and pause/repeat markup that match the level's task types and lengths.
- The scripts are rendered to audio **once** on the device, with distinct voices per speaker, and cached as files. For a generated test, this happens at generation time. For a bundled test, it happens when the test is first opened, because bundled tests ship as text only to keep the app small.
- On-device rendering uses the user's speech backend: offline Polish voices by default, or OpenAI TTS if the user has a key and chooses it.
- Playback follows the exam scheme: reading time before each recording, the number of plays set per task (B1: task I once, the others twice), pauses between plays and tasks. The user cannot seek or replay.
- Picture-matching tasks (B1 listening V: 11 illustrations A–K) get their illustrations from the same image pipeline as the oral photos (F6): generated, or picked from the pack by tag.

### F4 Reading & grammar
- Auto-scored against the answer key.
- Gap-fill and open grammar answers are normalised (trimmed, single spaces, Unicode NFC). Case is ignored. **Diacritics and spelling are not ignored**, because the exam counts spelling.
- Each open item stores a list of accepted answers. If an answer is not in the list, it scores 0, and the review offers "ask AI whether this is also correct". If the AI says yes, the answer is flagged as disputed but the score is unchanged, because the real exam is strict.

### F5 Writing (handwritten)
1. The user writes on paper, like in the exam. The timer runs in the app.
2. The user photographs or scans the pages: camera on Android; image or PDF file on desktop.
3. The AI transcribes the handwriting **exactly**, keeping the user's errors.
   - A word it cannot read is marked `[nieczytelne]`, not guessed, because the real exam can't credit an illegible word either.
   - The user reviews the transcription and can fix only OCR misreads. Every edit is logged and shown in the review.
4. The app counts words (in code, not by AI) and checks them against the task's required number with the level's tolerance (§1.4).
5. Grading mirrors the real exam (§1.4): **two independent AI grader runs (assessor A and B)**. Each fills the level's score card: for B1, the 8 sub-scores t/f/o, l/s/st, g/o, giving 15 per assessor. The app sums A + B per criterion, then the total (B1: /30).

   The grader gets the level's text-type requirements, the orthography scope, and the word-count result. Its feedback has:
   - points per criterion for each examiner, with a short reason
   - an examiner comment in Polish in the official style, ending with a verbal grade, plus a translation in the native language
   - an error list: quoted span, category (one of the 6 official categories), correction, and the rule explained in the native language
   - "what is missing": the concrete changes that would add points (e.g. "missing place and date in *życzenia* → criterion 1")
6. Optional: generate a **model answer** for the same task. It can be saved to "My examples".

### F6 Speaking (AI examiner)
- **Photo for task 1** ("describe the photo"):
  - The AI first writes a **scene spec** covering every element of the official description checklist (§1.5):
    - 2–4 people with distinct appearance, clothing, emotions, a guessable relationship, and a possible profession
    - a clear foreground and background, with left/right placement
    - visible colours, weather, season, and time of day
    - a mood
    - clear actions
    - cues for what happened before and what will happen next

    It fits the level and the test topic, from the 9 thematic blocks. There is no text in the image, and no real people, brands, or logos.
  - The photo then comes from one of two sources, in this order:
    1. **Generated** from the scene spec by an image model. Bundled tests ship with photos the developers generated in advance. For user-generated tests, this needs an OpenAI key and the setting "Generate photos" (on by default when a key is present).
    2. **Free-licence pack**: about 100 CC0/public-domain photos bundled with the app, each with a tag set and a scene spec written in advance. A photo is picked by topic tag, and the profile's recently used photos are avoided. This is the source for Claude-only users and when generation is off.
  - A generated photo is checked by a vision model against its scene spec. If it doesn't match, or has visible defects (garbled text, deformed people), it is regenerated once. If it still fails, the app uses a pack photo.
  - The scene spec is stored with the test. The examiner uses it to ask follow-up questions, and the grader uses it to judge task completion.
- The AI plays examiner 1. It speaks only Polish, follows the drawn set, keeps to the time per task, and asks follow-up questions the way a real examiner would. In task 3 it plays the role from the task card.
- The loop for each turn: record the user (push-to-talk, or end-of-speech detection) → speech-to-text → examiner reply → text-to-speech.
- Speech must work without an OpenAI key. The baseline is an offline Polish TTS and STT engine. The app downloads it on first run (with a progress bar and checksum check) before the first listening or speaking session.
- Target: the examiner starts replying within **4 s** after the user stops speaking, on a mid-range Android phone. This is checked in the Phase 1 spike.
- After the session, the whole transcript, with timings, is graded with the speaking rubric: points per criterion, errors with corrections, and explanations in the native language.
- **Pronunciation & intonation** are graded only when the provider can analyse audio (OpenAI audio models). Status: not implemented yet. OpenAI documents audio input for Chat Completions (`input_audio`, gpt-audio-1.5), but not text-only output with audio input, nor a size limit. One live request will settle it. The grader uses the B1 pronunciation checklist (§1.5) and points to the exact words, e.g. "*wiesz* sounded like *wieś*". Otherwise the criterion shows "not assessed" and is left out of the percentage. The app says so clearly.
- Model answers follow the official patterns:
  - photo description: general → detail, with the *plan* vocabulary
  - monologue: introduction → aspects → conclusion, with linking phrases
  - dialogue: the polite forms that fit the register
- Optional model answers: an example monologue or photo description, and an example dialogue. They can be saved.
- The user's recordings are stored for replay in the review.

### F7 Review
- Every attempt can be opened: every item, the user's answer, the correct answer, and points.
- An explanation for each item in the native language is generated **on demand** and cached.
- Writing and speaking show the transcription, the rubric breakdown, the error list, and any model answers.

### F8 Progress & readiness
- History: a list of attempts with date, mode, and score per section.
- Trend per section: % over time, with the pass threshold drawn as a line.
- Weak spots: the sections whose average over the last 3 attempts is below threshold + 10 points.
- Readiness (if an exam date is set): days left, and a "ready / borderline / not ready" status for each section, based on the last-3 average against the threshold.

### F9 Export / import
- Export a profile to one `.pltp` file (a zip): its database, media (scans, recordings, audio), and a manifest with the format version. API keys are left out.
- Export never loads the zip into memory: it is built in a temp file, then copied to a folder the user picks (desktop; asks before overwriting) or handed to the system share sheet by path (Android).
- Import on another device creates a new profile. If the name is already taken, a suffix is added. The importer validates the manifest, rejects unsafe paths (zip-slip), checks size limits, and migrates the schema if needed.

### F10 Settings
- Provider (Claude / OpenAI), API key, speech backend (provider / offline), "Generate photos" (needs an OpenAI key), native language, target level, and exam date.
- An OpenAI key can be added next to a Claude key, only for speech and photos.
- **Models** (per profile), one row per purpose: text (tests, grading, examiner, explanations, handwriting; default Claude `claude-opus-5-5`), OpenAI text-to-speech, speech-to-text and image generation. Each row is a dropdown: recommended models first (tier badge, note, price), then the other models of that purpose from the provider's list-models endpoint, then "Custom…". Without an OpenAI key the row names the offline/bundled alternative. A saved id missing from the account's list gets a warning. Catalog and id classifier: `lib/ai/model_catalog.dart`. "Test connection" reports the usable-model count and offers the recommended set.
- **Advanced (per profile)**: the offline examiner voice and the Whisper size (tiny/base/small).
- **Oral part exemption** (per profile): a switch for a documented hearing/speech impairment (from 2027-01-01). On: the full exam is the written exam, its result notes "Oral part: exempt", progress and readiness ignore speaking; oral practice stays available.
- **Live transcription** (Android only, per profile): Whisper (offline) or the Android system recognizer for the candidate's oral turns.
- **Audio devices**: microphone (input) and speaker/headset (output) can be chosen from the devices the platform reports, each with a "System default" option and a short test (record 3 s and play it back; play a sample sentence).
  - The choice is saved **per device, app-wide**, not per profile, because device IDs belong to one machine and must not travel in an exported profile.
  - If a saved device is missing (unplugged), the app falls back to the system default and says so once.
  - Platforms that don't support choosing a device hide that control.
- "Test connection" button.

## 4. Non-functional

- **Offline-first**: everything except AI calls works offline. Generated tests are fully cached, including audio.
- **Never lose data**: each answer is saved as it is entered. An attempt survives a crash or kill.
- **Privacy**: data stays on the device and is sent only to the AI provider the user chose. No telemetry.
- **AI failure handling**: retry with backoff. Show provider errors as they are (invalid key, quota). A failed generation never leaves a half-saved test. Grading can be retried later, and the attempt keeps its "pending grading" state.
- **Copyright**: official sample tests are used only to derive specs and style. They are never bundled or reproduced.

## 5. Out of scope for v1
Tuning of A1, A2, C1, and C2 (their specs exist but are unverified), youth variants, cloud sync, accounts, iOS/macOS builds (Flutter makes them possible later), live voice streaming (OpenAI Realtime), a spaced-repetition vocabulary trainer, and downloadable test packs (bundled packs are updated with app releases).
