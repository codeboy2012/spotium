# Sources

All remote sources accessed anonymously on **2026-12-23** unless noted. No credentials/cookies were used. Only metadata, checksums, short quotes and facts are preserved in this archive.

## 1. Primary Chroma targets (all gated)

| Source URL | Observed result | Final destination | Evidence file |
| --- | --- | --- | --- |
| `https://chroma.pw/workshop/shaders` | HTTP 307 redirect shell (12,529 B; SHA-256 `58e66c653a18159e9bb27090a62c00e0a71e84914780a964a9daa2d75498036b`) | `https://chroma.pw/signin` (200) | `shaders/redirect-metadata.json`, `shared/http-evidence.json` |
| `https://chroma.pw/workshop/lyrics` | HTTP 307 (12,425 B; `290dd9620d6a458baa27a22275112ffdb305d9309a67ab09b9c6c179a699df7c`) | `https://chroma.pw/signin` (200) | `lyrics/redirect-metadata.json`, `shared/http-evidence.json` |
| `https://chroma.pw/workshop/tab-bar` | HTTP 307 (12,850 B; `c35ccaca65ea6fb11fb98f03757b722fd11e71a084bf3345fe344b17b89a69cd`) | `https://chroma.pw/signin` (200) | `tab-bar/redirect-metadata.json`, `shared/http-evidence.json` |
| `https://chroma.pw/workshop/lock-screen` | HTTP 307 (12,483 B; `b98540d5b7dd1e312d395ab33d20d1e13f1a0d3143d961c87aa9bcf2fb67b626`) | `https://chroma.pw/signin` (200) | `lock-screen/redirect-metadata.json`, `shared/http-evidence.json` |
| `https://chroma.pw/workshop/presets` | HTTP 307 (12,607 B; `4fa550d4b67754de5948dabcb0b926e57ae90027c7f854654fa33746470f6fce`) | `https://chroma.pw/signin` (200) | `presets/redirect-metadata.json`, `shared/http-evidence.json` |

**No Workshop listing content was retrieved from any of these.** See `accessibility-report.md`.

### Auxiliary routes

- `https://chroma.pw/workshop` — 307 (12,431 B) → `/signin`.
- `https://chroma.pw/workshop/u/listener-f21773` — 307 (13,264 B) → `/signin`; generic homepage meta, not profile content.
- `https://chroma.pw/signin` — 200 (17,486 B; SHA-256 `1f98511fbdf811318a024d65efd6feeb9b79e2f6014efa5205ec8dbcbdba04bb`); only observed, no sign-in attempted.
- `https://chroma.pw/signin?step=password` — 200 (18,043 B; SHA-256 `f3b1ebf1c3c5661dd3bbb80d33729433d59ad9e6c6d415007d614d1dab0d547d`); only observed, no credentials submitted.

## 2. Accessible public Chroma pages

| Source URL | Status | Bytes | SHA-256 | Notes |
| --- | --- | ---: | --- | --- |
| `https://chroma.pw/` | 200 | 273,040 | `ed99a394637f5246b002c40c190d77ef83e5dcdae1a7dc952b6af6c0baa4ec18` | Homepage showcase, copy, editor demo, asset links |
| `https://chroma.pw/terms` | 200 | 54,614 | `884f2592e344f0c1290aa297188e3297ecf0034a5d22e7d8e2638c445168359c` | Last updated 30 November 2026 |
| `https://chroma.pw/privacy` | 200 | 56,530 | `2a3e6f0b1f98dcd63646a34654029ff4a952278a4e429e6abe97a84baa1110e7` | Last updated 22 December 2026 |
| `https://chroma.pw/patch` | 200 | 49,230 | `a6b438e0977d71d4eff4921e5fd37f51a0e035643b62b8803167a99b51770599` | Public patch notes |
| `https://chroma.pw/robots.txt` | 200 | 1,248 | `8fa3036c68bfcbd32365f6225d24333264093b7cd38d306e106b4dbdc934fd5b` | Content-signal comments only |

### Checked public paths returning 404

`https://chroma.pw/og/workshop-tab-bar.png`, `/sitemap.xml`, `/manifest.json`, `/manifest.webmanifest`, `/security.txt`, `/.well-known/security.txt`, `/ads.txt`, `/favicon.ico`, `/llms.txt`, `/CONTRACT.md`.

## 3. Public site assets

Source: `https://chroma.pw` public HTML and asset host. 117 unique homepage/asset URLs HEAD-checked + 1 extra probe `/workshop/bar-frame.webp` (117 × 200, 1 × 404). Full per-asset URL, type, size, category, attribution, licence note and provenance: [`assets/homepage-assets.json`](assets/homepage-assets.json) and inclusive [`assets/asset-inventory.json`](assets/asset-inventory.json).

