# Feature compatibility and Spotium integration research

**Status:** research and recommendations only. **No core Spotium implementation was modified in this pass.** Findings are from public Chroma evidence (23 December 2026) and local Spotium source/docs inspection; no physical-device tests, Spotify-runtime tests, or Chroma interoperability tests were run. Feasibility statements are engineering judgements, not verified results.

## 1. Evidence and claim boundaries

- **Chroma side:** all five Workshop category routes redirect anonymous users to `/signin`; no Workshop entries or bundles were retrieved. Format evidence comes from public homepage/legal pages and publicly served client JS, labelled as observed or inferred. No official schema or API reference was found. See [`../schemas/schema-inventory.json`](../schemas/schema-inventory.json).
- **Spotium side:** source/docs review only. Prior research in `docs/detailed/research-and-evidence/chroma-parity.md` already records honest parity status (lock-screen styles missing/partial; shader work clean-room and partial; no verified device runtime). `outputs/phase15b-shader-architecture.md` and `docs/detailed/architecture/audio-effects.md` warn that runtime/audio quality is unverified on device.
- **Compatibility claim:** Spotium **does not** currently claim Chroma format or content compatibility. The inferred manifests/schemas here must not be presented as official Chroma formats. "Independent implementation possible" means Spotium can build its **own** feature using its own formats/UI; it does not mean Chroma files will load unchanged.

### Chroma public compatibility/version statements found

- Terms cover Workshop items `shaders, lyrics shaders, lock screen styles and audio presets`; usage is restricted to Chroma (see [`../references/attribution-and-licensing.md`](../references/attribution-and-licensing.md)).
- Public shader contracts identify `contract: 1`; lock-screen web renderer reports `ENGINE_VERSION 1`. No compatibility matrix, minimum OS version or app-version requirements were published on accessible pages.
- Public GitHub release notes (older open source history) include: v0.51.0-beta.1 — Workshop in Mod Settings (shaders, audio presets, headphone corrections, fonts; audio preset Library and save current effects; 31 fonts); v0.51.0 — Workshop download; v1.0.0-beta.1 — lock screen styles, settings search; v1.0.0-beta.2 — Visualizer lyric shaders in player background (Plus); v1.2.0 — Spotify 9.2.4 and tab bar shaders (Plus). These are release-note claims, not tested by us and not format specs.

## 2. Capability summary

| Category | Public evidence recovered | Spotium components that exist | Feasibility of independent Spotium feature | Chroma drop-in compatibility feasible now? |
| --- | --- | --- | --- | --- |
| Shaders (player/logo) | Contract-1 manifest rules + WGSL prelude summary from public site JS; homepage showcase | Clean-room declarative Metal shader stack + catalog/UI | **High** for Spotium-native presets/shaders; **medium/uncertain** for a general WGSL runner | **No** — different format/runtime; no authorized samples or WGSL translator |
| Lyrics shaders | Separate contract-1 manifest/WGSL prelude summary; homepage showcase | Existing lyrics pipeline read-only hook + clean-room shader stack | **Medium** for a Spotium-native lyric visual engine; existing hook has limited data | **No** — needs glyph/word textures, timing pipeline, WGSL runtime |
| Tab bar shaders | `kind:"bar"` rules, layers, bar frame fields and element slots, 16–32 params; no entries | System `UITabBar` wrapper in `TabBar.x`; no shader layers/hooks | **Medium** for an overlay effect around the bar; **low** for injection inside system glass | **No** — real bar is system-owned |
| Lock-screen styles | Web preview CSS/HTML engine summary + 16 built-in style metadata + 5 homepage styles | Only Now Playing line swap, fixed Live Activity views, animated artwork | **High** for in-app preview/gallery; **medium** for adapted Live Activity presentation; **not possible** for arbitrary CSS on real system lock screen via public APIs | **No** — no CSS engine and platform cannot render arbitrary styles on system lock screen |
| Presets (catalogue) | Category metadata, homepage demo cards, saved-in-app notice; no bundles | Local audio presets + local shader export/import catalogues | **High** for local catalog/import-export; **not now** for real Workshop browse/share | **No** — no server API, no bundle format, no auth/licence |
| Audio presets (DSP) | Public preview display fields, effect keys/ranges, file kinds, labels | Full audio-effect engine, presets, file library, AutoEq | **High** for Spotium-native preset import/export/UI; **medium** for mapping authorized Chroma bundles later | **Unverified** — strong concept/key overlap, no tested format |

