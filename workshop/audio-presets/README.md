# Audio presets — technical research

There is no separate `/workshop/audio-presets` target in the task. This folder holds the technical audio-preset findings that sit alongside [`../presets/`](../presets/README.md): the website preview's audio preset display model, observed settings keys/ranges, file kinds and cautions.

**Access status:** `/workshop/presets` → HTTP 307 `/signin`; no Workshop preset or audio preset bundle was accessible. All technical details here come from public website pages/client code and public legal/release notes, not from an official format specification or a native app export.

## Files in this folder

| File | Contents |
| --- | --- |
| `homepage-demo-presets.json` | Five homepage demo presets (gains, colours, derived settings), EQ band list, effect descriptors, labels, file kind mapping |
| `format-notes.md` | Detailed narrative: display fields, settings dictionary, file kinds, relationships, differences vs Spotium, unknowns |
| `../schemas/inferred-audio-preset-preview.schema.json` | Partial inferred schema for preview/display model — **not official** |
| `../presets/public-examples.json` | Homepage sound preset cards and asset references |
| `../presets/redirect-metadata.json` | Target redirect evidence |

## Short summary

- **Homepage showcase (not Workshop entries):** Warm, Bass, Vocal, Electronic, Late night — five Chroma “Sound presets” cards; data and preview assets recorded in the JSON file above. The public Workshop shell New menu notice says `Presets are saved in the app` and `Audio effects › Save as preset. They show up here once saved.`
- **Public preview display fields observed:** `name`, `author`, `official`, `curve` ([Hz, dB] pairs), `effects` list, `files` list (`name`, `kind`, `size`), `hearts` (count or null), `published` (date or null), UI `id`.
- **File kinds:** `ir` (IR / Impulse response), `ddc` (DDC / ViPER DDC file), `liveprog` (Script / Liveprog script; public UI warns `Runs a script from its author.`). A zero/absent size is displayed as `Not on the server` in the preview UI.
- **Settings descriptor keys (public preview):** `postGain`, `limiterThreshold`, `limiterRelease`, `compander` (+ `.time`, `.gains`), `bass` (+ `.gain`), `eq` (+ `.gains`), `geq` (+ `.nodes`), `reverb` (+ `.preset`), `wide` (+ `.level`), `crossfeed` (+ `.mode`), `tube` (+ `.drive`), `convolver` (+ `.file`, `.name`, `.mode`), `ddc` (+ `.file`, `.name`), `liveprog` (+ `.file`, `.name`). Ranges and notes are in `format-notes.md` and the JSON files.
- **Privacy notice (public policy, last updated 22 Dec 2026):** Audio presets and AutoEq lists are downloaded from `chroma.pw`; shared audio presets in Library are reported to `chroma.pw`. See [`../references/attribution-and-licensing.md`](../references/attribution-and-licensing.md).

## What is not claimed

- These keys are **not** an official Chroma preset file schema; they are an inferred preview/descriptor model.
- No audio processing capability beyond the names/ranges observed in public preview code is asserted. No audio was played or downloaded.
- No compatibility with Spotium's engine is claimed without import/format tests. Spotium's existing effects and presets are summarised in [`../compatibility/feature-compatibility.md`](../compatibility/feature-compatibility.md).
