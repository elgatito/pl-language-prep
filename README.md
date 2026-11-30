# pl-language-prep

[![CI](https://github.com/elgatito/pl-language-prep/actions/workflows/ci.yml/badge.svg)](https://github.com/elgatito/pl-language-prep/actions/workflows/ci.yml)

Website and downloads: https://elgatito.github.io/pl-language-prep/
Polish Language Preparation app: a free simulator for the Polish state certificate exam (B1/B2).

## Features

- Full written exam (listening, reading, grammar, writing) with the real timers, breaks and scoring, plus section practice
- Oral exam with an AI examiner, recording and offline speech recognition
- AI-generated tests (your own Claude or OpenAI key), listening rendered on the device; bundled reviewed tests appear as "Included test" once packs ship
- Handwriting scan transcription and grading by the exam criteria; explanations in your native language
- Progress dashboard, weak spots, exam readiness, history; profiles with export and import
- UI in English, Polish, Ukrainian, Belarusian and Russian; no telemetry, data stays on the device

## Testing status

Early release. Automated tests (unit, widget flows, screenshots) pass in CI. Not yet verified: speech, camera, recording and playback on real devices; the quality of generated tests and grading against the real APIs; OpenAI pronunciation grading (deferred); no bundled test packs have been generated yet. See [docs/PLAN.md](docs/PLAN.md).

Docs: [Spec](docs/SPEC.md) · [Architecture](docs/ARCHITECTURE.md) · [Plan](docs/PLAN.md) · [Releasing](docs/RELEASING.md) · [Development](docs/DEVELOPMENT.md)

License: [GPL-3.0](LICENSE). The app bundles espeak-ng (GPL-3.0) via sherpa-onnx for offline Polish speech.
