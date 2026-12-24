# Spotium v4 — Definitive Implementation Gap Analysis

**Date:** 21 December 2026  
**Scope:** all 85 Chroma 1.3.0 inventory features compared with the current Spotium workspace source (`tweak/Sources`, 335 files; `extension/`; `icons/`; test IPA `outputs/Spotium-v4-test.ipa`, 142 classes, Spotify 9.2.4) and the sibling PwEevee-main 3.6.2 tree.  
**Nature:** analysis only. No application source, build configuration, gate, IPA or Git history was changed. Static evidence only; **no Spotify runtime/device verification exists for any feature**.  
**Companions:** `outputs/chroma-feature-matrix.md` (original 85-row matrix), `outputs/chroma-screen-hierarchy.json` (80 screens), `outputs/chroma-feature-inventory.json` (85 features), `outputs/chroma-component-architecture.md`, `outputs/chroma-source-analysis.md`, `outputs/spotium-v4-architecture-proposal.md`, `outputs/spotium-v4-test-plan.md`.

## 1. Status rules

| Status | Meaning | Count |
|---|---|---:|
| `VERIFIED_IMPLEMENTED` | Actual functionality works in the target Spotify build, with recorded runtime/device evidence (or an accepted runtime harness against Spotify itself). Not given here: no such evidence exists. | 0 |
| `IMPLEMENTED_UNVERIFIED` | Code/UI/settings exist in current Spotium source and pass static/harness checks, but Spotify runtime/device behaviour is not verified. | 6 |
| `PARTIAL` | Some parts exist in current Spotium source; distinct Chroma parts are missing or diverged. | 22 |
| `MISSING` | Absent from current Spotium source; independent implementation feasible after authorization, but not started. | 9 |
| `CONFLICT` | Both sides have overlapping classes/keys/hooks/extensions; one source-level resolution is required before feature work. | 12 |
| `BLOCKED` | Needs authorized Chroma 1.3.0 material (source/kit), server access/entitlement, models, or an external service. Cannot be built or verified honestly now. | 29 |
| `UNKNOWN` | Current Spotium state could not be established from available evidence. | 7 |
| **Total** | | **85** |

**Important rules applied:** a class, method, preference, UI label, string or screenshot never makes a feature `VERIFIED_IMPLEMENTED`. Composite features are split into sub-capabilities below. Every status is conservative: because Spotium has not been run on a device against Spotify, even harness-tested features stay `IMPLEMENTED_UNVERIFIED`.

## 2. Feature coverage matrix (85 features)

