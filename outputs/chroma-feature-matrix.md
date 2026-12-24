# Chroma 1.3.0 vs Spotium / PwEevee — Feature Compatibility Matrix

**Date:** 21 December 2026
**Scope:** Chroma 1.3.0 (compiled reference C13, main dylib 1.3.0-beta.4, Spotify 9.2.8) compared with the current Spotium workspace source (`tweak/Sources`, 335 files; test IPA `outputs/Spotium-v4-test.ipa` = 142 named classes, 73 icons, 6 appex, Spotify 9.2.4) and the sibling PwEevee-main 3.6.2 tree (530 source files, Spotify 9.2.4).
**Nature:** **Static evidence only. No runtime comparison exists.** The Spotium test IPA is not a Chroma 1.3.0 build. "Shared" or "Partial" here means "comparable code/copy was found in the sources", not verified parity. Class, file or preference names alone never count as implemented.

**Inventory:** Rows cover all 85 feature IDs from `outputs/chroma-feature-inventory.json` (same IDs in every file). Feature names and research status are taken from the inventory.

## 1. Matrix status definitions

| Status | Meaning in this matrix |
|---|---|
| `EXISTS_IN_CHROMA` | Feature is identified in Chroma 1.3.0 and no equivalent was found in current Spotium; it is Chroma-only and would need independent reconstruction or the Chroma source/kit. (Some PwEevee-main modules exist but are held/excluded; see §4.) |
| `EXISTS_IN_SPOTIUM` | Feature exists in Spotium/PwEevee but not in Chroma. Used in the Spotium/PwEevee-only table in §3 (no such rows exist among the 85 Chroma inventory IDs, because every inventory ID is a Chroma feature). |
| `SHARED` | Comparable feature was found in both Chroma and Spotium (static evidence; likely common 0.22.0 lineage). Runtime parity is not verified. |
| `MISSING_IN_SPOTIUM` | Chroma feature that is required for parity and is absent from current Spotium (used where a related PwEevee module exists but is held/excluded, or the feature is a post-0.22.0 addition in a shared area). |
| `PARTIAL` | Some part of the Chroma feature exists in Spotium, but key parts (1.2/1.3 additions, Plus/server side, settings) are missing or diverged. |
| `CONFLICT` | Both sides have overlapping implementations/identifiers (class, bundle ID, executable, keys, hooks) or incompatible assumptions; they need a deliberate source-level resolution and cannot simply coexist. |
| `UNKNOWN` | Spotium/PwEevee state could not be established from available evidence; verify in source, screenshots or runtime. |

**Counts across the 85 inventory IDs:** `EXISTS_IN_CHROMA = 34 · SHARED = 6 · PARTIAL = 22 · MISSING_IN_SPOTIUM = 4 · CONFLICT = 12 · UNKNOWN = 7 · EXISTS_IN_SPOTIUM = 0`

**Key limits:** (1) Chroma 1.3.0 is compiled-only; most Chroma-only features cannot be reconstructed from the supplied 1.2.0 kit (5 of 54 kit members match C13; see `chroma-1.3.0-vs-1.2.0.md`). (2) Spotium additions target Spotify 9.2.4 and are unverified on 9.2.8. (3) No Chroma Plus gate may be weakened, removed or bypassed, and no server check may be spoofed. (4) No runtime feature-parity claim is made anywhere in this file.

## 2. Primary feature matrix (all 85 Chroma inventory IDs)