## 3. Shaders (player/logo)

### Relevant existing Spotium components

- `tweak/Sources/Shared/Shader/SGShaderTypes.h` — clean-room shader system with five MSL templates (Prism, Caustics, Pulse, Aurora, Liquid); declarative JSON manifests, not WGSL; max 32 KB source, max 64 custom shaders, 30 fps (15 in low power) timing; comments state it does not execute Chroma shaders.
- `tweak/Sources/Shared/Shader/SGShaderDefinition.{h,m}` — format `spotium.shader`, version 1; strict allowed keys (`format,version,id,name,author,summary,template,palette,speed,intensity,artworkMix,audioReactive,lyricsReactive`); palette 3–4 `0xRRGGBB`; no executable source or URLs.
- `SGShaderCatalog.{h,m}` — local Application Support storage (`spotium/shaders`), import/export JSON, favourites, per-shader overrides; **no network**.
- `SGShaderSource.{h,m}` — runtime MSL compile via `newLibraryWithSource` of the fixed templates; `SGShaderRenderer.{h,m}` — Metal pipelines, full-screen triangle, artwork texture, software audio/lyric values; `SGShaderMetalView.{h,m}` — `CAMetalLayer`, timer, preview/fallback when unavailable.
- `SGShaderAudio.{h,m}` — audio input via render-notify hook authorized through MusicHaptics; provides level/bass/treble/beat/energy with approximate beat detection (no Spotify beat grid).
- `SGShaderLyrics.{h,m}` — reads existing karaoke pipeline; supplies normalized line/word progress, lineEnergy, indices, `hasWords`; no glyph textures or rich timing objects.
- `tweak/Sources/App/ShaderPages.m` — settings page with live preview, selection, favourites, overrides, document-picker import/export.
- `tweak/Sources/Redesigned/Player/PlayerField.x` — hosts the shader view over the player artwork field with fallback.
- Context docs: `outputs/phase15b-shader-architecture.md`, `docs/detailed/research-and-evidence/chroma-parity.md`.

### Required architecture for a Spotium-native equivalent

1. Keep the existing `spotium.shader` declarative format for simple presets; if a richer format is added, version it separately so existing local shaders keep working.
2. If actual Chroma contract-1 WGSL support is ever desired (after authorization), add a **separate** importer/validator and WGSL→Metal translation/runtime path. That needs a WGSL front end (or offline compiler), `ChromaFrame` uniform packing, contract-1 prelude/helper library, texture binding mapping (cover, sound, lyrics glyph/word/line data, labels, disc, logo, photo, images), preprocessor, parameter binding (16/32 slots), state slots, element rects and strict sandboxing. Do not reuse the strict `SGShaderDefinition` schema in a way that breaks existing shaders.
3. Extend the render view with additional texture inputs and a parameter UI; reuse `SGShaderMetalView`, `SGShaderRenderer`, `SGShaderCatalog`, overrides and import/export infrastructure where clean.
4. Any import of untrusted shader code must be sandboxed, size-limited and explicit; do not auto-download remote executable content.

### Available inputs vs missing dependencies

