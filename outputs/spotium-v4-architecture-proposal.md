# Spotium v4 — Proposed Architecture (Planning Only)

**Date:** 21 December 2026  
**Status:** proposal for discussion. No source, build, configuration, gate, IPA or Git change was made. Nothing here authorizes implementation; the user must approve a later task.  
**Target statement from the user:** complete Chroma 1.3.0 functionality + existing PwEevee functionality + Spotium identity.  
**Companions:** `outputs/spotium-v4-gap-analysis.md`, `outputs/chroma-component-architecture.md`, `outputs/chroma-source-analysis.md`, `outputs/chroma-feature-matrix.md`, `outputs/chroma-reconstruction-roadmap.md`, `outputs/chroma-ui-specification.md`, `outputs/spotium-v4-test-plan.md`.

## 1. Constraints and principles

1. **One tweak, one source build.** Never load Chroma's compiled dylib and Spotium's dylib together; both use `spotifyglass.dylib`. Never use `cyan --overwrite` over a Chroma build.
2. **Project layer rules stay.** `Core <- Settings <- Shared <- Native / Redesigned <- App`; Native and Redesigned never import each other; each look keeps its own copies/keys; registries in `Core` for low-to-high needs (`scripts/check-layers.sh` stays the gate).
3. **Two looks, never both.** Redesigned requires iOS 18+ (`SGRedesignAvailable()`); Liquid Glass is optional and detected at runtime (iOS 26+ uses it, iOS 18 uses system-material fallbacks). Native floor is iOS 16.1. Look is read once at launch; a change needs restart.
4. **No entitlement bypass.** All Chroma Plus (`plusLocked`, account/device/cloud checks, server checks) and Spotify Premium gates (AutoMix) must stay enforced. No plan spoofing, no gate removal, no re-hosting or faking chroma.pw.
5. **Preserve working Spotium/PwEevee behaviour** unless a documented technical reason requires change. Only the ten owner-authorized adapted PwEevee files are in scope; held/excluded modules stay out unless separately cleared and 9.2.8-tested.
6. **Evidence first.** Every private hook must be proven against the 9.2.8 view tree or binary before it is kept; no parity claim from class names.
7. **Licensing first.** Chroma 1.3.0 is compiled-only and PolyForm Strict; Chroma artwork/icons/models/server content may not be copied without written permission. Independent implementation must be clean-room from evidence.
8. **Spotium identity is deliberate.** User-facing product branding (name, primary icon, banner, links where appropriate) is Spotium; preserved Chroma functionality keeps required attribution, third-party credits, internal identifiers and all 41 Chroma icon looks where legally/technically compatible (replacement records apply).

## 2. Current state vs target

| Aspect | Current Spotium (static) | Chroma 1.3.0 (C13 reference) | Proposed v4 |
|---|---|---|---|
| Base lineage | Public 0.22.0-era `spotifyglass` + Spotium/PwEevee additions | Private compiled 1.3.0-beta.4, 1,070 classes | Authorized Chroma 1.3.0 source baseline (or clean-room modules where not available) merged with Spotium additions |
| Spotify target | 9.2.4 | 9.2.8 | **9.2.8** primary; compatibility layer isolates hooks; 9.2.4 not claimed unless tested |
| Looks | Base redesigned/native | Complete 1.3 redesign (themes, Looks, Hub, shaders, etc.) | Preserve both looks and all Chroma 1.3 additions; Spotium settings integrated additively |
| Features | Base Chroma + independent Spotium features; no Plus gates | Full 85-feature inventory | All achievable 85 features via authorized source/preservation or independent implementation; blocked items reported, not faked |
| Extensions | 6 appex in test IPA; own Links, Live Activity, AppGroups | 7 appex; Chroma Links (new), Chroma Live Activity (10 actions), stock LocalFilesShare | One each: merged Links, merged Live Activity/App Intents, AppGroups shim; stock extensions preserved from base |
| Settings | Spotium Mod Settings pages + Partial (335 source files) | Chroma Settings tree + account/Plus | Chroma Settings tree as primary feature home; Spotium-only pages added where they do not conflict; one settings architecture |
| Verification | Test IPA on 9.2.4, harnesses, test results, no device run | Not run by us | Existing gate + static tests + real-device runtime/visual tests; no claim before evidence |

## 3. Proposed modular architecture