| ID | Feature (Chroma 1.3.0) | Chroma 1.3.0 evidence / scope | Spotium / PwEevee static evidence | Status | Compatibility note / decision |
|---|---|---|---|---|---|
| CH-AC-01 | Themes (light theme and page colour themes) | DOCUMENTED · Medium · 1.3.0-beta.4 | No Themes page in Spotium; PwEevee-main lock/style files held and not Chroma themes. | `EXISTS_IN_CHROMA` | Chroma 1.3; applying themes Plus; editing scope unresolved (U-09). |
| CH-AC-02 | Accent colour | OBSERVED · High · 1.2.0, 1.3.0-beta.4 | Accent-colour support exists in the shared 0.22.0 lineage. | `SHARED` | Static only; keys/page layout may differ. |
| CH-AC-03 | AMOLED and true black | DOCUMENTED · High · 1.2.0, 1.3.0-beta.4 | AMOLED/true-black option in shared 0.22.0 lineage. | `SHARED` | Static only. |
| CH-AC-04 | Liquid Glass appearance controls | OBSERVED · Medium · 1.2.0, 1.3.0-beta.4 | Liquid Glass controls in 0.22.0 lineage; 1.3 Liquid Glass changes not verified. | `PARTIAL` | Preserve Chroma controls. |
| CH-AC-05 | App-wide font | OBSERVED · High · 1.2.0, 1.3.0-beta.4 | PwEevee-main `Shared/Fonts/*` held (not imported); Spotium has no app-wide font system. | `EXISTS_IN_CHROMA` | Preserve Chroma fonts/Workshop fonts; do not import PwEevee fonts. |
| CH-AC-06 | Alternate app icons | OBSERVED · High · 1.2.0, 1.3.0-beta.4 | Spotium `icons/` picker with 73 icons + `SGAppIconPage` + cyan primary icon; C13 has 41 icon entries/206 PNGs; the kit's 42 packaged icon blobs match 0/42 of the kit's declared hashes (protected payload, no decoder in kit) and its icon blobs do not match C13. | `CONFLICT` | Keep Chroma 41-look system/identifiers; apply Spotium branding through replacement records; add picker icons without dropping looks. |
| CH-AC-07 | Player background and cover presentation | OBSERVED · High · 1.2.0, 1.3.0-beta.4 | Player background/cover presentation in 0.22.0 lineage; 1.2 single sheet/full-screen cover not verified. | `PARTIAL` | Preserve Chroma player. |
| CH-AC-08 | Animated covers and artwork | OBSERVED · High · 1.2.0, 1.3.0-beta.4 | Current Spotium has no animated-cover system; PwEevee-main `Shared/AnimatedArtwork/*` held. | `EXISTS_IN_CHROMA` | Preserve Chroma covers; hold PwEevee artwork files. |
| CH-AC-09 | Your own covers, clips and sharing | DOCUMENTED · Medium · 1.2.0, 1.3.0-beta.4 | No cover/clip sharing in Spotium; server-backed. | `EXISTS_IN_CHROMA` | Needs Chroma server contract/permission. |
| CH-AC-10 | Artist and album logos, logo editor, logo effects | OBSERVED · Medium · 1.2.0, 1.3.0-beta.4 | No logo editor/logo effects in Spotium; PwEevee has no equivalent. | `EXISTS_IN_CHROMA` | Chroma 1.2 logos + 1.3 logo effects/server compile; Plus for sharing/effects (hooks partly unresolved). |
| CH-AC-11 | Looks | DOCUMENTED · Medium · 1.3.0-beta.4 | No Chroma Looks in Spotium; Spotium onboarding `SGLookCard` uses the `SGLook*` prefix. | `EXISTS_IN_CHROMA` | Rename/namespace Spotium onboarding card; preserve Chroma Looks and server state. |
| CH-AC-12 | Lock-screen styles | OBSERVED · Medium · 1.2.0, 1.3.0-beta.4 | PwEevee-main `Shared/LockScreenStyle.m`/lock screen files held, not in Spotium. | `EXISTS_IN_CHROMA` | Preserve Chroma Plus lock styles; hold PwEevee lock-style files. |
| CH-AC-13 | Lyrics looks, text styles and lyric shaders | OBSERVED · High · 1.2.0, 1.3.0-beta.4 | Shared lyrics-look base in Spotium source; PwEevee-main LyricsLook files held; no shader stores in Spotium. | `PARTIAL` | Preserve Chroma lyric looks/shaders; integrate Spotium translation/romanization/delay additively. |
| CH-AC-14 | Player shaders, Visualizer and HDR | OBSERVED · Medium · 1.2.0, 1.3.0-beta.4 | No shader/visualizer files in Spotium; PwEevee-main `PlayerVisualiser.m`/`SGRSpectrum` held. | `EXISTS_IN_CHROMA` | Preserve Chroma shader stores/HDR; do not substitute PwEevee visualizer. |
| CH-AC-15 | Tab-bar shaders and HDR | DOCUMENTED · Medium · 1.2.0, 1.3.0-beta.4 | No tab-bar shader store in Spotium. | `EXISTS_IN_CHROMA` | Chroma Plus; HDR added in 1.3. |
| CH-AC-16 | Shader authoring and on-device debugging | DOCUMENTED · Medium · 1.2.0, 1.3.0-beta.4 | No shader editor/on-device debugging in Spotium. | `EXISTS_IN_CHROMA` | Keep Chroma; server compile contract needed. |
| CH-AC-17 | Small appearance and interface options | OBSERVED · Medium · 1.2.0, 1.3.0-beta.4 | Several small options exist in shared lineage; 0.50–1.3 list not compared one by one. | `PARTIAL` | Diff after source merge. |
| CH-AS-01 | Chroma account and sign-in | DOCUMENTED · High · 1.2.0, 1.3.0-beta.4 | Spotium has no Chroma account system. | `EXISTS_IN_CHROMA` | Chroma-only; preserve auth/retention; no bypass. |
| CH-AS-02 | Chroma Plus membership and pass | DOCUMENTED · High · 1.2.0, 1.3.0-beta.4 | Spotium has 0 Chroma Plus gates; no Plus account/entitlement layer. | `EXISTS_IN_CHROMA` | Preserve all Chroma Plus gates/account/attribution; never disable/bypass remote checks. |
| CH-AS-03 | Account management, devices and data rights | DOCUMENTED · Medium · 1.2.0, 1.3.0-beta.4 | No account/device management in Spotium. | `EXISTS_IN_CHROMA` | Chroma-only. |
| CH-AS-04 | Support and donations | DOCUMENTED · Medium · 1.2.0, 1.3.0-beta.4 | Spotium has its own about/banner/contributors UI, no Chroma donate sheet. | `EXISTS_IN_CHROMA` | Chroma-only; keep Chroma attribution and add Spotium branding deliberately. |
| CH-AS-05 | Privacy and usage controls | DOCUMENTED · High · 1.2.0, 1.3.0-beta.4 | Spotium has `Shared/Privacy/*` and `Shared/AdBlock/*` pages; Chroma telemetry/crash-report controls and Privacy & tips page not present. | `PARTIAL` | Integrate Spotium adblock/privacy as additive; preserve Chroma privacy/usage controls. |
| CH-DA-01 | Music Recognition (Shazam) | DOCUMENTED · Medium · 1.3.0-beta.4 | None in Spotium or PwEevee-main. | `EXISTS_IN_CHROMA` | Preserve Chroma Shazam recognition; ShazamKit/service terms; Plus. |
| CH-DA-02 | Ambient sounds | DOCUMENTED · Medium · 1.2.0, 1.3.0-beta.4 | None in Spotium or PwEevee-main. | `EXISTS_IN_CHROMA` | Preserve Chroma Ambient; needs server/asset permission; Plus. |
| CH-DA-03 | Recaps | DOCUMENTED · Medium · 1.2.0, 1.3.0-beta.4 | No Recaps in Spotium; PwEevee-main `ListeningStats`/`StatsFM`/`HomeWrapped` held (external services). | `EXISTS_IN_CHROMA` | Preserve Chroma Recaps; hold PwEevee stats products. |
| CH-DA-04 | Listening stats | OBSERVED · High · 1.2.0, 1.3.0-beta.4 | Prior lock plan notes ListeningStats is user-stated as existing/preserved but was not found in this tree; PwEevee stats module held. | `UNKNOWN` | Confirm location/state; preserve Chroma Listening stats. |
| CH-DA-05 | Playlist games | DOCUMENTED · Medium · 1.3.0-beta.4 | None in Spotium or PwEevee-main. | `EXISTS_IN_CHROMA` | Preserve Chroma games; With Music depends on Sing/Plus. |
| CH-DA-06 | Podcasts and audiobooks | DOCUMENTED · High · 1.2.0, 1.3.0-beta.4 | 0.22.0-era base has no redesign podcast/episode pages; 1.2.0 additions not ported. | `MISSING_IN_SPOTIUM` | Add after base merge. |
| CH-DA-07 | AI content marker | INFERRED · Medium · 1.2.0, 1.3.0-beta.4 | No AI content marking in Spotium. | `EXISTS_IN_CHROMA` | INFERRED; confirm with screenshots. |
| CH-EI-01 | Open in Chroma Safari web extension | DOCUMENTED · High · 1.3.0-beta.4 | Spotium source-built `SpotifyGlassLinks.appex` (bundle `com.spotify.client.links`, principal `SGLinksHandler`, display "Open in Spotify") in `extension/OpenSpotify/`; not in 1.2.0 kit. | `CONFLICT` | One unified appex source/binary/Info.plist preserving Chroma behavior + Spotium routing/branding; never include both. |
| CH-EI-02 | Live Activity | DOCUMENTED · High · 1.2.0, 1.3.0-beta.4 | Spotium source-built Live Activity (`extension/LiveActivity/LiveActivityWidget.swift`) with same bundle ID `com.spotify.client.liveactivity`/executable `SpotifyGlassLiveActivity`; 9.2.4 target. | `CONFLICT` | One merged appex; preserve all Chroma views/actions/Plus gates and add unique Spotium actions; single sleep timer. |
| CH-EI-03 | Siri, Shortcuts, Action Button and Control Center | DOCUMENTED · Medium · 1.2.0, 1.3.0-beta.4 | Spotium `Spotium*Intent` actions (like/play-pause/next/prev/sleep timer) in `Shared/LiveActivity/AppShortcuts.swift` + `Shortcuts.m`; C13 has 9 `SG*` host actions. | `CONFLICT` | Preserve all Chroma App Intents; integrate unique Spotium actions into one metadata set; avoid duplicate shortcuts/one sleep timer. |
| CH-EI-04 | Web Player (Chroma Live) | OBSERVED · Medium · 1.2.0, 1.3.0-beta.4 | Spotium `Shared/WebPlayer/*` = LAN second-screen page + QR + Cloudflare Quick Tunnel (port 8787); classes `SGWebPlayerHTTPServer/Model/Runtime/Tunnel/QRController`. Chroma Live is chroma.pw-backed, Plus-gated. | `CONFLICT` | Related name, different feature; disambiguate prefix/keys, keep both, verify 9.2.8. |
| CH-EI-05 | Problem reports and crash reports | DOCUMENTED · High · 1.2.0, 1.3.0-beta.4 | No Chroma problem/crash report system in Spotium source. | `EXISTS_IN_CHROMA` | Chroma-only; account for reports; endpoint/retention per privacy page. |
| CH-EI-06 | In-app updates and What's New | DOCUMENTED · Medium · 1.2.0, 1.3.0-beta.4 | Spotium has Mod Info/update-related UI but Chroma What's New/update flow parity not established. | `UNKNOWN` | Confirm later; note status/version conflict U-01. |
| CH-EI-07 | Settings backup, export, import and reset | DOCUMENTED · Medium · 1.2.0, 1.3.0-beta.4 | Spotium has local settings export/import only; PwEevee-main SettingsBackup held; no Chroma cloud backup/restore. | `PARTIAL` | Preserve Chroma cloud backup (Plus) and merge local export/import/reset. |
| CH-EI-08 | Discord account linking | DOCUMENTED · Medium · 1.2.0, 1.3.0-beta.4 | No Discord account linking in Spotium. | `EXISTS_IN_CHROMA` | Chroma-only, privacy-page evidence only. |
| CH-EI-09 | Hardware keyboard shortcuts | DOCUMENTED · Medium · 1.2.0, 1.3.0-beta.4 | Spotium source has iPad resources but keyboard shortcut parity not established. | `UNKNOWN` | Confirm in source/screenshots. |
| CH-EI-10 | AirPods gestures and head gestures | DOCUMENTED · High · 1.2.0, 1.3.0-beta.4 | Spotium `Shared/HeadGestures/*` (independent CoreMotion implementation, free: `SGHeadGestureObserver`, `SGHeadDetector`, teach UI); PwEevee-main shares it. | `CONFLICT` | Shared/conflict. Preserve Chroma Plus-gated head gestures; reconcile one CoreMotion hook set and one settings surface; decide gating deliberately. |
| CH-EI-11 | Compatibility guards and environment checks | INFERRED · Medium · 1.2.0, 1.3.0-beta.4 | Chroma compatibility guards compiled; Spotium EeveeSpotify compatibility module excluded from Spotium v4 scope. | `MISSING_IN_SPOTIUM` | INFERRED behavior; add Chroma-equivalent guards after merge. |
| CH-LS-01 | Word-by-word lyrics and karaoke | OBSERVED · High · 1.2.0, 1.3.0-beta.4 | Shared 0.22.0-era karaoke base; Spotium adds manual delay and romanization. | `SHARED` | Static only; 1.3 karaoke changes pass-through and word timing are separate. |
| CH-LS-02 | Lyrics sources and source picker | CONFLICTING · Medium · 1.2.0, 1.3.0-beta.4 | Spotium has lyrics providers + imported LRC (`SGImportedLRCController`, `SGLRCSheet`); provider roster/ordering differs from Chroma 1.3. | `PARTIAL` | Preserve Chroma provider order/source picker; add Spotium LRC as additive provider; source conflict U-05. |
| CH-LS-03 | Lyrics translation | DOCUMENTED · High · 1.2.0, 1.3.0-beta.4 | Spotium adapted PwEevee translation files (`LyricsTranslation`, `CloudTranslation`, `SavedTranslations`; on-device placeholder only); Chroma uses Musixmatch community + user Gemini key. | `CONFLICT` | Preserve Chroma translation behavior; merge Spotium saved/multi-provider layer additively; do not claim on-device translation. |
| CH-LS-04 | Pronunciation, romanisation and right-to-left lyrics | DOCUMENTED · High · 1.2.0, 1.3.0-beta.4 | Spotium has `Romanise.m` romanization; Chroma adds furigana, RTL layout, pronunciation settings. | `PARTIAL` | Integrate additively into merged karaoke; do not alter alignment data. |
| CH-LS-05 | Line meanings (Genius) | DOCUMENTED · High · 1.2.0, 1.3.0-beta.4 | No line-meaning/Genius implementation found in spot-checked Spotium modules. | `UNKNOWN` | Confirm in source review/screenshots. |
| CH-LS-06 | Lock-screen lyrics | OBSERVED · Medium · 1.2.0, 1.3.0-beta.4 | No lock-screen lyrics in Spotium; PwEevee-main lock-screen lyric artwork files held. | `EXISTS_IN_CHROMA` | Preserve Chroma lock-screen lyrics; Plus scope Medium. |
| CH-LS-07 | Landscape lyrics and player (Turn sideways) | OBSERVED · High · 1.2.0, 1.3.0-beta.4 | Spotium `PlayerLandscape.m` + `SGRLandscapeLyricsController` (free, 9.2.4); Chroma compiled Plus-gated `SGRLandscapeLyricsController`. | `CONFLICT` | Exact class-name and feature overlap. Preserve Chroma's controller/gate unless a verified improvement is merged in source. |
| CH-LS-08 | Imported lyrics | DOCUMENTED · Medium · 1.2.0, 1.3.0-beta.4 | Spotium imported `.lrc` provider/link storage; Chroma import rows incl. a Plus lock-marked row and local-file lyrics. | `PARTIAL` | Merge into one import flow; resolve which action is Plus-gated (U-09) without inventing gates. |
| CH-LS-09 | Automatic lyric timing and Sync and Share | DOCUMENTED · Medium · 1.3.0-beta.4 | No automatic timing model/Sync and Share in Spotium; current timing is base karaoke/manual only. | `EXISTS_IN_CHROMA` | Preserve Chroma timing model/alignment/server sharing; Plus. |
| CH-LS-10 | Rhyme highlighting | DOCUMENTED · Medium · 1.3.0-beta.4 | None in Spotium or PwEevee-main. | `EXISTS_IN_CHROMA` | Chroma-only; Plus; English only. |
| CH-MI-01 | Redesigned UI (Liquid Glass look) | OBSERVED · High · 1.2.0, 1.3.0-beta.4 | Shared 0.22.0-era Redesigned/Native base in `tweak/Sources`; test IPA has 142 classes vs C13 1,070; both build the same `spotifyglass.dylib` install name. | `CONFLICT` | Same lineage, divergent bases (C13 delta above 0.22.0). One merged source build only; never load two dylibs or use cyan --overwrite. |
| CH-MI-02 | Native look with Chroma extras | DOCUMENTED · High · 1.2.0, 1.3.0-beta.4 | 0.22.0-era native look and settings base present in Spotium source. | `SHARED` | Static only; Chroma 1.3 additions to native look not compared at runtime. |
| CH-MI-03 | Chroma Settings (grouped, searchable, live previews) | OBSERVED · High · 1.2.0, 1.3.0-beta.4 | Spotium `App/ModSettings.x`, `Settings/SGModPage` pages exist; different page set and keys. | `PARTIAL` | Preserve Chroma settings/gates as primary; port only additive Spotium pages after source merge. |
| CH-MI-04 | Chroma Hub and Workshop store | OBSERVED · High · 1.2.0, 1.3.0-beta.4 | None in Spotium source or PwEevee-main. | `EXISTS_IN_CHROMA` | Chroma-only compiled Hub (replaced Workshop store UI); Plus/server gated. Preserve, do not substitute. |
| CH-MI-05 | Hub, Workshop and settings search/discovery | CONFLICTING · Medium · 1.2.0, 1.3.0-beta.4 | No Hub/Workshop store search in Spotium. | `EXISTS_IN_CHROMA` | Chroma Hub search is Plus/server-backed and internally conflicting (U-03). |
| CH-MI-06 | Tab bar and mini player | OBSERVED · High · 1.2.0, 1.3.0-beta.4 | Base tab bar/mini-player from 0.22.0 lineage; 1.2.0 free-for-everyone editor and 1.3 glass colours/1.3 mini-player depth changes not verified in Spotium. | `PARTIAL` | Reconcile with Spotium PwEevee navigation extras (held). |
| CH-MI-07 | Add a tab and tab icons | OBSERVED · High · 1.2.0, 1.3.0-beta.4 | Tab editing/icon picking in base lineage; PwEevee-main navigation extras held. | `PARTIAL` | Confirm exact parity after merge; Chroma tab bar is primary. |
| CH-MI-08 | Home redesign and settings | DOCUMENTED · High · 1.2.0, 1.3.0-beta.4 | 0.22.0-era Home redesign present; 1.2 song colours/Friday shelves, 1.3 top picks/shelves not verified. | `PARTIAL` | Preserve Chroma Home; PwEevee Home extras held. |
| CH-MI-09 | Search redesign and settings | OBSERVED · High · 1.2.0, 1.3.0-beta.4 | Base Search page present; 1.2 search colours/suggestions/top result card and 1.3 search changes not verified. | `PARTIAL` | Preserve Chroma Search. |
| CH-MI-10 | Library redesign and settings | DOCUMENTED · High · 1.2.0, 1.3.0-beta.4 | Base Library page present; 1.2/1.3 changes not verified. | `PARTIAL` | Preserve Chroma Library. |
| CH-MI-11 | Playlist pages | DOCUMENTED · High · 1.2.0, 1.3.0-beta.4 | 0.22.0-era playlist pages present; 1.2 headers/upcoming countdown and 1.3 games/search-in-playlist entry points not verified. | `PARTIAL` | Preserve Chroma playlist pages; add Spotium LRC provider as additive. |
| CH-MI-12 | Album pages | OBSERVED · High · 1.2.0, 1.3.0-beta.4 | 0.22.0-era album page present; 1.2 header layouts, cover hold, countdown, 1.3 cover sources not verified. | `PARTIAL` | Preserve Chroma album pages. |
| CH-MI-13 | Artist pages | OBSERVED · High · 1.2.0, 1.3.0-beta.4 | 0.22.0-era artist page present; 1.2 page headers/clips, 1.3 rows/photo sources/Looks not verified. | `PARTIAL` | Preserve Chroma artist pages. |
| CH-MI-14 | Liked Songs blue look | DOCUMENTED · Medium · 1.3.0-beta.4 | No Liked Songs blue look in Spotium. | `EXISTS_IN_CHROMA` | Chroma 1.3 addition; free per in-app note (gate not isolated). |
| CH-MI-15 | Queue, Up Next and devices button | DOCUMENTED · High · 1.2.0, 1.3.0-beta.4 | Queue/Up Next and device button in 0.22.0 lineage; 1.2 devices button label and 1.3 queue changes not verified. | `PARTIAL` | Reconcile with Chroma Live/Queue; keep Chroma Live separate from Spotium LAN Web Player. |
| CH-MI-16 | Profile page | DOCUMENTED · Medium · 1.2.0, 1.3.0-beta.4 | No profile page in Spotium source. | `EXISTS_IN_CHROMA` | Chroma 1.1 addition. |
| CH-MI-17 | iPad layout | DOCUMENTED · Medium · 1.2.0, 1.3.0-beta.4 | No evidence of Chroma-style iPad layout in Spotium source; not runtime-checked. | `UNKNOWN` | Check screenshots and build settings later. |
| CH-MI-18 | iPhone Duo compatibility | DOCUMENTED · Medium · 1.2.0, 1.3.0-beta.4 | No evidence of iPhone Duo layout handling in Spotium; PwEevee compatibility module excluded. | `UNKNOWN` | Build-option feature per 1.0.0-beta.7 note; verify later. |
| CH-MI-19 | App language | OBSERVED · Medium · 1.2.0, 1.3.0-beta.4 | Spotium has no Chroma app-language page/ten-language set found in static review. | `EXISTS_IN_CHROMA` | Chroma app language (ten languages per README). |
| CH-MI-20 | Welcome tour and first-run experience | DOCUMENTED · Medium · 1.2.0, 1.3.0-beta.4 | Spotium has onboarding `SGLookCard` and its own welcome flow; Chroma 1.2 welcome screen/1.3 tour not verified. | `PARTIAL` | Keep Chroma tour; PwEevee nav extras held. |
| CH-MI-21 | Page transitions and interface polish | OBSERVED · Medium · 1.2.0, 1.3.0-beta.4 | Chroma 1.2/1.3 page transitions, polish and player animations not found in Spotium source. | `MISSING_IN_SPOTIUM` | Add after base merge. |
| CH-MP-01 | Audio effects engine and controls | OBSERVED · High · 1.2.0, 1.3.0-beta.4 | Spotium has its own `SGDSP*` engine plus 5 adapted PwEevee files (presets page, AutoEq, balance); same class prefix and overlapping 9.2.4 hooks. | `CONFLICT` | Merge into one DSP engine/preset store, preserving Chroma features and Plus gates plus Spotium additions; never load both `SGDSP` implementations. |
| CH-MP-02 | Audio effect files (DDC, impulse responses, scripts) | OBSERVED · Medium · 1.2.0, 1.3.0-beta.4 | No DDC/impulse/script file library in Spotium static review; Chroma compiled `SGDSPFilesPage`. | `EXISTS_IN_CHROMA` | Chroma Plus; server/file formats not documented. |
| CH-MP-03 | Audio presets and preset library | OBSERVED · High · 1.2.0, 1.3.0-beta.4 | Local presets from adapted PwEevee files exist in Spotium; no Chroma preset store/community presets/Workshop library. | `PARTIAL` | Merge into preserved Chroma store; Plus gates preserved. |
| CH-MP-04 | AutoEq headphone corrections | OBSERVED · High · 1.2.0, 1.3.0-beta.4 | Spotium has adapted `AutoEq.m`/`AutoEqHeadphone`; Chroma's headphone list and server-backed list not present. | `PARTIAL` | Integrate into merged DSP engine; keep MIT attribution and runtime download. |
| CH-MP-05 | Speed, pitch and reverb | DOCUMENTED · Medium · 1.2.0, 1.3.0-beta.4 | `SpeedPitch.x` exists in Spotium source with gain hooks. | `SHARED` | Static only; key/scope differences (Plus scope unresolved in Chroma) must be resolved deliberately. |
| CH-MP-06 | Per-song and per-output settings | OBSERVED · Medium · 1.2.0, 1.3.0-beta.4 | No per-song/per-output audio-effect or lyric-delay memory found in Spotium. | `MISSING_IN_SPOTIUM` | Chroma 1.0.0-beta.1 addition; Plus scope unresolved. |
| CH-MP-07 | Volume and output controls | OBSERVED · Medium · 1.2.0, 1.3.0-beta.4 | Spotium relies on stock Connect/player controls; Chroma volume slider/device icon not compared. | `UNKNOWN` | Confirm with screenshots/runtime. |
| CH-MP-08 | AutoMix | DOCUMENTED · Medium · 1.2.0, 1.3.0-beta.4 | No AutoMix source/helpers in Spotium; PwEevee-main `Shared/AutoMix/*` held (different implementation, not owner-cleared for Chroma). | `EXISTS_IN_CHROMA` | Preserve Chroma `SGAMX*` + byte-identical helper dylibs; Spotify Premium only; do not import PwEevee AutoMix. |
| CH-MP-09 | Sing | DOCUMENTED · Medium · 1.2.0, 1.3.0-beta.4 | No Sing source in Spotium; PwEevee-main `Shared/Sing/*` held (Taurus-identical, model licence unverified). | `EXISTS_IN_CHROMA` | Preserve Chroma Sing/1.3 models; hold PwEevee/Taurus Sing; Plus and iOS 18+. |
| CH-MP-10 | Stem mixer | CONFLICTING · Medium · 1.2.0, 1.3.0-beta.4 | No stem mixer in Spotium; PwEevee held. | `EXISTS_IN_CHROMA` | Preserve Chroma stem mixer; stem list conflict U-06. |
| CH-MP-11 | Stage and spatial voice | OBSERVED · High · 1.2.0, 1.3.0-beta.4 | No Stage/spatial voice in Spotium. | `EXISTS_IN_CHROMA` | Preserve Chroma Stage; Plus; depends on Sing/models/AirPods. |
| CH-MP-12 | Local files and Your Files | DOCUMENTED · Medium · 1.2.0, 1.3.0-beta.4 | Spotium `Shared/LocalFiles/*` (`SGLocalFile`, `SGYourFilesController`, etc.) + imported LRC; no share extension in 9.2.4 build; C13 has `SGLocal*`/`SGRLocal*` tags/library + stock 9.2.8 `LocalFilesShareExtension.appex`. | `CONFLICT` | Preserve Chroma local library/tags/stock extension; integrate Spotium browser/import/LRC carefully; rename/reconcile overlapping hooks; hold PwEevee cover overlay. |
| CH-MP-13 | Sleep timer | DOCUMENTED · Medium · 1.2.0, 1.3.0-beta.4 | Spotium independent sleep timer (`SleepTimer`, `SpotifySleepTimer`, `spotifyglass.sleepTimer.fade`) + `SpotiumSleepTimerIntent`; Chroma `SGSleepTimer*`/intents/Live Activity timer. | `CONFLICT` | One timer backend/state; preserve Chroma intents/controls; add Spotium fade. |
| CH-MP-14 | Vibrations and Music Haptics | OBSERVED · High · 1.2.0, 1.3.0-beta.4 | `MusicHaptics.x`/haptics base in Spotium source; PwEevee haptics extras held. | `SHARED` | Static only; 1.3 Tab bar taps not in Spotium. |