| ID | Feature | Phase 1 matrix | v4 status | Why / exact missing part |
|---|---|---|---|---|
| CH-MI-01 | Redesigned UI (Liquid Glass look) | `CONFLICT` | `CONFLICT` | Overlapping identifiers/implementations require one source-level merge; unverified on Spotify 9.2.8. |
| CH-MI-02 | Native look with Chroma extras | `SHARED` | `IMPLEMENTED_UNVERIFIED` | Comparable code exists in Spotium source; no Spotify runtime evidence. |
| CH-MI-03 | Chroma Settings (grouped, searchable, live previews) | `PARTIAL` | `PARTIAL` | Base/partial code exists; Chroma 1.2/1.3 additions are missing or diverged (see sub-capabilities and Phase 1 matrix note). |
| CH-MI-04 | Chroma Hub and Workshop store | `EXISTS_IN_CHROMA` | `BLOCKED` | Needs authorized Chroma 1.3.0 material/server/model or external service. Server-backed. Not in Spotium. |
| CH-MI-05 | Hub, Workshop and settings search/discovery | `EXISTS_IN_CHROMA` | `BLOCKED` | Needs authorized Chroma 1.3.0 material/server/model or external service. Server-backed. Not in Spotium. |
| CH-MI-06 | Tab bar and mini player | `PARTIAL` | `PARTIAL` | Base/partial code exists; Chroma 1.2/1.3 additions are missing or diverged (see sub-capabilities and Phase 1 matrix note). |
| CH-MI-07 | Add a tab and tab icons | `PARTIAL` | `PARTIAL` | Base/partial code exists; Chroma 1.2/1.3 additions are missing or diverged (see sub-capabilities and Phase 1 matrix note). |
| CH-MI-08 | Home redesign and settings | `PARTIAL` | `PARTIAL` | Base/partial code exists; Chroma 1.2/1.3 additions are missing or diverged (see sub-capabilities and Phase 1 matrix note). |
| CH-MI-09 | Search redesign and settings | `PARTIAL` | `PARTIAL` | Base/partial code exists; Chroma 1.2/1.3 additions are missing or diverged (see sub-capabilities and Phase 1 matrix note). |
| CH-MI-10 | Library redesign and settings | `PARTIAL` | `PARTIAL` | Base/partial code exists; Chroma 1.2/1.3 additions are missing or diverged (see sub-capabilities and Phase 1 matrix note). |
| CH-MI-11 | Playlist pages | `PARTIAL` | `PARTIAL` | Base/partial code exists; Chroma 1.2/1.3 additions are missing or diverged (see sub-capabilities and Phase 1 matrix note). |
| CH-MI-12 | Album pages | `PARTIAL` | `PARTIAL` | Base/partial code exists; Chroma 1.2/1.3 additions are missing or diverged (see sub-capabilities and Phase 1 matrix note). |
| CH-MI-13 | Artist pages | `PARTIAL` | `PARTIAL` | Base/partial code exists; Chroma 1.2/1.3 additions are missing or diverged (see sub-capabilities and Phase 1 matrix note). |
| CH-MI-14 | Liked Songs blue look | `EXISTS_IN_CHROMA` | `MISSING` | Absent from Spotium; independent implementation feasible, not started. |
| CH-MI-15 | Queue, Up Next and devices button | `PARTIAL` | `PARTIAL` | Base/partial code exists; Chroma 1.2/1.3 additions are missing or diverged (see sub-capabilities and Phase 1 matrix note). |
| CH-MI-16 | Profile page | `EXISTS_IN_CHROMA` | `MISSING` | Absent from Spotium; independent implementation feasible, not started. |
| CH-MI-17 | iPad layout | `UNKNOWN` | `UNKNOWN` | Spotium state not established; verify in source/screenshots/runtime. |
| CH-MI-18 | iPhone Duo compatibility | `UNKNOWN` | `UNKNOWN` | Spotium state not established; verify in source/screenshots/runtime. |
| CH-MI-19 | App language | `EXISTS_IN_CHROMA` | `MISSING` | Absent from Spotium; independent implementation feasible, not started. |
| CH-MI-20 | Welcome tour and first-run experience | `PARTIAL` | `PARTIAL` | Base/partial code exists; Chroma 1.2/1.3 additions are missing or diverged (see sub-capabilities and Phase 1 matrix note). |
| CH-MI-21 | Page transitions and interface polish | `MISSING_IN_SPOTIUM` | `MISSING` | Absent from Spotium; independent implementation feasible, not started. |
| CH-AC-01 | Themes (light theme and page colour themes) | `EXISTS_IN_CHROMA` | `BLOCKED` | Needs authorized Chroma 1.3.0 material/server/model or external service. Not in Spotium. |
| CH-AC-02 | Accent colour | `SHARED` | `IMPLEMENTED_UNVERIFIED` | Comparable code exists in Spotium source; no Spotify runtime evidence. |
| CH-AC-03 | AMOLED and true black | `SHARED` | `IMPLEMENTED_UNVERIFIED` | Comparable code exists in Spotium source; no Spotify runtime evidence. |
| CH-AC-04 | Liquid Glass appearance controls | `PARTIAL` | `PARTIAL` | Base/partial code exists; Chroma 1.2/1.3 additions are missing or diverged (see sub-capabilities and Phase 1 matrix note). |
| CH-AC-05 | App-wide font | `EXISTS_IN_CHROMA` | `BLOCKED` | Needs authorized Chroma 1.3.0 material/server/model or external service. Server-backed. Not in Spotium. |
| CH-AC-06 | Alternate app icons | `CONFLICT` | `CONFLICT` | Overlapping identifiers/implementations require one source-level merge; unverified on Spotify 9.2.8. |
| CH-AC-07 | Player background and cover presentation | `PARTIAL` | `PARTIAL` | Base/partial code exists; Chroma 1.2/1.3 additions are missing or diverged (see sub-capabilities and Phase 1 matrix note). |
| CH-AC-08 | Animated covers and artwork | `EXISTS_IN_CHROMA` | `BLOCKED` | Needs authorized Chroma 1.3.0 material/server/model or external service. Server-backed. Not in Spotium. |
| CH-AC-09 | Your own covers, clips and sharing | `EXISTS_IN_CHROMA` | `BLOCKED` | Needs authorized Chroma 1.3.0 material/server/model or external service. Server-backed. Not in Spotium. |
| CH-AC-10 | Artist and album logos, logo editor, logo effects | `EXISTS_IN_CHROMA` | `BLOCKED` | Needs authorized Chroma 1.3.0 material/server/model or external service. Server-backed. Not in Spotium. |
| CH-AC-11 | Looks | `EXISTS_IN_CHROMA` | `BLOCKED` | Needs authorized Chroma 1.3.0 material/server/model or external service. Server-backed. Not in Spotium. |
| CH-AC-12 | Lock-screen styles | `EXISTS_IN_CHROMA` | `BLOCKED` | Needs authorized Chroma 1.3.0 material/server/model or external service. Server-backed. Not in Spotium. |
| CH-AC-13 | Lyrics looks, text styles and lyric shaders | `PARTIAL` | `PARTIAL` | Base/partial code exists; Chroma 1.2/1.3 additions are missing or diverged (see sub-capabilities and Phase 1 matrix note). |
| CH-AC-14 | Player shaders, Visualizer and HDR | `EXISTS_IN_CHROMA` | `BLOCKED` | Needs authorized Chroma 1.3.0 material/server/model or external service. Server-backed. Not in Spotium. |
| CH-AC-15 | Tab-bar shaders and HDR | `EXISTS_IN_CHROMA` | `BLOCKED` | Needs authorized Chroma 1.3.0 material/server/model or external service. Server-backed. Not in Spotium. |
| CH-AC-16 | Shader authoring and on-device debugging | `EXISTS_IN_CHROMA` | `BLOCKED` | Needs authorized Chroma 1.3.0 material/server/model or external service. Server-backed. Not in Spotium. |
| CH-AC-17 | Small appearance and interface options | `PARTIAL` | `PARTIAL` | Base/partial code exists; Chroma 1.2/1.3 additions are missing or diverged (see sub-capabilities and Phase 1 matrix note). |
| CH-MP-01 | Audio effects engine and controls | `CONFLICT` | `CONFLICT` | Overlapping identifiers/implementations require one source-level merge; unverified on Spotify 9.2.8. |
| CH-MP-02 | Audio effect files (DDC, impulse responses, scripts) | `EXISTS_IN_CHROMA` | `BLOCKED` | Needs authorized Chroma 1.3.0 material/server/model or external service. Not in Spotium. |
| CH-MP-03 | Audio presets and preset library | `PARTIAL` | `PARTIAL` | Base/partial code exists; Chroma 1.2/1.3 additions are missing or diverged (see sub-capabilities and Phase 1 matrix note). |
| CH-MP-04 | AutoEq headphone corrections | `PARTIAL` | `PARTIAL` | Base/partial code exists; Chroma 1.2/1.3 additions are missing or diverged (see sub-capabilities and Phase 1 matrix note). |
| CH-MP-05 | Speed, pitch and reverb | `SHARED` | `IMPLEMENTED_UNVERIFIED` | Comparable code exists in Spotium source; no Spotify runtime evidence. |
| CH-MP-06 | Per-song and per-output settings | `MISSING_IN_SPOTIUM` | `MISSING` | Absent from Spotium; independent implementation feasible, not started. |
| CH-MP-07 | Volume and output controls | `UNKNOWN` | `UNKNOWN` | Spotium state not established; verify in source/screenshots/runtime. |
| CH-MP-08 | AutoMix | `EXISTS_IN_CHROMA` | `BLOCKED` | Needs authorized Chroma 1.3.0 material/server/model or external service. Server-backed. Not in Spotium. |
| CH-MP-09 | Sing | `EXISTS_IN_CHROMA` | `BLOCKED` | Needs authorized Chroma 1.3.0 material/server/model or external service. Server-backed. Not in Spotium. |
| CH-MP-10 | Stem mixer | `EXISTS_IN_CHROMA` | `BLOCKED` | Needs authorized Chroma 1.3.0 material/server/model or external service. Server-backed. Not in Spotium. |
| CH-MP-11 | Stage and spatial voice | `EXISTS_IN_CHROMA` | `BLOCKED` | Needs authorized Chroma 1.3.0 material/server/model or external service. Not in Spotium. |
| CH-MP-12 | Local files and Your Files | `CONFLICT` | `CONFLICT` | Overlapping identifiers/implementations require one source-level merge; unverified on Spotify 9.2.8. |
| CH-MP-13 | Sleep timer | `CONFLICT` | `CONFLICT` | Overlapping identifiers/implementations require one source-level merge; unverified on Spotify 9.2.8. |
| CH-MP-14 | Vibrations and Music Haptics | `SHARED` | `IMPLEMENTED_UNVERIFIED` | Comparable code exists in Spotium source; no Spotify runtime evidence. |
| CH-LS-01 | Word-by-word lyrics and karaoke | `SHARED` | `IMPLEMENTED_UNVERIFIED` | Comparable code exists in Spotium source; no Spotify runtime evidence. |
| CH-LS-02 | Lyrics sources and source picker | `PARTIAL` | `PARTIAL` | Base/partial code exists; Chroma 1.2/1.3 additions are missing or diverged (see sub-capabilities and Phase 1 matrix note). |
| CH-LS-03 | Lyrics translation | `CONFLICT` | `CONFLICT` | Overlapping identifiers/implementations require one source-level merge; unverified on Spotify 9.2.8. |
| CH-LS-04 | Pronunciation, romanisation and right-to-left lyrics | `PARTIAL` | `PARTIAL` | Base/partial code exists; Chroma 1.2/1.3 additions are missing or diverged (see sub-capabilities and Phase 1 matrix note). |
| CH-LS-05 | Line meanings (Genius) | `UNKNOWN` | `UNKNOWN` | Spotium state not established; verify in source/screenshots/runtime. |
| CH-LS-06 | Lock-screen lyrics | `EXISTS_IN_CHROMA` | `BLOCKED` | Needs authorized Chroma 1.3.0 material/server/model or external service. Not in Spotium. |
| CH-LS-07 | Landscape lyrics and player (Turn sideways) | `CONFLICT` | `CONFLICT` | Overlapping identifiers/implementations require one source-level merge; unverified on Spotify 9.2.8. |
| CH-LS-08 | Imported lyrics | `PARTIAL` | `PARTIAL` | Base/partial code exists; Chroma 1.2/1.3 additions are missing or diverged (see sub-capabilities and Phase 1 matrix note). |
| CH-LS-09 | Automatic lyric timing and Sync and Share | `EXISTS_IN_CHROMA` | `BLOCKED` | Needs authorized Chroma 1.3.0 material/server/model or external service. Server-backed. Not in Spotium. |
| CH-LS-10 | Rhyme highlighting | `EXISTS_IN_CHROMA` | `BLOCKED` | Needs authorized Chroma 1.3.0 material/server/model or external service. Not in Spotium. |
| CH-DA-01 | Music Recognition (Shazam) | `EXISTS_IN_CHROMA` | `BLOCKED` | Needs authorized Chroma 1.3.0 material/server/model or external service. Server-backed. Not in Spotium. |
| CH-DA-02 | Ambient sounds | `EXISTS_IN_CHROMA` | `BLOCKED` | Needs authorized Chroma 1.3.0 material/server/model or external service. Server-backed. Not in Spotium. |
| CH-DA-03 | Recaps | `EXISTS_IN_CHROMA` | `BLOCKED` | Needs authorized Chroma 1.3.0 material/server/model or external service. Not in Spotium. |
| CH-DA-04 | Listening stats | `UNKNOWN` | `UNKNOWN` | Spotium state not established; verify in source/screenshots/runtime. |
| CH-DA-05 | Playlist games | `EXISTS_IN_CHROMA` | `BLOCKED` | Needs authorized Chroma 1.3.0 material/server/model or external service. Not in Spotium. |
| CH-DA-06 | Podcasts and audiobooks | `MISSING_IN_SPOTIUM` | `MISSING` | Absent from Spotium; independent implementation feasible, not started. |
| CH-DA-07 | AI content marker | `EXISTS_IN_CHROMA` | `MISSING` | Absent from Spotium; independent implementation feasible, not started. |
| CH-EI-01 | Open in Chroma Safari web extension | `CONFLICT` | `CONFLICT` | Overlapping identifiers/implementations require one source-level merge; unverified on Spotify 9.2.8. |
| CH-EI-02 | Live Activity | `CONFLICT` | `CONFLICT` | Overlapping identifiers/implementations require one source-level merge; unverified on Spotify 9.2.8. |
| CH-EI-03 | Siri, Shortcuts, Action Button and Control Center | `CONFLICT` | `CONFLICT` | Overlapping identifiers/implementations require one source-level merge; unverified on Spotify 9.2.8. |
| CH-EI-04 | Web Player (Chroma Live) | `CONFLICT` | `CONFLICT` | Overlapping identifiers/implementations require one source-level merge; unverified on Spotify 9.2.8. |
| CH-EI-05 | Problem reports and crash reports | `EXISTS_IN_CHROMA` | `BLOCKED` | Needs authorized Chroma 1.3.0 material/server/model or external service. Server-backed. Not in Spotium. |
| CH-EI-06 | In-app updates and What's New | `UNKNOWN` | `UNKNOWN` | Spotium state not established; verify in source/screenshots/runtime. |
| CH-EI-07 | Settings backup, export, import and reset | `PARTIAL` | `PARTIAL` | Base/partial code exists; Chroma 1.2/1.3 additions are missing or diverged (see sub-capabilities and Phase 1 matrix note). |
| CH-EI-08 | Discord account linking | `EXISTS_IN_CHROMA` | `BLOCKED` | Needs authorized Chroma 1.3.0 material/server/model or external service. Server-backed. Not in Spotium. |
| CH-EI-09 | Hardware keyboard shortcuts | `UNKNOWN` | `UNKNOWN` | Spotium state not established; verify in source/screenshots/runtime. |
| CH-EI-10 | AirPods gestures and head gestures | `CONFLICT` | `CONFLICT` | Overlapping identifiers/implementations require one source-level merge; unverified on Spotify 9.2.8. |
| CH-EI-11 | Compatibility guards and environment checks | `MISSING_IN_SPOTIUM` | `MISSING` | Absent from Spotium; independent implementation feasible, not started. |
| CH-AS-01 | Chroma account and sign-in | `EXISTS_IN_CHROMA` | `BLOCKED` | Needs authorized Chroma 1.3.0 material/server/model or external service. Server-backed. Not in Spotium. |
| CH-AS-02 | Chroma Plus membership and pass | `EXISTS_IN_CHROMA` | `BLOCKED` | Needs authorized Chroma 1.3.0 material/server/model or external service. Server-backed. Not in Spotium. |
| CH-AS-03 | Account management, devices and data rights | `EXISTS_IN_CHROMA` | `BLOCKED` | Needs authorized Chroma 1.3.0 material/server/model or external service. Server-backed. Not in Spotium. |
| CH-AS-04 | Support and donations | `EXISTS_IN_CHROMA` | `MISSING` | Absent from Spotium; independent implementation feasible, not started. |
| CH-AS-05 | Privacy and usage controls | `PARTIAL` | `PARTIAL` | Base/partial code exists; Chroma 1.2/1.3 additions are missing or diverged (see sub-capabilities and Phase 1 matrix note). |

