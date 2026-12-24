# Audio preset format notes — observed preview model, not an official schema

**Evidence:**

- Public website client chunks `2mlvwsr4dx1_1.js` (52,470 B; SHA-256 `dc3ee3eb2358adc885bc3fbc7de51ccdff2bc2ad56963be908d46533d9e154f1`), `2mqzgohxbzyv5.js` (70,880 B; SHA-256 `d5660fae853553abc9160cf1d4c0fc5ad0ae12c5fc9a13b5016ec06e15211271`) and `0r6i-14qkii5y.js` (30,529 B; SHA-256 `14ca465125d97108a6bf4a959ccf3bf0fc47acd9b0e7ed71f56afb0c48d31583`), retrieved 23 December 2026.
- Public homepage `https://chroma.pw/` (273,040 B; SHA-256 `ed99a394637f5246b002c40c190d77ef83e5dcdae1a7dc952b6af6c0baa4ec18`).
- Public `/terms`, `/privacy`, and public GitHub release notes for context.

These are **public web preview/display structures**. No Workshop preset bundle, import/export file or server response was accessible; `/workshop/presets` redirects to `/signin`. The native app's stored format may differ.

Inferred partial schema: [`../schemas/inferred-audio-preset-preview.schema.json`](../schemas/inferred-audio-preset-preview.schema.json). Structured demo data: [`homepage-demo-presets.json`](homepage-demo-presets.json).

## 1. Public preview display fields

Observed in the iPod-style preset preview/detail UI and preset cards:

| Field | Observed shape | Notes |
| --- | --- | --- |
| `id` | string | UI/list key; homepage preview cards use `home-<name>`. Stored/server IDs unknown |
| `name` | string | Preset display name |
| `author` | string | Shown as `by <author>` when not official; Chroma name otherwise |
| `official` | boolean | True → Chroma; otherwise `by <author>` |
| `curve` | array of `[frequency_hz, gain_db]` pairs | Used for the EQ graph. Homepage demo preview builds 65 log-spaced points from 20 Hz to 20 kHz using EQ gains |
| `effects` | array of `{title, value, detail?}` | Human-readable effect summaries; titles observed include Equalizer, Graphic EQ, Bass boost, ViPER DDC, Stereo widening, Analog modelling |
| `files` | array of `{name, kind, size?}` | File list; kinds `ir`, `ddc`, `liveprog`; size 0/absent displays `Not on the server` |
| `hearts` | integer or null | Heart count; null for homepage demo cards |
| `published` | date/display string or null | Detail view label "Published"; null for demo cards |
| `settings` | object | Preview settings dictionary (homepage cards); not verified as stored bundle shape |

Observed detail-view labels: **Hearts, Published, By, Effects, Files**. Effect short labels: Bass boost → Bass, Equalizer → EQ, ViPER DDC → DDC, Stereo widening → Widening, Analog modelling → Analog. File labels: `ir` → IR / "Impulse response"; `ddc` → DDC / "ViPER DDC file"; `liveprog` → Script / "Liveprog script", with warning **"Runs a script from its author."**

## 2. Public preview settings dictionary

`0r6i-14qkii5y.js` exposes value descriptors for the homepage's audio-effect preview. Keys and ranges observed:

| Key | Kind | Observed range / shape |
| --- | --- | --- |
| `postGain` | number | -12 to 12 |
| `limiterThreshold` | number | -24 to 0 |
| `limiterRelease` | number | 10 to 500 |
| `compander` | switch | boolean |
| `compander.time` | number | 0.05 to 0.5 |
| `compander.gains` | gains string | 7 gains, each within ±1 in the public preview descriptor |
| `bass` | switch | boolean |
| `bass.gain` | number | 1 to 15 |
| `eq` | switch | boolean |
| `eq.gains` | gains string | 15 gains, each within ±12; bands 25–16000 Hz (list below) |
| `geq` | switch | boolean |
| `geq.nodes` | Graphic EQ text | Public preview parser matches the `graphiceq:` prefix case-insensitively; semicolon-separated `freq gain` pairs (1–512 pairs, freq 0–24000, gain −60..30), sorted by frequency |
| `reverb` | switch | boolean |
| `reverb.preset` | integer | 0 to 8; names `Ambience, Small room, Medium room, Large room, Chamber, Plate, Small hall, Large hall, Cathedral` |
| `wide` | switch | boolean |
| `wide.level` | number | 0 to 100 |
| `crossfeed` | switch | boolean |
| `crossfeed.mode` | integer | 0 to 2; labels `Jan Meier (650 Hz, 9.5 dB)`, `Chu Moy (700 Hz, 6 dB)`, `Default (700 Hz, 4.5 dB)`; short names `Jan Meier`, `Chu Moy`, `Default` |
| `tube` | switch | boolean |
| `tube.drive` | number | 0 to 18 |
| `convolver` | switch | boolean |
| `convolver.file` / `.name` / `.mode` | file key / display name / integer | mode 0 to 2: `Original, Trimmed, Minimum phase` |
| `ddc` | switch | boolean |
| `ddc.file` / `.name` | file key / display name | |
| `liveprog` | switch | boolean |
| `liveprog.file` / `.name` | file key / display name | |

