# Phase 15 — Chroma Workshop research report

**Research date:** 23 December 2026  
**Archive:** `workshop/` (companion machine-readable index: `workshop/research-index.json`)  
**Repository:** `/Users/codeboy2012/Documents/Spotium` · branch `main` · HEAD `031be5df5f3bf26ee40dfbaf43b6d5c4eaed1716`  
**Scope:** legitimate public research and archival documentation only. No authentication bypass, no core Spotium changes, no commit/push/publish/release/remote/settings changes, no deletion/rename.

> **Bottom line:** all five Workshop category targets are sign-in gated. Anonymous requests receive HTTP 307 → `/signin`. The redirect shells carry page metadata only; **no Workshop listings, entries, authors, counts, previews or bundles were retrieved**. Public homepage/legal pages, public website client code and the public GitHub repository were accessible and yielded substantial format evidence, all clearly separated into documented, observed and inferred findings. The archive preserves **metadata only** (0 Chroma binaries/assets) because Terms and PolyForm Strict 1.0.0 prohibit or do not permit redistribution.

---

## 1. What was accessible

### 1.1 Target Workshop routes (gated)

All five target URLs returned **HTTP 307** with `location: /signin` and `cache-control: private, no-cache, no-store, max-age=0, must-revalidate` to anonymous GET. The redirect destination is `https://chroma.pw/signin` (HTTP 200, 17,486 bytes, SHA-256 `1f98511fbdf811318a024d65efd6feeb9b79e2f6014efa5205ec8dbcbdba04bb`, `noindex, nofollow`).

| Target URL | HTTP | Final URL | 307 body (bytes / SHA-256) | Metadata in 307 shell (not page content) |
| --- | --- | --- | --- | --- |
| `https://chroma.pw/workshop/shaders` | 307 | `https://chroma.pw/signin` (200) | 12,529 / `58e66c653a18159e9bb27090a62c00e0a71e84914780a964a9daa2d75498036b` | `Shaders · Workshop · Chroma` — `Backgrounds for the player that move with the music.`; OG `/og/workshop-shaders.png` (200 PNG, 370,546 B) |
| `https://chroma.pw/workshop/lyrics` | 307 | same | 12,425 / `290dd9620d6a458baa27a22275112ffdb305d9309a67ab09b9c6c179a699df7c` | `Lyrics · Workshop · Chroma` — `How the lyrics look as they are sung.`; OG `/og/workshop-lyrics.png` (200 PNG, 362,945 B) |
| `https://chroma.pw/workshop/tab-bar` | 307 | same | 12,850 / `c35ccaca65ea6fb11fb98f03757b722fd11e71a084bf3345fe344b17b89a69cd` | `Tab bar · Workshop · Chroma` — `Shaders drawn in the tab bar's glass, behind it, on it or in front, moving with the music and the taps.`; OG `/og/workshop-tab-bar.png` (**404**) |
| `https://chroma.pw/workshop/lock-screen` | 307 | same | 12,483 / `b98540d5b7dd1e312d395ab33d20d1e13f1a0d3143d961c87aa9bcf2fb67b626` | `Lock screen · Workshop · Chroma` — `How lyrics look on the lock screen.`; OG `/og/workshop-lock-screen.png` (200 PNG, 438,574 B) |
| `https://chroma.pw/workshop/presets` | 307 | same | 12,607 / `4fa550d4b67754de5948dabcb0b926e57ae90027c7f854654fa337470f6fce` | `Presets · Workshop · Chroma` — `Equalizer, reverb and effects, with every file they bring listed.`; OG `/og/workshop-presets.png` (200 PNG, 401,802 B) |

All 307 bodies carry meta `robots: noindex, nofollow`. They are Next.js redirect/error shells; **they are not the requested Workshop pages**. Auxiliary gated routes: `/workshop` → 307 (12,431 B; OG `/og/workshop.png`, 525,973 B) and `/workshop/u/listener-f21773` → 307 (13,264 B; generic site meta). No profile content retrieved.

**Sign-in page:** `https://chroma.pw/signin` (200; code step: "A code goes to your e-mail. The first sign-in creates the account.", `Send code`, `Use a password instead`) and `https://chroma.pw/signin?step=password` (200, 18,043 B; "With the password set on your account page.", `Sign in`, `Get a code instead`). Controls were observed only; **no credentials submitted, no account created, no bypass attempted**.

### 1.2 Accessible public pages

| URL | HTTP | Bytes | SHA-256 | Notes |
| --- | ---: | ---: | --- | --- |
| `https://chroma.pw/` | 200 | 273,040 | `ed99a394637f5246b002c40c190d77ef83e5dcdae1a7dc952b6af6c0baa4ec18` | Homepage: showcase names/authors/taglines, editor demo metadata, preset demo data, asset links |
| `https://chroma.pw/terms` | 200 | 54,614 | `884f2592e344f0c1290aa297188e3297ecf0034a5d22e7d8e2638c445168359c` | **Last updated 30 November 2026**; Workshop clause, ownership, use restriction, PolyForm Strict |
| `https://chroma.pw/privacy` | 200 | 56,530 | `2a3e6f0b1f98dcd63646a34654029ff4a952278a4e429e6abe97a84baa1110e7` | **Last updated 22 December 2026**; version-checks/preset download/reporting notes |
| `https://chroma.pw/patch` | 200 | 49,230 | `a6b438e0977d71d4eff4921e5fd37f51a0e035643b62b8803167a99b51770599` | Public patch notes |
| `https://chroma.pw/robots.txt` | 200 | 1,248 | `8fa3036c68bfcbd32365f6225d24333264093b7cd38d306e106b4dbdc934fd5b` | Content-signal comments only; no crawl directives or sitemap |

HTTP dates for these responses: 2026-12-23 08:34:14–08:34:16 GMT. Target 307 responses: 08:33:35–08:33:36 GMT. Bodies were not kept in the repo; short excerpts are in `workshop/shared/page-text-excerpts.md`.

### 1.3 Public assets and public client code

