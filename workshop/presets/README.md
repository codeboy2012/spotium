# Presets — Workshop category research

**Access status: gated.** `https://chroma.pw/workshop/presets` returns HTTP 307 to `/signin` anonymously. No Workshop preset entries, listings, authors, files, hearts or counts were accessible.

## Redirect-shell metadata (not Workshop content)

- Title: `Presets · Workshop · Chroma`
- Description: `Equalizer, reverb and effects, with every file they bring listed.`
- OG image: `https://chroma.pw/og/workshop-presets.png` — HEAD 200, 401,802 bytes, `image/png`
- Redirect body: 12,607 bytes, SHA-256 `4fa550d4b67754de5948dabcb0b926e57ae90027c7f854654fa33746470f6fce`
- Meta robots: `noindex, nofollow`

## Files relevant to presets

| File | Contents |
| --- | --- |
| `redirect-metadata.json` | Target URL, status, metadata and hashes |
| `public-examples.json` | Homepage sound-preset demo cards, derived preview settings, iPod preview assets, public client UI evidence |
| `../audio-presets/homepage-demo-presets.json` | Detailed homepage demo preset data and public preview effect descriptors |
| `../audio-presets/format-notes.md` | Audio preset display fields, settings keys/ranges, file kinds, cautions |
| `../schemas/inferred-audio-preset-preview.schema.json` | Partial inferred preview/display schema — **not official** |

## What is publicly visible (homepage demo cards, not Workshop entries)

The homepage's "Sound presets" section shows five cards, all "by Chroma":

| Preset | Colour | 15-band EQ gains (dB) | Bass gain (dB) |
| --- | --- | --- | ---: |
| Warm | peach | 3, 3, 3, 2, 1, 0, -1, -1, -2, -3, -3, -4, -5, -6, -6 | — |
| Bass | graphite | 6, 5, 4, 3, 1, 0, 0, 0, 0, 0, 1, 1, 1, 0, 0 | 4 |
| Vocal | cobalt | -1, -1, -1, 0, 0, 0, 1, 2, 3, 4, 3, 3, 4, 5, 5 | — |
| Electronic | coral | 5, 4, 3, 1, 0, -1, -1, -1, 0, 0, 1, 2, 3, 4, 5 | — |
| Late night | white | 2, 2, 2, 1, 0, -1, -2, -2, -1, 0, -1, -2, -3, -4, -4 | — |

Bands are 25, 40, 63, 100, 160, 250, 400, 630, 1000, 1600, 2500, 4000, 6300, 10000, 16000 Hz. The public client uses iPod body/glass preview frames under `/workshop/ipod/` (10 body colour/size WebPs + 2 glass WebPs). The five cards are homepage showcase demos; they are **not** claimed to be Workshop entries.

## Findings on requested topics

- **Preset organization and categories:** The public site groups sound presets in one Workshop category (`/workshop/presets`) and mentions "Chroma Hub", hearting and one-tap use. Actual filters/sorts were not accessible. Homepage sound presets are separate from the 16 lock-screen styles, 8 lyrics shaders and player shader showcase.
- **Naming conventions:** Homepage demo names are short English names (`Warm`, `Bass`, `Vocal`, `Electronic`, `Late night`). In public preview code, homepage cards synthesize IDs like `home-Warm` and mark author Chroma/`official: true`; that is a web preview convention, not a verified Workshop naming rule. Public docs media also mentions "headphone corrections" (AutoEq) in release notes, separate from presets.
- **Metadata:** Public preview UI displays name, author (`by <author>` or Chroma if official), hearts count, published date, effects summaries (title/value/detail) and files (name, kind, size). The 307 metadata promises "every file they bring listed." See [`../audio-presets/format-notes.md`](../audio-presets/format-notes.md).
- **Configuration structure:** Observed preview fields include `settings` (post gain, limiter, compander, bass, 15-band EQ, graphic EQ, reverb, stereo widening, crossfeed, tube/analog, convolver/DDC/liveprog file bindings). Ranges are summarised in the audio-presets notes and schema. This is **not** a confirmed Workshop bundle format.
- **Relationship to other Workshop categories:** Presets are audio/effects; they are grouped with shaders under Workshop navigation in the shell, but the public Workshop shell's New menu notice explicitly says they are **saved in the app**: `Presets are saved in the app` and `Audio effects › Save as preset. They show up here once saved.` They are not created with the web shader-style editor.
- **Import/export behaviour:** Not accessible. No preset bundle, import button or export format was retrieved. How a preset shares files (IR WAV/FLAC, DDC, liveprog EEL script) is unknown, beyond the public preview listing names/kinds/sizes.
- **Default and custom presets:** Five homepage demo presets (Chroma) were observed. Public client preview includes official + author display logic. The native app's default presets, user presets and Workshop-published presets cannot be inspected without auth; Spotium already has its own local built-in presets (not copied here).
- **Import/export and safety:** liveprog/script presets are third-party executable DSP scripts; the public UI warns `Runs a script from its author.` Treat any future import as untrusted code. No download of such files was attempted.

For detailed audio-effect keys, files, graphic EQ syntax and compatibility notes, start with [`../audio-presets/README.md`](../audio-presets/README.md) and [`../audio-presets/format-notes.md`](../audio-presets/format-notes.md).