**EQ bands (Hz):** 25, 40, 63, 100, 160, 250, 400, 630, 1000, 1600, 2500, 4000, 6300, 10000, 16000.

**Gains serialization observed:** homepage cards join gain arrays with `;` into `eq.gains` (e.g. Warm → `3;3;3;2;1;0;-1;-1;-2;-3;-3;-4;-5;-6;-6`). The public descriptor stores `compander.gains` and `eq.gains` as gain strings; whether stored Workshop presets use the same string encoding is unverified.

**Graphic EQ caveat:** the public preview parser matches the prefix `graphiceq:` **case-insensitively** (`/i`), so `GraphicEQ:` is accepted by that regex. It then reads semicolon-separated `freq gain` pairs (numeric syntax includes sign/decimal/exponent forms), rejects malformed/empty/>512 pairs, validates frequency/gain ranges and sorts pairs by frequency. Spotium's existing engine also describes `GraphicEQ:` AutoEq-style nodes, but separator/sorting/cap behaviour and the stored Workshop representation still need tests with real authorized samples before assuming compatibility.

**File key mapping observed:** convolver → `ir`, ddc → `ddc`, liveprog → `liveprog`; the public client pairs each effect switch/file/name with those kind labels and reads settings keys `<effect>.file` and `<effect>.name`. This is client preview behaviour, not confirmed server storage.

## 3. Homepage demo presets (not Workshop entries)

All five are credited `by Chroma` on the homepage and constructed in `0r6i-14qkii5y.js` as `{id:"home-"+name, name, author:"Chroma", official:true, settings:{eq:true, "eq.gains": joined, optional bass}, files:[], hearts:null, published:null}`.

| Name | Colour | 15 EQ gains (dB) | Bass |
| --- | --- | --- | --- |
| Warm | peach | 3,3,3,2,1,0,-1,-1,-2,-3,-3,-4,-5,-6,-6 | off |
| Bass | graphite | 6,5,4,3,1,0,0,0,0,0,1,1,1,0,0 | on, gain 4 |
| Vocal | cobalt | -1,-1,-1,0,0,0,1,2,3,4,3,3,4,5,5 | off |
| Electronic | coral | 5,4,3,1,0,-1,-1,-1,0,0,1,2,3,4,5 | off |
| Late night | white | 2,2,2,1,0,-1,-2,-2,-1,0,-1,-2,-3,-4,-4 | off |

Preview frames: `/workshop/ipod/body-{peach,graphite,cobalt,coral,white}-{360,720}.webp` and `/workshop/ipod/glass-{360,720}.webp`; effects preview: `/media/home/sound/effects.mp4` and `.webp`. Full sizes/checksums are in [`../assets/asset-inventory.json`](../assets/asset-inventory.json).

## 4. Saving and Workshop relationship

- Public Workshop shell New menu notice (seen in client chunks `0831hz4_-zhdi.js` and `42jtpx7u5ep63.js`; the phrase is **not** in the public homepage body): `Presets are saved in the app` / `Audio effects › Save as preset. They show up here once saved.`
- The public homepage shows the five Sound presets cards but does not carry that notice.
- Public shell menu items for web creation cover shaders (and optional looks/logos/covers); there is no evidence a preset can be created in the browser editor.
- Public privacy policy (last updated 22 Dec 2026) states audio presets and AutoEq lists are downloaded from `chroma.pw` and that shared audio presets in Library are reported to `chroma.pw`. This is documentation of data flow, not a format.
- Public GitHub release notes for older app versions mention audio presets in a Workshop inside Mod Settings, a preset Library and "Save current effects"; newer Workshop server/bundle code is not in the public repository.

## 5. Relation to Spotium (research only, no code changed)

Spotium already implements a comparable effects engine in `tweak/Sources/Shared/AudioEffects/` with keys stored under `spotifyglass.dsp.*` (post gain, limiter, compander, bass boost, 15-band EQ, Graphic EQ nodes, reverb, stereo widening, crossfeed, analog tube, convolver/DDC/liveprog files) and local presets under `spotifyglass.audioPresets`. The key names and concepts overlap strongly with the public Chroma preview descriptors, but this is **not proof of format compatibility**. Full component mapping, gaps, feasibility and test requirements are in [`../compatibility/feature-compatibility.md`](../compatibility/feature-compatibility.md) (Audio presets section).

## 6. Unknowns

- Actual Workshop preset bundle fields, download/import/export packaging, server validation, file naming and versioning.
- Whether a preset stores full settings, only differences from defaults, or both; whether file hashes are included and under which field name.
- Native app serialization and whether it matches the public preview keys.
- Default/custom preset catalogue contents on Workshop and author/ownership enforcement.
- Safety controls for third-party `liveprog` scripts and whether files are scanned.
- Any audio-quality/behaviour claim: no audio was processed or verified in this research pass.
