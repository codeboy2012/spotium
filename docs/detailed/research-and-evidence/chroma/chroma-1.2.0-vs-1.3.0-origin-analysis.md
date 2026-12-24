# Chroma 1.2.0 vs 1.3.0 — Feature Origin Analysis for the Spotify 9.2.4 Target

Date: 21 December 2026. Sources: `outputs/chroma-1.3.0-vs-1.2.0.md`, `outputs/chroma-1.3.0-vs-1.2.0` string
evidence (C12/C13 dylibs), `outputs/chroma-research.md`, `outputs/chroma-feature-inventory.json`, Phase 6
disposition, and Phase 7 static checks of the 9.2.4 reference executable and workspace source.

Scope: every one of the 85 CH-* IDs is classified in `outputs/phase7-chroma-disposition.json` (`phase7_origin`).
This document records the version-origin findings and the resulting implementation route. Nothing here was run
on a device; Chroma 1.3.0 target evidence is Spotify 9.2.8 (beta.4) while Spotium's primary target is Spotify 9.2.4.

## 1. What differs between Chroma 1.2.0 and 1.3.0

- **1.2.0 (public baseline, Spotify 9.2.4, C12, 906 named classes)** is the usable 9.2.4 compatibility reference.
  Its main dylib targets 9.2.4 and its public release notes / 23 in-app What's New entries describe: redesign
  podcasts, covers and animated covers, own logos/editor/sharing, free tab bar/editor/mini player, landscape player,
  Music-app player sheet/full-screen cover/devices button, lyrics source picker/timing shift/word-timing merge,
  search colours/suggestions/top card, song colours, page headers, upcoming albums, per-output balance, Disco icon,
  welcome screen and screenshot report prompt.
- **1.3.0-beta.4 (compiled reference, Spotify 9.2.8, C13, 1,070 named classes, +164)** adds: Themes/light theme,
  Hub redesign + Shared by You, six Playlist games, ShazamKit Music Recognition, Stage spatial audio, Sing/stem model
  choices, word timing/Sync and Share, rhyme highlighting, Looks, HDR shaders, Safari 'Open in Chroma' extension,
  Liked Songs blue look, Apple device icon option, playlist/Liked Songs search, AI chat hide button, tab bar taps,
  mini-player depth/swipe, artists & albums cover rows/sources, Home/tab bar glass colour and Music-app player drawing.
- **Not 9.2.4-compatible:** C13-specific classes, 22 1.3.0 What's New entries, server endpoints and model files are
  for 9.2.8/Plus; they cannot be reconstructed from the supplied 1.2.0 kit and are not in Spotium's 9.2.4 baseline.
  Logo effects (CH-AC-10) remain unresolved between 1.2.0 and 1.3.0 (U-13).
- **Same in both:** the Phase 7 implemented features (AI content, listening stats, hardware keyboard shortcuts,
  environment checks, lock-screen lyrics, per-output settings) have string/flag evidence in both C12 and C13, so
  the 1.2.0 (Spotify 9.2.4) reference applies and no 1.3.0-only dependency is needed.

## 2. Origin routes for all 85 IDs

| Origin route | Count | Meaning |
|---|---:|---|
| `already_exists_in_spotium` | 47 | Already exists in Spotium (before Phase 7 or implemented in Phase 7) |
| `introduced_or_changed_in_chroma_1_3` | 18 | Introduced or changed in Chroma 1.3.0 |
| `exists_in_chroma_1_2_adaptable` | 17 | Exists in Chroma 1.2.0; adaptable to 9.2.4 |
| `exists_in_vitrine` | 3 | Exists in Vitrine (reusable module) |

Notes on the routes:
- `already_exists_in_spotium` includes features present before Phase 7 (some partial, see status) and the six
  features with Phase 7 evidence.
- `introduced_or_changed_in_chroma_1_3` covers the 11 features introduced in 1.3.0 and any of the 19 existing
  features 1.3.0 changed that are not already in Spotium; all remain constrained by the 9.2.4 target and the
  1.2.0 kit's missing source.
