# Spotium v4 — Phase 5 Unified Feature Matrix

Date: 21 December 2026. Companion data: `outputs/phase5-chroma-disposition.json` (all 85 Chroma IDs preserved) and
`outputs/chroma-feature-inventory.json`. This matrix maps Chroma 1.3.0 features against Spotium/PwEevee, Vitrine and Pixie.
All statuses are static unless explicitly marked tested; no device runtime was performed.

## 1. Chroma 1.3.0 85-feature disposition (summary)

| Phase 5 status | Count | Meaning |
|---|---:|---|
| `implemented_unverified_in_spotium` | 6 | Implemented in Spotium (static source exists; runtime unverified) |
| `implemented_incomplete_in_spotium` | 34 | Partially implemented in Spotium (or conflicting implementation; needs source-level merge) |
| `implemented_in_vitrine_reusable` | 1 | Implemented in Vitrine and potentially reusable |
| `implemented_in_pixie_required` | 0 | Implemented in Pixie and required for Spotium |
| `missing_reconstructable` | 10 | Missing and reconstructable from legitimate source / documented behaviour |
| `incompatible_with_current_target` | 3 | Blocked: incompatible with current Spotify 9.2.4 target (needs 9.2.8 adapter work) |
| `blocked_missing_source` | 10 | Blocked: unavailable source / dependencies / proprietary assets |
| `blocked_authorization` | 14 | Blocked: licensing, authorization, server contract or Plus entitlement |
| `unknown` | 7 | Unknown: evidence insufficient |
| **Total** | **85** | Vitrine-reusable IDs: 21; Chroma 1.3.0-only IDs: 8. |

Note: the 85-feature Chroma inventory contains no Download Manager feature. Pixie is a Spotium v4 requirement
outside that inventory (carried from the PwEevee/Spotium side and now integrated; see §3).

## 2. Per-feature table (IDs preserved; details in JSON)