```
┌──────────────────────────────────────────────────────────────────────────────┐
│ Spotify 9.2.8 host (com.spotify.client)                                      │
│  Frameworks/spotifyglass.dylib (single build)                                │
│                                                                              │
│  App/            Spotium shell: Mod Settings entry, combined pages, tour     │
│  ├─ ChromaSettings tree (primary)  ├─ Spotium-only pages (additive)          │
│  ├─ Onboarding/Banner/Mod Info     └─ AppIcon picker (branding + Chroma looks)│
│                                                                              │
│  Settings/       shared page framework (SGPage/SGModPage/order pages)        │
│                                                                              │
│  Native/         native look tweaks (gated SGNativeUI)                       │
│  Redesigned/     redesign (gated SGRedesignedUI, iOS 18+; glass on 26+)     │
│   └─ Kit/ shared glass/token/controls; feature pages (Home, Search, Library, │
│      Playlist, Album, Artist, Player, Lyrics, Navbar, NowPlayingBar)         │
│                                                                              │
│  Shared/         behaviour independent of look (no UI-mode gate)             │
│   ├─ Core engines: Lyrics/Karaoke, LyricsSources, LyricsMeanings,           │
│   │  LyricsTranslation, AudioEffects/DSP, SpeedPitch, Haptics, LocalFiles,   │
│   │  LiveActivity, LockScreenLyrics/Artwork, HeadGestures, SleepTimer,       │
│   │  AdBlock/Privacy, WebPlayer (Spotium LAN), Flags                          │
│   ├─ Chroma feature domains: Hub, Looks, Themes, Icons/Fonts, Shaders/Metal, │
│   │  Logo/LogoEffects, Sing/Stems/Stage, AutoMix, Ambient, Recaps/Stats,     │
│   │  Recognition, Games, Account/Plus, Backup, Reports/Updates, WebPlayerLive│
│   └─ Compatibility/ 9.2.8 hook adapters, version guards, environment checks  │
│                                                                              │
│  Core/           prefs keys, flag forcing, glass helpers, runtime registries │
│  Diagnostics/    player state, hang sampler, logs (no user data upload w/o    │
│                  consent; Chroma report flow stays separate)                  │
├──────────────────────────────────────────────────────────────────────────────┤
│ Extensions (source-built, one each)                                          │
│  SpotifyGlassLinks.appex          unified Safari web extension                │
│  SpotifyGlassLiveActivity.appex   unified WidgetKit Live Activity + intents   │
│  SpotifyGlassAppGroups.dylib      App Group shim (host + widget)              │
│  Stock Spotify 9.2.8 appex        WidgetExtension, LocalFilesShareExtension,  │
│                                   Notifications, Intents (preserved)          │
└──────────────────────────────────────────────────────────────────────────────┘
External: chroma.pw (Plus/account/Hub/Looks/ambient/Live/timing/models/fonts), third-party lyrics/translation/recognition services, GitHub updates
```

### 3.1 Module boundaries and ownership

| Module | Proposed owner/layer | Source of truth | Boundaries / notes |
|---|---|---|---|
| Chroma 1.3.0 core UI + features | `Redesigned/`, `Native/`, `Shared/`, `Settings/` under Chroma baseline | Authorized Chroma 1.3.0 source (preferred) or clean-room modules | Primary baseline. Spotium edits in these areas should be minimal and additive. |
| Spotium identity & shell | `App/`, `assets/`, `icons/`, plist overrides | Spotium | Banner, primary icon, Mod Info, docs; replacement records for any changed Chroma component; keep Chroma attribution/credits and 41 looks. |
| Spotium-only additions | `Shared/WebPlayer` (LAN), `Shared/AdBlock`, `Shared/LocalFiles` (browser/edit), `Shared/HeadGestures` (free impl), `Shared/Player/SleepTimer` fade, `Shared/Lyrics/Romanise` + delay, `Shared/LyricsTranslation` saved layer, Spotium `App Shortcuts` | Spotium source | Merge additively into corresponding Chroma domains; rename/disambiguate conflicting identifiers first. |
| Compatibility layer | `Shared/Compatibility` (new, proposed) | Spotium | Version checks, method/selector availability probes, safe fallbacks, unsupported-environment alerts. No hook without 9.2.8 evidence. |
| Chroma Plus/account/privacy | Chroma modules; Spotium `Shared/AdBlock`/`Shared/Privacy` additive | Chroma terms + authorized server | Never weaken or bypass. Spotium adblock/privacy pages remain separate and do not touch Chroma gates. |
| Extensions | `extension/LiveActivity`, `extension/OpenSpotify` (renamed/unified Links), `extension/AppGroups` | Merged source | One appex per bundle ID. Preserve all Chroma actions/gates; add unique Spotium actions. |
| Build pipeline | Existing `scripts/pipeline.sh`, `check-layers.sh`, `verify-foundation.py`, `verify-reconstruction.py` | Spotium | Unchanged validation; future build only after authorization. |

## 4. Feature ownership and integration decisions (proposed)