- **Available:** artwork texture (covers), Metal device/command queue, layer view, timer/FPS controls, audio level/bass/treble/beat/energy (approximate), lyric line/word progress and line energy, user overrides, local catalogue/import-export.
- **Missing for contract-1 parity:** WGSL front end/transpiler, Chroma prelude/helper semantics, full `ChromaFrame` (tilt, focus, detailed audio/beat/bpm/key, palette `color0..2`/accent, lyrics rows/words arrays, touch/element arrays, bar fields, disc/logo/photo/images, state slots, labels), texture formats/bindings, font/glyph rendering for `texts`, bundled shader `libs`, image sprite/mips support, exact validator server-side, performance budgets, authorized sample shaders, download/auth/licensing and signature/version checks.

### Implementation feasibility

- **Independent Spotium feature:** high. The existing declarative stack already delivers shader presets, local import/export, audio/lyric reactivity and UI; next steps there are low-risk.
- **Executing Chroma WGSL shaders:** medium/uncertain and large. A WGSL→Metal path is a substantial compiler/runtime project; Metal Shading Language differences, helper parity, texture formats and native-app differences are unverified. Do not promise compatibility.

### Testing requirements

- Manifest/source validator unit tests (limits, uses, params, images) against the inferred rules; malformed/adversarial inputs.
- MSL compile tests on simulator + real devices; golden-image comparisons against independently authored test shaders (not Chroma assets unless authorized).
- Runtime tests inside the real Spotify/Spotium host: launch, playback, artwork changes, rotation, background/foreground, memory/GPU limits, 30/60/120 fps, thermal/battery, fallback when Metal compile fails.
- Accessibility: Reduce Motion, contrast, no distraction/photo-sensitivity concerns; audio/lyrics sync.
- No Chroma entry or shader was tested here.

### Spotify runtime integration limitations

- No documented public Spotify plugin API for this; Spotium works by overlaying views on top of the Spotify UI. Apple/App Store and Spotify terms must be respected.
- Audio/beat values are approximated from an audio hook; Chroma's exact timing/BPM/key values are not available.
- No verification of real Spotify runtime behaviour was performed in this pass.

### Independent implementation possible?

**Yes** for a Spotium-native shader/visual system (building on the existing clean-room stack). **Not as a Chroma shader runner/compatible loader** without major new runtime work and authorized samples.

## 4. Lyrics shaders

### Relevant existing Spotium components

- `tweak/Sources/Shared/Shader/SGShaderLyrics.{h,m}` — supplies normalized current/next line and word progress, line energy, indices and `hasWords` from Spotium's existing karaoke pipeline.
- Clean-room shader renderer/catalog/UI listed in the Shaders section; no separate lyric-shader engine or lyric-specific template exists.
- Existing karaoke/lyrics pipeline is the only timing source; its internals were not modified.

### Required architecture

1. Define a Spotium-native lyric-effect layer that consumes the existing karaoke state (line, word timing, progress) and renders full-screen or behind/over lyrics via Metal.
2. Add a reusable lyric-text texture/glyph atlas pipeline (styled glyphs, words, line layout) if effects need per-glyph/per-word control.
3. Extend lyric render inputs (line timing, break/next-line state, sung/unsung colours, dim/glow/fade, audio features, artwork, tilt from device motion, touch/tap hit regions) without breaking the current lyrics UI.
4. For a Chroma contract-1 WGSL path, additionally add `fn lyric`/`fn background` entry handling, `ChromaFrame` lyric + glyph/word/lineData textures, lineMap, font/layout manifest, image inputs, and the WGSL runtime described above.

### Available inputs vs missing dependencies

- **Available:** current/previous/next lyric line text and timings, word progress where present, line energy, playback state/timing, artwork, audio features (level/bass/treble/beat/energy), device motion APIs in principle, render surfaces.
- **Missing for parity:** glyph and word atlas textures, line-data/line-map textures, rich `ChromaFrame` fields (viewSize, lineCount, focusLine, inBreak, nextLineIn, sungColor/unsungColor/dim/glow/fade, sightRects/sightLines, touch/element geometry, full parameter slots, images, previous-frame texture), font packs, exact layout/type rules, WGSL runtime, authorized samples and download.

### Implementation feasibility