Notable source URLs:

- Open Graph: `https://chroma.pw/og/workshop-shaders.png`, `/og/workshop-lyrics.png`, `/og/workshop-lock-screen.png`, `/og/workshop-presets.png`, `/og/workshop.png`, `/og/workshop-tab-bar.png` (404), `/og.png`.
- Preview media base paths: `https://chroma.pw/media/home/{shaders,lyrics-shaders,lyrics,lock-styles,lock,sound,workshop,rest,...}/...`, `/media/laptop/editor.{mp4,webp}`, `/media/shaders/reel.{mp4,webp}`, `/workshop/ipod/...`, `/screenshots/frame.webp` (13,448 B; SHA-256 `4ef5220a8c3296b1536a76b927b6336a40545b88f4a73b217454a4d04d697fb1`), `/workshop/bar-frame.webp` (9,816 B).
- All asset binaries are metadata-only; none preserved.

## 4. Public client bundles (temporary static analysis only)

Base URL: `https://chroma.pw/_next/static/chunks/<filename>`. **44 files** (40 JS + 4 CSS), all HTTP 200, fetched to `/tmp` and hashed; full list in [`assets/public-client-files.json`](assets/public-client-files.json). Key sources:

| URL | Bytes | SHA-256 | Used for |
| --- | ---: | --- | --- |
| `https://chroma.pw/_next/static/chunks/2h482blayqju-.js` | 104,009 | `9990bc6adbe2cb46a17cffaa0fa28b2eac92eaf40ce9537d9c81f4331f7c94a6` | Shader contract 1 prelude/wrapper; manifest + source validator for player/bar/logo |
| `https://chroma.pw/_next/static/chunks/2mm5szijxrxoy.js` | 61,190 | `702bbad676b42a720fe7708950a500ddb1647f6a1a5da3c2baa9593c0cf85b44` | Lyrics shader contract 1 prelude/wrapper + validator |
| `https://chroma.pw/_next/static/chunks/3k6dq3b6admps.js` | 142,761 | `66bf8eb130b912df0ef87f7aadf574d9d07481d02486840a47d0fda205f2de51` | Lock-screen CSS/HTML renderer & checker, 16 built-ins |
| `https://chroma.pw/_next/static/chunks/3ihhr6bunzd9k.js` | 26,913 | `40fab1edbb988e9f3c7ebc019ebe0835801dd9faa21294ebb22aeddaf3c3c053` | Shader editor fields/readout helpers |
| `https://chroma.pw/_next/static/chunks/0r6i-14qkii5y.js` | 30,529 | `14ca465125d97108a6bf4a959ccf3bf0fc47acd9b0e7ed71f56afb0c48d31583` | Homepage sound preset cards; audio preview descriptors |
| `https://chroma.pw/_next/static/chunks/2mlvwsr4dx1_1.js` | 52,470 | `dc3ee3eb2358adc885bc3fbc7de51ccdff2bc2ad56963be908d46533d9e154f1` | Audio preset iPod preview UI & view model |
| `https://chroma.pw/_next/static/chunks/2mqzgohxbzyv5.js` | 70,880 | `d5660fae853553abc9160cf1d4c0fc5ad0ae12c5fc9a13b5016ec06e15211271` | Preview hooks, device frames, preset/lyrics UI |
| `https://chroma.pw/_next/static/chunks/2tsahyzdrwp7j.js` | 30,252 | `4790cac08c7f660194cd9ed4a4a9714b406df11db0054e11a50c91b0d8209ab5` | Preview devices; server-action references (not called) |
| `https://chroma.pw/_next/static/chunks/0e3jgq9us4lg0.js` | 45,716 | `04753e1aeb7c13cc9be4cfd843efc2aff6136e9bd834f2898d6287775999bc8a` | Lyrics capture/preview helpers, demo tracks utilities |
| `https://chroma.pw/_next/static/chunks/0l9yjd3u34wcy.js` | 47,736 | `a75cf651fc16a3d3fe7b79bc5137d8521c23dfebb1a0b6a758fbc6ebeeea80dd` | LyricsRunner preview code & demo timing data |
| `https://chroma.pw/_next/static/chunks/0831hz4_-zhdi.js` | 15,541 | `587c58a1e786e5a643e1195674c3c04fa3843d190dcdba4cb2c01c8833ee83ee` | Workshop shell New menu, routes, action names, presets-in-app notice |
| `https://chroma.pw/_next/static/chunks/42jtpx7u5ep63.js` | 7,470 | `3018be63af1115ee2e62540329627a99a08f09bb09edbbb7103df17e6a85fef0` | Shell action references (not called) |