| Feature group | Feature IDs | Proposed approach | Key decisions / boundaries |
|---|---|---|---|
| Core UI/settings/navigation | CH-MI-01–03, 06–21 | Preserve Chroma 1.3.0 UI/settings as primary; port Spotium-only pages additively | Reconcile Spotium banner/Mod Info naming with Chroma Settings hierarchy; keep Layer rules; resolve `SGLook*` name clash. |
| Themes/Looks/Appearance/icons/fonts | CH-AC-01–17 | Preserve Chroma; apply Spotium branding via replacement records | Keep 41 Chroma icon looks + identifiers and Spotium picker additions; do not import PwEevee fonts/covers/lock styles while held. |
| Audio/DSP/AutoMix | CH-MP-01–08 | One merged DSP engine built from Chroma baseline + Spotium/PwEevee additions | Merge `SGDSP*` classes/keys deliberately; keep Chroma Plus gates; preserve owner-authorized presets/AutoEq/balance; helper dylibs only with authorization; AutoMix stays Spotify Premium-only. |
| Sing/Stems/Stage | CH-MP-09–11 | `REQUIRES_AUTHORIZED_COMPONENT` | No PwEevee/Taurus Sing import; models & device support unverified. |
| Local Files | CH-MP-12 | One implementation: Chroma local library/tags/share + Spotium browser/edit/import | Resolve `SGLocal*` overlap and stock 9.2.8 `LocalFilesShareExtension`; single hook set. |
| Lyrics | CH-LS-01–10 | Chroma lyrics/karaoke/timing baseline; Spotium additions additively (LRC, translation layer, romanization, delay) | Preserve Chroma source order/UI; do not alter alignment data; landscape uses Chroma controller/gate (Spotium free landscape must change gating deliberately). |
| Lock screen/Live Activity/Sleep timer/Shortcuts | CH-LS-06, CH-EI-02/03, CH-MP-13 | One Live Activity appex, one App Intents set, one timer backend | Keep all Chroma views/actions/IDs and Plus gates; add Spotium fade/actions; resolve `SGSleep*`/`SleepTimer`, `Spotium*`/`SG*` intents. |
| Discovery/extras | CH-DA-01–07, CH-MI-04/05, CH-AC-15/16 | Preserve Chroma compiled/server features only with authorization/server access; otherwise report blocked | Do not substitute Spotium/PwEevee stats/Wrapped for Chroma Recaps; do not fake Ambient/Hub/Games rules. |
| Extensions/web | CH-EI-01, CH-EI-04 | Links: merged source appex; Chroma Live and Spotium LAN Web Player are **separate** features | Disambiguate `SGWebPlayer*` names/keys and settings entries; preserve Chroma Live Plus/server behavior; keep Spotium LAN player + Cloudflare optional/default-off. |
| Account/Plus/Privacy/Reports | CH-AS-01–05, CH-EI-05–08, 11 | Preserve Chroma account/Plus/privacy/reports; Spotium AdBlock/Privacy additive | Never bypass; server access needed for account/reports/backup; keep Chroma privacy controls and attribution. |
| Spotium/PwEevee extras | (outside 85) | Keep as additive; held modules stay out | LAN Web Player, AdBlock, Local Files browser/edit, saved translations, romanization/delay, free head gestures, sleep-timer fade, Spotium icons/banner, local backup. |

## 5. Compatibility strategy (Spotify 9.2.8)

1. **Baseline on 9.2.8 first.** A future build needs the authorized Chroma 1.3.0 source/kit built against clean Spotify 9.2.8 (920802985) and the existing gate run honestly.
2. **Hook verification:** For every private class/selector, record evidence from a 9.2.8 view tree or binary (`docs/tweaks.md` rule) before keeping it. Where 9.2.4 Spotium code hooks a selector that changed or disappeared, add an adapter in `Shared/Compatibility` or drop/isolate the addition.
3. **Version guards:** Runtime check of Spotify version/build; show an explicit unsupported-version alert instead of partial breakage (CH-EI-11). Respect Chroma's own compatibility guards.
4. **No shared dylib namespace collisions:** One implementation per class; one appex per bundle ID; one metadata set. Verify with compile/link, plist and metadata diffs.
5. **Entitlement checks:** Chroma Plus/Premium checks remain in their Chroma locations. Spotium additions must not call, replace or short-circuit them. Server features need authorized chroma.pw access; until then they stay blocked.
6. **Resource boundaries:** Chroma icons/fonts/shaders/covers stay in Chroma's resource structure; Spotium branding assets stay separate. No resource name collisions (`SGAppIcon*` vs `icons/` pipeline).
7. **Architecture:** arm64 thin binaries (all current artifacts are arm64); iOS floors: app 16.1, Links 16.0, Live Activity 17.0, redesign 26.0.
8. **Swift/ObjC boundaries:** keep existing Swift files (Live Activity widget, AppShortcuts) compiled in one extension/host pipeline; avoid mixing two bridging headers into one target.

## 6. Lifecycle, resources, localization, errors, logging