- **Independent lyric shaders in Spotium:** medium. The timing data exists, but rendering styled glyph/word textures, multi-line layout, transitions and performance within the Spotify overlay is new engineering.
- **Chroma lyric shader parity:** low in the near term; requires the WGSL runtime and host data parity, plus authorized samples.

### Testing requirements

- Timing-sync tests with real songs and the existing karaoke pipeline (line/word edges, instrumental gaps, rapid lines, translations, RTL/CJK, long lines, missing timing).
- Glyph shaping/kerning/fallback, colour/contrast/legibility, reduced-motion, low-power FPS, high refresh displays, thermal/GPU load.
- Screenshot/golden tests for layout; real-device tests over playback; no claim of Chroma parity.

### Spotify runtime integration limitations

- Spotium only reads the lyric data its existing pipeline produces; Spotify does not expose Workshop-style glyph/timing blobs to third parties.
- Background execution/overlay surfaces depend on the host app and iOS lifecycle; no guarantee against Spotify UI changes.

### Independent implementation possible?

**Yes** as a Spotium-native lyric effect layer. **No** as a verified Chroma lyric-shader runtime without more work and authorized test content.

## 5. Tab bar (shaders)

### Relevant existing Spotium components

- `tweak/Sources/Redesigned/Navbar/TabBar.x` — uses system `UITabBar` (`SGRSystemTabBar`) above Spotify's invisible native tab bar; hidden Spotify items are mirrored for taps; iOS 26+ provides real system Liquid Glass selection bubble/lensing/adaptation; older systems use a system-material fallback (`SGRTabBarFallbackAppearance`, `Redesigned/Kit/SGRGlass.m`).
- `tweak/Sources/Redesigned/Navbar/Navbar.h`, `NavbarLayout.m`, `NavbarSettings.m` — tab item definitions/title/URI/icon/hidden state, mirrored items and tab editor/layout presets; `TabPicker.m` exists.
- No shader hooks, layer surfaces, bar geometry exports or audio/touch feeds into shaders. Clean-room shader view exists only for the player field.

### Required architecture

1. Keep the real system `UITabBar` (and taps/accessibility) as the source of truth for interaction.
2. Add non-interactive Metal overlay layers associated with the tab-bar container to draw Spotium-native effects **behind** and/or **above** the system bar, with user-interaction disabled and fallbacks when unavailable.
3. Feed bar geometry (bar rect, corner radii, selected tab, island positions), touch/tap events (passive observation only), track palette/artwork and audio state into a renderer.
4. Support small parameter sets and the existing clean-room shader stack where practical. For Chroma contract-1 bar shaders, add `kind:"bar"`, layer functions, bar inputs/elements, geometry/gesture parity, and the WGSL runtime.
5. Keep an opt-out and respect Reduce Motion/Low Power.

### Available inputs vs missing dependencies

- **Available:** tab bar view hierarchy and layout code, tab item list/selection, safe-area/rotation events, audio features, artwork/palette (if extended), rendering surface.
- **Missing:** per-layer insertion into the system bar's own glass/material (not exposed publicly), stable bar geometry APIs tied to a system `UITabBar`, passive touch capture that does not interfere with taps, audio/palette plumbing, bar element geometry (islands/tabs/capsule/radii) matching Chroma's contract, WGSL runtime, image/sprite budgets, performance isolation.

### Implementation feasibility

- **Independent Spotium tab-bar effect:** medium. Overlay layers behind/above the bar are feasible in app code; true "inside the glass" layering is limited by UIKit's system material.
- **Chroma tab-bar shader compatibility:** low; even with a WGSL runtime, Chroma's element geometry and compositing order are native-host details that Spotium does not replicate. Chroma marks tab-bar shaders as a Plus feature in release notes; that is irrelevant to technical feasibility but relevant to expectations.

### Testing requirements