| ID | Feature | Chroma applies to | Original status | Phase 5 status | Vitrine reusable | Notes |
|---|---|---|---|---|---|---|
| CH-AC-01 | Themes (light theme and page colour themes) | 1.3.0-beta.4 | `EXISTS_IN_CHROMA` | `blocked_authorization` | no | Chroma 1.3; applying themes Plus; editing scope unresolved (U-09). Chroma 1.3.0-only feature: requires Spotify 9.2.8 evidence before targeting Spotium's current 9.2.4 baseline. |
| CH-AC-02 | Accent colour | 1.2.0, 1.3.0-beta.4 | `SHARED` | `implemented_unverified_in_spotium` | no | Static only; keys/page layout may differ. |
| CH-AC-03 | AMOLED and true black | 1.2.0, 1.3.0-beta.4 | `SHARED` | `implemented_unverified_in_spotium` | no | Static only. |
| CH-AC-04 | Liquid Glass appearance controls | 1.2.0, 1.3.0-beta.4 | `PARTIAL` | `implemented_incomplete_in_spotium` | no | Preserve Chroma controls. |
| CH-AC-05 | App-wide font | 1.2.0, 1.3.0-beta.4 | `EXISTS_IN_CHROMA` | `missing_reconstructable` | yes | Preserve Chroma fonts/Workshop fonts; do not import PwEevee fonts. Vitrine source audit (VIT-FEAT) identifies a reusable GPL-3.0 implementation. |
| CH-AC-06 | Alternate app icons | 1.2.0, 1.3.0-beta.4 | `CONFLICT` | `implemented_incomplete_in_spotium` | no | Keep Chroma 41-look system/identifiers; apply Spotium branding through replacement records; add picker icons without dropping looks. |
| CH-AC-07 | Player background and cover presentation | 1.2.0, 1.3.0-beta.4 | `PARTIAL` | `implemented_incomplete_in_spotium` | no | Preserve Chroma player. |
| CH-AC-08 | Animated covers and artwork | 1.2.0, 1.3.0-beta.4 | `EXISTS_IN_CHROMA` | `blocked_missing_source` | no | Preserve Chroma covers; hold PwEevee artwork files. |
| CH-AC-09 | Your own covers, clips and sharing | 1.2.0, 1.3.0-beta.4 | `EXISTS_IN_CHROMA` | `blocked_authorization` | no | Needs Chroma server contract/permission. |
| CH-AC-10 | Artist and album logos, logo editor, logo effects | 1.2.0, 1.3.0-beta.4 | `EXISTS_IN_CHROMA` | `blocked_authorization` | no | Chroma 1.2 logos + 1.3 logo effects/server compile; Plus for sharing/effects (hooks partly unresolved). |
| CH-AC-11 | Looks | 1.3.0-beta.4 | `EXISTS_IN_CHROMA` | `blocked_authorization` | no | Rename/namespace Spotium onboarding card; preserve Chroma Looks and server state. Chroma 1.3.0-only feature: requires Spotify 9.2.8 evidence before targeting Spotium's current 9.2.4 baseline. |
| CH-AC-12 | Lock-screen styles | 1.2.0, 1.3.0-beta.4 | `EXISTS_IN_CHROMA` | `blocked_authorization` | no | Preserve Chroma Plus lock styles; hold PwEevee lock-style files. |
| CH-AC-13 | Lyrics looks, text styles and lyric shaders | 1.2.0, 1.3.0-beta.4 | `PARTIAL` | `implemented_incomplete_in_spotium` | no | Preserve Chroma lyric looks/shaders; integrate Spotium translation/romanization/delay additively. |
| CH-AC-14 | Player shaders, Visualizer and HDR | 1.2.0, 1.3.0-beta.4 | `EXISTS_IN_CHROMA` | `blocked_missing_source` | no | Preserve Chroma shader stores/HDR; do not substitute PwEevee visualizer. |
| CH-AC-15 | Tab-bar shaders and HDR | 1.2.0, 1.3.0-beta.4 | `EXISTS_IN_CHROMA` | `blocked_missing_source` | no | Chroma Plus; HDR added in 1.3. |
| CH-AC-16 | Shader authoring and on-device debugging | 1.2.0, 1.3.0-beta.4 | `EXISTS_IN_CHROMA` | `blocked_missing_source` | no | Keep Chroma; server compile contract needed. |
| CH-AC-17 | Small appearance and interface options | 1.2.0, 1.3.0-beta.4 | `PARTIAL` | `implemented_incomplete_in_spotium` | yes | Diff after source merge. Vitrine source audit (VIT-FEAT) identifies a reusable GPL-3.0 implementation. |
| CH-AS-01 | Chroma account and sign-in | 1.2.0, 1.3.0-beta.4 | `EXISTS_IN_CHROMA` | `blocked_authorization` | no | Chroma-only; preserve auth/retention; no bypass. |
| CH-AS-02 | Chroma Plus membership and pass | 1.2.0, 1.3.0-beta.4 | `EXISTS_IN_CHROMA` | `blocked_authorization` | no | Preserve all Chroma Plus gates/account/attribution; never disable/bypass remote checks. |
| CH-AS-03 | Account management, devices and data rights | 1.2.0, 1.3.0-beta.4 | `EXISTS_IN_CHROMA` | `blocked_authorization` | no | Chroma-only. |
| CH-AS-04 | Support and donations | 1.2.0, 1.3.0-beta.4 | `EXISTS_IN_CHROMA` | `blocked_authorization` | no | Chroma-only; keep Chroma attribution and add Spotium branding deliberately. |
| CH-AS-05 | Privacy and usage controls | 1.2.0, 1.3.0-beta.4 | `PARTIAL` | `implemented_incomplete_in_spotium` | no | Integrate Spotium adblock/privacy as additive; preserve Chroma privacy/usage controls. |
| CH-DA-01 | Music Recognition (Shazam) | 1.3.0-beta.4 | `EXISTS_IN_CHROMA` | `incompatible_with_current_target` | no | Preserve Chroma Shazam recognition; ShazamKit/service terms; Plus. Chroma 1.3.0-only feature: requires Spotify 9.2.8 evidence before targeting Spotium's current 9.2.4 baseline. |
| CH-DA-02 | Ambient sounds | 1.2.0, 1.3.0-beta.4 | `EXISTS_IN_CHROMA` | `blocked_missing_source` | no | Preserve Chroma Ambient; needs server/asset permission; Plus. |
| CH-DA-03 | Recaps | 1.2.0, 1.3.0-beta.4 | `EXISTS_IN_CHROMA` | `blocked_authorization` | no | Preserve Chroma Recaps; hold PwEevee stats products. |
| CH-DA-04 | Listening stats | 1.2.0, 1.3.0-beta.4 | `UNKNOWN` | `unknown` | no | Confirm location/state; preserve Chroma Listening stats. |
| CH-DA-05 | Playlist games | 1.3.0-beta.4 | `EXISTS_IN_CHROMA` | `blocked_authorization` | no | Preserve Chroma games; With Music depends on Sing/Plus. Chroma 1.3.0-only feature: requires Spotify 9.2.8 evidence before targeting Spotium's current 9.2.4 baseline. |
| CH-DA-06 | Podcasts and audiobooks | 1.2.0, 1.3.0-beta.4 | `MISSING_IN_SPOTIUM` | `missing_reconstructable` | no | Add after base merge. |
| CH-DA-07 | AI content marker | 1.2.0, 1.3.0-beta.4 | `EXISTS_IN_CHROMA` | `missing_reconstructable` | no | INFERRED; confirm with screenshots. |
| CH-EI-01 | Open in Chroma Safari web extension | 1.3.0-beta.4 | `CONFLICT` | `implemented_incomplete_in_spotium` | no | One unified appex source/binary/Info.plist preserving Chroma behavior + Spotium routing/branding; never include both. Chroma 1.3.0-only feature: requires Spotify 9.2.8 evidence before targeting Spotium's current 9.2.4 baseline. |
| CH-EI-02 | Live Activity | 1.2.0, 1.3.0-beta.4 | `CONFLICT` | `implemented_incomplete_in_spotium` | no | One merged appex; preserve all Chroma views/actions/Plus gates and add unique Spotium actions; single sleep timer. |
| CH-EI-03 | Siri, Shortcuts, Action Button and Control Center | 1.2.0, 1.3.0-beta.4 | `CONFLICT` | `implemented_incomplete_in_spotium` | no | Preserve all Chroma App Intents; integrate unique Spotium actions into one metadata set; avoid duplicate shortcuts/one sleep timer. |
| CH-EI-04 | Web Player (Chroma Live) | 1.2.0, 1.3.0-beta.4 | `CONFLICT` | `implemented_incomplete_in_spotium` | no | Related name, different feature; disambiguate prefix/keys, keep both, verify 9.2.8. |
| CH-EI-05 | Problem reports and crash reports | 1.2.0, 1.3.0-beta.4 | `EXISTS_IN_CHROMA` | `missing_reconstructable` | yes | Chroma-only; account for reports; endpoint/retention per privacy page. Vitrine source audit (VIT-FEAT) identifies a reusable GPL-3.0 implementation. |
| CH-EI-06 | In-app updates and What's New | 1.2.0, 1.3.0-beta.4 | `UNKNOWN` | `unknown` | yes | Confirm later; note status/version conflict U-01. Vitrine source audit (VIT-FEAT) identifies a reusable GPL-3.0 implementation. |
| CH-EI-07 | Settings backup, export, import and reset | 1.2.0, 1.3.0-beta.4 | `PARTIAL` | `implemented_incomplete_in_spotium` | yes | Preserve Chroma cloud backup (Plus) and merge local export/import/reset. Vitrine source audit (VIT-FEAT) identifies a reusable GPL-3.0 implementation. |
| CH-EI-08 | Discord account linking | 1.2.0, 1.3.0-beta.4 | `EXISTS_IN_CHROMA` | `blocked_authorization` | no | Chroma-only, privacy-page evidence only. |
| CH-EI-09 | Hardware keyboard shortcuts | 1.2.0, 1.3.0-beta.4 | `UNKNOWN` | `unknown` | no | Confirm in source/screenshots. |
| CH-EI-10 | AirPods gestures and head gestures | 1.2.0, 1.3.0-beta.4 | `CONFLICT` | `implemented_incomplete_in_spotium` | no | Shared/conflict. Preserve Chroma Plus-gated head gestures; reconcile one CoreMotion hook set and one settings surface; decide gating deliberately. |
| CH-EI-11 | Compatibility guards and environment checks | 1.2.0, 1.3.0-beta.4 | `MISSING_IN_SPOTIUM` | `missing_reconstructable` | yes | INFERRED behavior; add Chroma-equivalent guards after merge. Vitrine source audit (VIT-FEAT) identifies a reusable GPL-3.0 implementation. |
| CH-LS-01 | Word-by-word lyrics and karaoke | 1.2.0, 1.3.0-beta.4 | `SHARED` | `implemented_unverified_in_spotium` | no | Static only; 1.3 karaoke changes pass-through and word timing are separate. |
| CH-LS-02 | Lyrics sources and source picker | 1.2.0, 1.3.0-beta.4 | `PARTIAL` | `implemented_incomplete_in_spotium` | yes | Preserve Chroma provider order/source picker; add Spotium LRC as additive provider; source conflict U-05. Vitrine source audit (VIT-FEAT) identifies a reusable GPL-3.0 implementation. |
| CH-LS-03 | Lyrics translation | 1.2.0, 1.3.0-beta.4 | `CONFLICT` | `implemented_incomplete_in_spotium` | no | Preserve Chroma translation behavior; merge Spotium saved/multi-provider layer additively; do not claim on-device translation. |
| CH-LS-04 | Pronunciation, romanisation and right-to-left lyrics | 1.2.0, 1.3.0-beta.4 | `PARTIAL` | `implemented_incomplete_in_spotium` | no | Integrate additively into merged karaoke; do not alter alignment data. |
| CH-LS-05 | Line meanings (Genius) | 1.2.0, 1.3.0-beta.4 | `UNKNOWN` | `unknown` | no | Confirm in source review/screenshots. |
| CH-LS-06 | Lock-screen lyrics | 1.2.0, 1.3.0-beta.4 | `EXISTS_IN_CHROMA` | `missing_reconstructable` | no | Preserve Chroma lock-screen lyrics; Plus scope Medium. |
| CH-LS-07 | Landscape lyrics and player (Turn sideways) | 1.2.0, 1.3.0-beta.4 | `CONFLICT` | `implemented_incomplete_in_spotium` | no | Exact class-name and feature overlap. Preserve Chroma's controller/gate unless a verified improvement is merged in source. |
| CH-LS-08 | Imported lyrics | 1.2.0, 1.3.0-beta.4 | `PARTIAL` | `implemented_incomplete_in_spotium` | no | Merge into one import flow; resolve which action is Plus-gated (U-09) without inventing gates. |
| CH-LS-09 | Automatic lyric timing and Sync and Share | 1.3.0-beta.4 | `EXISTS_IN_CHROMA` | `blocked_authorization` | no | Preserve Chroma timing model/alignment/server sharing; Plus. Chroma 1.3.0-only feature: requires Spotify 9.2.8 evidence before targeting Spotium's current 9.2.4 baseline. |
| CH-LS-10 | Rhyme highlighting | 1.3.0-beta.4 | `EXISTS_IN_CHROMA` | `incompatible_with_current_target` | no | Chroma-only; Plus; English only. Chroma 1.3.0-only feature: requires Spotify 9.2.8 evidence before targeting Spotium's current 9.2.4 baseline. |
| CH-MI-01 | Redesigned UI (Liquid Glass look) | 1.2.0, 1.3.0-beta.4 | `CONFLICT` | `implemented_incomplete_in_spotium` | yes | Same lineage, divergent bases (C13 delta above 0.22.0). One merged source build only; never load two dylibs or use cyan --overwrite. Vitrine source audit (VIT-FEAT) identifies a reusable GPL-3.0 implementation. |
| CH-MI-02 | Native look with Chroma extras | 1.2.0, 1.3.0-beta.4 | `SHARED` | `implemented_unverified_in_spotium` | no | Static only; Chroma 1.3 additions to native look not compared at runtime. |
| CH-MI-03 | Chroma Settings (grouped, searchable, live previews) | 1.2.0, 1.3.0-beta.4 | `PARTIAL` | `implemented_incomplete_in_spotium` | yes | Preserve Chroma settings/gates as primary; port only additive Spotium pages after source merge. Vitrine source audit (VIT-FEAT) identifies a reusable GPL-3.0 implementation. |
| CH-MI-04 | Chroma Hub and Workshop store | 1.2.0, 1.3.0-beta.4 | `EXISTS_IN_CHROMA` | `blocked_authorization` | no | Chroma-only compiled Hub (replaced Workshop store UI); Plus/server gated. Preserve, do not substitute. Chroma Hub/Workshop store depends on the Chroma server account/entitlement layer. |
| CH-MI-05 | Hub, Workshop and settings search/discovery | 1.2.0, 1.3.0-beta.4 | `EXISTS_IN_CHROMA` | `implemented_in_vitrine_reusable` | yes | Chroma Hub search is Plus/server-backed and internally conflicting (U-03). Vitrine source audit (VIT-FEAT) identifies a reusable GPL-3.0 implementation. Hub/Workshop discovery depends on the Chroma server; settings search alone is Vitrine-reusable. |
| CH-MI-06 | Tab bar and mini player | 1.2.0, 1.3.0-beta.4 | `PARTIAL` | `implemented_incomplete_in_spotium` | yes | Reconcile with Spotium PwEevee navigation extras (held). Vitrine source audit (VIT-FEAT) identifies a reusable GPL-3.0 implementation. |
| CH-MI-07 | Add a tab and tab icons | 1.2.0, 1.3.0-beta.4 | `PARTIAL` | `implemented_incomplete_in_spotium` | yes | Confirm exact parity after merge; Chroma tab bar is primary. Vitrine source audit (VIT-FEAT) identifies a reusable GPL-3.0 implementation. |
| CH-MI-08 | Home redesign and settings | 1.2.0, 1.3.0-beta.4 | `PARTIAL` | `implemented_incomplete_in_spotium` | yes | Preserve Chroma Home; PwEevee Home extras held. Vitrine source audit (VIT-FEAT) identifies a reusable GPL-3.0 implementation. |
| CH-MI-09 | Search redesign and settings | 1.2.0, 1.3.0-beta.4 | `PARTIAL` | `implemented_incomplete_in_spotium` | yes | Preserve Chroma Search. Vitrine source audit (VIT-FEAT) identifies a reusable GPL-3.0 implementation. |
| CH-MI-10 | Library redesign and settings | 1.2.0, 1.3.0-beta.4 | `PARTIAL` | `implemented_incomplete_in_spotium` | yes | Preserve Chroma Library. Vitrine source audit (VIT-FEAT) identifies a reusable GPL-3.0 implementation. |
| CH-MI-11 | Playlist pages | 1.2.0, 1.3.0-beta.4 | `PARTIAL` | `implemented_incomplete_in_spotium` | yes | Preserve Chroma playlist pages; add Spotium LRC provider as additive. Vitrine source audit (VIT-FEAT) identifies a reusable GPL-3.0 implementation. |
| CH-MI-12 | Album pages | 1.2.0, 1.3.0-beta.4 | `PARTIAL` | `implemented_incomplete_in_spotium` | yes | Preserve Chroma album pages. Vitrine source audit (VIT-FEAT) identifies a reusable GPL-3.0 implementation. |
| CH-MI-13 | Artist pages | 1.2.0, 1.3.0-beta.4 | `PARTIAL` | `implemented_incomplete_in_spotium` | yes | Preserve Chroma artist pages. Vitrine source audit (VIT-FEAT) identifies a reusable GPL-3.0 implementation. |
| CH-MI-14 | Liked Songs blue look | 1.3.0-beta.4 | `EXISTS_IN_CHROMA` | `incompatible_with_current_target` | no | Chroma 1.3 addition; free per in-app note (gate not isolated). Chroma 1.3.0-only feature: requires Spotify 9.2.8 evidence before targeting Spotium's current 9.2.4 baseline. |
| CH-MI-15 | Queue, Up Next and devices button | 1.2.0, 1.3.0-beta.4 | `PARTIAL` | `implemented_incomplete_in_spotium` | no | Reconcile with Chroma Live/Queue; keep Chroma Live separate from Spotium LAN Web Player. |
| CH-MI-16 | Profile page | 1.2.0, 1.3.0-beta.4 | `EXISTS_IN_CHROMA` | `missing_reconstructable` | no | Chroma 1.1 addition. |
| CH-MI-17 | iPad layout | 1.2.0, 1.3.0-beta.4 | `UNKNOWN` | `unknown` | no | Check screenshots and build settings later. |
| CH-MI-18 | iPhone Duo compatibility | 1.2.0, 1.3.0-beta.4 | `UNKNOWN` | `unknown` | no | Build-option feature per 1.0.0-beta.7 note; verify later. |
| CH-MI-19 | App language | 1.2.0, 1.3.0-beta.4 | `EXISTS_IN_CHROMA` | `missing_reconstructable` | yes | Chroma app language (ten languages per README). Vitrine source audit (VIT-FEAT) identifies a reusable GPL-3.0 implementation. |
| CH-MI-20 | Welcome tour and first-run experience | 1.2.0, 1.3.0-beta.4 | `PARTIAL` | `implemented_incomplete_in_spotium` | yes | Keep Chroma tour; PwEevee nav extras held. Vitrine source audit (VIT-FEAT) identifies a reusable GPL-3.0 implementation. |
| CH-MI-21 | Page transitions and interface polish | 1.2.0, 1.3.0-beta.4 | `MISSING_IN_SPOTIUM` | `missing_reconstructable` | yes | Add after base merge. Vitrine source audit (VIT-FEAT) identifies a reusable GPL-3.0 implementation. |
| CH-MP-01 | Audio effects engine and controls | 1.2.0, 1.3.0-beta.4 | `CONFLICT` | `implemented_incomplete_in_spotium` | no | Merge into one DSP engine/preset store, preserving Chroma features and Plus gates plus Spotium additions; never load both `SGDSP` implementations. |
| CH-MP-02 | Audio effect files (DDC, impulse responses, scripts) | 1.2.0, 1.3.0-beta.4 | `EXISTS_IN_CHROMA` | `blocked_missing_source` | no | Chroma Plus; server/file formats not documented. |
| CH-MP-03 | Audio presets and preset library | 1.2.0, 1.3.0-beta.4 | `PARTIAL` | `implemented_incomplete_in_spotium` | no | Merge into preserved Chroma store; Plus gates preserved. |
| CH-MP-04 | AutoEq headphone corrections | 1.2.0, 1.3.0-beta.4 | `PARTIAL` | `implemented_incomplete_in_spotium` | no | Integrate into merged DSP engine; keep MIT attribution and runtime download. |
| CH-MP-05 | Speed, pitch and reverb | 1.2.0, 1.3.0-beta.4 | `SHARED` | `implemented_unverified_in_spotium` | no | Static only; key/scope differences (Plus scope unresolved in Chroma) must be resolved deliberately. |
| CH-MP-06 | Per-song and per-output settings | 1.2.0, 1.3.0-beta.4 | `MISSING_IN_SPOTIUM` | `missing_reconstructable` | no | Chroma 1.0.0-beta.1 addition; Plus scope unresolved. |
| CH-MP-07 | Volume and output controls | 1.2.0, 1.3.0-beta.4 | `UNKNOWN` | `unknown` | no | Confirm with screenshots/runtime. |
| CH-MP-08 | AutoMix | 1.2.0, 1.3.0-beta.4 | `EXISTS_IN_CHROMA` | `blocked_missing_source` | no | Preserve Chroma `SGAMX*` + byte-identical helper dylibs; Spotify Premium only; do not import PwEevee AutoMix. Chroma AutoMix helper dylibs are compiled-only and tied to Spotify 9.2.8; not reusable on 9.2.4. |
| CH-MP-09 | Sing | 1.2.0, 1.3.0-beta.4 | `EXISTS_IN_CHROMA` | `blocked_missing_source` | no | Preserve Chroma Sing/1.3 models; hold PwEevee/Taurus Sing; Plus and iOS 18+. Sing model assets/licence unverified; no source implementation available. |
| CH-MP-10 | Stem mixer | 1.2.0, 1.3.0-beta.4 | `EXISTS_IN_CHROMA` | `blocked_missing_source` | no | Preserve Chroma stem mixer; stem list conflict U-06. Stem mixer source absent; stem-list conflict unresolved (U-06). |
| CH-MP-11 | Stage and spatial voice | 1.2.0, 1.3.0-beta.4 | `EXISTS_IN_CHROMA` | `blocked_missing_source` | no | Preserve Chroma Stage; Plus; depends on Sing/models/AirPods. Stage depends on unavailable Sing models and Plus/server state. |
| CH-MP-12 | Local files and Your Files | 1.2.0, 1.3.0-beta.4 | `CONFLICT` | `implemented_incomplete_in_spotium` | no | Preserve Chroma local library/tags/stock extension; integrate Spotium browser/import/LRC carefully; rename/reconcile overlapping hooks; hold PwEevee cover overlay. |
| CH-MP-13 | Sleep timer | 1.2.0, 1.3.0-beta.4 | `CONFLICT` | `implemented_incomplete_in_spotium` | no | One timer backend/state; preserve Chroma intents/controls; add Spotium fade. |
| CH-MP-14 | Vibrations and Music Haptics | 1.2.0, 1.3.0-beta.4 | `SHARED` | `implemented_unverified_in_spotium` | no | Static only; 1.3 Tab bar taps not in Spotium. |