- **Extension lifecycle:** source-built appexes via existing `scripts/build-extension.sh`/`build-safari-extension.sh` and `merge-appintents.py`; one AppGroups helper loaded by host and WidgetExtension; installation checks via `check-safari-ipa.py` and metadata/plist lint. Runtime extension behavior must be tested on device.
- **Helper processes:** none on iOS. AutoMix helper dylibs are in-process; they stay only if authorized and 9.2.8-compatible.
- **Resource management:** use existing asset bundling approach; icons through `scripts/app-icons.py` need a Chroma-aware merge strategy so the 41 Chroma looks are not dropped and Spotium icons are added with replacement records. Shaders/fonts/models/server content remain Chroma-managed (authorized access only).
- **Localization:** Chroma ships ten app languages in compiled resources; Spotium additions need localization entries consistent with the chosen language mechanism. Do not hard-code English only in merged modules. Exact Chroma language storage is unresolved (U-17/U-20).
- **Error handling:** user-visible errors for missing model, offline, Plus required, server failure, missing preset/file, unsupported version/environment. Preserve Chroma copy where it exists; new Spotium-only features keep Spotium copy.
- **Logging/diagnostics:** `[spotifyglass]` log lines via `Core/SGLog`; Chroma's own diagnostics/PRIVACY/report flows must not be conflated with Spotium diagnostics. No automatic upload without consent; problem reports only through Chroma's explicit flow.

## 7. Preserving PwEevee functionality

| PwEevee-derived/Spotium feature | Preserve how | Conflict to settle |
|---|---|---|
| Audio presets, AutoEq, balance (5 adapted files) | Merge into Chroma DSP engine additively; keep MIT AutoEq attribution and runtime download | `SGDSP*` classes and Plus gate |
| Translation layer / saved translations (5 adapted files) | Additive layer beside Chroma community/Gemini translation; mark on-device placeholder as unavailable | translation UI/provider ownership; no on-device claim |
| Imported LRC | Additive provider/hold-flow inside Chroma sources sheet; keep Spotium LRC behavior | import row Plus lock unresolved (U-19) |
| Romanization + manual lyric delay | Additive lyric options/settings; apply to Chroma karaoke, lock screen, Live Activity, landscape | lyric look/settings layout; delay alignment |
| Free head gestures | Merge with Chroma Plus-gated head gesture system into one CoreMotion hook set and one settings surface | **gating decision required** (free vs Plus) |
| Sleep-timer fade + Spotium timer backend | One timer state/backend; add fade; keep Chroma Live Activity timer/controls | **gating decision** and intent merging |
| Shortcuts actions (Spotium names) | One App Intents metadata set preserving Chroma SG* actions + unique Spotium actions | duplicate actions/sleep timer |
| Open in Spotify Safari routing | Merge into one Links appex preserving Chroma link handling and Spotium branding/fallback | bundle ID/principal class; one appex |
| LAN Web Player + Cloudflare Quick Tunnel | Separate feature beside Chroma Live; rename/disambiguate `SGWebPlayer*` | same prefix; settings entries; no audio leaves phone in either design |
| AdBlock/Privacy pages | Additive settings pages; no touch to Chroma gates | duplicate privacy pages/keys |
| Local Files browser/edit | Merge into one Local Files implementation with Chroma tags/library/share | `SGLocal*` overlap, hook duplication |
| Onboarding/branding/banner/icon picker/73 icons | Spotium identity layer over preserved Chroma features; keep 41 Chroma looks | branding audit, icon IDs, `SGPrimaryIconLook` |
| Free landscape player | Merge source into Chroma landscape controller | class name clash + Plus gate |
| PwEevee-main held modules (Sing, AutoMix, fonts, animated artwork, lock styles, visualizer, stats/Wrapped, concerts, Lossless/Downloads, etc.) | **Do not import** unless separately approved, licence-cleared and 9.2.8-tested | licensing, overlap, external services |

## 8. Implementation sequence (boundaries; details in roadmap)

0. Research/screenshot close-out (current).
1. Authorization, inputs, baseline on Spotify 9.2.8, design lock.
2. Chroma 1.3.0 core interface/settings parity.
3. Lyrics/singing aids/timing.
4. Audio/playback/singing.
5. Discovery/extras/extensions.
6. Account/Plus/privacy.
7. Spotium/PwEevee additive integration in one group at a time in source.
8. Gate + runtime + screenshot verification + release only on explicit user request.

**Stop conditions:** missing authorized material, request to weaken a gate, missing server access, unsigned/unverifiable build, branding/gate failure that cannot be fixed legitimately, any need to alter reference artifacts or Git history.

## 9. Risks and open decisions for the user

1. **Authorization:** is the authorized Chroma 1.3.0 source/kit/permission obtainable? Without it most features stay blocked.
2. **Gating decisions for merged Spotium features:** head gestures (Chroma Plus vs Spotium free), landscape (Chroma Plus vs Spotium free), sleep timer Plus scope. These cannot be silently changed; decide explicitly.
3. **Spotify target:** treat 9.2.8 as primary? Support 9.2.4 too? Public 1.2.0 and Spotium are 9.2.4; C13 is 9.2.8.
4. **Server relationship:** any agreement to use chroma.pw endpoints/entitlements? Otherwise server features remain blocked.
5. **Branding vs Chroma attribution:** how much Chroma naming stays in user-facing copy; which attribution/credits remain. Plan keeps attribution and internal IDs.
6. **Scope of PwEevee additions:** keep all Spotium additions or reduce to those that do not conflict? Proposal keeps all existing working functionality additively.
7. **Held modules:** any exception for PwEevee modules requires licence clearance and 9.2.8 testing.