- **Public homepage/site asset URLs:** 117 unique URLs HEAD-checked (116 × 200, 1 × 404) + one extra HEAD probe `/workshop/bar-frame.webp` (200, 9,816 B) = **118 site-asset records** (117 × 200, 1 × 404). Types among 200 responses: 65 WebP, 40 MP4, 6 PNG, 5 WOFF2, 1 WOFF.
- **Public client chunks:** 44 files (40 JS + 4 CSS) from `https://chroma.pw/_next/static/chunks/` fetched to `/tmp` temporarily: all HTTP 200, hashed (see `workshop/assets/public-client-files.json`). Static analysis revealed the web preview contract/validator/renderer code.
- **Public GitHub:** `https://github.com/skopevoj/spoti.pw`, `main` at commit `031be5df5f3bf26ee40dfbaf43b6d5c4eaed1716` (2026-12-03T11:37:57Z); 699 tree entries / 595 blobs; 8 releases observed; public README/LICENSE; 10 docs media metadata records. README says public source is 0.22.0/0.23.0-beta with newer versions private. **No Workshop implementation or schemas in the public tree.**

### 1.4 Missing/404 endpoints

`/og/workshop-tab-bar.png`, `/sitemap.xml`, `/manifest.json`, `/manifest.webmanifest`, `/security.txt`, `/.well-known/security.txt`, `/ads.txt`, `/favicon.ico`, `/llms.txt`, and guessed `/CONTRACT.md` all returned 404. Full list and notes: `workshop/shared/http-evidence.json`.

---

## 2. What was successfully collected

| Area | Collected evidence | Archive paths |
| --- | --- | --- |
| Access/redirect evidence | Status, Location/final URL, cache headers, response byte sizes + SHA-256 for 5 targets and aux routes; public pages; sign-in controls; 404 checks; timestamped headers | `workshop/accessibility-report.md`, `workshop/shared/http-evidence.json`, `workshop/{shaders,lyrics,tab-bar,lock-screen,presets}/redirect-metadata.json` |
| Category metadata/examples | Redirect metadata; homepage showcase names/authors/taglines/preview URLs; editor demo metadata; lock built-in style metadata (16); homepage demo presets (5); public preview sample notes | `workshop/*/README.md`, `workshop/*/public-examples.json`, `workshop/audio-presets/homepage-demo-presets.json` |
| Public client bundle metadata | All 44 chunks: original URL, filename, type, bytes, SHA-256, relevance (40 JS + 4 CSS) | `workshop/assets/public-client-files.json`; narrative `workshop/shared/public-client-evidence.md` |
| Format research | Manifest/source contract summaries for shader & lyrics contract 1; bar layers/inputs; lock CSS/template renderer rules + built-ins; audio preview display/settings descriptors; 4 inferred schemas; schema inventory | `workshop/shaders/contract-notes.md`, `workshop/lyrics/contract-notes.md`, `workshop/tab-bar/contract-notes.md`, `workshop/lock-screen/style-format-notes.md`, `workshop/audio-presets/format-notes.md`, `workshop/schemas/` |
| Asset metadata | 172 records: 118 site assets + 44 client files + 10 GitHub docs media metadata; 45 with SHA-256; 0 preserved | `workshop/assets/asset-inventory.json` (canonical), `homepage-assets.json`, `public-client-files.json`, `github-public-media.json`, `README.md` |
| Legal/attribution | Terms Workshop clause excerpts, Privacy notes, last-updated dates, GitHub PolyForm Strict notice, reuse policy | `workshop/references/attribution-and-licensing.md`, `workshop/shared/page-text-excerpts.md` |
| GitHub public facts | Repo pin, README version notes, 8 release summaries relevant to Workshop, 10 media sizes | `workshop/assets/github-public-media.json`, `workshop/sources.md` |
| Spotium integration research | Existing components/paths, required architecture, inputs, missing dependencies, feasibility, testing, runtime limits, independent-implementation verdicts per category | `workshop/compatibility/feature-compatibility.md` |
| Methodology/index/navigation | Method, evidence classes, limitations; machine-readable map; source list; main report | `workshop/research-methodology.md`, `workshop/research-index.json`, `workshop/sources.md`, `workshop/README.md`, this report |

**Not collected:** no Workshop entry/listing data, no upload/download bundles, no official schemas, no gated API payloads, no Chroma code/assets copied.

---

## 3. What was inaccessible

1. **All gated Workshop content:** listings and entries for all five categories (shader, lyrics, tab bar, lock screen, presets), entry titles/descriptions/authors/counts/hearts/dates/categories/filters/previews, entry detail pages, creator profile content, upload flow, publish status, download URLs, package files, preview sources/assets, comments/reviews if any, charts, version history, search data.
2. **Gated/private APIs:** no server-action or API payloads were inspected. Public JS yielded action names (`createShaderAction`, `createLyricsShaderAction`, `createStyleAction`, `previewSourceAction`, `previewLyricsSourceAction`, `heartTileAction`) — names only, never called.
3. **Public documentation absent:** no official Chroma schema, API reference, compatibility declaration, or complete public `CONTRACT.md` was located; `/CONTRACT.md` and common doc paths returned 404.
4. **Missing asset:** declared `/og/workshop-tab-bar.png` is HTTP 404; all other Workshop OG images are 200.
5. **Non-downloaded binaries:** site media/fonts/OG images were HEAD-checked only (metadata/size, no bytes); GitHub docs media were listed from the Git tree only. None preserved.
6. **Native app and private source:** native Chroma runtime/format behaviour, native lock-screen mechanism, private GitHub code, and any gated API could not be studied.
7. **Spotium runtime:** no device/Spotify runtime tests or interoperability tests were performed; no core changes made.

**Why:** all target pages redirect anonymous visitors to `/signin`; the task forbids bypassing access controls. Sign-in was not attempted. A redirect shell's metadata is not evidence that Workshop content was retrieved. **No completeness claim is made.**

---

## 4. What formats and structures were discovered

Evidence labels: **Observed** = rules/strings in publicly served website client JS on 23 Dec 2026; **Documented** = public page/legal/release-note statements; **Inferred** = derived summaries/schemas. Nothing here is an official Chroma format publication, and the public website preview may differ from the native app.

### 4.1 Shader manifest and WGSL contract 1 (player, tab-bar, logo) — observed

