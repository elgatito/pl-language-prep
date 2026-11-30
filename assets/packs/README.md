# Bundled test packs

`assets/packs/<level>/<bundledId>.json` is a test's `contentJson` plus
`bundledId`, `level`, `specVersion`, `topics` and `approved`. Pictures live in
`assets/packs/<level>/img/<bundledId>_*.jpg` and are referenced as
`asset:assets/packs/<level>/img/...`. Audio is not shipped; the device renders
it from the listening scripts.

Only `"approved": true` packs are offered in the app; the pack-only fields are
dropped when a pack is copied into a profile (`lib/exam/packs.dart`).

## Workflow

1. Generate (unapproved, resumable, ids `b1-001`...; topics of existing packs
   are avoided):
   `ANTHROPIC_API_KEY=... dart run tool/generate_pack.dart --level B1 --count 10 [--images openai]`
2. Review: `dart run tool/review_pack.dart assets/packs/B1/b1-001.json --overlap reference/`
   prints the whole test with answer keys, and reports any 12-word sequence
   shared with a `.txt` extraction of the official papers in `reference/`.
3. Fix mistakes by editing the JSON by hand (or delete it and regenerate).
4. Approve: add `--approve` (needs `--overlap`; refused on overlap or invalid pack).
5. Commit the JSON and its images.
