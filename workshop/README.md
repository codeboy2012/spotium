# Chroma Workshop research archive

A provenance-first research archive of what could be learned about **Chroma Workshop** from public sources on **23 December 2026**, assembled for Spotium planning. It is **not** a copy of Chroma Workshop.

> **Access headline:** All five target Workshop routes (`/workshop/shaders`, `/workshop/lyrics`, `/workshop/tab-bar`, `/workshop/lock-screen`, `/workshop/presets`) return **HTTP 307 → `/signin`** for anonymous visitors. No Workshop listings, entries, authors, counts, previews or download bundles were retrieved. The 307 response bodies are redirect shells with page metadata only. No authentication or access control was bypassed.

## What this archive contains

| Need | Read |
| --- | --- |
| Access status, redirects, sign-in gate, missing endpoints | [`accessibility-report.md`](accessibility-report.md), [`shared/http-evidence.json`](shared/http-evidence.json) |
| How research was done and evidence classified | [`research-methodology.md`](research-methodology.md) |
| All source URLs and hashes | [`sources.md`](sources.md), [`shared/public-client-evidence.md`](shared/public-client-evidence.md) |
| Machine-readable map of this archive | [`research-index.json`](research-index.json) |
| Asset metadata (no Chroma binaries preserved) | [`assets/README.md`](assets/README.md), [`assets/asset-inventory.json`](assets/asset-inventory.json) |
| Formats: what is known vs inferred | [`schemas/README.md`](schemas/README.md), [`schemas/schema-inventory.json`](schemas/schema-inventory.json) |
| Category notes | [`shaders/`](shaders/), [`lyrics/`](lyrics/), [`tab-bar/`](tab-bar/), [`lock-screen/`](lock-screen/), [`presets/`](presets/), [`audio-presets/`](audio-presets/) |
| Spotium integration research and feasibility | [`compatibility/feature-compatibility.md`](compatibility/feature-compatibility.md) |
| Attribution, licence and reuse policy | [`references/attribution-and-licensing.md`](references/attribution-and-licensing.md) |
| Full narrative report (8 required sections, tree, inventory, git state) | [`../outputs/phase15-workshop-research-report.md`](../outputs/phase15-workshop-research-report.md) |

## Quick access table

| URL | Anonymous result | Workshop content retrieved? |
| --- | --- | --- |
| `https://chroma.pw/workshop/shaders` | 307 → `https://chroma.pw/signin` (200) | **No** — title/description/OG metadata only |
| `https://chroma.pw/workshop/lyrics` | 307 → `/signin` (200) | **No** — metadata only |
| `https://chroma.pw/workshop/tab-bar` | 307 → `/signin` (200); declared OG image 404 | **No** — metadata only |
| `https://chroma.pw/workshop/lock-screen` | 307 → `/signin` (200) | **No** — metadata only |
| `https://chroma.pw/workshop/presets` | 307 → `/signin` (200) | **No** — metadata only |
| `https://chroma.pw/` | 200, 273,040 B | Public homepage showcase/copy |
| `https://chroma.pw/terms` | 200, last updated 30 Nov 2026 | Public legal terms |
| `https://chroma.pw/privacy` | 200, last updated 22 Dec 2026 | Public privacy policy |
| `https://chroma.pw/patch`, `/robots.txt` | 200 | Public pages |
| `https://chroma.pw/_next/static/chunks/*` | 44 files (40 JS + 4 CSS), all 200 | Public client code; fetched to `/tmp` only, not preserved |
| `https://github.com/skopevoj/spoti.pw` | Public | Older app source/docs at commit `031be5df…`; no Workshop implementation |

## Publicly documented vs observed vs inferred

- **Documented on public pages:** route metadata/descriptions, homepage showcase names/taglines/preset demo data, Terms/Privacy statements, release-note claims on GitHub.
- **Observed in public client code:** contract-1 shader and lyrics shader manifests/WGSL preludes, lock-screen CSS/HTML preview engine and 16 built-ins, audio-preset preview display/settings descriptors, Workshop shell routes and server-action names. These are evidence of how the **public website preview** behaved on 23 Dec 2026, not official Chroma specifications or native-app guarantees.
- **Inferred (separate files):** the four `schemas/inferred-*.schema.json` files and all Spotium feasibility/integration judgements. Never present them as official Chroma formats.
- **Inaccessible/unknown:** all Workshop entries/listings/counts/bundles; official schemas/API docs; server-side validation; native-app runtime; how custom styles reach the real lock screen; actual Workshop preset storage/import-export format.

## Key format findings (summary)