## 3. Sub-capability breakdown (distinct capabilities tracked separately)

| Sub-ID | Capability | Feature | v4 status | What is missing / next check |
|---|---|---|---|---|
| CH-MI-04.a | Hub store browse/shelves/kind filters | CH-MI-04 | `BLOCKED` | No Spotium source; server/Plus; needs authorized access. |
| CH-MI-04.b | Hub item detail/install/heart | CH-MI-04 | `BLOCKED` | No Spotium source; server/Plus. |
| CH-MI-04.c | Maker/people and Shared by You (live/pending review) | CH-MI-04 | `BLOCKED` | No Spotium source; requires account/server. |
| CH-MI-04.d | Hub search | CH-MI-05 | `BLOCKED` | Conflicting copy (U-03); server/Plus. |
| CH-MI-05.a | Settings search | CH-MI-05 | `UNKNOWN` | Documented 1.0.0-beta.1; existence in 1.3.0 not confirmed. |
| CH-MI-05.b | Kind list search / sort/filter | CH-MI-05 | `BLOCKED` | Server-backed store; no Spotium source. |
| CH-MI-06.a | Tab bar and mini player (free) | CH-MI-06 | `PARTIAL` | Base tab bar exists; 1.2 free-for-everyone and 1.3 glass colours/depth changes unverified. |
| CH-MI-06.b | Tab-bar shaders/HDR | CH-MI-06 | `BLOCKED` | No shader store in Spotium; Plus. |
| CH-MI-06.c | Tab bar taps haptics | CH-MI-06 | `MISSING` | Key/class only in C13; not in Spotium. |
| CH-MI-11.a | Playlist page redesign | CH-MI-11 | `PARTIAL` | Base present; 1.2 headers/1.3 changes unverified. |
| CH-MI-11.b | Search in playlists / pull-to-find | CH-MI-11 | `MISSING` | 1.3 addition; keys `playlist.pullToFind`, search UI strings; not in Spotium. |
| CH-MI-11.c | Playlist games entry | CH-MI-11 | `BLOCKED` | Games rules/entry partly unknown (U-07); depends on Sing/Plus for With Music. |
| CH-MI-12.a | Album page/header/countdown | CH-MI-12 | `PARTIAL` | Base page exists; 1.2 header/countdown not verified in Spotium. |
| CH-MI-12.b | Cover sources and source order | CH-MI-12 | `BLOCKED` | `album.coverSources` (1.3); needs cover pipeline/server. |
| CH-MI-13.a | Artist page/shelves/round play | CH-MI-13 | `PARTIAL` | Base present; 1.3 shelves/round play/picture sources missing. |
| CH-MI-13.b | Artist Looks/clips | CH-MI-13 | `BLOCKED` | Looks/server; Plus. |
| CH-MI-14.a | Liked Songs blue look and shade picker | CH-MI-14 | `MISSING` | 1.3 free look; class/key evidence only; no Spotium source. |
| CH-MI-15.a | Queue / Up Next | CH-MI-15 | `PARTIAL` | Base queue exists; 1.3 changes unverified. |
| CH-MI-15.b | Devices button / device list | CH-MI-15 | `PARTIAL` | 1.2 devices-button label and 1.3 changes not verified. |
| CH-AC-06.a | 41 Chroma alternate looks + primary DiscoChroma | CH-AC-06 | `CONFLICT` | Spotium has 73 icons and cyan primary; preserve Chroma IDs/looks, apply Spotium branding via replacement records. |
| CH-AC-06.b | Icon picker UI | CH-AC-06 | `IMPLEMENTED_UNVERIFIED` | Spotium picker exists (static/harness tests), not device-verified. |
| CH-AC-10.a | Own logos + editor (background removal/trim/recolour/resize) | CH-AC-10 | `MISSING` | 1.2 feature; no Spotium source. |
| CH-AC-10.b | Logo effects / server shader compile | CH-AC-10 | `BLOCKED` | 1.3; `/api/app/logo-shaders/compile`; Plus. |
| CH-AC-10.c | Shared logos / Community source | CH-AC-10 | `BLOCKED` | Server-backed; Plus; sharing logo row lock-marked. |
| CH-AC-11.a | Looks picker (shared Looks) | CH-AC-11 | `BLOCKED` | Server/Plus; sharing paused per copy. |
| CH-AC-11.b | Look editor / hearts | CH-AC-11 | `BLOCKED` | Server-backed; class evidence (`SGRLookEditor`, `SGLookDraft`). |
| CH-AC-13.a | Lyric looks/text styles | CH-AC-13 | `PARTIAL` | Base lyric style exists; 1.3 styles/shaders missing. |
| CH-AC-13.b | Lyric shaders | CH-AC-13 | `BLOCKED` | `/api/app/lyrics-shaders`; Plus; no Spotium shader store. |
| CH-AC-14.a | Player shaders | CH-AC-14 | `BLOCKED` | Compiled Metal/shader stores; Plus; no Spotium source. |
| CH-AC-14.b | Visualizer (music-reactive background) | CH-AC-14 | `BLOCKED` | Compiled; Plus per public notes. |
| CH-AC-14.c | HDR shader support | CH-AC-14 | `BLOCKED` | 1.3; requires HDR screen and shader stores. |
| CH-LS-02.a | Lyrics source roster/order | CH-LS-02 | `PARTIAL` | Spotium providers differ from Chroma 1.3 roster (U-05); must preserve Chroma order/add Spotium LRC additively. |
| CH-LS-02.b | Source picker + timing shift (hold lyrics button) | CH-LS-02 | `PARTIAL` | Spotium has source UI; exact Chroma hold gesture/order unverified. |
| CH-LS-03.a | Community translation (Musixmatch) + user Gemini key | CH-LS-03 | `MISSING` | Spotium translation layer differs; no Gemini-key flow in current source. |
| CH-LS-03.b | Saved translations / multi-provider layer (Spotium addition) | CH-LS-03 | `IMPLEMENTED_UNVERIFIED` | 10 adapted PwEevee files; harness-built only; on-device translation is a placeholder. |
| CH-LS-08.a | Import LRC / paste / remove imported lyrics | CH-LS-08 | `PARTIAL` | Spotium imported `.lrc` exists; Chroma import rows incl. one lock-marked (U-19). |
| CH-LS-09.a | On-device word timing model and automatic timing | CH-LS-09 | `BLOCKED` | Model download `/api/app/lyrics-timing/model/%d`; compiled `SGAlign*`; Plus. |
| CH-LS-09.b | Sync and Share | CH-LS-09 | `BLOCKED` | Server upload `/api/app/lyrics-timing`; Plus. |
| CH-MP-01.a | DSP engine/EQ/effects cards | CH-MP-01 | `CONFLICT` | Spotium has independent `SGDSP*` engine + 5 adapted PwEevee files; merge with Chroma `SGDSP*`, preserve gates. |
| CH-MP-01.b | Plus gate on audio effects | CH-MP-01 | `MISSING` | Spotium has 0 Chroma Plus gates; must preserve Chroma gate; never bypass. |
| CH-MP-03.a | Local presets (Spotium/PwEevee) | CH-MP-03 | `IMPLEMENTED_UNVERIFIED` | Adapted PwEevee preset files; harness build only. |
| CH-MP-03.b | Chroma built-in presets/store/community/likes | CH-MP-03 | `BLOCKED` | Server `/api/app/audio/*`; Plus. |
| CH-MP-04.a | AutoEq correction engine (Spotium) | CH-MP-04 | `IMPLEMENTED_UNVERIFIED` | Adapted `AutoEq.m`; harness build only. |
| CH-MP-04.b | Chroma headphone list/community preset sync | CH-MP-04 | `BLOCKED` | Server; Plus. |
| CH-MP-05.a | Speed/pitch/reverb engine | CH-MP-05 | `IMPLEMENTED_UNVERIFIED` | `SpeedPitch.x`, gain hooks exist; Playback/runtime unverified. |
| CH-MP-05.b | Per-song/per-output persistence and Plus scope | CH-MP-05 | `MISSING` | No Spotium memory; Chroma gate scope unresolved (U-12/U-16). |
| CH-MP-09.a | Sing controller/model pipeline | CH-MP-09 | `BLOCKED` | Compiled-only; models; Plus; iOS 18+/device requirements; PwEevee Sing held. |
| CH-MP-09.b | Model picker (Sing along / Stem mixer / Studio), fade-in | CH-MP-09 | `BLOCKED` | 1.3 additions; model download `/api/app/sing/model/*`. |
| CH-MP-10.a | Stem mixer faders | CH-MP-10 | `BLOCKED` | Compiled-only; stem list conflict U-06. |
| CH-MP-11.a | Stage spatial voice/venues/head tracking | CH-MP-11 | `BLOCKED` | Compiled-only; Plus; CoreMotion/AirPods. |
| CH-MP-12.a | Local Files discovery/tags/playback/edit (Spotium) | CH-MP-12 | `IMPLEMENTED_UNVERIFIED` | Spotium `Shared/LocalFiles/*`; simulator tests only; overlaps Chroma `SGLocal*`/`SGRLocal*` -> CONFLICT at feature level. |
| CH-MP-12.b | Chroma local library/tags/match + Your Files | CH-MP-12 | `BLOCKED` | Compiled-only; 1.2/1.3 additions; needs Chroma source/authorization. |
| CH-MP-12.c | LocalFilesShareExtension (stock 9.2.8) | CH-MP-12 | `MISSING` | Stock 9.2.8 extension absent from 9.2.4 Spotium base; comes with correct base. |
| CH-MP-13.a | Timer backend/fade (Spotium) | CH-MP-13 | `CONFLICT` | Independent `SleepTimer`/`SpotifySleepTimer`/`SpotiumSleepTimerIntent`; overlaps Chroma `SGSleep*`; harness tests only. |
| CH-MP-13.b | Chroma Live Activity timer control/intents | CH-MP-13 | `BLOCKED` | Compiled 1.3 extension/actions; Plus scope partly unresolved (U-19). |
| CH-MP-14.a | Vibrations/Music Haptics base | CH-MP-14 | `IMPLEMENTED_UNVERIFIED` | Base haptics exists; harness tests; no device run. |
| CH-MP-14.b | Tab bar taps | CH-MP-14 | `MISSING` | 1.3 key `haptics.tabs`/`SGTabTap`; not in Spotium. |
| CH-EI-01.a | Safari extension routing/content | CH-EI-01 | `CONFLICT` | Both sides have `SpotifyGlassLinks.appex`/`com.spotify.client.links`/`SGLinksHandler`; one appex must win. |
| CH-EI-02.a | Live Activity views (Lyrics/Queue/Panel) + actions | CH-EI-02 | `CONFLICT` | Both sides build `com.spotify.client.liveactivity`; one merged widget needed; Chroma 10 actions vs Spotium build. |
| CH-EI-03.a | Chroma 9 SG* App Intents | CH-EI-03 | `CONFLICT` | Preserve all Chroma intents; Spotium has 5 `Spotium*` intents; merge metadata. |
| CH-EI-03.b | Spotium Like/PlayPause/Next/Previous/SleepTimer intents | CH-EI-03 | `IMPLEMENTED_UNVERIFIED` | Swift typecheck/extension build only; no Shortcuts app/device test. |
| CH-EI-04.a | Chroma Live Web Player (chroma.pw-backed, Plus) | CH-EI-04 | `BLOCKED` | Server `/api/app/live/*`; Plus; compiled-only. |
| CH-EI-04.b | Spotium LAN Web Player + Cloudflare Quick Tunnel | CH-EI-04 | `IMPLEMENTED_UNVERIFIED` | Spotium classes/tests (simulator/browser); conflict with `SGWebPlayer*` prefix; no device run. |
| CH-EI-07.a | Local settings export/import/reset | CH-EI-07 | `IMPLEMENTED_UNVERIFIED` | Spotium `App/About/Backup.m`; no device run. |
| CH-EI-07.b | Chroma cloud backup/restore (Plus) + presets in backup | CH-EI-07 | `BLOCKED` | Server `/api/app/settings-backup`; Plus. |
| CH-DA-01.a | Shazam listening/matching | CH-DA-01 | `BLOCKED` | ShazamKit/service; Plus; microphone; no Spotium source. |
| CH-DA-01.b | Previous Finds + local recording settings | CH-DA-01 | `BLOCKED` | Server history + local options; compiled-only. |
| CH-DA-02.a | Ambient catalog/scenes/sounds/mix/timer | CH-DA-02 | `BLOCKED` | Server catalog/files; Plus; no Spotium source. |
| CH-DA-03.a | Yearly recap (free) | CH-DA-03 | `BLOCKED` | Compiled recap/content pipeline; no Spotium source. |
| CH-DA-03.b | Weekly/monthly recaps (Plus), poster/archive | CH-DA-03 | `BLOCKED` | Compiled + Plus; no Spotium source. |
| CH-DA-05.a | Six playlist games | CH-DA-05 | `BLOCKED` | Rules/scoring/entry partially unknown (U-07); compiled classes only. |
| CH-DA-05.b | Finish the Lyric With Music mode | CH-DA-05 | `BLOCKED` | Depends on Sing/Plus. |