---

## 10. Phase 3 visual evidence addendum — UI composition and ownership implications (21 December 2026)

Evidence: 44 Desktop visual files (`CH-VR-001..044`; 31 official clips, 13 unconfirmed stills), reconciled in `docs/research/chroma/chroma-ui-evidence-analysis.md`, `outputs/chroma-ui-specification.md` §9 and `outputs/chroma-evidence-register.json`. This section refines module responsibilities and boundaries only. **No implementation is authorized, no status in `spotium-v4-gap-analysis.md` changes, and no screen is real-device verified.**

### 10.1 Screen composition mapped to owning modules

| Observed UI area / screens | Composition from visual evidence | Proposed owner (existing layer rules: `Core <- Settings <- Shared <- Native / Redesigned <- App`) | Key state / notes |
|---|---|---|---|
| App shell, tab bar, mini player (`CH-SCR-006`, `007`) | Glass capsule tab bar over content; compact mini player; Tab bar editor with live preview, `Icons and names`/`Icons only`, Separate last tab, Fade under the tab bar, Apple-style icons, Music app style, Artist under title, Tabs list (Playlists, Home, Your Library, Search, Create), Add a tab, Use Spotify's tabs | Existing tab-bar/mini-player module preserved; edit page in Chroma Settings layer; shared `TabBarConfiguration` model | Tab list/order, icon style, mini-player options, fade/glass flags; persistence/defaults not established |
| Settings scaffold (`CH-SCR-025` root unobserved; `029`, `041`, `048`, `065`, `056`, `007`) | Black page, dark rounded grouped cards, uppercase section headers, row title/subtitle/chevron, switches/sliders/chips, bottom restart banner on Appearance | Chroma Settings tree (primary feature home) as already proposed; reusable `SettingsCard`/row/view components inside the settings layer; Spotium-only pages additive | No new global settings framework; reuse existing `SGModPage`/settings infrastructure and layer rules |
| Appearance (`CH-SCR-029`) + app icon picker (`034`) + inline font picker (`035`) | Song/theme preview card; `Chroma` / `Spotify-like` look cards; six accent swatches + Automatic; TOP EDGE Blur/Solid/Off; APP ICON row (`All icons 35`); FONT cards (San Francisco, New York, SF Mono, SF Rounded, More fonts); LIQUID GLASS (Glass/Tint Regular/None, Glass reacts to touch); restart banner | Appearance settings module; shared `AppearancePreferences`/theme model; icon catalog + asset manager; font manager; glass material adapter | Look, accent + automatic, top edge, icon id, font id, glass/tint/reacts-to-touch, pending-restart flag. Icon catalog count discrepancy U-08; no light/theme page reference. |
| Audio effects (`CH-SCR-041`), files (`042`), EQ, presets (`043`, `080`), headphones/AutoEq (`044`) | Master Effects switch; Presets (Custom); Headphones; Preset per output (Off); Output control (Post gain, Limiter threshold/release); cards Multiband compander, Bass boost, Equalizer, Graphic EQ (15 bands, ±12 dB, 25 Hz–16 kHz, presets Flat/Bass/Loudness/Treble/Vocal), Convolver (IR, Optimization Original/Trimmed/Minimum phase, ViPER DDC, Liveprog), Reverb, Crossfeed; preset Browse/My presets, Search presets, Chroma (`See all 23`), Community (Popular/New/Favourites, hearts); preset detail parameter rows + Apply/Applied + Remove from Library; headphone search/variants with measurement credit | Preserve existing Spotium/PwEevee audio DSP engine and settings keys; add Chroma-compatible UI cards/adapters only; `AudioEffectsPreferences` view model; EQ curve component; preset/headphone catalogue store protocols (server-backed content remains blocked) | Master enable, selected preset, applied preset id, per-output state (unknown), output gain/limiter values, 15 band gains, IR/DDC selection, preset library membership. **Do not fork or rewrite working DSP**; no audio/runtime validation from visuals. |
| Player, lyrics, landscape (`CH-SCR-016`, `019`, `023`, `046` inferred) | Cover/title/artist, progress/times, transport, add/queue/devices, lyric lines with active highlight + blurred context, translate/wand, vertical Sing fader (inferred), circular glass overlay (`speed-pitch.webp`), landscape split view with auto-hidden controls | Existing player + lyrics pipeline preserved; `PlayerPresentationModel`/`LyricsRenderState`; karaoke/blur/glass custom renderers stay inside their current rendering modules | Playback/lyrics/translation/pronunciation state; control visibility in landscape; font/accent/glass inputs. Speed/pitch controls not observed (U-28); Sing fader unlabelled. |
| Album and artist pages (`CH-SCR-011`, `012`) | Full-bleed header with cover/logo/cycling photos, Play pill, shuffle/add, track rows, song count, mini player, cover-derived page tint; CD/motion/animated covers; artist monthly listeners, You liked, Popular with counts, Show more, Popular Releases | Existing redesigned page controllers; shared header/scroll-collapse component; page-colour follower; artwork animation hooks; logo/photo-source data | Page tint source, header collapse state, cover animation state, artist photo sequence, logo/cover sources; editor controls not shown |
| Lock screen / Live Activity (`CH-SCR-024`, `078`) | Lyric lines over blurred cover; media panel with waveform/star/transport/AirPlay/times; lower Queue pill + timer icon panel in an unconfirmed still | Existing Spotium Live Activity extension preserved and merged into one extension (as already required); lyric lock-screen renderer; timer service; **single sleep timer** | Lock style, lyric lines, queue rows, timer state, Plus gates. U-29 panel identity unresolved; no Dynamic Island visual; extension conflict remains. |
| Spatial voice (`CH-SCR-079`) | Orbit/head preview + caption; Spatial voice switch; Distance (m), Room (%), Back in front After (s), Instruments width (%); explanatory copy | New settings view in Sing/Stage area (parent pending U-27); `SpatialVoiceSettings` model; custom preview component; audio/CoreMotion integration via existing head-tracking/audio modules | Enable + four numeric parameters, preview state. Relation to Stage, gate and audio implementation unknown; do not assume it is Stage or merge screens. |
| App language (`CH-SCR-065`), Listening stats (`CH-SCR-056`), Vibrations (`048`) | Automatic + ten languages each "100% translated · Machine translated", Help translate; stats period chips, date range arrows, totals, comparison, bar chart, top lists, cover-coloured tint; vibration rings preview, Button taps switch, Strength 100% | Existing localization resources + `AppLanguageModel`; local stats model + chart component; existing haptics/head-gesture module or new vibration settings adapter | Selected language/restart unknown; stats entry/import unknown; vibration strength/button taps observed, Music Haptics/Follows/Tab bar taps unobserved |
| Hub/Workshop, Themes, Looks, shaders, Live, Shortcuts, gestures, Local Files, backup, compatibility alerts | Not present in any usable visual reference | Keep existing proposed owners; no new architecture inferred from absence | Must wait for screenshots/source; do not invent UI |

