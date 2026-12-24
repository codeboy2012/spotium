# Tab bar — Workshop category research

**Access status: gated.** `https://chroma.pw/workshop/tab-bar` returns HTTP 307 to `/signin` anonymously. No tab-bar shader entries, authors, screenshots or counts were accessible.

## Redirect-shell metadata (not Workshop content)

- Title: `Tab bar · Workshop · Chroma`
- Description: `Shaders drawn in the tab bar's glass, behind it, on it or in front, moving with the music and the taps.`
- OG image URL declared: `https://chroma.pw/og/workshop-tab-bar.png` — HEAD returned **HTTP 404** (no type/size)
- Redirect body: 12,850 bytes, SHA-256 `c35ccaca65ea6fb11fb98f03757b722fd11e71a084bf3345fe344b17b89a69cd`
- Meta robots: `noindex, nofollow`

The OG image being missing is recorded as an observation; it does not establish why.

## Files in this folder

| File | Contents |
| --- | --- |
| `redirect-metadata.json` | Target URL, 307 details and metadata |
| `contract-notes.md` | Tab-bar shader rules, layers, frame inputs, elements and limits observed in public client code |
| `public-examples.json` | Empty entries list plus public metadata/preview asset references |

## Findings on requested topics

- **Tab appearance and layout:** The category description and public contract describe layers drawn **behind, on/in the glass, or in front** of the tab bar. The public shader manifest supports `behind`, `glass`, `front` (1–3 unique layers) plus `overflow` and `idle`. Actual Workshop entry appearances were not accessible.
- **Icons and selection states:** The tab-bar shader prelude exposes named elements (`tab0..5`, `island0..5`, `capsule`, `lit`, `bubble`, `lens`, etc.) and interaction state (`barTab`, `barPress`, `barMorph`, `touches`, element states, tap counts). This is shader input, not proof of how the public client draws real tab icons; tab bar hosts own the icons and selection UI.
- **Colors and customization:** Colors arrive through track palette fields (`color0/1/2`, accent) and shader params (`float/toggle/color/choice` allowed for bar shaders); `scale` 0.25–1, `fps` 30/60, images max 2, params slot budget 16/32. No tab-bar styles catalogue was retrievable.
- **Animation and transitions:** `idle` can be 0, 10 or 30; `overflow` 0–120 (default 24); shader layer functions run with time, tabs/taps, and audio fields. The 307 metadata mentions "moving with the music and the taps."
- **Positioning and spacing:** Shader-side rectangle/radius helpers (`barRect`, `barRadii[8]`, `chromaBarPoint`, `chromaBarRadius`) are exposed; layout uses `layout`/`bar` use declarations. The real geometry comes from the host tab bar. No Workshop entry layout presets were accessible.
- **Supported configurations and integration expectations:** From public client code, tab-bar shaders are contract-1 WGSL with `kind:"bar"`, omit unsupported uses (`clip, text, lyrics, disc, logo, photo`), and are limited to two images and 30/60 fps. Native Chroma app details are unverified. Public client shell shows a "Tab bar shader" item in the New menu, but no creation workflow was executed.
- **Public-related asset:** `/workshop/bar-frame.webp` returns HEAD 200, 9,816 bytes, `image/webp`; it is not referenced in the current homepage HTML, so its purpose is inferred from the path/name only.

Public GitHub release notes (repo `skopevoj/spoti.pw`, tag v1.2.0 dated 3 December 2026) mention tab-bar shaders and Spotify 9.2.4. That is release-note documentation, not a format specification; the current public repo code predates the Workshop and contains no tab-bar shader implementation.

Spotium integration feasibility and limits are analysed in [`../compatibility/feature-compatibility.md`](../compatibility/feature-compatibility.md) (Tab bar section). The essential runtime limit is that the real tab bar is system/Spotify-owned; shader layers can only be drawn as overlays around it in an app, not replace system behaviour.