> **Hash authority:** for any file not printed above and for all 44 files, use [`assets/public-client-files.json`](assets/public-client-files.json). If a hash in prose ever differs from the inventory, the inventory is authoritative.

## 5. Public GitHub repository and APIs

- Repo page: `https://github.com/skopevoj/spoti.pw`
- Commit pinned: `https://github.com/skopevoj/spoti.pw/commit/031be5df5f3bf26ee40dfbaf43b6d5c4eaed1716` (main; 2026-12-03T11:37:57Z; tree has 699 entries, 595 blobs)
- README: `https://github.com/skopevoj/spoti.pw/blob/main/README.md`; LICENSE: `https://github.com/skopevoj/spoti.pw/blob/main/LICENSE`
- API endpoints used anonymously: `https://api.github.com/repos/skopevoj/spoti.pw`, `https://api.github.com/repos/skopevoj/spoti.pw/commits/main`, `https://api.github.com/repos/skopevoj/spoti.pw/releases`, `https://api.github.com/repos/skopevoj/spoti.pw/git/trees/main?recursive=1`
- 8 releases observed; relevant high-level release notes for v0.51.0-beta.1 (Workshop in Mod Settings, audio presets, headphone corrections, fonts, preset Library), v0.51.0 (Workshop download), v1.0.0-beta.1 (lock screen styles, settings search), v1.0.0-beta.2 (lyric shaders in player background Plus), v1.2.0 (Spotify 9.2.4, tab bar shaders Plus).
- Public docs media metadata (10 files; not downloaded): see [`assets/github-public-media.json`](assets/github-public-media.json). Example raw URL pattern: `https://raw.githubusercontent.com/skopevoj/spoti.pw/031be5df5f3bf26ee40dfbaf43b6d5c4eaed1716/docs/media/shaders.webp` (427,828 B; metadata only).

## 6. External search context (not authoritative)

A web search on 2026-12-23 returned a third-party page `https://kinkaliyov.xyz/` with snippets mentioning shader works and linking to `https://chroma.pw/workshop/u/listener-f21773`. The third-party page was not used as a source of Workshop facts and its claims were not verified. The Chroma profile URL was only probed and returned 307 → `/signin` (metadata shell only). No search-index content is treated as evidence of gated Workshop entries.

## 7. Local Spotium sources inspected (read-only, not modified)

Used for the integration research in [`compatibility/feature-compatibility.md`](compatibility/feature-compatibility.md):

- `tweak/Sources/Shared/Shader/SGShaderTypes.h`, `SGShaderDefinition.{h,m}`, `SGShaderCatalog.{h,m}`, `SGShaderSource.{h,m}`, `SGShaderRenderer.{h,m}`, `SGShaderMetalView.{h,m}`, `SGShaderAudio.{h,m}`, `SGShaderLyrics.{h,m}`
- `tweak/Sources/App/ShaderPages.m`, `tweak/Sources/Redesigned/Player/PlayerField.x`
- `tweak/Sources/Redesigned/Navbar/TabBar.x`, `Navbar.h`, `NavbarLayout.m`, `NavbarSettings.m`, `SGRGlass.m` (under `tweak/Sources/Redesigned/Kit/`), `TabPicker.m`
- `tweak/Sources/Shared/LockScreenLyrics/LockScreenLyrics.{h,x}`, `tweak/Sources/Shared/LiveActivity/LiveActivity.h` + `tweak/extension/LiveActivity`, `tweak/Sources/Shared/LockScreenArtwork/LockScreenArtwork.{h,m}`
- `tweak/Sources/Shared/AudioEffects/AudioEffects.h`, `AudioEffectsPresets.{h,m}`, `AudioEffectsOutputs*`, `tweak/Sources/App/AudioEffectsPresetsPage.m`, `AudioEffectsLibraryPage.m`
- `docs/detailed/architecture/audio-effects.md`, `docs/detailed/research-and-evidence/chroma-parity.md`, `outputs/phase15b-shader-architecture.md`

## 8. Local archive evidence files

- `workshop/shared/http-evidence.json` — structured HTTP results
- `workshop/assets/asset-inventory.json` — canonical asset metadata (172 records)
- `workshop/schemas/schema-inventory.json` — format evidence and inferred-schema index
- Category notes/JSON in `workshop/{shaders,lyrics,tab-bar,lock-screen,presets,audio-presets}/`
- Main report: `outputs/phase15-workshop-research-report.md`