### 10.2 Reusable component boundaries

- **Presentation components (reuse across pages):** `SettingsCard`/row, toggle/slider/chip controls, preview card, accent swatches, font cards, icon grid, glass option controls, effect card, preset card/detail rows, searchable headphone list, section header, parameter slider, playback transport controls.
- **Custom-rendered components (isolated behind interfaces):** EQ curve editor (15 band points, tooltip), Spatial orbit preview, vibration ring preview, lyric karaoke/blur/shaders, page colour follower/header collapse, animated covers, glass overlays/materials, stats bar chart. These require expected appearance/behaviour specifications from §9 of the UI spec; exact rendering technology must preserve existing Chroma/Spotium implementations and iOS 26 material APIs where applicable.
- **Services/providers (not UI):** audio effects engine (existing), font registry, icon catalog/assets, headphone/AutoEq catalogue, preset catalogue/library, listening-stats aggregation, localization resources, Live Activity/timer service, CoreMotion/head tracking, spatial preview model. Server-backed catalogues remain unavailable until P-6; UI should expose a loading/blocked state without faking data.

### 10.3 State and settings model requirements (not schemas)

- **Appearance config:** look, accent colour + automatic flag, top-edge style, icon, font, glass regular/none, tint regular/none, reacts-to-touch, and a restart-required marker. A single effective appearance object should feed preview cards, player, tab bar, settings and page rendering; avoid per-screen copies. Keys/defaults and light-theme/themes model remain unconfirmed.
- **Audio config:** effects enabled, preset/preset library state, per-output selection (unverified), output gain/limiter values, EQ bands + selected preset, IR/DDC/Liveprog selection, headphone selection. UI state binds to the existing audio engine/model rather than a parallel DSP path.
- **Navigation/config:** tab list/order, icon mode, mini-player options, separate-last-tab/fade/apple-icons flags; restart behavior where applicable.
- **Spatial voice:** enable + four numeric parameters, preview animation driven by values; head tracking/AirPods availability state must surface honestly (no promise when unavailable).
- **Stats/language/haptics:** selected period/date range + aggregated data; selected language/automatic + translation status; button strength/switch. All localizable, testable view models.

### 10.4 Integration points and compatibility constraints