- Interaction correctness first: taps, long-presses, drags, VoiceOver, hit-testing, scroll-to-top, keyboard/rotation, all tab counts/edit layouts, nav settings.
- Visual/performance tests across iOS versions (Liquid Glass vs fallback material), Reduce Transparency/Motion, low power, memory/GPU usage, no dropped touches.
- Overlay/fallback tests when Metal unavailable, Spotify layout changes, incoming calls/other now-playing apps.
- No runtime tests performed here.

### Spotify runtime integration limitations

- The tab bar belongs to the system/host app; Spotium cannot replace system tab bar glass or inject shaders inside it using public APIs.
- The app already depends on mirroring Spotify's hidden tab bar for taps; adding overlays must not break that fragile arrangement.
- Real-device Spotify runtime testing is required. No verified device runtime exists for any Spotium Workshop feature.

### Independent implementation possible?

**Yes, in a constrained form:** a Spotium-native tab-bar visual effect drawn around/over the system bar while interaction stays with the system/Spotify. **No** for faithful Chroma bar-layer parity without private/unsupported hooks or platform support.

## 6. Lock screen

### Relevant existing Spotium components

- `tweak/Sources/Shared/LockScreenLyrics/LockScreenLyrics.{h,x}` — hooks `MPNowPlayingInfoCenter` to replace the artist field with the current lyric line (split pieces ≤30 chars, 0.25 s timer, default 4 s gap, respects playback rate). It does only a current-line swap; no styles, renderer or style picker.
- `tweak/Sources/Shared/LiveActivity/LiveActivity.h` and `tweak/extension/LiveActivity` — ActivityKit Live Activity / Dynamic Island views with three fixed presentations (lyrics, queue, controls); no custom CSS/HTML style support.
- `tweak/Sources/Shared/LockScreenArtwork/LockScreenArtwork.{h,m}` and `SGArtworkFile` — sets Canvas/Apple animated artwork via `MPMediaItemAnimatedArtwork` keys (iOS 26), not a lock-screen style renderer.
- No CSS engine, HTML-like template engine, style catalogue or style editor exists in Spotium.

### Required architecture

1. **In-app preview/gallery (realistic):** add a 1080×1440-ish preview surface with a locked-down style engine (or native declarative style renderer) and sample lyric cards; catalogue of Spotium-native styles; style picker and import/export if desired. A browser/WebKit view could render HTML/CSS for preview, but a native custom engine matching Chroma's subset is safer and deterministic; WebKit is not available on the real system lock screen anyway.
2. **Lock-screen presentation (platform-limited):** continue using public mechanisms — Now Playing metadata for lyric text, Live Activity/Dynamic Island views for richer layouts, animated artwork, and possibly widgets. Style support can only affect those Spotium-controlled surfaces (e.g. a few Live Activity layout variants/theme tokens), not arbitrary user CSS.
3. **Chroma-style CSS/template import:** only for preview/canonical adaptation after sanitizer/sandbox work; do not evaluate scripts; no network loading; enforce size limits; map supported CSS subset and provide diagnostics. Do not assume native-app renderer parity.

### Available inputs vs missing dependencies

- **Available:** current lyric line/word data from Spotium's lyric pipeline, artwork, playback metadata, ActivityKit extension and existing Now Playing hooks, colour/palette utilities.
- **Missing:** style engine (CSS subset/template renderer or native equivalent), built-in style catalogue in Spotium, font-pack management (32-family limit in Chroma), cover-derived colour/variables (`--cover`, `--accent`, `--c1..--c4`, `--progress`, `--words`, etc.), HTML sanitizer, preview card dataset, style picker/storage, and a legitimate style bundle format. For system lock screen: public API to render arbitrary interactive/custom HTML or CSS in place of lock-screen UI does not exist.

### Implementation feasibility

- **Independent in-app lock-screen style preview + gallery:** **high**.
- **Customising Spotium's real lock-screen/Live Activity appearance with a small number of native styles:** **medium**; ActivityKit layout/time constraints apply, and the system controls lock-screen rendering.
- **Arbitrary CSS styling on the actual system lock screen as Chroma's web preview implies:** **not feasible with public APIs** as-is. Third-party apps cannot replace the system lock screen; private APIs are not acceptable. The Chroma app's real native mechanism is unverified — it may use public Live Activity/Now Playing surfaces for its styles, which Spotium could independently approximate only after investigation and device testing.