- **Evidence:** `https://chroma.pw/_next/static/chunks/2h482blayqju-.js` (104,009 B; SHA-256 `9990bc6adbe2cb46a17cffaa0fa28b2eac92eaf40ce9537d9c81f4331f7c94a6`), plus preview helpers. Source code not copied.
- **Files:** `workshop/shaders/contract-notes.md`, `workshop/tab-bar/contract-notes.md`, `workshop/schemas/inferred-shader-manifest.schema.json`.
- **Structure:** contract 1 manifest + WGSL source. Player: `fn chroma(uv: vec2f) -> vec4f` (bottom-left uv, sRGB, alpha ignored). Tab bar (`kind:"bar"`): 1–3 layer functions from `fn behind/glass/front`, premultiplied sRGB with alpha, layer IDs behind=0/glass=1/front=2. Logo (`kind:"logo"`): `fn chroma`, premultiplied sRGB with alpha, `pad` manifest field. Optional `fn chromaUpdate(slot: u32, old: vec4f) -> vec4f` requires `uses:["state"]`.
- **Manifest limits/defaults:** caps 16,384 B (player/bar) and 8,192 B (logo); `name` 1–40, `description` ≤200; `fps` player 30/60/120 default 60, bar 30/60 default 60, logo 30/60 default 30; `scale` 0.25–1 default 0.6 player / 0.5 bar (forbidden logo); bar `layers` 1–3 unique, `overflow` integer 0–120 default 24, `idle` 0/10/30 default 0; logo `pad` 0–0.5 default 0.25, up to 6 params, `values` defaults and `preset:{id,version,tags?}`; bar rejects `needsLyrics/texts/pad/values/preset`; logo rejects `scale/needsLyrics/texts/images`.
- **Uses allowlist:** player: `clip,tilt,previous,text,lyrics,device,params32,touch,layout,state,smooth,texts,choice,disc,logo,photo,mips,phase,images,hdr`; bar adds `bar` but forbids `clip,text,lyrics,disc,logo,photo`; logo only `tilt,smooth,hdr,mips` (+ normalized `logo`). Code use must be declared; validator normalizes `layout`+`bar` (bar), `logo` (logo), and `choice` when choice params exist.
- **Params:** float (min<max, default in range, optional step ≤ range), toggle, color (`#rrggbb`); choice (2–16 labels) for player/bar only; id `^[a-z][A-Za-z0-9]{0,31}$`, unique, not WGSL keyword; label 1–32; group 1–32 optional. Slot budget 16, or 32 with `params32`; color costs 3 slots, others 1.
- **Texts (player only):** max 8 `{id,template,font,size,weight,maxWidth?}`; template 1–200 one line with placeholders `{title} {artist} {album} {context} {elapsed} {remaining} {duration} {progress} {bpm} {key} {lyricLine} {nextLyricLine} {time} {date}` and doubled braces; font default `system` or built-in/system-rounded/serif/mono or font pack; size default 17 (6–160); weight default 400 (100–900 or names); maxWidth 10–2000.
- **Libs:** `hash:1, noise:1, sdf:1, color:1, ease:1, digits:1` (version 1 only; `noise@1` needs `hash@1`; duplicates/unknown rejected).
- **Images:** max 4 player / 2 bar; 4,194,304 px player / 1,048,576 px bar; 2,097,152 bytes; WebP filename regex `^[A-Za-z0-9][A-Za-z0-9._-]{0,47}\.webp$`; filter linear default or nearest; optional `[cols,rows]` 1–64 each, product ≤64; sides 2–2048; mips bool (linear only); requires `uses:"images"` and vice versa.
- **WGSL source:** cap 131,072 B (32,768 B logo); preprocessor `//#if <use>` / `//#if !<use>` / `//#if +<use>` / `//#endif`; no `@vertex/@fragment/@group/@binding` etc., no `textureSample`/`textureSampleBias`, no `enable/requires/diagnostic/override`, only module-scope `var<private>`; reserved names; declared uses must cover fields read.
- **Runtime prelude summary:** `ChromaFrame` with view/time, audio (level/bass/mid/treble/beat/bpm/energy/brightness), track/palette, tilt, lyrics rows/words, params/state (16 state slots), bar fields/radii, touches/elements (32 rect/state entries), label data, disc/logo/photo/image readiness, etc.; bindings cover frame, sampler, cover, clip, text, sound, previous, lyrics, state, labels, disc, discMaterial, logo, photo, image0..3; helpers for spectrum/wave/key/cover/text/lyrics/previous/HDR/params/elements/bar/disc/logo/photo/images + libs. Named player elements 22; bar elements include capsule/cover/title/artist/progress/play/previous/next/like/lyrics/queue/devices/shuffle/repeat/info/island0..5/tab0..5/lit/bubble/lens. Full field lists and caveats in the notes; exact signatures not copied.
- **Homepage showcase (not Workshop entries):** Prism, Ribbons, Caustics (Chroma); Waterfall (Brodes); Kinetic Type (Lush); Pulse (Darkk); styles Frutiger Aero/Campfire/Car Radio/Skywriting/Kinetic Type/Depth with taglines; editor demo `jewel-case.wgsl` + `manifest.json` by Darkk (metadata only).

### 4.2 Lyrics shader contract 1 — observed

- **Evidence:** `https://chroma.pw/_next/static/chunks/2mm5szijxrxoy.js` (61,190 B; SHA-256 `702bbad676b42a720fe7708950a500ddb1647f6a1a5da3c2baa9593c0cf85b44`) plus preview modules; files `workshop/lyrics/contract-notes.md`, `workshop/schemas/inferred-lyrics-shader-manifest.schema.json`.
- **Entry points:** required `fn lyric(p: vec2f) -> vec4f` (per lyric line box, points, y down); optional `fn background(p: vec2f) -> vec4f`; premultiplied sRGB; `contract: 1`, `kind: "lyrics"`.
- **Manifest:** `name` 1–40, `description` ≤200, `fps` 30/60/120 default 60; required `font {family, weight?, italic?, case?, tracking?, size?, lineHeight?}` (family 1–64 from supplied font pack; weight 100–900 default 400; case none/upper/lower; tracking −0.1..0.5; size 0.6–1.6; lineHeight 1–2); optional `layout {align, spacing, pad}` (start/center/end; 0.5–3; 0.25–2); `background` optional (default) or required; `backgroundScale` 0.25–1 default 0.5; `uses` from `audio,tilt,artwork,previous,lineMap,touch,images`; `params` float/toggle/color only, 16 slots (no choice, no `group` key); `animated` bool; `images` max 4, no mips, sprite frames allowed, same file/pixel/byte limits.
- **Source/runtime:** 131,072 B source cap (manifest byte cap not separately observed); `uses` guards and entry-name checks; prelude exposes `ChromaFrame` view/time/track/line timing/audio/palette/sung/unsung/dim/glow/fade, sight rects/lines, touch, image/artwork/lineMap readiness; textures glyphs/words/lineData/sound/artwork/previous/lineMap/images0..3; helpers for glyph/word/line drawing, age, spectrum, artwork, line map, images, halo, hash/noise/fbm. Demo tracks in public preview code (Komiku/HoliznaCC0 fixtures) are **not** Workshop entries or a lyric file format.
- **Homepage showcase (not Workshop entries):** Neon sign, Inferno, Hologram, Chrome, Blueprint, Split-flap, Frost, Liquid gold — all Chroma; preview media `/media/home/lyrics-shaders/<slug>.{mp4,webp}`.

