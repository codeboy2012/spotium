# Lock screen — Workshop category research

**Access status: gated.** `https://chroma.pw/workshop/lock-screen` returns HTTP 307 to `/signin` anonymously. No Workshop lock-screen entries, listings, authors, counts or bundles were accessible.

## Redirect-shell metadata (not Workshop content)

- Title: `Lock screen · Workshop · Chroma`
- Description: `How lyrics look on the lock screen.`
- OG image: `https://chroma.pw/og/workshop-lock-screen.png` — HEAD 200, 438,574 bytes, `image/png`
- Redirect body: 12,483 bytes, SHA-256 `b98540d5b7dd1e312d395ab33d20d1e13f1a0d3143d961c87aa9bcf2fb67b626`
- Meta robots: `noindex, nofollow`

## Files in this folder

| File | Contents |
| --- | --- |
| `redirect-metadata.json` | Target URL, status, metadata and hashes |
| `public-examples.json` | Homepage showcase styles, preview media, 16 built-in style names/font families/CSS lengths from public client code |
| `style-format-notes.md` | Observed card renderer, CSS/template limits, variables, syntax, diagnostics and caveats |
| `../schemas/inferred-lock-style.schema.json` | Partial inferred schema for preview style input — **not official** |

## Publicly visible examples (not Workshop entries)

The homepage showcases five lock-screen styles, all credited to Chroma:

| Style | Public preview files | Related built-in id in public client |
| --- | --- | --- |
| Vinyl | `/media/home/lock-styles/vinyl.mp4`, `.webp` | `builtin:vinyl` |
| Poster | `/media/home/lock-styles/poster.mp4`, `.webp` | `builtin:poster` |
| Messages | `/media/home/lock-styles/messages.mp4`, `.webp` | `builtin:messages` |
| Polaroid | `/media/home/lock-styles/polaroid.mp4`, `.webp` | `builtin:polaroid` |
| Stickers | `/media/home/lock-styles/stickers.mp4`, `.webp` | `builtin:stickers` |

Homepage copy also states: "From the Workshop, or your own in CSS." An additional preview, `/media/home/lock/every-line.mp4`/`.webp`, illustrates lyrics on the lock screen. The public website client bundle contains definitions for 16 built-in styles (`classic, poster, receipt, stickers, vinyl, messages, number, subtitles, duotone, polaroid, tiles, print, starburst, cover-letters, window, rgb`); the 16 are built-in web preview definitions, **not** a Workshop entry list.

## Findings on requested topics

- **Presentation:** A lock-screen style is a self-contained CSS + optional HTML-like template rendered into a **1080×1440** card in the public website preview. It is designed to display timed lyric lines with optional previous/next lines, translation, title/artist, progress and clock/date variables.
- **Artwork and background treatment:** Card data/CSS supplies `--cover` (cover image), `--accent` and `--c1..--c4`; templates can use a `.bg` element and CSS can blur, transform or filter the cover. Cover blur behind bold lines is the stated idea of the built-in Classic style. The preview supplies the cover as a texture/image to CSS; no network loading is allowed.
- **Playback information:** Template fields include title, artist, album, progress, current/previous/next lyric lines with times, translation, words with index, clock/hour/minute/period, date/weekday/day/month/year. Actual native app playback/lock-screen integration is not verified.
- **Layout and typography:** HTML allowlist plus CSS layout/text/filter/transform/animation support; the public client exports `FONTS_MAX = 32` for font families (exact enforcement semantics unverified); styles use bundled font-pack families (e.g. Oswald, Space Mono, Syne, Instrument Serif, Geist, Geist Mono, Caveat, Playfair Display). Custom `@font-face` is rejected/warned; external `@import` is an error.
- **Customization:** Style name max 40 chars; CSS max 65,536 chars; template max 8,192 chars. No style selector, variable parameters or upload API were accessible from the gated Workshop.
- **Platform limitations (general iOS):** Third-party apps cannot replace the system lock-screen UI. Public options are Now Playing metadata, Live Activities/Dynamic Island, widgets and animated artwork. The public Chroma previews are card renderers; Chroma's exact native lock-screen technique is not verified. Spotium-specific limits are detailed in [`../compatibility/feature-compatibility.md`](../compatibility/feature-compatibility.md).
- **Integration requirements:** A renderer/preview host, cover image, timed lyric line data, font-pack handling, HTML sanitizer and CSS engine, plus a presentation surface. Native lock-screen integration would need a separately authorized/verified approach.
- **Documented vs inferred:** Homepage copy and redirect metadata are public-facing statements. The CSS engine, built-in styles and template fields come from public website client code (`3k6dq3b6admps.js`) and are inferred for research purposes. Unknowns include Workshop record/bundle format, server validation, native renderer and all actual entries.

See [`style-format-notes.md`](style-format-notes.md) for the detailed observed rules and caveats.