### Testing requirements

- Live Activity/Dynamic Island/Now Playing on real devices across iOS versions, lock/unlock, Always-On display, focus modes, multiple activities, font sizes/Dynamic Type, content size/long lyrics, RTL/CJK, background updates, update budget/completion.
- Preview renderer parity/diagnostics: malformed HTML/CSS, unsupported selectors/properties, sanitizer safety, image/font loading disabled, size limits, screenshots at 1080×1440 and scaled device sizes.
- Accessibility: contrast, Reduce Motion/Transparency, VoiceOver; privacy (lock-screen text visibility settings).
- Device verification is **required**; none was performed here. No custom style was run on a real lock screen.

### Spotify runtime integration limitations

- Third-party apps cannot replace or theme the iOS lock screen UI; available public surfaces are Now Playing metadata, Live Activities/Dynamic Island, widgets and animated artwork.
- Spotium already manipulates Now Playing metadata and uses ActivityKit; richer styles must fit Apple's Live Activity constraints and update budget, and must work while Spotify is the active playback app.
- Spotify's own lock-screen UI can change with iOS/Spotify updates; overlays are not guaranteed.

### Independent implementation possible?

**Yes, with a boundary:** an in-app style gallery/preview and adapted Live Activity/Now Playing presentation are possible. A faithful Chroma arbitrary-CSS lock-screen style runtime on the real system lock screen is **not** possible via public APIs; full system replacement requires platform authorization/private capabilities that are out of scope.

## 7. Presets (catalogue and Workshop category)

### Relevant existing Spotium components

- `tweak/Sources/Shared/AudioEffects/AudioEffectsPresets.{h,m}` — local built-in and user audio presets stored under `spotifyglass.audioPresets`; save/load/delete, snapshots/restore, AutoEq lists/per-output corrections.
- `tweak/Sources/App/AudioEffectsPresetsPage.m` and `AudioEffectsLibraryPage.m` — grouped preset UI, "Before presets", "Surprise me", Save; file library and Graphic EQ editor.
- Shader catalogue/import-export (`SGShaderCatalog`) is a separate local JSON catalogue.
- No network client, account system, Workshop listing, download manager, hearting backend, share/report feature or content moderation exists in the examined Spotium code.

### Required architecture

1. **Local preset catalogue (realistic):** one UI that gathers Spotium-native presets (audio presets, shader presets, lock style previews) with metadata, categories, favourites, author/source labels and local import/export. Keep formats versioned and unrelated to Chroma's inferred names.
2. **Import/export envelope:** define a Spotium-owned bundle with explicit version, settings, referenced files and checksums; validate size/type/hash; keep scripts disabled by default and show a clear warning for executable DSP scripts.
3. **Workshop-style network browse/share:** only after authorization and API documentation exist. That requires HTTP client, auth/session, content endpoints, upload/report/sync, moderation/privacy handling and legal review. Do not scrape or call inferred server actions.

### Available inputs vs missing dependencies

- **Available:** local audio preset storage/engine, local shader catalogue, local file storage, UI components for presets/files.
- **Missing:** network layer and auth, endpoint/API specification, real Workshop bundle schema, author/heart/publish metadata source, file hosting/versioning/checksums, download quotas, moderation and reporting flows, content policy/terms permission, privacy disclosures.

### Implementation feasibility

- **Independent local catalogue + import/export:** **high**; mostly product/UI work over existing stores.
- **Real Chroma Workshop browsing/sharing:** **not feasible now** without authorized API/format and permission. Inferred display fields are not a backend contract.

### Testing requirements