- `exists_in_vitrine` marks features the Phase 5/6 audit listed as reusable from Vitrine (GPL-3.0). Only
  CH-AC-05 (Fonts), CH-DA-04 (Listening stats) and CH-EI-09 (Key commands, from Chroma evidence pattern adapted
  through Vitrine's approach) were ported; CH-EI-11's 9.2 guard came from Vitrine's SGSpotifyBuild.h.
- `earlier_pweevee_reference_noted` is a text-evidence flag only (the inventory notes or Spotium evidence mention
  PwEevee); PwEevee is the Spotium 3.6.2 predecessor, already reused throughout Spotium's source.
- Every ID not already present in Spotium is flagged `needs_independent_spotium_work: true`; its route says
  whether the reference comes from Chroma 1.2.0, Chroma 1.3.0, Vitrine, or whether it remains blocked or unknown.
  The Phase 7 features (CH-DA-07, CH-EI-09, CH-LS-06, CH-MP-06, CH-EI-11, CH-DA-04) are Spotium original or
  adapted source, not copied Chroma code.

## 3. Per-feature origin table

| ID | Feature | Chroma 1.2.0 | Chroma 1.3.0 introduced | Chroma 1.3.0 changed | Vitrine reusable | PwEevee noted | Spotium already | Origin route | 1.3.0 delta |
|---|---|---|---|---|---|---|---|---|---|
| CH-AC-01 | Themes (light theme and page colour themes) | no | yes | no | no | yes | no | `introduced_or_changed_in_chroma_1_3` | Light theme and Themes page (applying Plus; 1.3.0-alpha.1) |
| CH-AC-02 | Accent colour | yes | no | no | no | no | yes | `already_exists_in_spotium` |  |
| CH-AC-03 | AMOLED and true black | yes | no | no | no | no | yes | `already_exists_in_spotium` |  |
| CH-AC-04 | Liquid Glass appearance controls | yes | no | yes | no | no | yes | `already_exists_in_spotium` | Shortcut tiles can leave Liquid Glass; tab bar and mini player glass colour (alpha.1) |
| CH-AC-05 | App-wide font | yes | no | no | yes | yes | yes | `already_exists_in_spotium` |  |
| CH-AC-06 | Alternate app icons | yes | no | no | no | no | yes | `already_exists_in_spotium` |  |
| CH-AC-07 | Player background and cover presentation | yes | no | yes | no | no | yes | `already_exists_in_spotium` | Player background, text and controls drawn as the Music app; added cover fills the player (alpha.1) |
| CH-AC-08 | Animated covers and artwork | yes | no | yes | no | yes | no | `introduced_or_changed_in_chroma_1_3` | Artist photos and album covers source/order choices; added cover in full-screen player; animated song-change toggle (alpha.1, alpha.4, beta.1) |
| CH-AC-09 | Your own covers, clips and sharing | yes | no | yes | no | no | no | `introduced_or_changed_in_chroma_1_3` | Cover picking extended by 1.3.0 player changes (alpha.4) |
| CH-AC-10 | Artist and album logos, logo editor, logo effects | yes | no | no | no | yes | no | `exists_in_chroma_1_2_adaptable` |  |
| CH-AC-11 | Looks | no | yes | no | no | no | no | `introduced_or_changed_in_chroma_1_3` | Looks (Plus; 1.3.0-beta.2) |
| CH-AC-12 | Lock-screen styles | yes | no | no | no | yes | no | `exists_in_chroma_1_2_adaptable` |  |
| CH-AC-13 | Lyrics looks, text styles and lyric shaders | yes | no | no | no | yes | yes | `already_exists_in_spotium` |  |
| CH-AC-14 | Player shaders, Visualizer and HDR | yes | yes | no | no | yes | no | `introduced_or_changed_in_chroma_1_3` | HDR shaders for the player and tab bar (Plus; 1.3.0-alpha.1) |
| CH-AC-15 | Tab-bar shaders and HDR | yes | yes | no | no | no | no | `introduced_or_changed_in_chroma_1_3` | HDR shader brightness (Plus; 1.3.0-alpha.1) |
| CH-AC-16 | Shader authoring and on-device debugging | yes | no | no | no | no | no | `exists_in_chroma_1_2_adaptable` |  |
| CH-AC-17 | Small appearance and interface options | yes | no | no | yes | no | yes | `already_exists_in_spotium` |  |
| CH-AS-01 | Chroma account and sign-in | yes | no | no | no | no | no | `exists_in_chroma_1_2_adaptable` |  |
| CH-AS-02 | Chroma Plus membership and pass | yes | no | no | no | no | no | `exists_in_chroma_1_2_adaptable` |  |
| CH-AS-03 | Account management, devices and data rights | yes | no | no | no | no | no | `exists_in_chroma_1_2_adaptable` |  |
| CH-AS-04 | Support and donations | yes | no | no | no | no | no | `exists_in_chroma_1_2_adaptable` |  |
| CH-AS-05 | Privacy and usage controls | yes | no | no | no | no | yes | `already_exists_in_spotium` |  |
| CH-DA-01 | Music Recognition (Shazam) | no | yes | no | no | yes | no | `introduced_or_changed_in_chroma_1_3` | Music Recognition (ShazamKit, Plus; 1.3.0-alpha.1) |
| CH-DA-02 | Ambient sounds | yes | no | no | no | yes | no | `exists_in_chroma_1_2_adaptable` |  |
| CH-DA-03 | Recaps | yes | no | no | no | yes | no | `exists_in_chroma_1_2_adaptable` |  |
| CH-DA-04 | Listening stats | yes | no | no | no | yes | yes | `already_exists_in_spotium` |  |
| CH-DA-05 | Playlist games | no | yes | no | no | yes | no | `introduced_or_changed_in_chroma_1_3` | Playlist games (six games; 1.3.0-alpha.1) |
| CH-DA-06 | Podcasts and audiobooks | yes | no | no | no | no | no | `exists_in_chroma_1_2_adaptable` |  |
| CH-DA-07 | AI content marker | yes | no | no | no | no | yes | `already_exists_in_spotium` |  |
| CH-EI-01 | Open in Chroma Safari web extension | no | yes | no | no | no | yes | `already_exists_in_spotium` | Open in Chroma Safari web extension (1.3.0-beta.1) |
| CH-EI-02 | Live Activity | yes | no | no | no | no | yes | `already_exists_in_spotium` |  |
| CH-EI-03 | Siri, Shortcuts, Action Button and Control Center | yes | no | no | no | no | yes | `already_exists_in_spotium` |  |
| CH-EI-04 | Web Player (Chroma Live) | yes | no | no | no | no | yes | `already_exists_in_spotium` |  |
| CH-EI-05 | Problem reports and crash reports | yes | no | no | yes | no | no | `exists_in_vitrine` |  |
| CH-EI-06 | In-app updates and What's New | yes | no | no | yes | no | no | `exists_in_vitrine` |  |
| CH-EI-07 | Settings backup, export, import and reset | yes | no | no | yes | yes | yes | `already_exists_in_spotium` |  |
| CH-EI-08 | Discord account linking | yes | no | no | no | no | no | `exists_in_chroma_1_2_adaptable` |  |
| CH-EI-09 | Hardware keyboard shortcuts | yes | no | no | no | no | yes | `already_exists_in_spotium` |  |
| CH-EI-10 | AirPods gestures and head gestures | yes | no | no | no | yes | yes | `already_exists_in_spotium` |  |
| CH-EI-11 | Compatibility guards and environment checks | yes | no | no | yes | no | yes | `already_exists_in_spotium` |  |
| CH-LS-01 | Word-by-word lyrics and karaoke | yes | no | yes | no | no | yes | `already_exists_in_spotium` | Karaoke lyrics pass line to line as the Music app does (alpha.1) |
| CH-LS-02 | Lyrics sources and source picker | yes | no | no | yes | no | yes | `already_exists_in_spotium` |  |
| CH-LS-03 | Lyrics translation | yes | no | no | no | yes | yes | `already_exists_in_spotium` |  |
| CH-LS-04 | Pronunciation, romanisation and right-to-left lyrics | yes | no | no | no | no | yes | `already_exists_in_spotium` |  |
| CH-LS-05 | Line meanings (Genius) | yes | no | no | no | no | no | `exists_in_chroma_1_2_adaptable` |  |
| CH-LS-06 | Lock-screen lyrics | yes | no | no | no | yes | yes | `already_exists_in_spotium` |  |
| CH-LS-07 | Landscape lyrics and player (Turn sideways) | yes | no | no | no | no | yes | `already_exists_in_spotium` |  |
| CH-LS-08 | Imported lyrics | yes | no | no | no | no | yes | `already_exists_in_spotium` |  |
| CH-LS-09 | Automatic lyric timing and Sync and Share | no | yes | no | no | no | no | `introduced_or_changed_in_chroma_1_3` | Word timing, Sync and Share (Plus; 1.3.0-beta.2) |
| CH-LS-10 | Rhyme highlighting | no | yes | no | no | yes | no | `introduced_or_changed_in_chroma_1_3` | Rhyme highlighting (Plus; 1.3.0-beta.2) |
| CH-MI-01 | Redesigned UI (Liquid Glass look) | yes | no | no | yes | no | yes | `already_exists_in_spotium` |  |
| CH-MI-02 | Native look with Chroma extras | yes | no | no | no | no | yes | `already_exists_in_spotium` |  |
| CH-MI-03 | Chroma Settings (grouped, searchable, live previews) | yes | no | no | yes | no | yes | `already_exists_in_spotium` |  |
| CH-MI-04 | Chroma Hub and Workshop store | yes | no | yes | no | yes | no | `introduced_or_changed_in_chroma_1_3` | Hub store look and Shared by You (Plus; alpha.1) |
| CH-MI-05 | Hub, Workshop and settings search/discovery | yes | no | yes | yes | no | no | `introduced_or_changed_in_chroma_1_3` | Shared by You live/pending review list (Plus; alpha.1) |
| CH-MI-06 | Tab bar and mini player | yes | no | yes | yes | yes | yes | `already_exists_in_spotium` | Tab bar/mini player glass colour; mini player depth and sideways swipe (alpha.1, beta.1) |
| CH-MI-07 | Add a tab and tab icons | yes | no | no | yes | yes | yes | `already_exists_in_spotium` |  |
| CH-MI-08 | Home redesign and settings | yes | no | yes | yes | yes | yes | `already_exists_in_spotium` | Top picks can show any Home shelf (alpha.1) |
| CH-MI-09 | Search redesign and settings | yes | no | yes | yes | no | yes | `already_exists_in_spotium` | Liked Songs search entry point (beta.2) |
| CH-MI-10 | Library redesign and settings | yes | no | no | yes | no | yes | `already_exists_in_spotium` |  |
| CH-MI-11 | Playlist pages | yes | no | yes | yes | no | yes | `already_exists_in_spotium` | Search field in playlists and Liked Songs; pull to open search with keyboard (beta.2) |
| CH-MI-12 | Album pages | yes | no | yes | yes | no | yes | `already_exists_in_spotium` | Artist photo and album cover sources and order (alpha.1) |
| CH-MI-13 | Artist pages | yes | no | yes | yes | no | yes | `already_exists_in_spotium` | Artist pages show albums, singles and compilations in rows of large covers with a round Play button (alpha.1) |
| CH-MI-14 | Liked Songs blue look | no | yes | no | no | no | no | `introduced_or_changed_in_chroma_1_3` | Liked Songs blue look (1.3.0-alpha.1) |
| CH-MI-15 | Queue, Up Next and devices button | yes | no | no | no | no | yes | `already_exists_in_spotium` |  |
| CH-MI-16 | Profile page | yes | no | no | no | no | no | `exists_in_chroma_1_2_adaptable` |  |
| CH-MI-17 | iPad layout | yes | no | no | no | no | no | `exists_in_chroma_1_2_adaptable` |  |
| CH-MI-18 | iPhone Duo compatibility | yes | no | no | no | yes | no | `exists_in_chroma_1_2_adaptable` |  |
| CH-MI-19 | App language | yes | no | no | yes | no | no | `exists_in_vitrine` |  |
| CH-MI-20 | Welcome tour and first-run experience | yes | no | no | yes | yes | yes | `already_exists_in_spotium` |  |
| CH-MI-21 | Page transitions and interface polish | yes | no | yes | yes | no | no | `introduced_or_changed_in_chroma_1_3` | Music-app player drawing; karaoke line transitions; full-screen added cover; line over covers; smooth song changes (alpha.1, alpha.4, beta.1) |
| CH-MP-01 | Audio effects engine and controls | yes | no | no | no | yes | yes | `already_exists_in_spotium` |  |
| CH-MP-02 | Audio effect files (DDC, impulse responses, scripts) | yes | no | no | no | no | no | `exists_in_chroma_1_2_adaptable` |  |
| CH-MP-03 | Audio presets and preset library | yes | no | no | no | yes | yes | `already_exists_in_spotium` |  |
| CH-MP-04 | AutoEq headphone corrections | yes | no | no | no | no | yes | `already_exists_in_spotium` |  |
| CH-MP-05 | Speed, pitch and reverb | yes | no | yes | no | no | yes | `already_exists_in_spotium` | Hide Spotify's AI chat button; faster-than-1.2x playback stutter fixed (beta.1) |
| CH-MP-06 | Per-song and per-output settings | yes | no | no | no | no | yes | `already_exists_in_spotium` |  |
| CH-MP-07 | Volume and output controls | yes | no | yes | no | no | no | `introduced_or_changed_in_chroma_1_3` | Device button with Apple's icon option; hide X beside playlist title (alpha.4, beta.4) |
| CH-MP-08 | AutoMix | yes | no | no | no | yes | no | `exists_in_chroma_1_2_adaptable` |  |
| CH-MP-09 | Sing | yes | no | yes | no | yes | no | `introduced_or_changed_in_chroma_1_3` | Sing model choice (Studio cleanest) and Sing/Stage player button (beta.1, beta.4) |
| CH-MP-10 | Stem mixer | yes | no | yes | no | yes | no | `introduced_or_changed_in_chroma_1_3` | Stem mixer model choice (beta.1, beta.4) |
| CH-MP-11 | Stage and spatial voice | yes | yes | no | no | no | no | `introduced_or_changed_in_chroma_1_3` | Stage spatial audio (Plus; 1.3.0-alpha.4) |
| CH-MP-12 | Local files and Your Files | yes | no | no | no | yes | yes | `already_exists_in_spotium` |  |
| CH-MP-13 | Sleep timer | yes | no | no | no | no | yes | `already_exists_in_spotium` |  |
| CH-MP-14 | Vibrations and Music Haptics | yes | no | yes | no | yes | yes | `already_exists_in_spotium` | Tab bar taps on the Vibrations page (alpha.4) |

## 4. Decisions for the Spotify 9.2.4 target

- Use Chroma 1.2.0 evidence for 9.2.4 behaviour; every 1.3.0-only entry stays blocked or documented, not
  silently back-ported or simulated.
- Implement features that depend only on public behaviour and 9.2.4 symbols present in the test IPA (AI flags,
  keyboard shortcuts, environment checks, lock-screen current line, per-output presets/delay, listening stats).
- Do not inject compiled C12/C13 binaries; do not claim parity from strings/classes alone; keep runtime claims open.
