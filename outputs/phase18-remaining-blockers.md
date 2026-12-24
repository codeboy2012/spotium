# Phase 18 — Remaining Blockers

Date: 24 December 2026
Source-foundation result: **31/77 required Chroma 1.2 features complete; 46 unmet;
exit 3 BLOCKED**. Launch remains blocked.

## 1. Required unmet after Phase 18

| Category | Count | IDs |
| --- | --- | --- |
| Implemented incomplete | 18 | `CH-AC-04`, `CH-AC-07`, `CH-AC-13`, `CH-AC-17`, `CH-EI-03`, `CH-EI-04`, `CH-LS-02`, `CH-LS-07`, `CH-MI-06`, `CH-MI-08`, `CH-MI-09`, `CH-MI-11`, `CH-MI-12`, `CH-MI-13`, `CH-MI-15`, `CH-MP-03`, `CH-MP-06`, `CH-MP-13` |
| Blocked missing source | 10 | `CH-AC-08`, `CH-AC-14`, `CH-AC-15`, `CH-AC-16`, `CH-DA-02`, `CH-MP-02`, `CH-MP-08`, `CH-MP-09`, `CH-MP-10`, `CH-MP-11` |
| Blocked authorization | 10 | `CH-AC-09`, `CH-AC-10`, `CH-AC-12`, `CH-AS-01`, `CH-AS-02`, `CH-AS-03`, `CH-AS-04`, `CH-DA-03`, `CH-EI-08`, `CH-MI-04` |
| Missing reconstructable | 4 | `CH-DA-06`, `CH-MI-16`, `CH-MI-19`, `CH-MI-21` |
| Unknown | 3 | `CH-MI-17`, `CH-MI-18`, `CH-MP-07` |
| Vitrine-only | 1 | `CH-MI-05` |
| **Total unmet** | **46** | |

Non-required IDs outside the 77: `CH-AC-01`, `CH-AC-11`, `CH-DA-01`, `CH-DA-05`,
`CH-LS-09`, `CH-LS-10`, `CH-MI-14`; `CH-EI-01` is non-required and already
`implemented_unverified_in_spotium`. Overall 85-ID disposition: 32
`implemented_unverified_in_spotium`, 18 incomplete, 14 blocked authorization, 10
blocked missing source, 4 missing reconstructable, 3 unknown, 3 incompatible, 1
Vitrine-only.

## 2. Implemented incomplete — exact remaining pieces

These IDs have partial Spotium source but do not meet the documented Chroma 1.2
behavior. They were not relabelled in Phase 18.

| ID | Name | Exact remaining gap |
| --- | --- | --- |
| `CH-AC-04` | Liquid Glass appearance controls | Missing Glass sheets, Page title when scrolled, Song colours on Home, Song colours in Library, Movement speed, Pulse to the beat, Top result colour in Search, Zoom into pages and Checks and badges row control. Existing: Top edge styles and Glass reacts to touch. |
| `CH-AC-07` | Player background and cover presentation | Missing Switch-to-video row, picture backgrounds, cover gesture options, Chroma motion presets. |
| `CH-AC-13` | Lyrics looks, text styles and lyric shaders | Chroma WGSL lyric shaders and Plus/server shader store unavailable; existing clean-room Default/Pillars/Neon only. |
| `CH-AC-17` | Small appearance and interface options | Missing Chroma checkmark/badge model (plain checkmark, dots instead of checkmarks, prettier icons, explicit mark; side/zoom, Spotify/Plain/Prettier, Hidden/Shown popovers) and cross-Spotify badge application; Spotium has four exclusive choice styles. |
| `CH-EI-03` | Siri, Shortcuts, Action Button and Control Center | Five App Intents exist. Missing Recognize Song (blocked `CH-DA-01`), Sing (blocked `CH-MP-09`) and Control Center controls (`like`, `sing`, `sleepTimer`) present in Chroma extension metadata. |
| `CH-EI-04` | Web Player (Chroma Live) | Chroma Live is a chroma.pw account/server web player; Spotium's LAN tunnel Web Player is architecturally different and no Chroma Live contract or evidence exists. |
| `CH-LS-02` | Lyrics sources and source picker | Missing Spicy Lyrics source + publishable key field, KuGou and QQ Music providers; no vendored source or verified endpoints/key policy. |
| `CH-LS-07` | Landscape lyrics and player (Turn sideways) | Split cover/title and karaoke layout, auto-hide and tap exist; missing shuffle, repeat, progress, queue, device, wand, more and back controls shown in CH-VID-017, plus Chroma-specific landscape styling/settings. |
| `CH-MI-06` | Tab bar and mini player | Missing tab-bar fade wiring, Chroma own tab bar toggle, artist choice (None/Main artist/All artists), Artist under the title row, and two extra Controls options (Previous, play and next / Play and like). |
| `CH-MI-08` | Home redesign and settings | Missing Top picks, Colour behind Top picks, Song suggestions, Video and playlist previews, Podcasts and audiobooks (also takes them off Search), Hide Friday shelves. Existing: Shortcuts, Shelves, DJ. |
| `CH-MI-09` | Search redesign and settings | Missing Redesigned search results, Suggestions (Chips/Rows/Off), Top result card (Big/Compact), Completion in the search field, Add button on rows, Recent searches, Short video carousels, Podcasts and audiobooks toggles. Existing: Category cards, Glass cards. |
| `CH-MI-11` | Playlist pages | Missing Playlist settings page and header/layout preview options. |
| `CH-MI-12` | Album pages | Missing Album settings page (CD print, animated covers, logo sources, Under the tracks toggles). |
| `CH-MI-13` | Artist pages | Missing Artist settings page (logo effects/sources, section toggles). |
| `CH-MI-15` | Queue, Up Next and devices button | No Queue/Up Next screen or Chroma-specific devices-button change exists in the Chroma ODS archive; Spotium relies on Spotify Queue/Devices. Evidence gap prevents matching the requirement. |
| `CH-MP-03` | Audio presets and preset library | Missing store catalogue and account-backed presets (Plus/server dependency); local and per-output presets exist. |
| `CH-MP-06` | Per-song and per-output settings | Missing per-song speed/pitch/reverb memory; per-output presets and AutoEq correction exist. No capture defines the per-song UX. |
| `CH-MP-13` | Sleep timer | Missing ambient-sound sleep integration (blocked on `CH-DA-02`) and podcast-player timer placement; countdown accuracy and fade need physical-device verification. |