### 4.3 Lock-screen style format (public web preview) — observed

- **Evidence:** `https://chroma.pw/_next/static/chunks/3k6dq3b6admps.js` (142,761 B; SHA-256 `66bf8eb130b912df0ef87f7aadf574d9d07481d02486840a47d0fda205f2de51`). Files `workshop/lock-screen/style-format-notes.md`, `workshop/schemas/inferred-lock-style.schema.json` (partial).
- **Engine:** `ENGINE_VERSION 1`; card 1080×1440; input `{css, template?}` + card data/cover. Limits: CSS 65,536 characters (`The CSS is over 64 KB.`), template 8,192 characters (`The template is over 8 KB.`), style name 40 (JS string length); public client exports `FONTS_MAX=32` (exact enforcement unverified). No network loading; `@import` error; `@font-face` warning; hover/focus/visited unsupported.
- **Template:** `{{value}}` escaped; `{{#key}}...{{/key}}` truthy/list blocks; `{{^key}}...{{/key}}` inverted; `words` entries expose `{{word}}`/`{{i}}`; unclosed blocks errors; unknown variable warning. Built-in data: `kind,index,count,lang,dir,line,prev,next,translation,time,prevTime,nextTime,title,artist,album,progress,clock,hour,minute,period,date,weekday,day,month,year,words[{word,i}]`. Allowed HTML tags are a fixed list (div/span/p/b/i/em/strong/small/br/section/header/footer/main/article/aside/figure/figcaption/h1–h6/blockquote/q/u/s/mark/sup/sub); unknown tags render as span; `on*` attributes rejected; inline `style` parsed.
- **CSS surface:** host variables `--cover, --accent, --c1..--c4, --progress, --index, --count, --chars, --fit, --words, --hour, --minute, --card-width, --card-height, --safe-top, --safe-bottom`; custom properties, cqw/%/px units, broad layout/text/filter/transform/animation subset; selectors incl. attributes/nth/only/empty/root/lang/not/is/where and combinators; `::before/::after` only; at-rules @keyframes handled, nested @media/@supports/@layer/@container parsed, @font-feature-values handled, @import error, @font-face warning. It is a custom subset, not a full browser engine.
- **Built-ins (web preview definitions, not Workshop entries):** 16 — Classic (569 CSS chars; comment "The cover blurred behind bold white lines, like the lock screen lyrics have always looked."), Poster/Oswald (633), Receipt/Space Mono (868), Stickers/Syne (590), Vinyl/Instrument Serif (792), Messages (773), Line number/Geist (802), Subtitles/Geist Mono (745), Duotone/Geist (570), Polaroid/Caveat (979), Tiles/Geist (700), Print/Playfair Display (753), Starburst/Geist (973), Cover in letters/Oswald (648), Window/Instrument Serif (867), RGB split/Space Mono (890). Homepage showcases Vinyl, Poster, Messages, Polaroid, Stickers (all Chroma) with `/media/home/lock-styles/<slug>.{mp4,webp}`.

### 4.4 Presets and audio preset preview model — observed/documented

- **Evidence:** public client chunks `2mlvwsr4dx1_1.js` (52,470 B; `dc3ee3eb2358adc885bc3fbc7de51ccdff2bc2ad56963be908d46533d9e154f1`), `2mqzgohxbzyv5.js` (70,880 B; `d5660fae853553abc9160cf1d4c0fc5ad0ae12c5fc9a13b5016ec06e15211271`), `0r6i-14qkii5y.js` (30,529 B; `14ca465125d97108a6bf4a959ccf3bf0fc47acd9b0e7ed71f56afb0c48d31583`); homepage; Terms/Privacy. Files `workshop/audio-presets/format-notes.md`, `homepage-demo-presets.json`, `workshop/presets/README.md`, `workshop/schemas/inferred-audio-preset-preview.schema.json` (partial).
- **Documented:** `/workshop/presets` description: "Equalizer, reverb and effects, with every file they bring listed." Public Workshop shell New menu notice (client JS chunks `0831hz4_-zhdi.js`, `42jtpx7u5ep63.js`; not present in the homepage body): `Presets are saved in the app`; `Audio effects › Save as preset. They show up here once saved.` Privacy notes app version-checks/downloads and reports shared audio presets in Library to `chroma.pw`.
- **Public preview display fields:** `id`, `name`, `author`, `official` (true → Chroma; otherwise `by <author>`), `curve` (`[Hz,dB]` pairs; 65 log-spaced 20 Hz–20 kHz points in homepage preview), `effects [{title,value,detail?}]`, `files [{name,kind,size?}]` (size 0/absent → `Not on the server`), `hearts` (int|null), `published` (string|null), `settings`. Detail labels: Hearts, Published, By, Effects, Files. Effect short labels: Bass boost→Bass, Equalizer→EQ, ViPER DDC→DDC, Stereo widening→Widening, Analog modelling→Analog. File kinds: `ir` (IR/Impulse response), `ddc` (DDC/ViPER DDC file), `liveprog` (Script/Liveprog script; warning `Runs a script from its author.`).
- **Preview settings descriptor keys/ranges:** `postGain` −12..12; `limiterThreshold` −24..0; `limiterRelease` 10..500; `compander` switch, `.time` 0.05..0.5, `.gains` 7 gains within ±1 (public preview descriptor); `bass` switch, `.gain` 1..15; `eq` switch, `.gains` 15 gains within ±12 (bands 25,40,63,100,160,250,400,630,1000,1600,2500,4000,6300,10000,16000 Hz); `geq` switch, `.nodes` Graphic EQ text; `reverb` switch, `.preset` int 0..8 (Ambience, Small room, Medium room, Large room, Chamber, Plate, Small hall, Large hall, Cathedral); `wide` switch, `.level` 0..100; `crossfeed` switch, `.mode` 0..2 (Jan Meier/Chu Moy/Default with labels); `tube` switch, `.drive` 0..18; `convolver` switch + `.file/.name/.mode` 0..2 (Original/Trimmed/Minimum phase); `ddc` switch + `.file/.name`; `liveprog` switch + `.file/.name`.
- **Graphic EQ caveat:** the public preview parser matches the `graphiceq:` prefix **case-insensitively** (so `GraphicEQ:` also matches) and reads semicolon-separated numeric `freq gain` pairs (1–512, freq 0–24000, gain −60..30), sorting by frequency and returning null for malformed/out-of-range/empty/>512 input. Spotium's existing engine also uses `GraphicEQ:` nodes, but separator/sorting/cap behaviour and stored-preset representation still need real-sample tests.
- **Homepage demo presets (not Workshop entries):** Warm/peach `[3,3,3,2,1,0,-1,-1,-2,-3,-3,-4,-5,-6,-6]`; Bass/graphite `[6,5,4,3,1,0,0,0,0,0,1,1,1,0,0]` + bass 4; Vocal/cobalt `[-1,-1,-1,0,0,0,1,2,3,4,3,3,4,5,5]`; Electronic/coral `[5,4,3,1,0,-1,-1,-1,0,0,1,2,3,4,5]`; Late night/white `[2,2,2,1,0,-1,-2,-2,-1,0,-1,-2,-3,-4,-4]`. Homepage preview code derives `{id:"home-"+name, author:"Chroma", official:true, settings:{eq:true,"eq.gains":joined[,bass,bass.gain]}, files:[], hearts:null, published:null}`. iPod preview assets under `/workshop/ipod/`.