## 3. Features unique to Spotium / PwEevee (not in the Chroma inventory)

These are Spotium/PwEevee additions with **no Chroma 1.3.0 equivalent found**. All were built against Spotify 9.2.4 and are unverified on 9.2.8. They are candidates to keep as additive Spotium features, not part of Chroma parity.

| Feature / module | Current Spotium / PwEevee static evidence | Status vs Chroma | Decision |
|---|---|---|---|
| LAN Web Player + Cloudflare Quick Tunnel | `Shared/WebPlayer/*` (`SGWebPlayerHTTPServer/HTTPConnection/Model/Runtime/Tunnel/QRController/SettingsController`, port 8787, Rust tunnel static lib) | `EXISTS_IN_SPOTIUM` | Integrate as a separate feature beside Chroma Live; disambiguate `SGWebPlayer*` names/keys/entry points; test on 9.2.8. |
| Ad blocking, popup/feed filters and privacy settings | `Shared/AdBlock/*` (`AdBlock`, `AdBlockSettings`, `AdHubs.x`, `AdPopups.x`, `AdServices.x`, `AdNetwork.x`), `Shared/Privacy/*`, counters | `EXISTS_IN_SPOTIUM` | Additive; verify private hooks on 9.2.8; never touch Chroma Plus or server entitlements. |
| Local Files browser/import/cover editing additions | `Shared/LocalFiles/*` (`SGLocalFile`, `SGLocalSettingsController`, `SGLocalEditController`, `SGLocalCoverCell`, `SGLocalSongCell`, `SGYourFilesController`) | `EXISTS_IN_SPOTIUM` (overlaps Chroma `SGLocal*` → `CONFLICT` at CH-MP-12) | Merge with Chroma's local library/tags/share, not alongside it. |
| Saved translations / multi-provider cloud translation layer | 5 adapted PwEevee files (`LyricsTranslation.*`, `CloudTranslation.*`, `SavedTranslations.m`); on-device translation is only a placeholder | `EXISTS_IN_SPOTIUM` (overlaps CH-LS-03 → `CONFLICT`) | Merge additively into Chroma translation; keep Chroma's user-key/community behavior. |
| Romanization and manual lyric delay | `Shared/Lyrics/Romanise.m`, `SGKaraokeDelayMs`; hooks in karaoke/lock screen/Live Activity | `EXISTS_IN_SPOTIUM` (overlaps CH-LS-04 → `PARTIAL`) | Integrate into merged Chroma karaoke/timing without changing alignment data. |
| Onboarding/branding/banner/icon picker | `assets/branding/*`, `SGBannerArt`, `App/Banner/*`, `AppIcon.m`, `SGAppIconPage`, 73 icons; Spotium `cyan_*` primary | `EXISTS_IN_SPOTIUM` (overlaps CH-AC-06 → `CONFLICT`) | Apply Spotium branding over preserved Chroma; keep all 41 Chroma looks/IDs and add picker icons with replacement records. |
| Head gestures (free implementation) | `Shared/HeadGestures/*` (`SGHeadGestureObserver`, `SGHeadDetector`, teach UI; `spotifyglass.headgestures.*`) | `EXISTS_IN_SPOTIUM` (overlaps CH-EI-10 → `CONFLICT`) | Unify with Chroma's Plus-gated head gesture surface; one CoreMotion hook set; choose gating deliberately. |
| Sleep timer fade backend | `Shared/Player/SleepTimer.*`, `SpotifySleepTimer.m`, `SpeedPitch.x` gain, `spotifyglass.sleepTimer.fade`, `MinuteLabel.x` | `EXISTS_IN_SPOTIUM` (overlaps CH-MP-13 → `CONFLICT`) | Merge into Chroma timer backend/state; keep Chroma intents/Live Activity controls. |
| Shortcuts actions (Spotium names) | `SpotiumLikeTrackIntent`, `SpotiumPlayPauseIntent`, `SpotiumNextTrackIntent`, `SpotiumPreviousTrackIntent`, `SpotiumSleepTimerIntent` | `EXISTS_IN_SPOTIUM` (overlaps CH-EI-03 → `CONFLICT`) | One App Intents metadata set: preserve all Chroma `SG*` actions, add unique Spotium actions, avoid duplicates. |
| Local settings export/import | Spotium local export/import (no cloud backup) | `EXISTS_IN_SPOTIUM` (overlaps CH-EI-07 → `PARTIAL`) | Keep local flow; add Chroma cloud backup (Plus) separately. |
| Open in Spotify Safari extension behavior | `extension/OpenSpotify/*`, `SGLinksHandler.m`, enhanced routing/fallback, display "Open in Spotify" | `EXISTS_IN_SPOTIUM` (direct collision with Chroma appex → `CONFLICT` at CH-EI-01) | One unified appex preserving Chroma link routing and Spotium branding/fallback. |
| Live Activity widget (Spotium build) | `extension/LiveActivity/LiveActivityWidget.swift` | `EXISTS_IN_SPOTIUM` (direct collision → `CONFLICT` at CH-EI-02) | One merged extension; preserve all Chroma views/actions/Plus gates where applicable. |
| Landscape player (free) | `Redesigned/Player/PlayerLandscape.m`, `SGRLandscapeLyricsController` | `EXISTS_IN_SPOTIUM` (same class name → `CONFLICT` at CH-LS-07) | Merge source into Chroma controller; keep Chroma Plus gate unless an approved decision changes it. |