## 3. Missing-source blockers (10)

No legitimate source or contract is available in this phase; compiled binaries are not
source and no missing API/contract was invented.

| ID | Name | Blocker |
| --- | --- | --- |
| `CH-AC-08` | Animated covers and artwork | Missing Chroma cover-animation source/assets and contract. |
| `CH-AC-14` | Player shaders, Visualizer and HDR | Missing Chroma WGSL player shader/Visualizer/HDR source. |
| `CH-AC-15` | Tab-bar shaders and HDR | Missing Chroma tab-bar shader/HDR source. |
| `CH-AC-16` | Shader authoring and on-device debugging | Missing Chroma shader authoring/debugging source and compiler service. |
| `CH-DA-02` | Ambient sounds | Missing ambient-sound catalogue/player source and audio assets. |
| `CH-MP-02` | Audio effect files (DDC, impulse responses, scripts) | Missing authorized effect files/scripts. |
| `CH-MP-08` | AutoMix | Missing AutoMix analysis/mix source. |
| `CH-MP-09` | Sing | Missing Sing source; also blocks `CH-EI-03` Sing intent/control. |
| `CH-MP-10` | Stem mixer | Missing stem-separation source/models. |
| `CH-MP-11` | Stage and spatial voice | Missing spatial/stage audio source. |

## 4. Authorization blockers (10)

No authentication or access controls were bypassed; no account, Plus, Hub or
server-backed behavior was implemented.

| ID | Name | Blocker |
| --- | --- | --- |
| `CH-AC-09` | Your own covers, clips and sharing | Requires authorized sharing/back-end path. |
| `CH-AC-10` | Artist and album logos, logo editor, logo effects | Requires authorized logo source/assets. |
| `CH-AC-12` | Lock-screen styles | Requires authorized lock-screen assets/contract. |
| `CH-AS-01` | Chroma account and sign-in | Requires Chroma account service access. |
| `CH-AS-02` | Chroma Plus membership and pass | Requires Plus service/entitlement access. |
| `CH-AS-03` | Account management, devices and data rights | Requires account backend access. |
| `CH-AS-04` | Support and donations | Requires external support/donation service. |
| `CH-DA-03` | Recaps | Requires authorized listening-history backend. |
| `CH-EI-08` | Discord account linking | Requires Discord/account OAuth integration. |
| `CH-MI-04` | Chroma Hub and Workshop store | Requires Hub/Workshop server and account API. |

## 5. Reconstructable and unknown investigations

| ID | Status kept | Evidence inspected | Why status is unchanged |
| --- | --- | --- | --- |
| `CH-DA-06` | `missing_reconstructable` | 21 records: CH-ODS-178..195, CH-ODS-300..302 (Podcasts settings panel/live preview only) | No capture shows the redesigned episode page or player; no Spotify 9.2.4 page/player class contract; server-backed parts unavailable. Implementing would invent contracts. |
| `CH-MI-16` | `missing_reconstructable` | 0 Chroma ODS records | No profile-page capture, requirement detail or data contract. |
| `CH-MI-17` | `unknown` | 0 Chroma ODS records | No iPad layout capture or requirement. |
| `CH-MI-18` | `unknown` | 0 Chroma ODS records | No iPhone Duo capture or requirement. |
| `CH-MP-07` | `unknown` | CH-VID-010, CH-IMG-003 (Audio effects page only) | Records do not show a Chroma volume/output-control surface; no Chroma-specific change established. |

`CH-MI-19` (App language) and `CH-MI-21` (Page transitions and interface polish) were
not Phase 18 targets and remain `missing_reconstructable`; `CH-MI-05` has no usable
module in `vendor/vitrine-pixie` and remains `implemented_in_vitrine_reusable`.

## 6. Launch and verification blockers

- **Foundation gate:** `verify-source-foundation.py --json` exits 3 BLOCKED: 31/77
  required features complete; 46 unmet; `candidate.ipa` BLOCKED (no candidate arm64 IPA
  with Pixie 1.5).
- **Old IPA:** `outputs/Spotium-v4-test.ipa` (SHA-256
  `9a613853649ecd685626bb0ed3ac96bc3f08102559c6a95d4e4f8878fe863c00`) is an
  already-built Spotium output, rejected by `verify-foundation.py --mode v4` (exit 4)
  and `verify-ipa.py` (exit 1, 25 PASS / 4 FAIL). It does not prove Phase 18 source.
- **Spotify runtime:** 0 Phase 18 features verified in Spotify 9.2.4.
- **Physical device:** 0 Phase 18 features verified on a physical device.
- **Test scope:** simulator tests use a look harness, stubs or standalone harnesses;
  selecting the Library settings row in the look harness does not execute Spotify's
  player or account code.
- **Source assets:** authorization and missing-source categories require either an
  owner-provided legitimate source/contract or an explicit scope change before they
  can move.

Until these are resolved, v4 launch is not technically defensible.