- **Two looks / restart:** Appearance's restart banner (`1 change needs a restart`) and `Chroma`/`Spotify-like` preview cards reinforce the existing rule that the look is read at launch. Do not hot-swap looks or bypass the restart.
- **Existing extensions:** Live Activity, Links and App Intents conflicts listed in `chroma-feature-matrix.md` stand. Visual evidence of one lock-screen lyric style does not settle Dynamic Island views, queue/timer panel identity (U-29), Plus gates or extension ownership; keep one merged extension and one sleep timer.
- **Preserve working Spotium/PwEevee:** reuse working audio effects, lyrics/translation, head gestures, landscape, Web Player, icon/settings and Live Activity code. Chroma visual requirements are additive around these; no parallel players, lyric engines, haptics pipelines or tab bars.
- **Server and gates:** visual references show no Plus/free gates and no account/Hub content; all account/Plus/server contracts remain blocked (U-09, U-11) and must never be spoofed. New UI should model lock/loading/error states once real copy/gates are known.
- **Asset licensing:** Chroma artwork, fonts, icon assets, logos and compiled code are not supplied for reuse by these references. `All icons 35` vs 41 compiled alternates (U-08) is a verification question, not permission to copy artwork.

### 10.5 Platform, iPhone/iPad, accessibility, localization

- **iPhone portrait** is the only fully evidenced form factor. **Landscape** is evidenced only for player/lyrics split view + auto-hiding controls. **iPad / iPhone Duo / Dynamic Island** have no visual references; keep them in the hierarchy as inferred and do not assume layouts from iPhone clips.
- **Accessibility requirements (to verify on device; not evidenced by clips):** VoiceOver labels/traits/order, Dynamic Type on settings/stats/lists, contrast on cover-tinted/glass surfaces, 44×44 pt targets, Reduce Motion for animated covers/rings/glass/auto-hide, Reduce Transparency fallback, adjustable sliders, named colour swatches, non-haptic equivalents.
- **Localization:** ten languages + Automatic are visible with "100% translated · Machine translated" status labels; strings in visual references are English. RTL lyric layout, translation/pronunciation and locale-aware dates/durations/percentages are required; actual translations and restart-on-language-change are unverified.

### 10.6 What this addendum does not decide

Implementation sequencing, authorization, server access, gate scope, icon payload handling, canonical 1.3.0 build (U-26), local still provenance (U-25), Spatial voice vs Stage ownership (U-27), speed/pitch UI (U-28), Live Activity panel (U-29) and real-device UI measurements remain open. The existing reconstruction gate stays BLOCKED (exit 5) and unchanged.

---

## 11. Phase 4 IPA forensics addendum — extracted component architecture (21 December 2026)

Evidence: five Desktop IPAs extracted and catalogued read-only (`outputs/ipa-forensics/`, S25; report `docs/research/chroma/chroma-ipa-forensics.md`; 16 component records `CH-IPC-001..016`). This section refines module responsibilities and architectural boundaries only. **No implementation is authorized, no feature status changes, and runtime behavior is unverified.**

| Finding from extracted payload | Architecture implication for Spotium v4 |
|---|---|
| Chroma 1.3.0 payload is byte-identical to C13 in Desktop standard/no-duo/only-duo; the changes are confined to the host app's modified `Spotify` executable plus main dylib, 3 helpers, 2 Chroma appex, 206 icon PNGs and 5 modified stock files. No standalone filter plist exists. | Keep one merged source build `spotifyglass.dylib` and one host weak-load wiring strategy; no second Chroma dylib loaded beside Spotium's. Do not invent a filter-plist dependency. Use the C13-matching payload as the static reference for component boundaries. |
| Host weak-loads `@rpath/spotifyglass.dylib` and `@rpath/SpotifyGlassAppGroups.dylib`; modified `WidgetExtension` weak-loads AppGroups. | Preserve direct `@rpath` wiring and one shared AppGroups helper; verify load commands in any future build; do not add duplicate AppGroups implementation. |
| AutoMix is split into in-process helpers `SpotifyGlassAutoMix.dylib` and `SpotifyGlassAutoMix26.dylib` (minOS 26.0; weak private `_SonicKit_MusicKit` / `_SonicKit_MusicKit_Packages`; string-referenced by main dylib, not `LC_LOAD_DYLIB`). | If AutoMix is pursued, treat helpers as in-process private-framework adapters, not separate processes or standalone features. Keep Premium gate; require authorization and 9.2.8/private-framework compatibility evidence; runtime dlopen is inferred only. |
| Chroma Links appex is MV3 v1.0 with `SGLinksHandler`, `content.js` at `document_start`, documented Spotify hosts and 5 icons; TaurusOpenSpotify in 9tmvx3 is a different v2.0.0 predecessor. | One merged Links appex (already required) should preserve Chroma routing/content-script semantics and bundle resources; do not treat TaurusOpen as C13 implementation. |
| Chroma Live Activity appex is 492,048 B, minOS 17.0, 16 exports incl. `SGShortcutsBridge`, control strings for like/sing/sleepTimer, and modified host App Intents metadata. | One unified Live Activity/App Intents set remains the target. Preserve Chroma actions/controls and Plus gates; add Spotium actions additively; runtime extension lifecycle still requires device verification. |
| Alternate icons are 41 declarations plus 206 bundle PNGs (164 root `SGAppIcon*` frames + 42 `SGAppIconPreviews` PNGs); main dylib embeds two 1260×306 WebP banners in `__TEXT,__const`. | Icon/resource merging must account for Chroma's bundle-root frame layout and preview folder, and PwEevee-style rebranding is baked into compiled constants rather than an external asset. Keep Spotium branding assets separate with replacement records; do not copy Chroma artwork without permission. |
| `9tmvx3` is legacy Taurus 0.60.6 on Spotify 9.1.90: ElleKit/`CydiaSubstrate`, `SpotifyAudioProbe.dylib` (SAP/Taurus native Downloads), legacy AppGroups/Live Activity, `TaurusOpenSpotify`, 8 icon alternates. | Do not use as 1.3.0 parity input. Downloads/AudioProbe is a PwEevee/Taurus-only legacy capability outside the 85-feature parity set; its jailbreak-style loader dependency is absent from C13 and must not be added to Chroma parity scope. |
| Chroma 1.3.0 IPA is built on Spotify 9.2.8, which carries stock `LocalFilesShareExtension.appex` and shorter 7-extension layout than 9.2.4/C12 (5 appex). | Build/test target remains 9.2.8; preserve stock 9.2.8 extensions and do not attribute `LocalFilesShareExtension` to Chroma. One merged source extension per Chroma/Spotium bundle ID remains required. |
| PwEevee Desktop IPA differs from C13 only in main-dylib branding (two embedded WebP banners, 19 `__text` bytes, 8 header bytes, signature 92,080 B smaller, same LC_UUID/classes/symbols). | No separate PwEevee feature architecture exists in the Desktop variant; do not infer feature deltas from the filename. Branding changes in compiled constants require source-level planning, not binary patching. |