1. **Shaders (player/tab bar/logo):** contract 1 WGSL + JSON manifest; `fn chroma(uv)` (or `fn behind/glass/front` for `kind:"bar"`), optional `fn chromaUpdate` with `uses:["state"]`; manifest fields, defaults, param types/slot limits, image budgets, libs, text templates and source limits observed. Details: [`shaders/contract-notes.md`](shaders/contract-notes.md), [`tab-bar/contract-notes.md`](tab-bar/contract-notes.md), [`schemas/inferred-shader-manifest.schema.json`](schemas/inferred-shader-manifest.schema.json).
2. **Lyrics shaders:** separate contract 1; `fn lyric(p)` plus optional `fn background(p)`; manifest font/layout/background/uses/params/images; glyph/word/lineData textures and rich frame state. Details: [`lyrics/contract-notes.md`](lyrics/contract-notes.md), [`schemas/inferred-lyrics-shader-manifest.schema.json`](schemas/inferred-lyrics-shader-manifest.schema.json).
3. **Lock-screen styles:** CSS + optional HTML-like template rendered to a 1080×1440 card in a sandboxed web preview; CSS cap 65,536 characters, template cap 8,192 characters, 16 built-in styles. Details: [`lock-screen/style-format-notes.md`](lock-screen/style-format-notes.md), [`schemas/inferred-lock-style.schema.json`](schemas/inferred-lock-style.schema.json).
4. **Presets / audio presets:** five homepage demo presets and public preview display/settings descriptors (post gain, limiter, compander, bass, 15-band EQ, graphic EQ, reverb, widening, crossfeed, tube, convolver/DDC/liveprog). The Workshop shell notice says presets are `saved in the app`. Details: [`audio-presets/format-notes.md`](audio-presets/format-notes.md), [`schemas/inferred-audio-preset-preview.schema.json`](schemas/inferred-audio-preset-preview.schema.json).

## Spotium integration snapshot (Phase 15 research)

> Phase 16 implemented a separate Spotium-native Workshop foundation; see **Consumed by Spotium**
> below. The findings here remain the research record and are not read by the app at runtime.

- **Shaders:** existing clean-room declarative Metal shader stack (`spotium.shader`) is a solid base for a Spotium-native feature; it does **not** execute Chroma WGSL. Chroma compatibility would require a separate WGSL path and authorized samples.
- **Lyrics shaders:** existing lyric hook supplies only normalized line/word progress/energy; no glyph textures. Medium effort for Spotium-native effects; low near-term parity.
- **Tab bar:** system `UITabBar` is system/Spotify-owned. Non-interactive Metal overlays around/over the bar are plausible for a Spotium-native effect; injecting inside system glass is not exposed.
- **Lock screen:** third-party apps cannot replace the system lock screen. In-app preview/gallery is high feasibility; adapted Live Activity/Now Playing presentation is medium; arbitrary CSS on the real lock screen is not possible with public APIs as-is.
- **Presets/audio presets:** Spotium already has a strong local effects engine and preset system. Local catalogue/import-export is high feasibility; real Workshop browse/share needs authorization, backend/API and a verified bundle format. `liveprog` scripts need a clear untrusted-code warning.

Full analysis: [`compatibility/feature-compatibility.md`](compatibility/feature-compatibility.md).

## Consumed by Spotium (Phase 16)

Spotium ships a separate, Spotium-native Workshop foundation in `tweak/Sources/Shared/Workshop`
and `tweak/Sources/App/WorkshopPages.m`. This archive remains the research record only; the app
does not read it at runtime.

- Spotium reads its own `spotium.workshop` version 1 envelopes from `Documents/Spotium/Workshop`,
  not the web preview formats or inferred schemas documented here. The inferred schemas are not
  parsed and are not presented as official formats.
- Built-in Workshop categories are original Spotium entries: shaders, lyrics styles, tab-bar
  styles, lock-screen lyric layouts, presets and audio presets. No Workshop entries, code, CSS,
  media or fonts from this research archive are copied. Local `spotium.shader` manifests are
  recognized by the shader adapter.
- The lock-screen CSS/HTML preview findings and the online Workshop route findings remain
  research: Spotium does not render CSS/HTML on the lock screen and does not call gated or private
  endpoints.
- The app makes no network requests for Workshop content. See
  [`../outputs/phase16-architecture.md`](../outputs/phase16-architecture.md),
  [`../outputs/phase16-runtime-integration.md`](../outputs/phase16-runtime-integration.md) and
  [`../outputs/phase16-remaining-blockers.md`](../outputs/phase16-remaining-blockers.md).

## Legal corner

Chroma Terms (last updated 30 November 2026) restrict Workshop items to use **only in Chroma**, forbid downloading/copying/extracting them for use elsewhere or passing them on, and place Chroma code under **PolyForm Strict 1.0.0**. Asset/font licensing is otherwise unclear. Therefore this archive stores **metadata, checksums, short attributed quotes and factual summaries only**: **no Chroma code, media, fonts, CSS/JS or Workshop binaries are preserved**. See [`references/attribution-and-licensing.md`](references/attribution-and-licensing.md).

## Integrity and limits

- **No completeness claim:** the gated Workshop catalogue is unknown; nothing here should be read as all Workshop content.
- **No fabricated entries/assets/schemas/functionality.** Where evidence is absent, entries are empty and gaps are named.
- **No authentication bypass, no server-action calls, no gated downloads.**
- **At the time of the Phase 15 research pass, no core Spotium code changed. No commit, push, publish, release, remote or settings change.** Phase 16 later added the separate Spotium-native Workshop described under **Consumed by Spotium** above; the research files here were not modified for that feature.
- **No device or Spotify-runtime tests performed.**
- Research date: **23 December 2026**. The site changes; re-check current Terms/Privacy and headers before any later work.