## 4. UI coverage matrix

- Screens in `chroma-screen-hierarchy.json`: **80** (2 added by Phase 3 visual intake: CH-SCR-079 Spatial voice settings, CH-SCR-080 Audio preset detail); **24** have visual reference evidence, **56** remain `NOT_FOUND`. Paths: 72 `INFERRED_UNCONFIRMED`, 5 `PARTIALLY_OBSERVED`, 2 `OBSERVED`, 1 `OBSERVED_INLINE`.
- Screenshot rows: **56** (original 42 + Phase 2 CH-SS-043..053 + Phase 3 CH-SS-054..056), covering **85/85** feature IDs; real-device received **0**, reviewed **0**. Visual-reference availability: 25 rows have visual evidence (14 `EVIDENCE_FOUND`, 10 `PARTIAL_EVIDENCE`, 1 `SUPPLEMENTARY_EVIDENCE`), 31 `NOT_FOUND`.
- Screens with visual evidence: **24** (19 `EVIDENCE_FOUND`, 3 `SUPPLEMENTARY_EVIDENCE`, 2 `PARTIAL_EVIDENCE`), all from official clips and/or unconfirmed local stills; none counts as a real-device observation.
- Spotium UI screens observed from source/harness only: Mod Settings root and pages, Web Player page, Local Files pages, App icon picker, banner/Mod Info, Live Activity widget, Links appex, onboarding/tour. **None viewed on a device against Spotify.**