**Boundaries unchanged:** existing layer rules, one-source-build rule, no entitlement bypass, authorization/licence requirements, one appex per bundle ID, and the existing reconstruction gate remain in force. U-26 is partially resolved (payload identity); authority, release status, 9tmvx3/PwEevee provenance, server access, models, runtime verification and screenshots remain open (U-01/U-02/U-04/U-25/U-30).

## 12. Phase 5 addendum — Pixie required integration and unified architecture (21 December 2026)

**Status:** Pixie 1.5 is integrated at source level and built into the Spotium tweak; runtime/device
behaviour is not tested. Details: `docs/research/pixie/pixie-integration-architecture.md`,
`docs/research/pixie/spotify-compatibility-matrix.md`, `outputs/phase5-component-inventory.md`.

- **One download engine, required:** vendored `vendor/vitrine-pixie/` (Pixie 1.5, GPL-3.0) is
  compiled by `build_vitrine_9190.py` into `SpotifyAudioProbe.dylib`; `scripts/pipeline.sh` applies
  and verifies it by default (`--no-pixie` / `PIXIE=0` only for incomplete diagnostic builds).
  Spotium adds host bridges only; no second download engine, no separate app.
- **Settings and state are shared:** `App/ModSettings.x` adds a Pixie Download Manager row whose
  page is the engine's own `SAPCreateDownloadsSettings()` controller (Offline Backup, Export,
  Lyrics, Troubleshooting, About); the row value reads `SGPixieLoaded()`.
- **Entry points:** player context-menu Download row under both looks (`Native/Player/PlayerDownload.x`);
  artist page context-menu "Download artist…" row presenting Pixie's artist picker
  (`Shared/Pixie/PixieArtistMenu.x`); existing Spotium album/playlist/track UI continues to drive
  Spotify's native offline service, which Pixie's engine patches.
- **Network layer:** `Shared/AdBlock/AdNetwork.x` installs for Pixie even when Hide ads is off;
  rewrites `nebula/v1/configuration/attributes` via `SAPRewriteOfflineAccountAttributes`, forces
  `core-offline.offline_playable_cache` when `SAPOfflineBackupPatched()`, strips validators on those
  paths and replays cached rewritten bodies on 304. Ad-blocking logic is unchanged.
- **Offline lyrics:** `Shared/Pixie/OfflineLyrics.x` + `OfflineLyricsStore.swift` (Swift/SQLite3,
  `spotium_lyrics_projection_v1`) and `KaraokeSource.x` fallback; Spotium lyrics source cache gains
  `SGLyricsNoteTrackNames` and `SGLyricsForgetTrack`.
- **Compatibility layer:** version-specific executable patching stays in the engine
  (`targets/`, profiles, `patch_*.py`); Spotium host code checks paths/capability flags, not build
  numbers. 9.1.90 uses the checked-in profile; 9.2.4 is discovered at build time (`d7a6a3ae…`);
  9.2.8 exits 3 and gets generic code-shape patches (export/profile diagnostics off). No 9.2.8
  Spotium runtime claim is made.
- **GPL-3.0 / licence conflict:** Pixie and adapted host files are GPL-3.0 while Spotium's tracked
  root LICENSE is PolyForm Strict 1.0.0 (untracked COMMERCIAL-USE.md says GPL-3.0). Not resolved
  here; see `outputs/licensing-redistribution-review.md`.