**PwEevee implementation reused in current Spotium (owner-authorized):** ten adapted PwEevee 3.6.2 files (five AudioEffects files: `AudioEffectsPresets.{h,m}`, `AudioEffectsPresetsPage.m`, `AutoEq.m`, `SGDSPBalance.m`; five LyricsTranslation files: `LyricsTranslation.{h,m}`, `CloudTranslation.{h,m}`, `SavedTranslations.m`). They are adapted (not byte-identical) and none has been compiled or tested against Chroma 1.3.0 / Spotify 9.2.8. All other Spotium additions are recorded as independently implemented from behaviour/API evidence; `OnDeviceTranslation.swift` and Taurus-identical files were held.

## 4. PwEevee-main-only modules (not in current Spotium, not verified for Chroma)

Inspected from `../PwEevee-main/tweak/Sources` (530 files, 231 absent from current Spotium). None is a verified, licence-cleared, 9.2.8-compatible addition to Chroma.

| PwEevee-main module | Relation to Chroma 1.3.0 | Decision |
|---|---|---|
| Sing source/model UI (`Shared/Sing/*`, `Redesigned/Lyrics/Sing.*`, `SGRSingControl`) | Overlaps Chroma Sing/Stage/stems; Taurus-identical/Vitrine model, model licence unverified | Hold / exclude; preserve Chroma. |
| AutoMix source (`Shared/AutoMix/*`) | Overlaps Chroma `SGAMX` + helper dylibs | Hold / exclude; preserve Chroma. |
| Custom fonts (`Shared/Fonts/*`) | Overlaps Chroma fonts/Workshop | Hold; preserve Chroma fonts. |
| Animated lock-screen/artwork (`Shared/AnimatedArtwork/*`, `Shared/LockScreenLyrics/*`) | Overlaps Chroma lock styles/Canvas/artwork | Hold; preserve Chroma. |
| Visualizer/spectrum/player extras (`PlayerVisualiser.m`, `SGRSpectrum`, `PlayerCoverAccent.x`, `PlayerFree.x`, player menus/motion/volume, etc.) | Overlaps Chroma Visualizer/player; adds optional controls | Hold; preserve Chroma player; evaluate individual extras later. |
| Lyrics backdrop (`PlayerLyricsBackdrop.m`) | Overlaps Chroma player/tab-bar shaders and lyrics | Hold; preserve Chroma. |
| Custom cover/Edit info overlay (`Shared/LocalFiles/{EditInfoMenu.x,LocalCover.m,LocalLyrics.*}`) | Overlaps Chroma `SGLocal*` and Spotium Local Files browser | Hold; integrate Spotium browser first. |
| Extra lyric providers (`KuGou`, `QQMusic`, `SpicyLyrics`) | Additive providers | Hold; external terms/9.2.8 unverified. |
| On-device translation (`OnDeviceTranslation.swift`) | Overlaps translation; Taurus-identical | Hold; placeholder only in Spotium. |
| Listening stats / stats.fm / Wrapped (`Shared/ListeningStats/*`, `Shared/StatsFM/*`, `HomeWrapped.*`) | Overlaps Chroma Recaps thematically; external services | Hold / exclude; preserve Chroma Recaps. |
| Concerts, Connect/ConnectDiscovery | Related to artist/venue or network features; external services | Hold; not core reconstruction; verify 9.2.8/privacy. |
| Lossless / Downloads / Pixie bridge (`Shared/Lossless/*` 28 files, `Shared/Downloads/*` 4 files) | Third-party download manager/external services, not Chroma; licence/terms | Exclude from Chroma reconstruction. |
| Alpha index | Additive library UX | Hold; optional, 9.2.8 unverified. |
| Compatibility/EeveeSpotify/SponsorBlock/Mods (`Shared/Compatibility/*`, `CleanLinks.*`) | EeveeSpotify architecture; not Chroma | Exclude; Spotium v4 is Chroma-based. |
| Audio capture pipeline (`Shared/Audio/*`) | Primarily PwEevee Sing/audio; overlaps Chroma audio engine | Hold; preserve Chroma audio pipeline. |
| Haptics extras (`SGHapticTrack`, `SGVibrationsPreview`, `SystemMusicHaptics.x`, ...) | Base haptics exists; extras optional | Hold; preserve base/Chroma haptics. |
| Live Activity preview/card style (`SGLiveActivityPreview`, `Shortcuts.x`, ...) | Preview-only style keys not consumed by the widget per prior record | Hold / exclude; use one Spotium + Chroma extension. |
| Navigation extras (`AddTabSheet`, `TabIcons`, `Wrapped`) | Overlaps Chroma tab bar/editor and Recaps | Hold; preserve Chroma tab bar. |
| Core/App extras (`SGLanguage`, `SGPalette`, `Maintenance`, `DeviceLogs`, `CustomIcon`, `Contributors`, `SettingsBackup`, `SGMarquee`, `SGSourcesPage`) | Some duplicate Spotium branding/backup/update; device logs/maintenance optional | Hold optional; do not import duplicate icon picker or replace Chroma. |
| Motion/context menus (`Redesigned/Motion/*`, `Redesigned/ContextMenu/*`, `HomeTopPicks.x`, album/artist settings, credits, tab minimize) | Overlaps Chroma redesigned UI/settings | Hold; preserve Chroma UI. |