- Import/export round-trip, version migration, malformed/oversized bundles, checksum mismatches, path traversal/file-name safety, missing files, unsupported effect keys.
- UI tests for grouping/search/favourites, accessibility, persistence, no unintended network calls.
- Security review for any script/file content; privacy review before any network feature.
- No network endpoints exist to test.

### Spotify runtime integration limitations

- Spotium cannot rely on undocumented Chroma endpoints or auth; Workshop is not a Spotify platform API.
- No account/back-end exists in Spotium; adding one is a separate product/security effort. Local-first remains the realistic near-term path.

### Independent implementation possible?

**Yes** for a Spotium-native preset library, sharing/export via files and local catalogues. **No** for a Chroma Workshop clone or Chroma bundle loader without authorization and specifications.

## 8. Audio presets (DSP and configuration)

### Relevant existing Spotium components

- `tweak/Sources/Shared/AudioEffects/AudioEffects.h` documents the effects engine and preference keys (`spotifyglass.dsp.*`): post gain, limiter, compander (7 gains, time), bass boost, 15-band EQ, AutoEq-style Graphic EQ nodes, convolver (IR files), DDC files, Liveprog EEL scripts, reverb, stereo widening, balance, crossfeed, analog tube; file libraries under `Documents/spoti.pw/Audio effects/{Convolver,DDC,Liveprog}`; import validation/copy.
- `AudioEffectsPresets.{h,m}` — built-in presets grouped by category, user presets saved under `spotifyglass.audioPresets`, save/load/delete, snapshot/restore. Existing built-in names (e.g. "Bass boost", "Sub bass", "Vocal clarity") are Spotium's own and are not the Chroma homepage demo presets.
- `AudioEffectsOutputs*` — AutoEq headphone lists and per-output corrections/presets; `AudioEffectsLibraryPage.m` for files/Graphic EQ; `AudioEffectsPresetsPage.m` for presets.
- `docs/detailed/architecture/audio-effects.md` — engine architecture and caveats, including that audio quality/output is unverified on device.
- File kinds: `SGDSPFileImpulseResponse` (`.wav`, `.flac`, `.irs`), `SGDSPFileDDC` (`.vdc`), `SGDSPFileLiveprog` (`.eel`), with `SGDSPImportFile` validation and file-name keys.

### Required architecture