### 4.5 Other observed structures

- **Workshop shell routes/actions (names only):** New menu items `Shader`, `Lyrics shader`, `Tab bar shader`, `Lock screen style`, optional Look/Logo/Cover; routes `/looks/new`, `/logos/new`, `/covers/new`, `/workshop/yours`, `/workshop/u/<handle>`, `/workshop?chart=all`; server action names referenced but **never invoked**.
- **GitHub release notes (documented claims):** older releases list Workshop in Mod Settings, audio presets/Library/save current effects/fonts, lock screen styles, lyric shaders in player background, tab bar shaders; no format/schema detail.

### 4.6 Documented vs observed vs inferred

| Class | Status | Where |
| --- | --- | --- |
| Public page/legal/release-note statements | Documented | `workshop/shared/page-text-excerpts.md`, `references/attribution-and-licensing.md`, `sources.md` |
| Contract/validator/preview details from public site JS | Observed, not official | category `*-notes.md`, `shared/public-client-evidence.md` |
| JSON Schemas (shader manifest, lyrics manifest, lock preview input, audio preview model) | **Inferred, not official** | `workshop/schemas/inferred-*.schema.json`, indexed in `schema-inventory.json` (all carry `x-status: inferred-not-official`, evidence, confidence, gaps) |
| Spotium feasibility/testing/limits | Inferred engineering judgement from local source/docs | `workshop/compatibility/feature-compatibility.md` |

No official schema or API reference was found; inferred files must never be represented as official Chroma formats. No shader/style/preset compatibility claim is made.

---

## 5. What assets were preserved

### 5.1 Preservation result: 0 Chroma assets

**No Chroma binaries, source code, CSS/JS bundles, images, videos, fonts, OG images or Workshop bundles were copied into the repository.** Reasons: (1) Chroma Terms restrict Workshop content use to Chroma and forbid downloading/copying/extracting/passing it on; (2) Chroma code is PolyForm Strict 1.0.0; (3) site asset/font licences are not published per file and redistribution rights are unclear. When rights are unclear, only descriptive metadata and source references were preserved (per task requirement).

Temporary files fetched for analysis (public client chunks, public page bodies, `/screenshots/frame.webp`) resided only in `/tmp/chroma-ws-probe/` and are not in the repo. Full policy: `workshop/references/attribution-and-licensing.md` and `workshop/assets/README.md`.

### 5.2 Metadata inventory (complete per-record inventory)

Canonical file: **`workshop/assets/asset-inventory.json`** — **172 asset metadata records**, all with original URL, filename, type, size, SHA-256 (or `null` + reason), retrieval date, category, attribution/licence, provenance and preservation/redistribution decision.

| Collection | Records | Details | File |
| --- | ---: | --- | --- |
| Public site/homepage assets | 118 | 117 × HTTP 200 + 1 × 404 (`/og/workshop-tab-bar.png`); 117 unique homepage URLs HEAD-checked + `/workshop/bar-frame.webp` extra HEAD (200, 9,816 B; category inferred from filename); all binaries metadata-only, `preserved_in_repo:false` | `workshop/assets/homepage-assets.json` |
| Public client bundle files | 44 | 40 JS + 4 CSS, all HTTP 200; sizes + SHA-256 computed from fetched bytes; not preserved | `workshop/assets/public-client-files.json` |
| Public GitHub docs media | 10 | WebP files under `docs/media/` and `docs/screenshots/` at commit `031be5df…`; sizes from Git Trees API; not downloaded; SHA-256 `null` | `workshop/assets/github-public-media.json` |
| **Total** | **172** | **Preserved binaries/source: 0; records with SHA-256: 45; retrieval date 2026-12-23** | `workshop/assets/asset-inventory.json` |

**Category counts (all records):** `audio-presets` 4, `homepage-other` 57, `lock-screen` 15, `lyrics` 21, `presets` 13, `shaders` 8, `shared` 49, `tab-bar` 5. (`homepage-other` covers site-wide brand/hero/feature media outside core Workshop scope; mapping is organisational, not a claim that homepage assets are Workshop entries.)

**Key records and observations:**