## 5. Conflict register (identifiers and surfaces that cannot coexist as-is)

| Identifier / surface | Chroma 1.3.0 | Current Spotium / PwEevee | Required resolution |
|---|---|---|---|
| Main install name `spotifyglass.dylib` | Compiled 19,059,088 B dylib, 1,070 classes | Source-built 9.2.4 dylib (8,554,192 B in test IPA) | One merged source build; never `cyan --overwrite`; never load two dylibs. |
| `SGDSP*` classes | `SGDSPBandElement`, `SGDSPCurveCell`, `SGDSPCurveView`, `SGDSPEffect`, `SGDSPErrorPage`, `SGDSPFilesPage`, `SGDSPGraphicEqEditor`, `SGDSPHeadphoneList`, `SGDSPPage`, `SGDSPRow`, `SGDSPSlider`, `SGDSPSliderCell`, plus C13 `SGDSPPresetStore`/Strip/Tile/PresetsCell/MyPreset | Same base names in Spotium source/output with divergent 3.6.2 extensions | Merge into one `SGDSP` source implementation; reconcile ownership and Plus gate; no duplicate class definitions. |
| `SGWebPlayer*` prefix | `SGWebPlayerCrypto/CodeSheet/CodeView/LinkCard/Preview/Watch/DidChangeNotification` (Chroma Live) | LAN player `SGWebPlayerHTTPServer/HTTPConnection/Model/QRController/Runtime/SettingsController/Tunnel/TunnelCallbackContext` | Rename/disambiguate Spotium LAN classes or namespace; keep both features separate; unify settings entry points. |
| `SGLocal*` / `SGLocal` hooks | `SGLocalLibrary/Song/Album/Artist/Tags/Match/Track`, `SGRLocal*` | `SGLocalFile/SettingsController/EditController/CoverCell/SongCell`, `SGYourFilesController` | Merge into one Local Files source; preserve Chroma tags/share + Spotium browser/import; avoid duplicate hooks. |
| `SGLinksHandler` + `com.spotify.client.links` | Compiled Links appex principal class/bundle ID | Source Links appex same principal/bundle ID | One unified appex source/binary/Info.plist; replacement manifest required. |
| `com.spotify.client.liveactivity` + `SpotifyGlassLiveActivity.appex` | C13 appex, binary 492,048 B, 10 action entries | Source-built appex, same bundle/executable, 9.2.4 target | One merged appex/source; preserve all Chroma intents/actions and add Spotium actions. |
| App Intents action IDs | `SGLikeSongIntent`, `SGPlayPauseIntent`, `SGNextTrackIntent`, `SGPreviousTrackIntent`, `SGLiveActivityActionIntent`, `SGPlayQueuedTrackIntent`, `SGRecognizeSongIntent`, `SGSingIntent`, `SGSleepTimerIntent`, `SGSleepTimerControlConfiguration` | `SpotiumLikeTrackIntent`, `SpotiumPlayPauseIntent`, `SpotiumNextTrackIntent`, `SpotiumPreviousTrackIntent`, `SpotiumSleepTimerIntent` | Preserve all Chroma IDs; merge Spotium-only semantics into one metadata set; no user-visible duplicate actions; one sleep timer. |
| `SGRLandscapeLyricsController` | Compiled Chroma Plus-gated landscape controller | Same class name/feature in Spotium source (free) | Merge source into one controller; keep Chroma gate unless explicitly changed. |
| `SGHead*` / head gestures | `SGHeadGestureWatcher`, `SGHeadMotionDidChangeNotification`, `SGHeadTrainSheet`, etc. (Plus-gated) | `SGHeadGestureObserver`, `SGHeadDetector`, `SGHeadTeachController` (free) | Single CoreMotion hook/user surface; decide primary implementation and gating explicitly. |
| `SGSleep*` / sleep timer | `SGSleepTimerIntent`, `SGSleepTimerWatch`, `SGSleepTimerDidChangeNotification`, `SGSleepLength` | `SleepTimer`, `SpotifySleepTimer`, `spotifyglass.sleepTimer.fade`, `SpotiumSleepTimerIntent` | One timer backend/state; preserve Chroma intent/live controls; add fade. |
| `SGLook*` prefix | Chroma Looks classes use the `SGLook*` namespace | Spotium onboarding `SGLookCard` | Rename or namespace the onboarding card to avoid symbol conflicts. |
| `SGSing*` / Sing | `SGSingController`, `SGSingModelStore`, `SGSingSession`, `SGStemSeparator` | PwEevee-main `SGSingController` etc. (not imported) | Do not import PwEevee/Taurus Sing; preserve Chroma. |
| Icon identifiers / `SGPrimaryIconLook` | 41 `SGAppIcon*` keys, primary `SGPrimaryIcon`, look `DiscoChroma` | Spotium `cyan_*` primary icon, 73 alternate icons, `SGAppIconPage` | Preserve Chroma keys/system; apply Spotium artwork/branding via replacement records; picker adds icons without dropping the 41 looks. |
| Branding vs Chroma attribution | User-facing Chroma names/logos in strings/artwork/extension labels | Spotium branding requirement and banner/assets | Replace user-facing Chroma branding with approved Spotium branding where required; retain Chroma attribution, third-party credits, Plus gates and all 41 icon looks. |