## 3. Cross-project capability comparison (source-level, Phase 5)

| Capability | Chroma 1.3.0 | Spotium/PwEevee | Vitrine | Pixie 1.5 | Spotium v4 decision |
|---|---|---|---|---|---|
| Native downloads (track/album/artist/playlist), export M4A/Ogg, sharing, offline devices, diagnostics | Not in the 85-feature inventory (Chroma has no Pixie engine) | PwEevee had trimmed Pixie 1.2 on 9.2.4; Spotium base had no engine | Pixie 1.5 engine + host bridge (optional) | Full engine (required) | **Integrated and required** in Spotium via vendored engine + host bridges; no second download engine. |
| Offline backup (`core-offline.offline_playable_cache`) + account-attributes rewrite | No equivalent source | None | Host hooks in `AdNetwork.x` | Engine rewrite + build patches | Adopted into Spotium `AdNetwork.x`; runs even when ad blocking is off. |
| Offline lyrics (saved into Spotify's `lyrics_offline.sqlite3`) | Compiled Chroma lyrics features only; no offline store source | None | Pixie bridge + store | Engine patch + metadata fetch | Adopted with Spotium sources/cache; reversible Spotium ownership table. |
| Player context-menu download row + artist picker | Not documented in inventory | No native PlayerDownload | Native player menu + redesigned menu; artist header action | Engine UI picker/banner | Player row under both Spotium looks; artist entry via artist page context menu (Spotium redesign Kit lacks Vitrine's generic action slot). |
| Settings integration | Chroma Settings (partial in Spotium) | Spotium Mod Settings | Auto-injected row into `Vitrine`-titled page | `SAPCreateDownloadsSettings()` | Explicit Spotium Mod Settings row opening the engine page; fallback explanatory page when engine absent. |
| Flag forcing for remote downloads | n/a | n/a | Forces remote-downloads flags while Pixie loaded | Engine | Adopted (`PixieDownloads.m`), All-flags override still wins. |
| Redesigned UI/glass, Home/Search/Library/Playlist/Album/Artist, Kit, Settings search, Fonts, Languages, backup, diagnostics, onboarding, lyrics sources | 85-feature inventory (various statuses) | Spotium has own Redesign + PwEevee additions; many PARTIAL/CONFLICT entries | Source-level implementations across all areas (GPL-3.0) | n/a | Use Vitrine as source reference/port for reusable modules (see JSON `vitrine_reusable`); do not merge blindly. |
| Safari extension, Live Activity, Web Player, haptics, sleep timer, local files, audio effects | Chroma entries (mostly CONFLICT) | Spotium has own implementations | Vitrine has own implementations | n/a | Reconcile per feature: one implementation/state/hook per capability; keep existing Spotium where parity evidence is absent. |
| AutoMix, Sing, Stem mixer, Stage, Chroma shaders/models/audio files, Hub/Workshop, account/Plus | Chroma 1.3.0 compiled-only/server-backed | Held PwEevee copies not authorized | Not Chroma-equivalent | n/a | Blocked: do not copy Chroma compiled binaries/assets or bypass Plus/server gates; document per ID in JSON. |

## 4. Status rules

- `implemented_unverified_in_spotium`: static source in Spotium matches the Chroma evidence; not runtime-tested.
- `implemented_incomplete_in_spotium`: existing Spotium/PwEevee source is partial or conflicts with Chroma; needs a deliberate merge.
- `implemented_in_vitrine_reusable`: Vitrine has GPL-3.0 source that can be ported; not yet ported unless separately listed in the completion report.
- `implemented_in_pixie_required`: provided by the Pixie engine; required in every Spotium v4 build (default-on pipeline).
- Blocked/unknown statuses follow the labels in §1; none are claimed as implemented.