1. Add a serializable Spotium preset envelope that includes all relevant DSP keys, referenced file slots with names/kinds/hashes, schema/version, author/description metadata and optional graphic EQ data. Keep existing `spotifyglass.audioPresets` compatibility.
2. Map UI metadata (name, author/official, effect summaries, curve, files, hearts/published if imported from an authorized catalogue) independently from DSP storage; do not assume Chroma preview JSON equals stored preset format.
3. Reconcile details before any Chroma-like import/export: Graphic EQ parser behaviour (public preview matches the `graphiceq:` prefix case-insensitively, validates 1–512 `freq gain` pairs and sorts by frequency; compare separators/caps/sorting with Spotium's `GraphicEQ:` parser), gain limits (compander preview ±1 vs Spotium engine limits), reverb index/names, crossfeed modes, convolver modes, file extensions and hash fields. Confirm with real authorized bundles.
4. Treat `liveprog`/EEL scripts as high-risk third-party code: explicit consent, warning, size limits, sandbox/validation, no auto-enable; keep import opt-in.

### Available inputs vs missing dependencies

- **Available:** complete Spotium effect engine and storage keys, local files, presets, AutoEq, import validation.
- **Missing:** confirmed Workshop preset bundle format/serialization/server validation, file hash/versioning conventions, screenshot/author/heart/publish metadata, trusted download/auth source, cross-platform device verification, rollback/version migration policy.

### Implementation feasibility

- **Independent Spotium preset sharing/import-export:** **high**; the engine already supports the same broad effect families.
- **Mapping authorized Chroma preset bundles:** **medium** conceptually (strong key/concept overlap), but untested; the public preview dictionary is not a format guarantee and liveprog handling and Graphic EQ parser details need explicit handling.
- **Claiming Chroma audio preset compatibility today:** not supported.

### Testing requirements

- DSP unit/regression tests per effect and preset; bypass/neutral preset; preset apply/undo snapshots; numerical checks where available.
- Real audio output tests on device for each effect/file kind (impulse responses, DDC, EEL scripts), latency, clipping, CPU load, audio session interruptions; no audio verification was done in this research pass.
- Import/export round-trips, malformed bundles, missing/replaced files, checksum mismatch, version upgrades, graphic EQ parsing, script sandbox/consent flows.
- Accessibility and clear safety messaging for scripts; privacy if sync/download is added.

### Spotify runtime integration limitations

- DSP runs app-side through Spotium's existing audio pipeline; Spotify exposes no official plug-in/EQ API. Real-world behaviour with Spotify playback, Bluetooth/headphones and sample rates must be verified on device; existing docs flag audio output/quality as unverified.
- No official Spotify/Chroma guarantee that undocumented interception or routing will keep working.

### Independent implementation possible?

**Yes.** Spotium's current engine can support a Spotium-native preset system and file sharing without Chroma. Importing real Chroma bundles requires authorized samples and compatibility tests; do not label it compatible before then.

## 9. Recommendations for a later implementation phase

Ordered by risk and evidence needs:

1. **Stay independent first.** Build Spotium-owned formats/features (shader presets, lyric effects, in-app lock style preview, tab-bar overlay prototype, preset import/export) using versioned Spotium formats and UI. Do not reuse `contract: 1` names or the inferred Chroma schema filenames as public compatibility promises.
2. **Write a small, testable native preset envelope** covering audio presets (settings + files + checksums + version) and keep local presets local-first. Add explicit untrusted-file/script consent and validation.
3. **Lock screen:** prioritize an in-app 1080×1440 preview/gallery and ActivityKit/Now Playing improvements within public API limits. Do not plan arbitrary CSS on the system lock screen.
4. **Tab bar:** prototype a non-interactive Metal overlay around the existing system tab bar with strict hit-testing/VoiceOver regression checks; treat "inside glass" as unsupported until proven otherwise.
5. **Lyrics/shaders:** extend the clean-room renderer with glyph/word textures and lyric timing if pursuing lyric effects; keep a separate WGSL path only as an R&D spike after authorization.
6. **Evidence gate before any Chroma compatibility claim:** obtain permission and sanitized, authorized samples (manifest + assets, real lock style, real audio preset bundle, real tab-bar shader) and documented server validation. Build conformance tests only from permitted samples.
7. **Device verification gate:** every feature needs real-device runtime/audio/performance and accessibility checks in the Spotify host before being called supported. This pass has no device verification.
8. **Legal/privacy gate:** revisit Chroma Terms/Privacy (the privacy page changed on 22 Dec 2026), confirm redistribution/use rights, and avoid any unauthorised download, scraping, private API or network endpoint use.

## 10. Cross-cutting concerns and limits

- **No auth bypass, no server-action invocation, no gated downloads:** none of the inferred formats here were verified against server data.
- **Untrusted content:** shaders, CSS/HTML templates, images and especially `liveprog` scripts are active/external inputs. Any future loader needs size caps, parser sandboxing, no network access from styles/shaders, consent for scripts and a clear rollback path.
- **Performance:** Metal shader effects in overlays compete with Spotify rendering; 60/120 fps, multi-texture bindings and full-screen passes can cause thermal/battery issues. Measure before enabling.
- **Accessibility:** Reduce Motion/Transparency, contrast, legibility, VoiceOver, dynamic type and photosensitivity must be considered; Chroma's web preview enforces some constraints but Spotium must define its own.
- **Honesty:** this research archive documents what is accessible today. It does not claim completeness, does not fabricate Workshop entries and does not validate runtime behaviour. See [`docs/detailed/research-and-evidence/chroma-parity.md`](../../docs/detailed/research-and-evidence/chroma-parity.md) for the pre-existing honest parity table (not modified by this pass).