## 6. Subscription gates and merge constraints

- **Never bypass:** Chroma Plus (`plusLocked`, account/device/cloud checks, server-side gates for Hub search, Looks, timing sharing, ambient catalog, live sessions) and Spotify Premium (AutoMix) must be preserved as-is. No plan spoofing, no gate removal, no re-hosting of Chroma servers.
- **Plus-gated whole features in the inventory (20):** CH-MI-04, CH-MI-05, CH-AC-11, CH-AC-12, CH-AC-15, CH-MP-01, CH-MP-02, CH-MP-03, CH-MP-04, CH-MP-09, CH-MP-10, CH-MP-11, CH-LS-07, CH-LS-09, CH-LS-10, CH-DA-01, CH-DA-02, CH-EI-03, CH-EI-04, CH-EI-10.
- **Free with Plus components or unresolved Plus scope (19):** CH-MI-06, CH-AC-01, CH-AC-05, CH-AC-08, CH-AC-09, CH-AC-10, CH-AC-13, CH-AC-14, CH-AC-16, CH-MP-05, CH-MP-06, CH-MP-12, CH-MP-13, CH-LS-06, CH-LS-08, CH-DA-03, CH-DA-05, CH-EI-02, CH-EI-07.
- **Spotify Premium only (1):** CH-MP-08 AutoMix.
- **Paid membership purchase (1):** CH-AS-02.
- **Prior audit granularity:** 34 Plus-gated features among 48 restricted rows (`CHROMA-PLUS-FEATURE-AUDIT.md`); 103 `plusLocked` call sites in C13, 94 in C12. Those 34 rows and the 85 inventory groups use different granularity; see `chroma-dependencies.md` §5.