| UI area | Chroma screens | Screenshot rows | Spotium current UI status |
|---|---:|---:|---|
| Main tabs/Home/Search/Library/player | 18 | 8 | Base redesigned/native UI present; 1.2/1.3 additions partial |
| Playlist/album/artist/Liked/queue/profile | 10 | 7 | Base pages present; 1.3 additions missing |
| Lyrics/landscape/lock screen | 7 | 7 | Base karaoke; Spotium landscape free vs Chroma Plus; no Chroma lock styles |
| Settings/Appearance/Themes/Looks/Icons/Fonts/Shaders | 14 | 11 | Partial appearance; Themes/Looks/shaders missing |
| Audio effects/Sing/Stage/AutoMix/Vibrations/Local files | 14 | 11 | DSP base + PwEevee additions; Sing/Stage/AutoMix missing |
| Hub/Recognition/Ambient/Recaps/Games/Podcasts/AI | 10 | 7 | Hub/Recognition/Ambient/Recaps/Games missing; podcasts missing |
| Account/Plus/Privacy/Backup/Language/Tour/Updates/About | 11 | 6 | Partial (export/import, updates, privacy); account/Plus/cloud missing |
| Extensions/system surfaces | 6 | 5 | Links + Live Activity + Shortcuts exist in Spotium with conflicts |

