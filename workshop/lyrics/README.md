# Lyrics — Workshop category research

**Access status: gated.** `https://chroma.pw/workshop/lyrics` returns HTTP 307 to `/signin` anonymously. No Workshop lyrics entries, listings, authors, counts or bundles were accessible. The 307 shell supplies only:

- Title: `Lyrics · Workshop · Chroma`
- Description: `How the lyrics look as they are sung.`
- OG image: `https://chroma.pw/og/workshop-lyrics.png` — HEAD 200, 362,945 bytes, `image/png`
- Redirect body: 12,425 bytes, SHA-256 `290dd9620d6a458baa27a22275112ffdb305d9309a67ab09b9c6c179a699df7c`
- Meta robots: `noindex, nofollow`

## Files in this folder

| File | Contents |
| --- | --- |
| `redirect-metadata.json` | Target URL, status, redirect metadata and hashes |
| `public-examples.json` | Homepage lyrics-shader showcase, author credits, preview media, public preview notes |
| `contract-notes.md` | Facts about the lyrics shader contract 1 observed in public client JS, with limits and unknowns |
| `../schemas/inferred-lyrics-shader-manifest.schema.json` | Inferred JSON Schema — **not official** |

## What is publicly visible (homepage, not Workshop entries)

The homepage showcases eight lyrics shaders, all credited to Chroma: **Neon sign, Inferno, Hologram, Chrome, Blueprint, Split-flap, Frost, Liquid gold**. Each has public preview media `/media/home/lyrics-shaders/<slug>.mp4` and `.webp` (HEAD-checked 200; sizes in the asset inventory).

Related homepage section media: `/media/home/lyrics/word-by-word.mp4` and `.webp`; copy states each word lights up as sung, surrounding lines blur, and a line can be tapped to jump there. The public client uses four demo tracks and sample lyric variants (plain, short, long, Czech, Japanese, Arabic, intro/gap) for the web preview; these are preview fixtures, not Workshop entries.

## Findings by requested topic

- **Presentation and layout:** Lyrics shader manifest has `font` (family, weight, italic, case, tracking, size, lineHeight) and `layout` (align, spacing, pad); WGSL entry `fn lyric` draws each line box; optional `fn background` draws the view. The prelude exposes styled glyph, word and line-data textures, so shaders can style per-line/per-word glyphs. Confirmed in public client code; exact native rendering is not verified.
- **Highlighting and synchronisation:** The preview frame exposes line/word timing and sung/unsung colours (`lyricLines`, `lyricWords`, sung/unsung/dim/glow/fade, timing, progress, etc.). Public homepage copy describes word-by-word highlight and blurred neighbouring lines. No official lyric file format or server timing schema was published; public preview demo tracks use timing data bundled in client JS.
- **Animation and transitions:** The shader returns premultiplied sRGB per pixel and receives `time`, `deltaTime`, `frameIndex`, line-change fields, beat/audio fields and `uses` guards (`audio`, `tilt`, `artwork`, `previous`, `lineMap`, `touch`, `images`). A 30/60/120 `fps` manifest field exists.
- **Background and artwork:** `background: "optional" | "required"` selects whether `fn background` must be defined; `backgroundScale` 0.25–1 (default 0.5). `uses:"artwork"` permits reading artwork; `lineMap` gives a line-map texture. Cover/background themselves are supplied by the host and not defined by a downloadable format here.
- **Customization:** float/toggle/color parameters (max 16 slots; colour uses 3); no `choice` and no `group` key. Max 4 images (no mips; frames allowed).
- **Supported lyric formats and timing metadata:** not published and not recoverable without entries. The contract only describes line boxes, timing fields and text textures. Demo track modules in public JS are web-preview fixtures; do not treat them as Workshop upload formats.
- **Documented vs inferred:** Public "documented" evidence is limited to homepage copy and the gated-route description. The contract details come from observed public client code and are labelled inferred. See [`contract-notes.md`](contract-notes.md) for the distinction and unknowns.