## 7. What must be verified before claiming parity

1. Source-level merge against an authorized Chroma 1.3.0 source or kit + permission; the 1.2.0 kit does not represent the 1.3.0 implementation.
2. Compile and pass the existing reconstruction gate (`scripts/verify-reconstruction.py --candidate …`); no weakening of validation.
3. Real-device runtime tests on Spotify 9.2.8 for every group marked `PARTIAL`, `CONFLICT`, or implemented by Spotium (9.2.4 hooks may differ), with screenshots mapped in `chroma-screenshot-index.md`.
4. Explicit decisions on gating for merged Spotium features (head gestures free vs Plus, landscape free vs Plus, sleep timer Plus scope).
5. Server-backed features (Hub, Looks, timing share, ambient, Live, account/Plus) need agreed server access or an approved alternative; they cannot be faked or stubbed and called parity.

## 8. Phase 2 verification note (21 December 2026)

- All 85 matrix rows are present and unique; status counts remain: `EXISTS_IN_CHROMA = 34`, `SHARED = 6`, `PARTIAL = 22`, `MISSING_IN_SPOTIUM = 4`, `CONFLICT = 12`, `UNKNOWN = 7`, `EXISTS_IN_SPOTIUM = 0`.
- Phase 2 adds a stricter v4 gap status set in `outputs/spotium-v4-gap-analysis.md`: `VERIFIED_IMPLEMENTED = 0`, `IMPLEMENTED_UNVERIFIED = 6`, `PARTIAL = 22`, `MISSING = 9`, `CONFLICT = 12`, `BLOCKED = 29`, `UNKNOWN = 7`. This matrix's static "SHARED" does **not** mean implemented or verified; no runtime/device evidence exists.
- New public evidence changes one version statement only: a Patreon public post title "Chroma 1.3.0 is out" (dated 2026-12-17) exists; the body is locked and no public release notes, GitHub release, patcher offer or target Spotify version were found. The public patcher still offers 1.2.0 for Spotify 9.2.4. This does not resolve U-01/U-02.
- Kit icon mismatch was narrowed (see `chroma-component-architecture.md` §4): 11/11 non-icon hashes match; 0/42 icon hashes match; sizes match; high-entropy protected payload with IV/format/profile — not extraction or compression; not decoded.
- C13/C12 measured delta: +190 added classes, −26 removed (net +164; 906→1,070); keys 658→731; 23 new `/api` paths; no change to feature IDs or matrix rows.
- See `chroma-research.md` §8 for the full Phase 2 correction record.