- **Workshop OG images:** `/og/workshop-shaders.png` 370,546 B (200); `/og/workshop-lyrics.png` 362,945 B (200); `/og/workshop-lock-screen.png` 438,574 B (200); `/og/workshop-presets.png` 401,802 B (200); `/og/workshop.png` 525,973 B (200); `/og/workshop-tab-bar.png` **404** (expected `image/png`, no size).
- **Homepage previews:** lyrics-shader pairs for 8 shaders; lock-style pairs for 5 styles; `/media/home/shaders/frutiger-aero.{mp4,webp}`; `/media/home/lyrics/word-by-word.{mp4,webp}`; `/media/home/lock/every-line.{mp4,webp}`; `/media/home/sound/effects.{mp4,webp}`; `/media/home/workshop/hub.{mp4,webp}`; `/media/laptop/editor.{mp4,webp}`; `/media/shaders/reel.{mp4,webp}`; `/workshop/ipod/body-{cobalt,coral,graphite,peach,white}-{360,720}.webp` + `glass-{360,720}.webp`; etc. Sizes and exact URLs are in the JSON.
- **Only site asset hashed:** `/screenshots/frame.webp` — 13,448 B, SHA-256 `4ef5220a8c3296b1536a76b927b6336a40545b88f4a73b217454a4d04d697fb1` (GET, size/hash computed, body discarded). Other site assets have `sha256:null` because only HEAD metadata was read.
- **Public client primary chunks:** `2h482blayqju-.js` 104,009 B, `2mm5szijxrxoy.js` 61,190 B, `3k6dq3b6admps.js` 142,761 B, `2mlvwsr4dx1_1.js` 52,470 B, `2mqzgohxbzyv5.js` 70,880 B, `0r6i-14qkii5y.js` 30,529 B, `0831hz4_-zhdi.js` 15,541 B, `42jtpx7u5ep63.js` 7,470 B and 36 more — all URLs/sizes/hashes in `public-client-files.json`.
- **GitHub docs media metadata (10, not downloaded):** `docs/media/{lock-screen,lyrics,shaders,sound,tab-bar-shader,tab-bar}.webp`, `docs/screenshots/{audio-effects,lock-screen-lyrics,lyrics,tab-bar}.webp` (sizes in `github-public-media.json`).
- **Original identity:** filenames/paths kept unchanged; no renaming/obscuring. No assets fabricated; 404 recorded as 404; field gaps (`sha256:null`) state their reasons.

---

## 6. What remains unknown

1. **Workshop catalogue/content:** all actual entries, counts, authors, categories/filters, charts, tags, likes/hearts, dates, previews, descriptions, versions, compatibility notes and download links for all five categories. No entry-level metadata was retrievable without sign-in.
2. **Bundles and packaging:** how shaders/lyrics shaders/tab-bar shaders are packaged (WGSL source + manifest + images + fonts?), how lock styles are stored/served, how audio presets and their IR/DDC/liveprog files are bundled; file naming, hash fields, size limits, versioning, signatures, update/version-check protocol.
3. **Official specs/APIs:** no official schema, API reference, minimum app/iOS version, compatibility declaration or full `CONTRACT.md`; whether the public web validator equals native/server validation.
4. **Native app runtime:** actual Chroma iOS renderer/engine, GPU translation, touch/element geometry, font packs, real lock-screen mechanism, native audio preset serialization/import-export, performance/battery/thermal behaviour.
5. **Lock screen:** how arbitrary CSS styles would reach a real iOS lock screen (public APIs cannot replace lock-screen UI); whether central parity in a Live Activity/Now Playing surface is possible; server-side style limits.
6. **Tab bar:** how real system tab icons/glass/touches compose with layers; whether behind/in-glass/front is reproducible outside Chroma's host; bar element geometry; native performance.
7. **Audio:** actual DSP semantics of public effect names beyond descriptor ranges; whether preview settings keys/serialization match stored presets; graphic EQ syntax differences; safety scanning/sandboxing of `liveprog` scripts; whether all effects/files work identically in the app.
8. **Missing asset:** why `/og/workshop-tab-bar.png` returns 404 (not inferred).
9. **Spotium runtime:** no real-device/Spotify runtime tests; actual overlay feasibility, hit-testing, Live Activity limits, audio routing/output quality and performance remain unverified.
10. **Third-party context and completeness:** the third-party search-result lead was not verified; the gated site may contain more categories/fields; no completeness claim is made.

---

## 7. What can realistically be implemented in Spotium

**No core Spotium implementation was modified in this research pass.** Details, existing component paths, inputs, missing dependencies and testing requirements are in `workshop/compatibility/feature-compatibility.md`.

| Category | Existing Spotium basis | Independent Spotium feasibility | Chroma-compatible loader now? |
| --- | --- | --- | --- |
| **Shaders (player/logo)** | Clean-room declarative Metal shaders: 5 MSL templates, `spotium.shader` JSON manifest, local catalogue/import-export, renderer, audio/lyric reactivity, player overlay, settings UI (`tweak/Sources/Shared/Shader/*`, `App/ShaderPages.m`, `Redesigned/Player/PlayerField.x`) | **High** for more Spotium-native presets/effects; **medium/uncertain** for a general WGSL runner (would need a WGSL→Metal path, full `ChromaFrame`, textures/helpers, params/state/images) | **No** — different format/runtime; no authorized samples |
| **Lyrics shaders** | `SGShaderLyrics` supplies normalized line/word progress, lineEnergy, indices, hasWords; no glyph/word atlases or lyric-effect engine | **Medium** for a Spotium-native lyric visual layer (needs styled glyph/word/line texture pipeline + timing UI); low near-term parity | **No** — needs rich glyph/data textures, timing fields, WGSL runtime |
| **Tab bar shaders** | System `UITabBar` wrapper in `TabBar.x` (Liquid Glass on iOS 26+, fallback material older) over hidden Spotify bar; tab editor/layout; no shader hooks | **Medium** for a non-interactive Metal overlay behind/around/over the system bar while interaction stays system-owned; **low** for injecting inside system glass | **No** — system bar not replaceable; bar geometry/touch hooks not exposed |
| **Lock screen styles** | `LockScreenLyrics` current-line swap via `MPNowPlayingInfoCenter`; fixed Live Activity views (`extension/LiveActivity`); animated artwork keys | **High** for an in-app style gallery/preview (native restricted CSS-like engine or WebKit preview); **medium** for adapted Live Activity styling; **not possible** for arbitrary CSS on the real system lock screen via public APIs | **No** — no CSS engine; platform boundary |
| **Presets (catalogue)** | Local audio presets (`AudioEffectsPresets` under `spotifyglass.audioPresets`), local shader exports, file library; no account/network/backend | **High** for a local Spotium catalogue and own import/export envelope; **not now** for real Workshop browse/share (needs API/auth/permission; real bundle format unknown) | **No** — no server/API/bundle format |
| **Audio presets (DSP)** | Full audio-effects engine under `tweak/Sources/Shared/AudioEffects/` with matching effect families, files, presets, AutoEq; `docs/architecture/audio-effects.md` notes device output/quality unverified | **High** for Spotium-native preset export/import/UI; **medium** for mapping authorized Chroma bundles after format samples (test Graphic EQ separator/sorting/caps, gains limits, file kinds, liveprog safety) | **Unverified** — strong conceptual overlap only |