## 5. Component preservation matrix

| Component group | Approach | Readiness | Blocker / note |
|---|---|---|---|
| C13 main dylib systems | `REQUIRES_AUTHORIZED_COMPONENT` / independent implementation | BLOCKED | No 1.3.0 source/kit/permission; compiled binary not licensed for reuse |
| AutoMix helpers | `REQUIRES_AUTHORIZED_COMPONENT` | BLOCKED | Byte-identical compiled helpers; private SonicKit; Premium gate |
| Links Safari extension | `REBUILD_FROM_AVAILABLE_SOURCE` (or independent, choose one) | CONFLICT | Spotium appex already written independently; must unify with Chroma behavior/branding decision |
| Live Activity appex + App Intents | `REBUILD_FROM_AVAILABLE_SOURCE` base / `REQUIRES_AUTHORIZED_COMPONENT` 1.3 actions | CONFLICT | One extension; preserve Chroma actions/gates; source-built |
| Icon PNGs + icon catalog payload | `REQUIRES_AUTHORIZED_COMPONENT` for Chroma artwork | BLOCKED | Artwork/redistribution rights unestablished; kit payload protected and hash-mismatched |
| Stock Spotify 9.2.8 files + Chroma modifications | `REBUILD_FROM_AVAILABLE_SOURCE` | READY INPUT (clean 9.2.8 base present in user Downloads), Chroma modifications BLOCKED | User must supply authorized base; no IPA built here |
| Removed stock Watch files | `PRESERVE_EXISTING_COMPONENT` (stock removal rule) | READY per gate | Must stay absent |
| Server endpoints/content | `REQUIRES_EXTERNAL_SERVICE` | BLOCKED | No chroma.pw agreement/access |
| Models (Sing/stem/timing) + third-party lyric/translation services | `REQUIRES_EXTERNAL_SERVICE` / `BLOCKED` | BLOCKED | Model licences and terms not established |

## 6. Dependency readiness matrix

| Dependency | Needed by | Readiness | Evidence / what is missing |
|---|---|---|---|
| Authorized Chroma 1.3.0 source or kit + written permission | Most compiled-only features | **BLOCKED** | No 1.3.0 source/kit; kit is 1.2.0/9.2.4; 5/54 match C13 |
| Spotify 9.2.8 base IPA | Build/test target | **AVAILABLE (user-supplied)** | Clean 9.2.8 base recorded in `outputs/chroma-1.3.0-component-inventory.json`; not in workspace |
| Spotium source on 9.2.8 hooks | All Spotium/PwEevee additions | **NOT READY** | 9.2.4 target; private hooks unverified on 9.2.8 |
| chroma.pw API contracts/entitlements | Hub, Looks, timing, ambient, Live, themes, songs, recognition, backup, models | **BLOCKED** | Endpoint strings only; no agreement or server tests |
| Chroma account/Plus entitlement service | 20 whole Plus features + mixed parts | **BLOCKED** | Must never bypass/spoof; no account access |
| Sing/stem/timing CoreML models | CH-MP-09/10, CH-LS-09 | **BLOCKED** | Device-bound download links; no model files/licences |
| Third-party lyric/translation/recognition services | CH-LS-02/03/05, CH-DA-01 | **EXTERNAL** | Musixmatch, LRCLIB, Genius, Spicy, KuGou, QQ, NetEase, Bini, Unison, Gemini, Shazam terms apply |
| Apple frameworks/private hooks | Player, extensions, CoreMotion, ShazamKit, etc. | **VERSION-SENSITIVE** | Verify each hook on 9.2.8 |
| PwEevee modules | Spotium additions | **PARTIAL** | 10 owner-authorized adapted files in tree; rest held/excluded |
| Screenshots | UI verification | **PENDING_SCREENSHOT** | 0 of 56 real-device rows received or analysed; 44 Desktop visual files inspected (31 official clips, 13 stills; 25 rows have visual reference evidence) |
| Signing/device environment | Runtime tests | **BLOCKED** | No certificate/profile observed in prior report; no device test run |

## 7. Compatibility matrix (Spotify 9.2.4 vs 9.2.8)

| Area | Spotify 9.2.4 (C12, kit, public, Spotium) | Spotify 9.2.8 (C13) | Risk |
|---|---|---|---|
| Main app version | 9.2.4.2656 (920402656) | 9.2.8.2985 (920802985) | Private hooks/classes may differ |
| Clean base size | 165,540,314 B | 169,137,134 B | Different stock layout |
| Chroma main dylib | 15,251,296 B, 906 classes | 19,059,088 B, 1,070 classes | Not interchangeable |
| Extensions | 5 appex; no Links; no LocalFilesShareExtension | 7 appex; adds Links + stock LocalFilesShareExtension | Extension registration/stock differences |
| Info.plist | 9.2.4 build values; Chroma kit plist overrides | 9.2.8 values; Chroma plist overrides | Stock differences plus Chroma keys |
| App Intents metadata | 1.2.0 metadata | 1.3 metadata, 10 Live Activity actions | Metadata must be regenerated |
| Hooks in Spotium/PwEevee | Verified only statically/simulator against 9.2.4 | Not verified | Do not assume 9.2.4 hooks exist on 9.2.8 |
| Public docs target | 9.2.4 | No public docs for 9.2.8; C13 evidence only | Version conflict U-02 |

## 8. Testing readiness matrix

| Test class | Readiness | What can run now | What cannot |
|---|---|---|---|
| Static source/gate/branding checks | **READY (read-only)** | JSON/ID checks, branding audit, layer check, existing harness scripts that do not mutate state | Running full pipeline would create files/IPAs and is out of scope |
| Reconstructed-candidate static gate | **BLOCKED** | None (no candidate; kit wrong version) | `verify-reconstruction.py --candidate` without authorized inputs |
| Runtime Spotify tests | **BLOCKED** | None (no signed device build, no 9.2.8 build, no authorized Chroma install) | Launch, navigation, playback, lyrics, audio, extensions, gating |
| Visual screenshot comparison | **BLOCKED** | None (0 screenshots) | All visual tests |
| Server/entitlement tests | **BLOCKED** | None | All Plus/server features |

## 9. Spotium-only and PwEevee-only capabilities (outside Chroma parity)

Keep these unless the user decides otherwise; they are not part of the 85 Chroma features:

- LAN Web Player + Cloudflare Quick Tunnel (second-screen page), AdBlock/privacy, Local Files browser/edit, saved translations/cloud translation layer, romanization + manual lyric delay, onboarding/branding/banner/73-icon picker, free head gestures, sleep-timer fade, Spotium `Spotium*` Shortcuts, local settings export/import, Open in Spotify Safari routing, Live Activity Spotium build, free landscape player.
- PwEevee-main 3.6.2 modules (530 files; many held/excluded): Sing/AutoMix/fonts/animated artwork/lock styles/visualizer/LocalFiles overlays/listening stats/stats.fm/Wrapped/concerts/Connect/Lossless/Downloads/alpha index/compatibility/haptics extras/navigation extras etc. Only the ten owner-authorized adapted files are in Spotium; the rest stay held or excluded per `outputs/chroma-feature-matrix.md` §4.
- **Phase 4 confirmation:** `9tmvx3.ipa` (Taurus 0.60.6 / Spotify 9.1.90) contains `SpotifyAudioProbe.dylib` (CH-IPC-011), the SAP/Taurus native Downloads engine, and ElleKit 1.1.3 as `CydiaSubstrate.framework` (CH-IPC-013). These are legacy PwEevee/Taurus components outside the 85-feature Chroma parity set and are **absent from Chroma 1.3.0**. Do not add them to Chroma parity status; Downloads remains a PwEevee-only capability. PwEevee's Desktop Chroma IPA is a branding-only main-dylib variant with no new feature scope.

## 10. Blockers summary

1. **No authorized Chroma 1.3.0 source/kit or permission** — blocks nearly every Chroma-only feature and any faithful component preservation.
2. **No chroma.pw server access/agreement** — blocks Hub, Looks, timing sharing, ambient, Live, themes sharing, recognition history, logo compile, cloud backup, Plus verification, models.
3. **Spotify 9.2.8 compatibility unverified** for all Spotium/PwEevee code (9.2.4 target).
4. **Extension/class/key conflicts** in Links, Live Activity, App Intents, `SGDSP*`, `SGWebPlayer*`, `SGLocal*`, sleep timer, landscape, `SGLook*`, `SGHead*`, icons/branding.
5. **No real-device screenshots** (0/56 pending; 44 Desktop visual files inspected but only 25 rows have reference evidence and 0 are real-device captures) and **no device runtime evidence** (0 features `VERIFIED_IMPLEMENTED`).
6. **Licensing/provenance** for Chroma code/assets, icon artwork, models, third-party components and PwEevee/Taurus-identical files not established.
7. **The supplied kit is 1.2.0 for Spotify 9.2.4** and its icon payload hashes mismatch (protected); not a 1.3.0 base.

---

## 11. Phase 3 visual evidence intake addendum (21 December 2026)

The Desktop reference folder `~/Desktop/PwEevee UI's` (S24) was inspected read-only (44 visual files: 31 official homepage clips SHA-256-verified against live chroma.pw media; 13 device-framed WebP stills with unconfirmed provenance; 2 exact duplicates; plus 5 IPA variants and 1 kit copy not used as visual evidence). Full analysis: `docs/research/chroma/chroma-ui-evidence-analysis.md`.

### 11.1 Status counts after re-evaluation

| v4 status | Before | After | Change |
|---|---:|---:|---|
| `VERIFIED_IMPLEMENTED` | 0 | 0 | 0 |
| `IMPLEMENTED_UNVERIFIED` | 6 | 6 | 0 |
| `PARTIAL` | 22 | 22 | 0 |
| `MISSING` | 9 | 9 | 0 |
| `CONFLICT` | 12 | 12 | 0 |
| `BLOCKED` | 29 | 29 | 0 |
| `UNKNOWN` | 7 | 7 | 0 |
| **Total** | **85** | **85** | **0** |

**No Spotium v4 implementation status changed.** The new evidence is visual reference material for **Chroma's** UI (or unconfirmed local stills); it does not add Spotium source code, device/runtime results, network/server behaviour or Plus entitlement evidence. Per the status rules, a Chroma screenshot/clip, a matching icon/control, or a UI mockup cannot make a Spotium feature `VERIFIED_IMPLEMENTED`, `IMPLEMENTED_UNVERIFIED` or even establish parity. Runtime-verified features remain **0**.

### 11.2 Re-evaluated entries (requirements refined, statuses unchanged)

| Feature / area | v4 status (unchanged) | What the visual evidence changes for reconstruction / verification |
|---|---|---|
| CH-MI-01 Redesigned UI | `CONFLICT` | Official clips confirm the Redesigned look composition (glass tab bar/mini player, grouped settings, full-bleed album/artist headers, cover-derived tints) and a `Chroma` / `Spotify-like` preview card; still no real-device 1.3.0 capture, no Native-look screenshot, no light mode. Merge conflict remains. |
| CH-MI-03 Chroma Settings | `PARTIAL` | Appearance/Audio effects/Tab bar/Vibrations/Spatial voice pages are visually documented, but the settings root, search, row set and Plus markers remain unobserved; preserve Chroma settings as primary and port Spotium pages additively. |
| CH-AC-01 Themes | `BLOCKED` (unchanged) | Clips show cover-coloured pages, not a Themes page or light theme; no status upgrade. Reconstruction requirement is clarified: separate page-colour follower from explicit Themes/light mode. |
| CH-AC-02 / 04 / 05 / 06 / 07 / 17 Appearance | Unchanged (see §2: `IMPLEMENTED_UNVERIFIED`, `PARTIAL`, `BLOCKED`, `CONFLICT`) | Accent swatches, top-edge modes, inline font cards, `All icons 35` picker, glass/tint/reacts-to-touch controls, player cover presentation and small options are now visually observed in Chroma. `All icons 35` vs 41 compiled alternates adds a concrete verification item (U-08). None of this proves Spotium parity. |
| CH-MP-01 / 02 / 04 / 06 / 07 / 14 Audio/playback/haptics | Unchanged (see §2) | Effects page layout, 15-band EQ, presets, AutoEq search/variants, output control, convolver/DDC rows, Vibrations UI observed. Audio output, DSP correctness, persistence and Plus gating remain unverified; no audio test was possible. |
| CH-MP-05 Speed/pitch/reverb | `IMPLEMENTED_UNVERIFIED` (unchanged) | `speed-pitch.webp` does not show speed/pitch controls (U-28); visual evidence is only supplementary via player stills. Verification still needs CH-SS-015 on a real device. |
| CH-MP-09 / 11 Sing / Stage / Spatial voice | `BLOCKED` (unchanged) | `sing.webp` shows only an unlabelled vertical fader; Spatial voice settings page (toggle, Distance/Room/Back in front After/Instruments width, orbit preview) is observed in an official clip but parent/relation to Stage, stem list and Plus lock are unknown (U-27, U-06). New screen CH-SCR-079/row CH-SS-056; architecture must not assume Spatial voice = Stage. |
| CH-LS-06 Lock-screen lyrics | `BLOCKED` (unchanged) | Official clip shows one lyric lock-screen style; no style picker or free/Plus state. New still `live-activity.webp` queue/timer panel identity unresolved (U-29). |
| CH-EI-02 Live Activity | `CONFLICT` (unchanged) | Visual refs are stills only; Dynamic Island, views (Lyrics/Queue/Controls), timer controls and Plus/free state are not established. Existing extension conflict and single-extension requirement stand. |
| CH-DA-04 Listening stats | `UNKNOWN` (unchanged) | Chroma's Listening stats screen is now visually observed (`stats.mp4`: Week/Month/Year/All, date range, totals, bar chart, top artists/songs), which says nothing about Spotium's tree; state stays `UNKNOWN` until Spotium source review. |
| CH-AC-06 App icons | `CONFLICT` (unchanged) | UI says `All icons 35`, C13 has 41 compiled alternates / 42 preview names; 15 names visible. Icon count/names and protected payload remain unresolved; visual design does not supply reusable Chroma artwork. |