## 9. Phase 3 visual evidence reconciliation (21 December 2026)

The Desktop visual reference folder (`~/Desktop/PwEevee UI's`, S24) was inspected read-only (44 visual files: 31 official homepage clips, 13 unconfirmed device-framed stills, 2 exact duplicates). This changes **research evidence** and the research status shown in §2, **not** the Spotium compatibility statuses, which stay unchanged (`EXISTS_IN_CHROMA = 34`, `SHARED = 6`, `PARTIAL = 22`, `MISSING_IN_SPOTIUM = 4`, `CONFLICT = 12`, `UNKNOWN = 7`, `EXISTS_IN_SPOTIUM = 0`) because no Spotium source or runtime evidence changed.

- **Research status counts now:** 34 `OBSERVED`, 46 `DOCUMENTED`, 2 `INFERRED`, 3 `CONFLICTING`, 0 `UNKNOWN` (23 features upgraded from `DOCUMENTED` to `OBSERVED` via official clips only: CH-MI-01, CH-MI-03, CH-MI-07, CH-MI-09, CH-MI-12, CH-MI-19, CH-MI-21, CH-AC-02, CH-AC-04, CH-AC-05, CH-AC-06, CH-AC-07, CH-AC-10, CH-AC-17, CH-MP-01, CH-MP-02, CH-MP-04, CH-MP-06, CH-MP-07, CH-MP-11, CH-MP-14, CH-LS-06, CH-DA-04).
- **Visual evidence by feature (85):** 31 `OFFICIAL_DEMO_OBSERVED`, 1 `OFFICIAL_DEMO_PARTIAL` (CH-AC-01), 4 `SUPPLEMENTARY` (CH-MI-02, CH-MI-15, CH-MP-05, CH-MP-13), 3 `LOCAL_REFERENCE_PARTIAL` (CH-MP-09, CH-LS-03, CH-EI-02), 46 `NONE`. 39 features have visual refs (35 at least one official clip; 26 at least one local still; 4 local-only).
- **No compatibility status changed.** Visual evidence does not prove Spotium implementation, runtime behaviour, audio output, Plus gates or server contracts. In particular:
  - CH-AC-01 stays `EXISTS_IN_CHROMA`: official clips show cover-coloured pages and `Chroma`/`Spotify-like` preview cards, not a Themes page or light mode.
  - CH-MP-05 stays `EXISTS_IN_CHROMA` and visual status `SUPPLEMENTARY`: `speed-pitch.webp` does not show speed/pitch controls (U-28).
  - CH-MP-09 stays `EXISTS_IN_CHROMA`: `sing.webp` shows only an unlabelled fader; Spatial voice is a separate page (CH-SCR-079, U-27).
  - CH-DA-04 stays `UNKNOWN` in Spotium: Listening stats UI is now observed in Chroma (`stats.mp4`), which says nothing about Spotium's tree.
  - Feature IDs and row count remain 85; screens grew 78→80; screenshot rows 53→56 (0 real-device captures).
- New screens `CH-SCR-079` (Spatial voice settings) and `CH-SCR-080` (Audio preset detail) are mapped in `chroma-screen-hierarchy.json`; new rows `CH-SS-054..056` are in `chroma-screenshot-index.md`. Details: `docs/research/chroma/chroma-ui-evidence-analysis.md`.
- New unknowns U-25..U-29; updates to U-08/U-13/U-15/U-16/U-19/U-20 in `chroma-unknowns.md`.

## Phase 5 addendum — unified matrix (21 December 2026)

The original 85-feature table above is preserved unchanged. Phase 5 adds a per-feature disposition
(all IDs preserved) in `outputs/phase5-chroma-disposition.json` and the cross-project comparison in
`outputs/phase5-unified-feature-matrix.md`. Headline: 6 implemented/unverified, 34 incomplete or
conflicting, 21 flagged Vitrine-reusable (1 primary), 10 missing-reconstructable, 3 incompatible
with the current 9.2.4 target, 10 blocked on missing source/assets, 14 blocked on
authorization/server/Plus, 7 unknown. Pixie Download Manager is required in Spotium v4 and
integrated; it is not one of the 85 Chroma inventory IDs.