**Suggested order for a later phase (not done here):** (1) Spotium-owned versioned preset envelope + local library/import-export; (2) in-app lock-style preview/gallery; (3) tab-bar overlay prototype with strict touch/VoiceOver tests; (4) richer lyric/shader clean-room inputs (glyphs, timing, artwork/palette); (5) only after authorization, evaluate a separate WGSL path and real-bundle importers. Treat shaders/CSS/liveprog files as untrusted input; enforce limits, no network loading, warnings/consent for scripts and explicit fallbacks.

**Platform/runtime limits to respect:** third-party apps cannot replace iOS lock-screen UI; ActivityKit surfaces are constrained; the system tab bar is system-owned; Spotify provides no documented plug-in API for shaders/tab bar/lock screen; audio DSP runs app-side through Spotium's existing interception and needs device verification; no verified device runtime exists for any Spotium Workshop feature.

---

## 8. What requires further evidence or authorization

1. **Authorization/legal:** obtain permission from Chroma/rights holders before downloading, caching, converting, redistributing or testing real Workshop items or site code/assets. Terms restrict Workshop items to use in Chroma and forbid extraction/passing on; Chroma code is PolyForm Strict 1.0.0; Privacy policy was updated 22 Dec 2026 and must be re-read. Asset/font permissions need explicit clarification for any asset inclusion.
2. **Sanitized, authorized samples for each format:** real contract-1 manifests + WGSL + images/fonts (player/tab-bar/lyrics), real lock-screen style records/bundles, real audio presets + referenced IR/DDC/liveprog files, and server validation feedback. Without these, formats remain inferred/untested.
3. **API/backend documentation and auth terms:** official endpoints, auth/session, upload/review/publish/download/version-check flows, hearting/reporting, quotas, bundle/serving format. Do not call observed server-action names or infer private endpoints.
4. **Clarify native-app semantics:** whether native runtime matches public web preview contracts, native lock-screen rendering mechanism, tab-bar layer compositing, font packs, liveprog sandboxing/security, Graphic EQ syntax and stored preset serialization.
5. **Platform confirmation for Spotium:** test on real devices inside Spotify for shader performance/compile fallback, audio effect output/quality, Live Activity/Dynamic Island presentation, tab-bar overlay hit-testing/VoiceOver/Reduce Motion, App Store policy compliance, and supported iOS/Spotify versions. No device tests were run.
6. **Fix missing/unknown asset evidence:** determine whether `/og/workshop-tab-bar.png` 404 is temporary/intentional (observation only, not required for implementation).
7. **Verify external leads independently** if desired; third-party search-result claim was not used as evidence.

---

## 9. Git safety, verification and audit

### 9.1 Git before and after

**Before (captured before any repo file was written; raw status archived at `workshop/shared/git-status-before.txt`, metadata in `workshop/shared/git-evidence.json`):**
- Branch `main`; HEAD `031be5df5f3bf26ee40dfbaf43b6d5c4eaed1716`.
- Remotes: `pweevee` (`https://github.com/codeboy2012/PwEevee.git`), `spotium` (`https://github.com/codeboy2012/Spotium.git`), `upstream` (`https://github.com/skopevoj/spoti.pw.git`).
- `git status --porcelain=v1`: **416 dirty entries** — ` D` 153, `D ` 1, ` M` 120, `??` 142. Pre-existing changes were preserved; no reset/checkout/stash/delete/rename was used.

**After (final state after archive + report creation):**

- Branch `main`; HEAD `031be5df5f3bf26ee40dfbaf43b6d5c4eaed1716` (unchanged); remotes unchanged (`pweevee`, `spotium`, `upstream`).
- `git status --porcelain=v1`: **417 dirty entries** — ` D` 154, ` M` 120, `??` 143 (post-state captured after all archive files and this report were written). Compared with pre-state, the only new porcelain entry from this task is `?? workshop/` (this report lies inside the already-untracked `outputs/` directory). One pre-existing entry, `.agents/skills/README.md`, changed porcelain state from staged `D ` to unstaged ` D`; this task ran no `git add`/`reset`/`checkout` and did not touch that path, so this is an external index-state change. All other pre-existing entries are unchanged.
- **New files created:** 47 files under `workshop/` + `outputs/phase15-workshop-research-report.md` = 48 new files. Raw snapshots are archived at `workshop/shared/git-status-before.txt` and `workshop/shared/git-status-after.txt`, with structured metadata in `workshop/shared/git-evidence.json`. **No tracked Spotium file was modified by this task; no existing file was deleted or renamed by this task.**

**Safety:** no commit, push, publish, release, remote change, repository setting change, file rename or deletion of existing files was made. The only files created by this task are new files under `workshop/` and this report at `outputs/phase15-workshop-research-report.md`; no core Spotium file was modified.

### 9.2 Checks performed

- Every JSON file under `workshop/` parses as valid JSON; required deliverables and category directories exist; all paths referenced in index/report resolve; the directory tree below is generated from the final filesystem.
- Hash/size cross-checks: 44 client files match `public-client-files.json`; schema `x-evidence` hashes/sizes match the inventory; target/page hashes match `http-evidence.json`; `/screenshots/frame.webp` hash matches; 404 count = 1.
- Git check: HEAD unchanged, no tracked core file modified by this task, new untracked paths limited to `workshop/` and the report; existing 416 dirty entries preserved (see note about the external porcelain-state flip in the "After" block).
- No broad Spotium test suite run because no core Spotium code changed.

### 9.3 Independent audit

One independent audit (`freebuff_auditor`) was run after archive creation. It confirmed the required deliverables/structure, all 8 report sections, the full directory tree, 172-record asset inventory counts/checksums, gated-target/no-overclaim handling, dates/quotes, and git/legal safety. Valid findings were corrected in one synchronized pass:

- **Logo shader `fps` default:** corrected from 60 to **30** (allowed 30/60) in the inferred shader schema, shader contract notes and report. Player and bar defaults remain 60.
- **Lyrics shader params:** removed `group` from the inferred lyrics schema and notes; the lyrics validator accepts only `id,label,type,min,max,default,step` (float) and `id,label,type,default` (toggle/color), and rejects `group`.
- **Graphic EQ prefix:** corrected wording to state that the public preview parser matches the `graphiceq:` prefix **case-insensitively** (`/i`), so `GraphicEQ:` also matches; remaining differences are separator/sorting/cap/parser and stored-format behaviour, requiring real-sample tests.
- **Preset notice attribution:** `Presets are saved in the app` is now attributed solely to the public Workshop shell's New menu notice in client JS, not to homepage HTML (it is not present there).
- **Player element count:** corrected from 23 to **22** (indices 0–21).
- **Minor improvements:** removed informal wording; clarified the lock `FONTS_MAX = 32` constant's enforcement is unverified; marked asset collection files as generated snapshots of the canonical inventory; archived raw git status snapshots and structured git evidence under `workshop/shared/` for durability (task file count updated to 48).
- **Re-check:** JSON parsing, required files/dirs, inventory counts/hashes/schema evidence, redirect metadata consistency, report headings/tree/paths, and git state were re-run after corrections and passed. The auditor was not spawned again.

---

## Appendix A — Complete directory tree

Complete tree of files created by this task (paths relative to `/Users/codeboy2012/Documents/Spotium`):

```text
workshop/
├── README.md
├── accessibility-report.md
├── research-index.json
├── research-methodology.md
├── sources.md
├── assets/
│   ├── README.md
│   ├── asset-inventory.json
│   ├── github-public-media.json
│   ├── homepage-assets.json
│   └── public-client-files.json
├── audio-presets/
│   ├── README.md
│   ├── format-notes.md
│   └── homepage-demo-presets.json
├── compatibility/
│   └── feature-compatibility.md
├── lock-screen/
│   ├── README.md
│   ├── public-examples.json
│   ├── redirect-metadata.json
│   └── style-format-notes.md
├── lyrics/
│   ├── README.md
│   ├── contract-notes.md
│   ├── public-examples.json
│   └── redirect-metadata.json
├── presets/
│   ├── README.md
│   ├── public-examples.json
│   └── redirect-metadata.json
├── references/
│   └── attribution-and-licensing.md
├── schemas/
│   ├── README.md
│   ├── inferred-audio-preset-preview.schema.json
│   ├── inferred-lock-style.schema.json
│   ├── inferred-lyrics-shader-manifest.schema.json
│   ├── inferred-shader-manifest.schema.json
│   └── schema-inventory.json
├── shaders/
│   ├── README.md
│   ├── contract-notes.md
│   ├── public-examples.json
│   └── redirect-metadata.json
├── shared/
│   ├── README.md
│   ├── git-evidence.json
│   ├── git-status-after.txt
│   ├── git-status-before.txt
│   ├── http-evidence.json
│   ├── page-text-excerpts.md
│   └── public-client-evidence.md
└── tab-bar/
    ├── README.md
    ├── contract-notes.md
    ├── public-examples.json
    └── redirect-metadata.json
outputs/
└── phase15-workshop-research-report.md
```

All 48 files are new: 47 under `workshop/` plus `outputs/phase15-workshop-research-report.md`. No Chroma binaries are present.

---

## Appendix B — Asset inventory access

- **Canonical complete inventory (172 records):** `workshop/assets/asset-inventory.json` — summary + `homepage_assets` (118) + `public_client_files` (44) + `github_public_media` (10).
- **Per-collection files:** `workshop/assets/homepage-assets.json`, `workshop/assets/public-client-files.json`, `workshop/assets/github-public-media.json`.
- **Policy/field definitions:** `workshop/assets/README.md`, `workshop/references/attribution-and-licensing.md`.
- **Preserved binaries:** 0. **Records with SHA-256:** 45 (44 client files + `/screenshots/frame.webp`). Metadata-only rows explicitly explain `sha256:null`.
- **HTTP response evidence (not asset binaries):** `workshop/shared/http-evidence.json` and per-category `redirect-metadata.json`.

| Asset collection | Records | Origin | Retrieval | Preserved |
| --- | ---: | --- | --- | --- |
| Site/homepage/OG assets | 118 | `https://chroma.pw` public HTML, redirect OG URLs, extra probe `/workshop/bar-frame.webp` | HEAD metadata; GET+hash for `/screenshots/frame.webp` only | No |
| Public client files | 44 | `https://chroma.pw/_next/static/chunks/*` (40 JS + 4 CSS) | GET to `/tmp`, hashed, discarded | No |
| GitHub docs media | 10 | `skopevoj/spoti.pw` tree at `031be5df…` | Git Trees API metadata only | No |

---

## Appendix C — Primary sources and local archive map

- **Targets:** `https://chroma.pw/workshop/shaders`, `/workshop/lyrics`, `/workshop/tab-bar`, `/workshop/lock-screen`, `/workshop/presets` (all 307 → `https://chroma.pw/signin`, 200).
- **Public pages:** `https://chroma.pw/`, `/terms` (updated 30 Nov 2026), `/privacy` (updated 22 Dec 2026), `/patch`, `/robots.txt`, `/signin`, `/signin?step=password`.
- **Public GitHub:** `https://github.com/skopevoj/spoti.pw` (commit `031be5df5f3bf26ee40dfbaf43b6d5c4eaed1716`).
- **Key public client chunks:** `https://chroma.pw/_next/static/chunks/2h482blayqju-.js`, `2mm5szijxrxoy.js`, `3k6dq3b6admps.js`, `0r6i-14qkii5y.js`, `2mlvwsr4dx1_1.js`, `2mqzgohxbzyv5.js`, `0831hz4_-zhdi.js`, `42jtpx7u5ep63.js` (full 44-file list in `workshop/assets/public-client-files.json`).
- **Archive map:** `workshop/README.md`; `workshop/research-index.json`; `workshop/research-methodology.md`; `workshop/accessibility-report.md`; `workshop/sources.md`; category folders `shaders/`, `lyrics/`, `tab-bar/`, `lock-screen/`, `presets/`, `audio-presets/`; `shared/`; `assets/`; `schemas/`; `compatibility/feature-compatibility.md`; `references/attribution-and-licensing.md`.
- **Local Spotium files inspected read-only:** `tweak/Sources/Shared/{Shader,AudioEffects,LockScreenLyrics,LiveActivity,LockScreenArtwork}/*`, `tweak/Sources/Redesigned/{Player, Navbar,Kit}/*`, `tweak/Sources/App/{ShaderPages,AudioEffectsPresetsPage,AudioEffectsLibraryPage}.m`, `tweak/extension/LiveActivity`, `docs/architecture/audio-effects.md`, `docs/research/chroma-parity.md`, `outputs/phase15b-shader-architecture.md`.