### 11.3 New evidence gaps carried into v4 verification

- Real-device screenshots remain **0 / 56**; visual coverage is 25 rows with reference evidence and 31 `NOT_FOUND`; 24 of 80 screens have visual references.
- Missing categories: light mode, iPad/iPhone Duo, onboarding/first-run, error/loading/empty states, dialogs/alerts/context menus, Dynamic Island, Plus/free gates, full catalogues (icons/presets/headphones/languages), and all audio/DSP/runtime behaviours.
- New unknowns U-25..U-29 (stills provenance, Desktop IPA variants, Spatial voice vs Stage, `speed-pitch.webp` mismatch, Live Activity queue/timer panel) and updates to U-08/U-13/U-15/U-16/U-19/U-20 are recorded in `chroma-unknowns.md`.
- The most useful additional screenshots are prioritised in `docs/research/chroma/chroma-ui-evidence-analysis.md` §8 (CH-SS-001, 002, 005, 006, 007, 015, 017, 021, 016, 009, 025, 035, 038, 047, 046); they refine Phase 1–2 UI work packages without changing v4 implementation status.

---

## 12. Phase 4 IPA forensics addendum (21 December 2026)

The five Desktop IPAs were independently extracted read-only and catalogued (S25; 4,871 files; 16 component records `CH-IPC-001..016`; report `docs/research/chroma/chroma-ipa-forensics.md`; machine-readable `outputs/ipa-forensics/`). xkvm was inspected from source only (S26) and not used. **No Spotium v4 implementation status changed: counts remain 0 `VERIFIED_IMPLEMENTED`, 6 `IMPLEMENTED_UNVERIFIED`, 22 `PARTIAL`, 9 `MISSING`, 12 `CONFLICT`, 29 `BLOCKED`, 7 `UNKNOWN`; runtime-verified features remain 0.**

- **U-26 — partially resolved.** `chroma-1.3.0.ipa` and `chroma-1.3.0-no-duo.ipa` are byte-identical ZIP containers; their payloads, and `chroma-1.3.0-only-duo.ipa`'s payload, are file-for-file byte-identical to workspace C13 reference (`23b7fa30…`); only 7 ZIP entry timestamps differ. `chroma-1.3.0-pweevee.ipa` matches C13 in 1,032/1,033 files (only main dylib branding/signature differs). Any of standard/no-duo/only-duo can serve as the canonical static 1.3.0 payload; variant names do not correspond to Duo/iPad payload differences. Official authority/authorization and release status remain open under U-01/U-02/U-04/U-30.
- **`9tmvx3.ipa` is not a parity baseline.** It is legacy Taurus 0.60.6 on Spotify 9.1.90 (CH-IPC-010, 012, 014, 015, 016), with third-party ElleKit 1.1.3 as `CydiaSubstrate.framework` (CH-IPC-013) and the SAP/Taurus native Downloads engine `SpotifyAudioProbe.dylib` (CH-IPC-011). It does not satisfy any Chroma 1.3.0 gap by itself, and its legacy architectural evidence does not upgrade any feature above.
- **Component preservation matrix update (§5):** exact C13-matching payload confirms the component set — main dylib, 3 helper dylibs, Chroma Links and Live Activity appex, 206 icon PNGs (41 alternates), 5 modified stock files, 7 appex total. Host wiring uses weak `@rpath` load commands (no standalone filter plist); AutoMix helpers are weak-private-SonicKit in-process dylibs referenced by main-dylib strings. Licensing/authorized-source blockers in §5 are unchanged; no compiled component was added to source.
- **Extension conflicts (§5 / §6):** the extracted Links appex (`com.spotify.client.links`, MV3 v1.0, `SGLinksHandler`, 5 icons) and Live Activity appex (`com.spotify.client.liveactivity`, 492,048 B, controls like/sing/sleepTimer, `SGShortcutsBridge`) are the concrete C13 components that Spotium's independent extensions must merge with; stock `LocalFilesShareExtension.appex` is part of the Spotify 9.2.8 base (not Chroma-authored) and is absent from C12/kit/9.2.4.
- **Dependency readiness (§6):** no change to BLOCKED status for authorized Chroma 1.3.0 source/kit, chroma.pw access, models, device signing/runtime, screenshots and licence clearance. IPA extraction supplies static provenance only, not source, server contracts, models or runtime evidence.
- **Unknowns added/updated:** new U-30 (9tmvx3 and PwEevee-variant provenance); updates to U-08 (206 icon PNGs/41 alternates confirmed in payload; kit icon blobs still protected), U-17 (main app min iOS 16.1, SDK 27.0, Info.plist keys, 18 host entitlements statically visible) and U-04 (no source/licence granted). See `chroma-unknowns.md`.

## 13. Phase 5 addendum — Vitrine/Pixie integration and Chroma disposition (21 December 2026)

- **All 85 Chroma IDs preserved** with original matrix status in
  `outputs/chroma-feature-inventory.json`; per-ID Phase 5 disposition is in
  `outputs/phase5-chroma-disposition.json` and the unified matrix in
  `outputs/phase5-unified-feature-matrix.md`.
- **Phase 5 disposition counts (85):** 6 implemented but unverified in Spotium; 34 partial/conflict
  (incomplete); 1 Vitrine-reusable as primary status (21 IDs also flagged `vitrine_reusable` as a
  secondary option); 10 missing/reconstructable; 3 incompatible with the current 9.2.4 target
  without 9.2.8 adapter work; 10 blocked on missing source/assets; 14 blocked on
  licensing/authorization/server/Plus; 7 unknown. These are static assessments, not runtime parity.
- **Pixie (required Spotium v4 capability, outside the Chroma 85):** implemented at source level
  and built into the tweak; engine integration and pipeline/verifier tests added. Remaining:
  runtime/device verification; export/device management depend on profile builds; 9.2.8 generic
  builds leave export/profile diagnostics off and carry the documented Offline Backup page hang;
  artist entry uses the context menu instead of Vitrine's header action slot.
- **Vitrine audit:** source-level comparison produced in `docs/research/vitrine/vitrine-source-audit.md`;
  GPL-3.0 source is reusable for listed areas (settings search/grouping, fonts, languages, backup,
  updates/What's New, diagnostics, environment checks, lyrics sources, page UI references). Vitrine's
  app-level changes and size are not merged blindly; Spotium keeps its own layer rules.
- **Licensing blocker:** combined GPL-3.0 Pixie/Vitrine code with Spotium's tracked PolyForm Strict
  LICENSE is unresolved; root licence was not edited. Chroma compiled binaries/assets remain
  unusable; no Chroma binary was injected.
- **Build gates:** `verify-foundation.py` remains unchanged and failing for stock/compiled-only
  bases; no canonical IPA was produced. Tweak package builds; experimental Pixie build is tested
  only on a `/tmp` copy of `outputs/Spotium-v4-test.ipa` (see completion report).
