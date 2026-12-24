# Chroma 1.3.0 — UI Reconstruction Specification

**Date:** 21 December 2026 (Phase 3 visual evidence update)  
**Scope:** Chroma 1.3.0 (compiled reference C13, main dylib 1.3.0-beta.4, Spotify 9.2.8) with Chroma 1.2.0 as public baseline, prepared for reconstruction and for later real-device screenshots.  
**Nature:** Research and specification only. No app source, binary, kit, build setting, gate or Git history was changed. **No real-device screenshots have been received yet** (0 of 56 rows). The Desktop reference folder (`~/Desktop/PwEevee UI's`, S24) supplied 31 SHA-256-verified official homepage clips and 13 unconfirmed device-framed WebP stills; see §9 and `docs/research/chroma/chroma-ui-evidence-analysis.md`.  
**Machine-readable companions:** `outputs/chroma-screen-hierarchy.json` (80 screens), `outputs/chroma-screenshot-index.md` (56 pending capture rows, visual evidence annotated), `outputs/chroma-evidence-register.json` (24 sources, 44 visual references), `outputs/chroma-feature-inventory.json` (85 features).

## 0. Evidence rules and status marks

- Every navigation path in this document is **inferred and unconfirmed** unless marked as observed/partially observed from a specific `CH-VR-###` reference. Phase 3 counts: 72 `INFERRED_UNCONFIRMED`, 5 `PARTIALLY_OBSERVED`, 2 `OBSERVED`, 1 `OBSERVED_INLINE` (80 screens).
- `OBSERVED` in the feature inventory means seen in the official chroma.pw homepage demonstration, including 31 official demo clips in the Desktop folder (byte-identical to live media). It is not a real-device screenshot and not a runtime/device test. Local WebP stills (unconfirmed provenance) never upgrade a feature to `OBSERVED`.
- Native point sizes, font weights, shadows, blur radii and animation timings remain **unknown**. Phase 3 adds frame-sampled pixel observations (720×1566 video frames; 600×1227 stills) in §9.1; those are not logical-point specifications. Where a value is an estimate it is marked **estimate**.
- Real-device screenshot status values: `PENDING_SCREENSHOT`, `RECEIVED`, `ANALYZED`, `NEEDS_CLARIFICATION`, `NOT_APPLICABLE`. All 56 rows are `PENDING_SCREENSHOT` and all real-device analysis is `NOT_STARTED`. Reference-only evidence status values are listed in `chroma-screenshot-index.md` (`EVIDENCE_FOUND`, `PARTIAL_EVIDENCE`, `SUPPLEMENTARY_EVIDENCE`, `DUPLICATE`, `NOT_FOUND`, `INSUFFICIENT_QUALITY`).
- Current visual knowledge comes from: official homepage clips/copy (S1), the Desktop visual reference intake (S24, 31 official clips + 13 stills), public README/release notes (S5/S6), compiled C13 strings/class names (S8) and prior audits (S10).

## 1. Navigation hierarchy

Chroma is not a separate app. It runs inside Spotify (bundle `com.spotify.client`) with two mutually exclusive looks: **Redesigned** (iOS 26+ Liquid Glass) and **Native** (Spotify's own screens with Chroma extras, iOS 16.1+). The root shell therefore has one root screen (`CH-SCR-001`) and two look-dependent variants of Home/Search/Library/player pages. Chroma Settings is one settings tree; feature-specific screens hang from it, from the player, from page gestures (hold cover/title/header picture), from system surfaces (lock screen, Live Activity, Shortcuts, Safari) and from the browser (Chroma Hub/Workshop site, Chroma Live, shader editor).

### 1.1 Entry points known from evidence

| Entry point | How it is reached (inferred; unconfirmed) | Screens | Evidence |
|---|---|---|---|
| Spotify Settings row / side drawer / tab-bar action | Chroma Settings root; exact trigger varies by build | CH-SCR-025 | S8 strings 'Chroma Settings'; S10 prior audit |
| Home / Search / Library tabs | Main app shell | CH-SCR-002 to 005 | S1, S5, S8 |
| Player | Tap mini player; opens out of the mini player | CH-SCR-016 | S5, S8 |
| Hold gestures | Hold album cover, album title, artist name, artist/album header picture, lyrics button | CH-SCR-011/012/017/020/031/039 | S5 README, S6 1.2.0 notes |
| System surfaces | Lock screen, Dynamic Island/Live Activity, Shortcuts/Action Button/Control Center, Safari extension | CH-SCR-024/061/070/078 | S8 plists/Intents, S5 |
| Browser | chroma.pw/workshop, chroma.pw/live, shader editor | CH-SCR-038/049/060 | S1, S15, S16, S8 |
| First run | Welcome/tour after install, changes and crashes | CH-SCR-066/067/063 | S6, S8 |

### 1.2 Screen tree (80 screens; paths carry observed/partial/inferred status)

**Phase 3 path-status note:** only `CH-SCR-034` (App icon picker) and `CH-SCR-080` (Audio preset detail) are `OBSERVED`; `CH-SCR-035` (font choice inline) is `OBSERVED_INLINE`; `CH-SCR-006`, `CH-SCR-023`, `CH-SCR-024`, `CH-SCR-041`, `CH-SCR-044` are `PARTIALLY_OBSERVED`. All other screen paths remain `INFERRED_UNCONFIRMED`. New/changed screen records are in `outputs/chroma-screen-hierarchy.json` and §9.2.

- `CH-SCR-001` Spotify launch / app shell (Redesigned or Native look) — screenshots: CH-SS-001, CH-SS-043 — confidence: High for existence; Low for layout
  - `CH-SCR-002` Redesigned UI Home tab — screenshots: CH-SS-035 — confidence: Medium
  - `CH-SCR-003` Native look Home tab with Chroma extras — screenshots: CH-SS-043 — confidence: Medium
  - `CH-SCR-004` Search tab and results — screenshots: CH-SS-035, CH-SS-026 — confidence: Medium
    - `CH-SCR-053` Music Recognition — screenshots: CH-SS-026 — confidence: Medium
  - `CH-SCR-005` Library tab — screenshots: CH-SS-044, CH-SS-036 — confidence: Medium
    - `CH-SCR-008` Playlist page — screenshots: CH-SS-036, CH-SS-029, CH-SS-011 — confidence: Medium
      - `CH-SCR-009` Playlist games menu — screenshots: CH-SS-029 — confidence: Low-Medium
        - `CH-SCR-010` Playlist game screen — screenshots: CH-SS-029 — confidence: Low-Medium
    - `CH-SCR-013` Liked Songs page — screenshots: CH-SS-036 — confidence: Medium
    - `CH-SCR-015` Profile page — screenshots: CH-SS-042 (bundled small-pages row) — still pending — confidence: Low-Medium
  - `CH-SCR-006` Tab bar and mini player — screenshots: CH-SS-008, CH-SS-010 — confidence: Medium
    - `CH-SCR-016` Now-playing player (portrait) — screenshots: CH-SS-010, CH-SS-009 — confidence: High for existence; Medium for layout
      - `CH-SCR-014` Queue, Up Next and devices — screenshots: CH-SS-045 — confidence: Medium
      - `CH-SCR-017` Player hold-cover sheet — screenshots: CH-SS-011 — confidence: Medium
      - `CH-SCR-018` Player more menu: speed, pitch, reverb — screenshots: CH-SS-015 — confidence: Medium
        - `CH-SCR-045` Speed, pitch and reverb controls — screenshots: CH-SS-015 — confidence: Medium
      - `CH-SCR-019` Lyrics page (karaoke) — screenshots: CH-SS-019, CH-SS-020 — confidence: High for existence; Medium for details
        - `CH-SCR-020` Lyrics sources sheet — screenshots: CH-SS-021 — confidence: Medium
        - `CH-SCR-021` Line meanings sheet — screenshots: CH-SS-022 — confidence: Medium
        - `CH-SCR-022` Word timing settings / Sync and Share — screenshots: CH-SS-023 — confidence: Medium
      - `CH-SCR-023` Landscape player and lyrics — screenshots: CH-SS-024 — confidence: High for existence
      - `CH-SCR-046` Sing controls and model choices — screenshots: CH-SS-016 — confidence: Medium
      - `CH-SCR-047` Stem mixer and Stage — screenshots: CH-SS-017 — confidence: Medium
  - `CH-SCR-011` Album page — screenshots: CH-SS-037, CH-SS-011, CH-SS-006 — confidence: Medium
    - `CH-SCR-031` Looks picker sheet — screenshots: CH-SS-006 — confidence: Medium
      - `CH-SCR-032` Look editor — screenshots: CH-SS-006 — confidence: Medium
    - `CH-SCR-039` Logo editor and logo effects — screenshots: CH-SS-011 — confidence: Medium
  - `CH-SCR-012` Artist page — screenshots: CH-SS-037, CH-SS-006 — confidence: Medium
  - `CH-SCR-024` Lock screen and Live Activity — screenshots: CH-SS-025, CH-SS-007 — confidence: Medium-High
    - `CH-SCR-078` Sleep timer controls — screenshots: CH-SS-025, CH-SS-031 — confidence: Medium
  - `CH-SCR-025` Chroma Settings root — screenshots: CH-SS-001 — confidence: Medium
    - `CH-SCR-079` Spatial voice settings — screenshots: CH-SS-056 — parent inferred (may sit under Sing/Stage) — confidence: High for layout; Low for navigation (CH-VR-036/037; U-27)
    - `CH-SCR-007` Tab bar editor / Tab bar settings — screenshots: CH-SS-008 — confidence: Medium
    - `CH-SCR-026` Chroma Settings search — screenshots: CH-SS-004 — confidence: Low-Medium
    - `CH-SCR-027` Account page — screenshots: CH-SS-002 — confidence: Medium
      - `CH-SCR-028` Plus membership / pass screen — screenshots: CH-SS-002 — confidence: Medium
      - `CH-SCR-064` Settings backup, export, import and reset — screenshots: CH-SS-050 — confidence: Medium
      - `CH-SCR-073` Discord linking — screenshots: CH-SS-051 — confidence: Low-Medium
      - `CH-SCR-076` About, licenses and support — screenshots: CH-SS-042 — confidence: Medium
    - `CH-SCR-029` Appearance settings — screenshots: CH-SS-005, CH-SS-049 — confidence: Medium
      - `CH-SCR-030` Themes page — screenshots: CH-SS-005 — confidence: Medium
      - `CH-SCR-034` App icon picker — screenshots: CH-SS-038 — confidence: High for count; Medium for layout
      - `CH-SCR-035` Font picker (inline Appearance section; separate Fonts page unconfirmed) — screenshots: CH-SS-047 — path OBSERVED_INLINE (CH-VR-015) — confidence: High for inline cards; Low for separate page
    - `CH-SCR-033` Lock-screen styles settings — screenshots: CH-SS-007 — confidence: Medium
    - `CH-SCR-036` Player settings — screenshots: CH-SS-009 — confidence: Medium
      - `CH-SCR-037` Player shader picker — screenshots: CH-SS-048 — confidence: Medium
        - `CH-SCR-038` Shader editor and on-device debug — screenshots: CH-SS-048 — confidence: Medium
      - `CH-SCR-069` AutoMix controls — screenshots: CH-SS-040 — confidence: Medium
    - `CH-SCR-040` Lyrics settings / Lyrics look controls — screenshots: CH-SS-019 — confidence: Medium
    - `CH-SCR-041` Audio effects page — screenshots: CH-SS-012 — confidence: Medium-High
      - `CH-SCR-042` Audio effect files page — screenshots: CH-SS-012 — confidence: Medium
      - `CH-SCR-043` Audio presets / preset store — screenshots: CH-SS-013 — confidence: High for layout (CH-VR-030)
        - `CH-SCR-080` Audio preset detail — screenshots: CH-SS-013 — path OBSERVED (CH-VR-030) — confidence: High for layout; Low for audio result
      - `CH-SCR-044` AutoEq headphones list — screenshots: CH-SS-014 — path PARTIALLY_OBSERVED (CH-VR-007) — confidence: High for list/search
      - `CH-SCR-042` Audio effect files page — screenshots: CH-SS-012 — indirect visual refs only (CH-VR-006/013) — confidence: Medium
    - `CH-SCR-048` Vibrations settings — screenshots: CH-SS-018 — confidence: Medium
    - `CH-SCR-049` Chroma Hub landing — screenshots: CH-SS-003 — confidence: Medium
      - `CH-SCR-050` Hub/Workshop search or filter results — screenshots: CH-SS-004 — confidence: Low-Medium
      - `CH-SCR-051` Hub item detail — screenshots: CH-SS-003 — confidence: Medium
      - `CH-SCR-052` Hub maker profile / Shared by You — screenshots: CH-SS-003 — confidence: Medium
    - `CH-SCR-054` Ambient sounds — screenshots: CH-SS-027 — confidence: Medium
    - `CH-SCR-055` Recaps — screenshots: CH-SS-028 — confidence: Medium
      - `CH-SCR-056` Listening stats — screenshots: CH-SS-028 — confidence: Medium
    - `CH-SCR-058` AI content settings — screenshots: CH-SS-042 — confidence: Low-Medium
    - `CH-SCR-059` Web Player / Chroma Live settings — screenshots: CH-SS-032 — confidence: Medium
      - `CH-SCR-060` Chroma Live browser page — screenshots: CH-SS-032 — confidence: Medium
    - `CH-SCR-062` AirPods gestures / head gestures — screenshots: CH-SS-033 — confidence: Medium
    - `CH-SCR-063` Problem reports, crash prompt and privacy controls — screenshots: CH-SS-034 — confidence: Medium
    - `CH-SCR-065` App language — screenshots: CH-SS-042 — confidence: Medium
    - `CH-SCR-067` What's New / updates — screenshots: CH-SS-042 — confidence: Medium
    - `CH-SCR-068` Local Files / Your Files — screenshots: CH-SS-039 — confidence: Medium
    - `CH-SCR-077` Native-only pages (Now playing bar, Queue & devices, Home & Library, Glass lyrics) — screenshots: CH-SS-043 — confidence: Medium
  - `CH-SCR-057` Podcasts and audiobooks pages — screenshots: CH-SS-030 — confidence: High for existence
  - `CH-SCR-061` Shortcuts, Action Button and Control Center actions — screenshots: CH-SS-031 — confidence: Medium
  - `CH-SCR-066` Welcome tour / first-run — screenshots: CH-SS-042 — confidence: Medium
  - `CH-SCR-070` Open in Chroma Safari extension settings — screenshots: CH-SS-041 — confidence: High for extension identity; Medium for settings UI
  - `CH-SCR-071` iPad layout — screenshots: CH-SS-046 — confidence: Low-Medium
  - `CH-SCR-072` iPhone Duo layout — screenshots: CH-SS-046 — confidence: Low
  - `CH-SCR-074` Hardware keyboard shortcuts — screenshots: CH-SS-052 — confidence: Low
  - `CH-SCR-075` Compatibility / unsupported-environment alert — screenshots: CH-SS-053 — confidence: Low-Medium

Notes: `CH-SCR-015` (Profile) is covered by `CH-SS-042` (bundled AI content, App language, Welcome tour, Profile, About/What's New row); capture a dedicated view when available. It was originally added to the hierarchy from feature evidence. One screenshot row can cover several screens (`CH-SS-048` covers the player shader picker, tab-bar shader picker, and editor/debug).

## 2. Screen inventory

Full data (parent, entry point, controls, evidence, confidence, screenshot status) is in `outputs/chroma-screen-hierarchy.json`. Summary table:

| Screen ID | Screen | Parent | Navigation path (inferred, unconfirmed) | Feature IDs | Screenshot | Confidence |
|---|---|---|---|---|---|---|
| CH-SCR-001 | Spotify launch / app shell (Redesigned or Native look) | — (root) | (app launch; no in-app path) | CH-MI-01, CH-MI-02, CH-MI-20, CH-EI-11 | CH-SS-001, CH-SS-043 | High for existence; Low for layout |
| CH-SCR-002 | Redesigned UI Home tab | CH-SCR-001 | App shell > Home tab (redesigned look) | CH-MI-08, CH-AC-04, CH-MI-21 | CH-SS-035 | Medium |
| CH-SCR-003 | Native look Home tab with Chroma extras | CH-SCR-001 | App shell > Home tab (native look) | CH-MI-02, CH-MI-08 | CH-SS-043 | Medium |
| CH-SCR-004 | Search tab and results | CH-SCR-001 | App shell > Search tab | CH-MI-09, CH-DA-01 | CH-SS-035, CH-SS-026 | Medium |
| CH-SCR-005 | Library tab | CH-SCR-001 | App shell > Your Library tab | CH-MI-10, CH-MI-14 | CH-SS-044, CH-SS-036 | Medium |
| CH-SCR-006 | Tab bar and mini player | CH-SCR-001 | Visible on main tabs (redesigned) / shell | CH-MI-06, CH-MI-07, CH-AC-15, CH-MP-14 | CH-SS-008, CH-SS-010 | Medium |
| CH-SCR-007 | Tab bar editor / Tab bar settings | CH-SCR-025 | Chroma Settings > Tab bar | CH-MI-06, CH-MI-07, CH-AC-15, CH-MP-14 | CH-SS-008 | Medium |
| CH-SCR-008 | Playlist page | CH-SCR-005 | Library/Search/Home > open a playlist | CH-MI-11, CH-DA-05, CH-MI-21 | CH-SS-036, CH-SS-029, CH-SS-011 | Medium |
| CH-SCR-009 | Playlist games menu | CH-SCR-008 | Playlist page > ⋯ menu > Games | CH-DA-05 | CH-SS-029 | Low-Medium |
| CH-SCR-010 | Playlist game screen | CH-SCR-009 | Playlist games > choose one of six games | CH-DA-05 | CH-SS-029 | Low-Medium |
| CH-SCR-011 | Album page | CH-SCR-001 | Home/Search/Library > open an album | CH-MI-12, CH-AC-07, CH-AC-08, CH-AC-09, CH-AC-10, CH-AC-11, CH-MI-21 | CH-SS-037, CH-SS-011, CH-SS-006 | Medium |
| CH-SCR-012 | Artist page | CH-SCR-001 | Home/Search/Library > open an artist | CH-MI-13, CH-AC-08, CH-AC-09, CH-AC-10, CH-AC-11, CH-MI-21 | CH-SS-037, CH-SS-006 | Medium |
| CH-SCR-013 | Liked Songs page | CH-SCR-005 | Library > Liked Songs | CH-MI-14, CH-MI-11 | CH-SS-036 | Medium |
| CH-SCR-014 | Queue, Up Next and devices | CH-SCR-016 | Player > Queue / device button (inferred) | CH-MI-15, CH-MP-07, CH-EI-04 | CH-SS-045 | Medium |
| CH-SCR-015 | Profile page | CH-SCR-005 | Library/Home > profile (inferred) | CH-MI-16 | CH-SS-042 (bundled; pending) | Low-Medium |
| CH-SCR-016 | Now-playing player (portrait) | CH-SCR-006 | Tap mini player / open player | CH-AC-07, CH-AC-08, CH-MP-07, CH-MI-06, CH-MI-15, CH-MP-05, CH-MP-09, CH-LS-01, CH-MI-21 | CH-SS-010, CH-SS-009 | High for existence; Medium for layout |
| CH-SCR-017 | Player hold-cover sheet | CH-SCR-016 | Player > hold cover (inferred) | CH-AC-07, CH-AC-08, CH-AC-09, CH-AC-10 | CH-SS-011 | Medium |
| CH-SCR-018 | Player more menu: speed, pitch, reverb | CH-SCR-016 | Player > ⋯ more menu (inferred) | CH-MP-05, CH-MP-06, CH-MP-07, CH-MP-13 | CH-SS-015 | Medium |
| CH-SCR-019 | Lyrics page (karaoke) | CH-SCR-016 | Player > open lyrics (or lyrics view) | CH-LS-01, CH-LS-03, CH-LS-04, CH-LS-05, CH-LS-10, CH-AC-13, CH-LS-02, CH-LS-08, CH-LS-09 | CH-SS-019, CH-SS-020 | High for existence; Medium for details |
| CH-SCR-020 | Lyrics sources sheet | CH-SCR-019 | Lyrics page > hold lyrics button (inferred) | CH-LS-02, CH-LS-08, CH-LS-09 | CH-SS-021 | Medium |
| CH-SCR-021 | Line meanings sheet | CH-SCR-019 | Lyrics page > tap/hold annotated line (inferred) | CH-LS-05 | CH-SS-022 | Medium |
| CH-SCR-022 | Word timing settings / Sync and Share | CH-SCR-019 | Lyrics page > Time Lyrics Automatically; lyrics sources sheet > Sync and Share (inferred) | CH-LS-09 | CH-SS-023 | Medium |
| CH-SCR-023 | Landscape player and lyrics | CH-SCR-016 | Rotate device while player/lyrics are open | CH-LS-07, CH-AC-13 | CH-SS-024 | High for existence |
| CH-SCR-024 | Lock screen and Live Activity | CH-SCR-001 | Lock the device during playback; Dynamic Island / Lock Screen | CH-LS-06, CH-AC-12, CH-EI-02, CH-MP-13 | CH-SS-025, CH-SS-007 | Medium-High |
| CH-SCR-025 | Chroma Settings root | CH-SCR-001 | Spotify Settings > Chroma / side drawer / tab-bar action (inferred; varies by build) | CH-MI-03, CH-AS-02, CH-MI-04 | CH-SS-001 | Medium |
| CH-SCR-026 | Chroma Settings search | CH-SCR-025 | Chroma Settings root > search field | CH-MI-05 | CH-SS-004 | Low-Medium |
| CH-SCR-027 | Account page | CH-SCR-025 | Chroma Settings > Account | CH-AS-01, CH-AS-02, CH-AS-03 | CH-SS-002 | Medium |
| CH-SCR-028 | Plus membership / pass screen | CH-SCR-027 | Account page > Get Plus / Plus pass (inferred) | CH-AS-02 | CH-SS-002 | Medium |
| CH-SCR-029 | Appearance settings | CH-SCR-025 | Chroma Settings > Appearance | CH-MI-01, CH-MI-02, CH-AC-01, CH-AC-02, CH-AC-03, CH-AC-04, CH-AC-05, CH-AC-06, CH-AC-17 | CH-SS-005, CH-SS-049 | Medium |
| CH-SCR-030 | Themes page | CH-SCR-029 | Appearance > Themes (inferred) | CH-AC-01, CH-AC-02, CH-AC-03, CH-AC-04 | CH-SS-005 | Medium |
| CH-SCR-031 | Looks picker sheet | CH-SCR-011 | Artist or album page > hold header picture | CH-AC-11 | CH-SS-006 | Medium |
| CH-SCR-032 | Look editor | CH-SCR-031 | Looks picker > Make your own (inferred) | CH-AC-11 | CH-SS-006 | Medium |
| CH-SCR-033 | Lock-screen styles settings | CH-SCR-025 | Chroma Settings > Lock screen / Lock-screen styles | CH-AC-12, CH-LS-06 | CH-SS-007 | Medium |
| CH-SCR-034 | App icon picker | CH-SCR-029 | Appearance > App icon | CH-AC-06 | CH-SS-038 | High for count; Medium for layout |
| CH-SCR-035 | Fonts page | CH-SCR-029 | Appearance > Font (inferred) | CH-AC-05 | CH-SS-047 | Medium |
| CH-SCR-036 | Player settings | CH-SCR-025 | Chroma Settings > Player | CH-AC-07, CH-AC-14, CH-MI-21, CH-MP-07, CH-MI-15, CH-DA-07 | CH-SS-009 | Medium |
| CH-SCR-037 | Player shader picker | CH-SCR-036 | Player settings / player > shader (inferred) | CH-AC-14, CH-AC-15, CH-AC-16 | CH-SS-048 | Medium |
| CH-SCR-038 | Shader editor and on-device debug | CH-SCR-037 | Browser shader editor (chroma.pw) + on-phone debug (inferred) | CH-AC-16, CH-AC-14, CH-AC-15 | CH-SS-048 | Medium |
| CH-SCR-039 | Logo editor and logo effects | CH-SCR-011 | Hold album title / artist name > logo editor (inferred) | CH-AC-10 | CH-SS-011 | Medium |
| CH-SCR-040 | Lyrics settings / Lyrics look controls | CH-SCR-025 | Chroma Settings > Lyrics (and player lyrics controls) | CH-AC-13, CH-LS-01, CH-LS-02, CH-LS-03, CH-LS-04, CH-LS-10 | CH-SS-019 | Medium |
| CH-SCR-041 | Audio effects page | CH-SCR-025 | Chroma Settings > Audio effects | CH-MP-01, CH-MP-02, CH-MP-03, CH-MP-04, CH-MP-05, CH-MP-06, CH-MP-07 | CH-SS-012 | Medium-High |
| CH-SCR-042 | Audio effect files page | CH-SCR-041 | Audio effects > Files (inferred) | CH-MP-02 | CH-SS-012 | Medium |
| CH-SCR-043 | Audio presets / preset store | CH-SCR-041 | Audio effects > Presets | CH-MP-03 | CH-SS-013 | Medium |
| CH-SCR-044 | AutoEq headphones list | CH-SCR-041 | Audio effects > Headphones | CH-MP-04 | CH-SS-014 | Medium |
| CH-SCR-045 | Speed, pitch and reverb controls | CH-SCR-018 | Player ⋯ menu or Audio effects | CH-MP-05, CH-MP-06, CH-MP-07 | CH-SS-015 | Medium |
| CH-SCR-046 | Sing controls and model choices | CH-SCR-016 | Player > microphone/Sing; Settings > Sing (inferred) | CH-MP-09, CH-MP-10 | CH-SS-016 | Medium |
| CH-SCR-047 | Stem mixer and Stage | CH-SCR-016 | Player bottom button / Sing pill > Stem mixer / Stage (inferred) | CH-MP-10, CH-MP-11 | CH-SS-017 | Medium |
| CH-SCR-048 | Vibrations settings | CH-SCR-025 | Chroma Settings > Vibrations | CH-MP-14 | CH-SS-018 | Medium |
| CH-SCR-049 | Chroma Hub landing | CH-SCR-025 | Chroma Settings > Hub / Hub tab | CH-MI-04, CH-MI-05 | CH-SS-003 | Medium |
| CH-SCR-050 | Hub/Workshop search or filter results | CH-SCR-049 | Hub > Search / kind list search | CH-MI-05 | CH-SS-004 | Low-Medium |
| CH-SCR-051 | Hub item detail | CH-SCR-049 | Hub > open an item | CH-MI-04 | CH-SS-003 | Medium |
| CH-SCR-052 | Hub maker profile / Shared by You | CH-SCR-049 | Hub > maker or Shared by You | CH-MI-04 | CH-SS-003 | Medium |
| CH-SCR-053 | Music Recognition | CH-SCR-004 | Search > waveform button or own tab (inferred); Settings > Music Recognition | CH-DA-01 | CH-SS-026 | Medium |
| CH-SCR-054 | Ambient sounds | CH-SCR-025 | Chroma Settings > Ambient sounds; Home card; player switch | CH-DA-02 | CH-SS-027 | Medium |
| CH-SCR-055 | Recaps | CH-SCR-025 | Chroma Settings top / Listening stats (inferred) | CH-DA-03, CH-DA-04 | CH-SS-028 | Medium |
| CH-SCR-056 | Listening stats | CH-SCR-055 | Listening stats page (inferred) | CH-DA-04 | CH-SS-028 | Medium |
| CH-SCR-057 | Podcasts and audiobooks pages | CH-SCR-001 | Home/Search/Library > show or episode | CH-DA-06, CH-MP-13 | CH-SS-030 | High for existence |
| CH-SCR-058 | AI content settings | CH-SCR-025 | Chroma Settings > AI content (inferred) | CH-DA-07 | CH-SS-042 | Low-Medium |
| CH-SCR-059 | Web Player / Chroma Live settings | CH-SCR-025 | Chroma Settings > Web Player | CH-EI-04 | CH-SS-032 | Medium |
| CH-SCR-060 | Chroma Live browser page | CH-SCR-059 | Open https://chroma.pw/live#... on a laptop/TV/browser | CH-EI-04, CH-MI-15 | CH-SS-032 | Medium |
| CH-SCR-061 | Shortcuts, Action Button and Control Center actions | CH-SCR-001 | Shortcuts app / Action Button / Control Center; Chroma Settings > Shortcuts (inferred) | CH-EI-03, CH-MP-13, CH-MP-09, CH-DA-01 | CH-SS-031 | Medium |
| CH-SCR-062 | AirPods gestures / head gestures | CH-SCR-025 | Chroma Settings > Gestures / AirPods gestures | CH-EI-10 | CH-SS-033 | Medium |
| CH-SCR-063 | Problem reports, crash prompt and privacy controls | CH-SCR-025 | Chroma Settings > Privacy & tips; shake-to-report; report sheet; crash prompt | CH-EI-05, CH-AS-05 | CH-SS-034 | Medium |
| CH-SCR-064 | Settings backup, export, import and reset | CH-SCR-027 | Account > backup/export/import/reset (inferred) | CH-EI-07 | CH-SS-050 | Medium |
| CH-SCR-065 | App language | CH-SCR-025 | Chroma Settings > App language (inferred) | CH-MI-19 | CH-SS-042 | Medium |
| CH-SCR-066 | Welcome tour / first-run | CH-SCR-001 | First launch after install/update; Tour entry in settings | CH-MI-20 | CH-SS-042 | Medium |
| CH-SCR-067 | What's New / updates | CH-SCR-025 | Chroma Settings > About / What's New; update notice | CH-EI-06 | CH-SS-042 | Medium |
| CH-SCR-068 | Local Files / Your Files | CH-SCR-025 | Chroma Settings > Local files / Your Files | CH-MP-12 | CH-SS-039 | Medium |
| CH-SCR-069 | AutoMix controls | CH-SCR-036 | AutoMix/player settings (inferred) | CH-MP-08 | CH-SS-040 | Medium |
| CH-SCR-070 | Open in Chroma Safari extension settings | CH-SCR-001 | iOS Settings > Safari > Extensions > Open in Chroma | CH-EI-01 | CH-SS-041 | High for extension identity; Medium for settings UI |
| CH-SCR-071 | iPad layout | CH-SCR-001 | Run on iPad (inferred) | CH-MI-17 | CH-SS-046 | Low-Medium |
| CH-SCR-072 | iPhone Duo layout | CH-SCR-001 | Run on iPhone Duo (inferred) | CH-MI-18 | CH-SS-046 | Low |
| CH-SCR-073 | Discord linking | CH-SCR-027 | Account > Link Discord (inferred) | CH-EI-08 | CH-SS-051 | Low-Medium |
| CH-SCR-074 | Hardware keyboard shortcuts | CH-SCR-001 | iPad with hardware keyboard (inferred) | CH-EI-09 | CH-SS-052 | Low |
| CH-SCR-075 | Compatibility / unsupported-environment alert | CH-SCR-001 | Launch in an unsupported Spotify version or environment | CH-EI-11 | CH-SS-053 | Low-Medium |
| CH-SCR-076 | About, licenses and support | CH-SCR-027 | Account/About > Licenses / support (inferred) | CH-AS-04, CH-EI-06 | CH-SS-042 | Medium |
| CH-SCR-077 | Native-only pages (Now playing bar, Queue & devices, Home & Library, Glass lyrics) | CH-SCR-025 | Chroma Settings (native look only) | CH-MI-02 | CH-SS-043 | Medium |
| CH-SCR-078 | Sleep timer controls | CH-SCR-024 | Live Activity panel / timer control / Sleep timer action | CH-MP-13, CH-EI-02, CH-LS-07 | CH-SS-025, CH-SS-031 | Medium |
| CH-SCR-079 | Spatial voice settings | CH-SCR-025 | Chroma Settings > Spatial voice (inferred; may sit under Sing/Stage) | CH-MP-11, CH-MP-09 | CH-SS-056 | High for layout; Low for navigation (U-27) |
| CH-SCR-080 | Audio preset detail | CH-SCR-043 | Audio presets > tap a preset (OBSERVED, CH-VR-030) | CH-MP-03 | CH-SS-013 | High for layout; Low for audio result |

### 2.1 Modal, sheet and alert surfaces known or evidenced

| Surface | Trigger | Known content | Evidence |
|---|---|---|---|
| Look switch restart alert | Toggle Redesigned look | Restart Spotify notice | S8 strings; S5 |
| Untested-on-this-iOS warning | Redesign on untested iOS | Warning copy | S8 |
| Player cover/hold sheet | Hold player cover | Background, cover, shader, full-screen cover | S6 1.2.0 notes; S8 |
| Looks sheet | Hold artist/album header picture | Look cards, Heart, Make your own, paused-sharing notice | S8 strings |
| Logo editor | Hold album title / artist name | Still/animated image, background removal, trim, recolour, resize, share (Plus) | S6 1.2.0 notes |
| Lyrics sources sheet | Hold lyrics button | Source list, timing, import/paste/remove, Sync and Share, locked alignment row | S5, S8 |
| Line meanings sheet | Tap/hold annotated lyric line | Meaning, Copy, Share | S8 classes |
| Word timing settings | Time Lyrics Automatically | Listen from start, model download, Sync and Share | S8 |
| Playlist games | Playlist ⋯ > Games (inferred) | Six games, boards/results, With Music mode | S8 classes/keys; U-07 |
| Plus/purchase offers | Account and locked rows | Get Plus, Pay once, I already have Plus, pass/paused, code redemption | S8 strings; S2 |
| Crash prompt / shake-to-report | Crash or shake | Send crash reports, Ask what happened, report form | S3, S8 |
| Compatibility alert | Unsupported Spotify version/environment | Warning copy; LiveContainer/EeveeSpotify notes | S8; S10 |
| Empty/error states | Hub search, missing file, offline, missing model, no lyrics | Copy strings exist; exact layout unknown | S8 strings |

## 3. UI control catalogue

Controls below are known from copy, keys, class names or prior audits. Component types are inferred from wording and naming unless evidence says otherwise. Default values are unknown unless stated; "Unknown" is deliberate. All labels quoted are from C13 strings or official copy unless marked inferred.

| Control / label | Type (inferred) | Default / states | Interaction and result | Features | Evidence |
|---|---|---|---|---|---|
| Redesigned look | Toggle (switch) + ⓘ | Off/On; restart required | Turn on/off the redesign; two looks never active together | CH-MI-01 | S8/S5; restart alert string |
| Settings search field | Text field | Empty; results list | Filter settings pages by text | CH-MI-03/05 | S6 1.0.0-beta.1 note; existence in 1.3 unresolved U-03 |
| Part of Plus / Needs Plus | Informational badge / locked row state | Shown on restricted rows | Marks a control or page as Plus-gated; does not unlock it | CH-AS-02 | S8 strings 'Part of Plus', 'Needs Plus', 'Part of Chroma Plus' |
| Get Plus / Pay once / I already have Plus | Button rows (account) | Shown in Account | Start Patreon/Ko-fi purchase or redeem a code (external) | CH-AS-02 | S8 account.offer.* keys (strings to confirm); S2 |
| Plus pass / pass paused | Visual card + status | Active or paused | Shows membership state; pass visual tilts/catches light (1.0.0-beta.2 note) | CH-AS-02 | S8 'Chroma Plus pass', 'Chroma Plus pass, paused'; S14 |
| Hub kind chips / sort menu | Segmented chips + menu | All or one kind | Filter store items by kind and sort | CH-MI-04 | S8 SGHub classes, SGStoreKindChips, SGStoreMenuButton |
| Hub search field | Text field | Unavailable copy or Plus prompt (conflicting) | Searches chroma.pw Hub items (Plus, server) | CH-MI-05 | S8 SGHubSearch; copy conflict U-03 |
| Shared by You | List/section | Live and pending-review items | Shows user's shared items and review state | CH-MI-04 | S8 SGShared* classes, 'Shared by You' |
| Theme cards / Apply | Preview cards + button + lock | Light theme or page colour theme | Preview and apply a theme; applying is Plus per 1.3 copy | CH-AC-01 | S8 SGRTheme*, 'Applying it comes with Plus.' |
| Colour themes | Picker/list | Unknown | Choose page colour themes (album/playlist/artist colours from covers) | CH-AC-01 | S8 'Colour themes', 'spotifyglass.redesign.theme' |
| Accent colour | Colour picker / palette | Per-look default (native vs redesign separate) | Change app accent colour | CH-AC-02 | S8 SGRAccent, SGAccentDidChangeNotification; S19 |
| AMOLED / true black | Toggle | Unknown | Use true black backgrounds | CH-AC-03 | S8 SGRAmoled; S5 README (true black) |
| Liquid Glass controls / glass colour | Sliders / pickers | Unknown | Adjust glass clarity/fade/blur/colour | CH-AC-04, CH-MI-06 | S8 text 'How clear the glass is'; 'tabbar.glassColor' |
| App icon grid | Grid picker | Current primary/alternate | Pick home-screen icon; 41 Chroma alternates plus primary | CH-AC-06 | S8 icon resources (41 alternates, 42 previews); S1 |
| Font row / Add a font file | List + file picker | System/default | Pick app-wide font or import font; Workshop fonts Plus | CH-AC-05 | S8 /api/app/fonts, 'Add a font file', 'Workshop fonts come with Plus' |
| Cover hold sheet | Action sheet / menu | Closed | Choose background, cover, shader, full-screen cover; pick another edition, own picture/clip, or shared (Plus) | CH-AC-07/08/09 | S6 1.2.0 notes; S8 SGRSheetMenuHolder, strings |
| Cover/title hold logo editor | Editor tools (remove background, trim, recolour, resize) | Picked still/animated image | Create a logo for album/artist; sharing Plus; Community source | CH-AC-10 | S6 1.2.0 notes; S8 SGLogoShader*, logo endpoints |
| Hold header picture > Looks | Sheet with Look cards, Heart, Make your own | Shared Looks paused for now | Pick/heart a Look; make your own; Looks Plus | CH-AC-11 | S8 SGRLookSheet, 'Sharing Looks is paused for now.', 'Looks come with Plus.' |
| Lyrics look / text style | Style picker / segmented | Unknown default | Change lyric text style and size (six styles on homepage) | CH-AC-13 | S1 'Six styles'; S8 SGRKaraokeView |
| Lyric shader picker | Picker + preview cards | Unknown | Pick lyrics shader (built-in/shared, Plus) | CH-AC-13 | S1 lyric shader names; S8 /api/app/lyrics-shaders |
| Highlight rhymes | Toggle | Off (inferred) | Colour rhyming words in English songs (Plus) | CH-LS-10 | S8 'Highlight rhymes… It comes with Plus.' |
| Time Lyrics Automatically | Toggle / action | Off (inferred) | Time lyrics on device and enable Sync and Share (Plus) | CH-LS-09 | S8 copy; lyricsAutoSync |
| Sync and Share | Action button | Shown in sources sheet | Share word timing (Plus); server upload | CH-LS-09 | S8 copy; /api/app/lyrics-timing |
| Lyrics source picker | Ordered list (probably drag/order page) | Unknown default order | Pick lyrics source and adjust timing by holding lyrics button | CH-LS-02 | S5 README; S8 providers |
| Import / Paste Lyrics / Remove Imported Lyrics | Action rows | Available for local/imported lyrics | Import LRC or paste lyrics; one row lock-marked (Plus unresolved) | CH-LS-08 | S8 lyrics_sources.import.*; U-19 |
| Meaning sheet | Sheet with text + hold menu | Opens on annotated line | Read Genius annotation; Copy/Share | CH-LS-05 | S8 MeaningSheet classes; S3 |
| Turn sideways / landscape player | Orientation trigger + setting | Off/auto | Rotate into landscape with cover beside lyrics or cinema view; Plus per copy | CH-LS-07 | S1 demo; S8 'With Plus the player turns sideways' |
| Lock-screen style cards | Grid picker with Plus lock | Current style | Pick plain/bold, spinning record, poster, chat style; shared styles Plus | CH-AC-12 | S1 style names; S8 lockscreen.* |
| Audio effects cards | Cards + master switch | Unknown; page Plus-gated | Open EQ, bass boost, compander, convolver, reverb, balance, output control | CH-MP-01 | S8 SGDSP*, 'Plus is required to use audio effects.' |
| Graphic EQ curve | Drag/curve editor | Flat/Unknown | Drag EQ curve (AutoEq GraphicEQ format) | CH-MP-01 | S1 'Drag the curve'; S8 SGDSPGraphicEqEditor |
| Preset cards / Like / Save as preset | Cards + buttons | Built-in and community | Apply, like or save a preset; sharing Plus | CH-MP-03 | S1 preset names; S8 SGDSPPresetStore, /api/app/audio/* |
| Headphone list / AutoEq | Search list + apply/reset | No correction | Pick headphone and apply AutoEq correction | CH-MP-04 | S1; S8 SGDSPHeadphoneList, /api/audio/headphones |
| Speed / Pitch / Reverb sliders | Sliders + toggle | 1.0x speed, 0 pitch, 0 reverb (inferred) | Change playback speed/pitch (pitch can follow speed) and reverb; per-song/output memory | CH-MP-05/06 | S6 notes; S8 strings; U-12/U-16 |
| Sing model picker | Picker list with clean/fast labels | Unknown | Choose model for Sing along and Stem mixer; Studio cleanest; download/remove | CH-MP-09 | S8 'Pick one model…'; /api/app/sing/model/* |
| Stem faders | Sliders | Unknown | Mix separated stems | CH-MP-10 | S8 SGRSingFader, SGRStem* classes; U-06 |
| Stage controls | Sliders/toggles/picker | Unknown | Spatial, Venue, Head tracking, Bring back in front after, Room, recenter; Venue club/concert hall/arena | CH-MP-11 | S8 SGRStage*, keys stage.*, 'Stage comes with Plus.' |
| AutoMix | Switch + transition controls | Off | Beat-matched mixes; requires Spotify Premium; restart notices | CH-MP-08 | S8 strings; S1/S2 |
| Vibrations / Music Haptics | Toggles + pickers | Unknown | Controls and music haptics strength, Follows (Everything/Beat/Bass), Tab bar taps | CH-MP-14 | S8 strings; S17 issue #230 |
| Sleep timer | Width? duration picker + start/cancel | Off | Timer in Live Activity/Shortcuts; Plus per copy; fade addition in Spotium | CH-MP-13 | S8 SGSleepTimerIntent; U-19 |
| Web Player status + link/QR | Status label, buttons, QR | Off/Needs Plus | Open/close session, copy link, show QR, set who can open/control | CH-EI-04 | S8 keys; S1 'On any screen' |
| AirPods gestures | Toggle + teach flow + sliders | Off | Teach nod/shake, sensitivity, chime, double-tap zones | CH-EI-10 | S8 gestures.*; S5 |
| Problem report form | Form: screenshot/layout/settings/recording+trim | Opened by shake/after screenshot/crash | Send report to chroma.pw (account required); privacy controls | CH-EI-05 | S8 about.bug_report.*; S3 |
| Music Recognition waveform | Button/tab + listening view | Idle | Listen and match via Shazam; Previous Finds; optional local recording settings | CH-DA-01 | S8 SGSongRecognition*, songRecognition.*; U-12 |
| Ambient scene/sound grid | Cards + mix + timer | Part of Chroma Plus | Choose scenes/sounds, mix, timer, download, lower during loud music | CH-DA-02 | S8 SGAmbient*, ambient.* |
| Recap cards | Story cards + archive | Yearly free; weekly/monthly Plus | View and announce recaps; poster/archive | CH-DA-03 | S8 SGYearsCard, copy |
| Playlist games grid | Cards/list of six games | Free; With Music needs Sing/Plus (inferred) | Open Guess the Cover, Finish the Lyric, Pairs, Cover Puzzle, Guess the Song, Order by Year | CH-DA-05 | S8 classes/keys; U-07 |
| App language list | List picker | System/current | Change app language; ten languages per README | CH-MI-19 | S5; S8 'App language' |
| Tab list editor / Add a tab | Ordered list + picker | Current tabs | Choose tabs, order and icons | CH-MI-07 | S8 'Add a Tab', SGOrderPage; S5 |
| Settings backup buttons | Rows/buttons | Unknown | Back up to account (Plus), restore, export/import/reset | CH-EI-07 | S8 'Back up settings to your account'; S3 |
| Welcome tour cards | Paged cards | First run | Introduce features and looks; close/skip | CH-MI-20 | S6 1.2.0 notes; S8 |

### 3.1 Control types and expected behaviour

- **Toggles/switches:** look switches, Plus gates, privacy, haptics, AutoMix, functionality. Chroma settings are commonly read at launch or restart; the restart notices for look and AutoMix confirm at least those need a restart.
- **Sliders:** EQ curve, glass fade/blur, speed/pitch/reverb, stem faders, Stage room/tracking parameters, sensitivity.
- **Pickers and order pages:** tab order, lyrics source order, fonts, app icons, styles, presets, models. Public base source uses `SGOrderPage` for ordered lists (S22).
- **Segmented chips:** Hub kind filters, store chips, Store kind chips (`SGStoreKindChips`).
- **Text fields:** settings search, Hub search, report fields, playlist search/pull-to-find.
- **Lists/cards:** settings rows, cards (audio effects, presets, themes, looks, styles, shaders, recaps, games, items).
- **Context menus and hold actions:** hold gestures are a primary Chroma interaction pattern (cover, title, artist name, header picture, lyrics button). Exact menu ordering is unconfirmed.
- **Toolbars/navigation:** Liquid Glass controls; navigation row structure is not observed.
- **Custom player controls:** cover, title/artist, progress, transport, lyrics line, devices, volume, more menu, shader background, Sing/Stage entry.
- **Visual effects:** word-by-word highlight, line blur, rhyme colours, shaders, HDR, animated covers, page colour themes, glass.
- **Loading states:** model download, shader/Hub fetches, preset apply errors, missing files. Copy exists ("Could not apply the preset", "Could not delete the preset", "A file of this preset is no longer on chroma.pw."), layout unconfirmed.

## 4. Visual design system

### 4.1 Exact or directly evidenced characteristics

| Area | Evidence-backed description | Source |
|---|---|---|
| Overall language | iOS 26 Liquid Glass redesign; also a Native look with Chroma extras | S5, S1 |
| Two looks | Redesigned and Native are mutually exclusive; both can be switched only once at launch | S5, S8 |
| Redesigned pages | Apple Music-style layouts: album, artist, playlist pages; one large Library title; glass tab bar, search field, mini player and player | S5, S6, S8, S1 |
| Backgrounds | Redesign described as black throughout; AMOLED/true black option; page colour themes derived from album/playlist/artist covers; Home/Library can take playing song colours | S5, S6, S1, S8 |
| Glass | Liquid Glass on controls and bars, with fade/blur sliders and glass colour; three glass states implied by controls | S1, S8 |
| Colour | Separate accent colour per look (native vs redesign); light theme and colour themes on the Themes page; artist/album/playlist Play buttons in page colour | S6, S8, S1 |
| Lyrics typography | Word-level highlight; surrounding lines blur; six text styles "from plain to big and bold"; translation/pronunciation lines; RTL support | S1, S5, S8 |
| Lyric shaders | Named built-ins on homepage: Neon sign, Inferno, Hologram, Chrome, Blueprint, Split-flap, Frost, Liquid gold; shared shaders via Plus | S1, S8 |
| Player shaders | Named on homepage: Frutiger Aero, Campfire, Car Radio, Skywriting, Kinetic Type, Depth; Prism, Ribbons, Caustics, Waterfall, Kinetic Type, Lush Pulse (homepage demo list); HDR brighter than white on HDR screens | S1, S8 |
| Lock-screen styles | Named on homepage: Vinyl, Poster, Messages, Polaroid, Stickers; plain and bold, spinning record, poster, chat styles | S1, S6 |
| Animated covers | Album cover animation plays on player, album page, lock screen, lists, Home, Search; CD slides out of case; custom clips 3-12 s | S1, S6, S8 |
| Artwork/layout | Artist page: full photo at top, name over it, liked songs, large-cover release shelves, round Play button; album page countdown for unreleased albums | S1, S6, S8 |
| Haptics | Controls, beat/bass-following music haptics, tab bar taps | S8, S1 |
| Icons | 41 alternate app icons + primary (`SGPrimaryIcon`, look `DiscoChroma`); 42 previews incl. Spotify/default; SF Symbols likely for UI icons (public base uses SFSymbols, S22) | S8, S22 |
| App font | One app-wide font choice; downloadable/imported fonts; Workshop fonts Plus | S5, S1, S8 |
| Language | Chroma in ten languages | S5, S8 |
| iPad/landscape | iPad full-screen player (1.0.0-beta.2); landscape lyrics/player with side-by-side and cinema layouts (1.2.0; Plus) | S6, S8, S1 |

### 4.2 Visual estimates (not exact; no values invented)

These are **estimates** from screenshots/demos in marketing material and Apple-platform conventions. They must be replaced by measurements from supplied screenshots before any pixel matching.

- Rounded corners are consistent with iOS 26 Liquid Glass (capsule/pill controls, rounded cards); **exact radii unknown**.
- Typography appears to be system SF Pro / SF Pro Rounded-like with large bold titles and italic or bold artist text in players; **exact fonts, weights and sizes unknown**.
- Spacing and margins follow standard iOS grouped settings/sidebar spacing; **exact values unknown**.
- Dark surfaces dominate the redesign; light theme and colourful cover-derived page backgrounds are explicit alternatives; **exact colour values and gradients unknown**.
- Animations: player expands from mini player; page transitions, animated covers, shader motion, lyric blur/sweep, auto-hiding landscape controls. **Durations, curves and frame rates unknown**.

### 4.3 Appearance matrix (what must be captured)

| State | Light | Dark | Notes |
|---|---|---|---|
| Redesigned UI | Themes/light theme supported (applying Plus) | Default redesign (black/AMOLED, accent, glass) | Exact styling unverified |
| Native look | Spotify light theme with Chroma extras | Spotify dark theme with Chroma extras | Chroma native-only pages appear |
| Player | Portrait and landscape; shader background; full-screen cover | Same | HDR on HDR screens |
| Lyrics | Six text styles × lyric shaders × accent/page colours | Same | RTL variants |
| Lock screen / Live Activity | Lyrics artwork and styles; Live Activity views | Same | iOS 17+ Live Activity |

## 5. Interaction descriptions by area

### 5.1 Settings and account

Chroma Settings is grouped, with previews beside look switches and search documented in 1.0.0-beta.1 (existence in 1.3.0 not confirmed, U-03). Locked rows show `Part of Chroma Plus` or `Needs Plus`; the user must sign in and have Plus. Settings are opened from Spotify's settings/side drawer/tab bar depending on build. Account shows sign-in state, Plus pass/status, purchase and code paths, device list, links to chroma.pw and backup/export/reset. **Never bypass or spoof Plus.**

### 5.2 Hub and Workshop

Hub is the in-app store backed by chroma.pw. Users browse shelves/kinds (player shader, tab-bar shader, lyrics shader, lock-screen style, audio preset), open item detail, heart/like, use maker/people screens and manage Shared by You (live/pending review). Hub browsing and downloads are Plus-gated in compiled code. Hub search has conflicting copy: `Searching chroma.pw comes with Chroma Plus.` also appears with `Search isn't available yet. Each kind's list can still search.` (U-03).

### 5.3 Player and pages

The player opens out of the mini player. Tapping/holding controls exposes the hold-cover sheet, more menu, lyrics, queue/devices, Sing/Stage and sleep timer. Page-level gestures: hold album cover to choose an animated/custom/shared cover; hold album title or artist name to create a logo; hold artist or album header picture to pick or make a Look. Playlist pages gain search-in-playlist and games in 1.3. All paths are inferred.

### 5.4 Lyrics and singing

Lyrics are word-timed with line blur; tapping a line seeks; annotated lines open a meanings sheet. Holding the lyrics button opens the sources sheet (source picker, timing shift, imported lyrics, Sync and Share). 1.3 adds Highlight rhymes (Plus, English), Time Lyrics Automatically/Sync and Share (Plus), lyrics shaders, and lock-screen lyrics styles. Landscape rotates into a side-by-side or cinema view (Plus per copy). Sing/Stage start from the player bottom button; models download on device; Stage places stems in a venue and tracks head movement with AirPods.

### 5.5 Sound, haptics and playback

Audio effects are Plus-gated (copy: "Plus is required to use audio effects"). The page has a master switch, EQ curve, effect cards, files/presets/headphones entries. Speed/pitch/reverb live in the player more menu/audio settings. AutoMix requires Spotify Premium and never unlocks it. Haptics follow controls/beat/bass; 1.3 adds Tab bar taps. Sleep timer is available through Live Activity/Shortcuts and its Plus scope is partly unresolved (U-19).

### 5.6 Discovery, extras and extensions

Music Recognition listens via ShazamKit and keeps Previous Finds (Plus). Ambient sounds provide scenes/sounds/mixes/timers (Plus). Recaps show weekly/monthly (Plus) and yearly (free) stories and posters; Listening stats are local with Spotify export import. Playlist games add six games (rules partly unknown). Podcasts/audiobooks have show/episode pages and an episode player. Live Activity has Lyrics, Queue and Controls/Panel views plus sleep timer. Chroma Live shows the phone's player/lyrics in a browser without sending audio (Plus). AirPods gestures, Safari extension, Shortcuts/Action Button/Control Center actions complete the surface.

### 5.7 First-run, errors and subscription states

Welcome/tour, What's New after updates, crash prompt and shake-to-report, problem report form with screenshot/layout/settings/screen recording + trim, privacy controls, unsupported-version/environment alerts. Locked and paused states are first-class UI: `Chroma Plus pass, paused`, `Part of Plus`, `Needs Plus`, `Sign in with Plus to ...`, `Sharing Looks is paused for now.`

## 6. Screenshot matching plan

- **Folder:** `docs/research/chroma/screenshots/` (created, empty). No fake screenshots or empty image files. Do not add a text file with Chroma branding there unless the branding audit allowlist is updated; binary images are skipped by the text audit.
- **Naming:** `CH-SS-###-<short-name>.png`; keep originals unchanged; letter suffix for extra views of the same screen; clips `.mov`/`.gif`.
- **Rows:** 56 prepared rows in `outputs/chroma-screenshot-index.md` (original 42 retained; Phase 2 added CH-SS-043 to CH-SS-053; Phase 3 added CH-SS-054 to CH-SS-056) covering all 85 features. Visual-reference evidence is annotated separately (25 rows have refs; 31 `NOT_FOUND`; 0 real-device captures).
- **States:** `PENDING_SCREENSHOT` → `RECEIVED` → `ANALYZED` (or `NEEDS_CLARIFICATION` / `NOT_APPLICABLE`). Never mark `ANALYZED` without reviewing the actual image. Never mark a feature runtime-working from a screenshot.
- **Per-screenshot metadata:** date, device, iOS, Spotify version/build, Chroma version/build, account context (signed out / account / Plus / Spotify Premium), language/region, preceding action.
- **Privacy:** redact e-mail, names, friend activity, payment and report contents.
- **Update procedure:** file image → fill row from image only → update `chroma-screen-hierarchy.json` screen controls/status → update inventory `screenshot_refs`/`evidence` → regenerate catalog in `chroma-research.md` §5 if inventory changes → update unknowns/matrix/roadmap → rerun consistency and branding checks.

### 6.1 Added rows

| ID | Screen / menu | Path (to confirm) | Controls to capture | Features | Strings to confirm | Questions | Status |
|---|---|---|---|---|---|---|---|
| CH-SS-043 | Redesigned vs native look | Chroma Settings > Appearance > Redesigned look (inferred) | Look switch, ⓘ info, restart alert, native-only page rows, before/after appearance | CH-MI-01, CH-MI-02, CH-MI-17, CH-MI-18, CH-MI-02 | Redesigned look; Native-only pages (Now playing bar, Queue & devices, Home & Library, Glass lyrics) | §4.1, CH-MI-01/02 | PENDING_SCREENSHOT |
| CH-SS-044 | Library tab | App shell > Your Library tab | Large title, filter/search, rows, Liked Songs entry, library colours | CH-MI-10, CH-MI-14 | Library strings; 1.2/1.3 library copy | §4.1, CH-MI-10 | PENDING_SCREENSHOT |
| CH-SS-045 | Queue / Up Next / devices | Player > Queue / device button (inferred) | Queue list, device button, device list, labels | CH-MI-15, CH-MP-07 | Queue and devices strings | §4.1, CH-MI-15 | PENDING_SCREENSHOT |
| CH-SS-046 | iPad and iPhone Duo layouts | Run on iPad / iPhone Duo (inferred) | iPad layout, full-screen player, hardware keyboard layout, Duo layout option | CH-MI-17, CH-MI-18 | iPad/Duo strings and keys | §4.1, CH-MI-17/18 | PENDING_SCREENSHOT |
| CH-SS-047 | Fonts page | Chroma Settings > Appearance > Font (inferred) | Font list, app-wide choice, Add a font file, Browse more fonts, Workshop fonts (Plus) | CH-AC-05 | Add a font file; Browse more fonts; Workshop fonts come with Plus | §4.2, CH-AC-05 | PENDING_SCREENSHOT |
| CH-SS-048 | Shaders: player picker, tab-bar picker, editor and debug | Player / Tab bar settings / browser editor (inferred) | Built-in and shared shaders, HDR, per-song shuffle, preview, code editor, variables, device debug tabs | CH-AC-14, CH-AC-15, CH-AC-16, CH-AC-13 | Shared shaders come with Plus; Shared tab bar shaders come with Plus | §4.2, CH-AC-14/15/16 | PENDING_SCREENSHOT |
| CH-SS-049 | Small appearance and interface options | Chroma Settings > Appearance / Interface (inferred) | Small toggles and options; glass controls; page colour follower; player hide options | CH-AC-17, CH-AC-04, CH-MI-21 | Small option labels | §4.2, CH-AC-17 | PENDING_SCREENSHOT |
| CH-SS-050 | Settings backup, export, import and reset | Chroma Settings > Account (inferred) | Back up to account, restore, export, import, reset, version/device info | CH-EI-07 | Back up settings to your account | §4.6, CH-EI-07 | PENDING_SCREENSHOT |
| CH-SS-051 | Discord linking | Chroma Settings > Account (inferred) | Link/unlink Discord, linked name, Plus role state | CH-EI-08 | Discord link strings | §4.6, CH-EI-08 | PENDING_SCREENSHOT |
| CH-SS-052 | Hardware keyboard shortcuts | iPad with hardware keyboard (inferred) | Keyboard shortcuts, discoverability overlay if any | CH-EI-09 | Keyboard shortcut strings | §4.6, CH-EI-09 | PENDING_SCREENSHOT |
| CH-SS-053 | Compatibility / unsupported-environment alert | Launch on unsupported Spotify version or environment | Alert text and controls; LiveContainer/EeveeSpotify warnings | CH-EI-11 | Unsupported version strings | §4.6, CH-EI-11 | PENDING_SCREENSHOT |

### 6.2 Coverage

- Screens in hierarchy: **80**; screenshot rows: **56**; real-device received: **0**; reviewed: **0**.
- Feature IDs referenced by screenshot rows: **85 / 85**.
- Visual-reference availability (Phase 3): 25 rows have visual reference evidence (14 `EVIDENCE_FOUND`, 10 `PARTIAL_EVIDENCE`, 1 `SUPPLEMENTARY_EVIDENCE`), 31 `NOT_FOUND`; 24 of 80 screens have visual references (19 `EVIDENCE_FOUND`, 3 `SUPPLEMENTARY_EVIDENCE`, 2 `PARTIAL_EVIDENCE`), 56 `NOT_FOUND`. All remain `PENDING_SCREENSHOT` for real-device capture.
- Screens with homepage-demo evidence in Phase 2 (now expanded by the official clips): CH-SCR-001, CH-SCR-004, CH-SCR-006, CH-SCR-011, CH-SCR-012, CH-SCR-016, CH-SCR-019, CH-SCR-023, CH-SCR-024, CH-SCR-037, CH-SCR-038, CH-SCR-041, CH-SCR-049, CH-SCR-060; Phase 3 adds visual refs to CH-SCR-007, 014, 029, 034, 035, 042, 043, 044, 046, 048, 056, 065, 078, 079, 080 (full list in §9.7).

## 7. What the screenshots must resolve

1. Real navigation paths, page order and settings labels (U-03, U-15, U-20).
2. Free vs Plus states and exact lock copy on each page (U-09, U-12, U-19).
3. Lyrics source roster/order and import gate (U-05).
4. Stem list, Stage labels and model choices (U-06, U-20).
5. Playlist games rules, board sizes and gating (U-07).
6. Exact visual tokens: colours, typography, radii, spacing, icon sizes, animation states.
7. Hub search state (live/disabled) (U-03).
8. Whether Every known screen exists in beta.4 and whether any is native-look-only or Plus-unreachable.

## 8. Limitations

- No screenshots, no device runtime, no design files, no source. All layout statements are evidence summaries, not measured specifications.
- Compiled strings can contain stale or unreachable copy; class names prove presence only.
- Some labels listed in the screenshot index are expected strings, not confirmed visible labels.
- Server-driven screens (Hub contents, Looks, shared styles) vary by account/server and were not accessed.

---

## 9. Phase 3 visual evidence update (21 December 2026)

Source: read-only inspection of `/Users/codeboy2012/Desktop/PwEevee UI's` (S24): 44 visual files (31 MP4 byte-identical to official chroma.pw homepage media; 13 WebP device-framed stills with unconfirmed provenance; 2 exact duplicates). Full inventory, reference map and limits are in `docs/research/chroma/chroma-ui-evidence-analysis.md`; machine-readable data in `outputs/chroma-evidence-register.json`. This section records what the visual material adds to the specification and does **not** mark any screen as real-device verified.

### 9.1 Observed visual tokens (sampled from frames) vs unknown specifications

| Area | Observed in official clips / stills | Evidence | Status of value |
|---|---|---|---|
| Page background | `#000000` on settings pages; cover-derived tints on album/artist/player (Starboy red/blue, SOS blue, Life of a Showgirl teal/green, Radical Optimism teal, NF, etc.) | CH-VR-001, 003, 015, 024, 031, 035, 039, 040, 041 | Sampled pixel value (Medium); colour-follower algorithm unknown |
| Settings card surface | ≈ `rgb(27,29,28)` / `#1B1D1C` | Sampled frames (CH-VR-001, 015; still CH-VR-006) | Sampled estimate, video compression possible |
| Accent swatches | Six visible swatches ≈ blue `#0A85FE`, pink `#FF385F`, orange `#FEA108`, red `#FD2E48`, green `#22D55F`, plus rainbow/multicolour; `Automatic accent colour` switch off; clip's active accent red/pink | CH-VR-001 | Sampled estimate; exact default/colour space unconfirmed |
| Card geometry | Settings cards side margins ≈29 px at 720 px width; corner radius ≈30–36 px | CH-VR-001, 015, 041 | **Estimate**; native points/device scale unknown |
| Surface / glass | Liquid Glass material on tab bar, mini player, controls; player circular glass overlay in `speed-pitch.webp`; Appearance controls Glass (Regular/None), Tint (Regular/None), Glass reacts to touch | CH-VR-017, 029, 038, 015, 041, 042 | Presence High; material parameters unknown |
| Typography | Font cards: San Francisco, New York (serif), SF Mono, SF Rounded (rendered `Aa`), More fonts; preview switches serif/sans; lyrics/display titles use bold/large styles; page-specific artist/album logos as artwork | CH-VR-015, 016, 021, album/artist clips | Names High; sizes/weights/line heights unknown |
| Controls | Rounded cards/pills; green on-switch; horizontal sliders with numeric labels (Distance, Room, Back in front After, Instruments width; Strength 100%); chips/segments (EQ presets; Week/Month/Year/All; Browse/My presets); `Custom / Reset` | CH-VR-014, 030, 036, 040, 044, 042 | Appearance High; sizes/states incomplete |
| Icons | SF Symbols-style UI icons; picker `All icons 35` with 15 names visible (Spotify, Chroma group, Glass group) | CH-VR-004, player/album clips | Visual High; 35 vs 41 compiled alternates unresolved (U-08) |
| Tab bar / mini player | Glass capsule tab bar over content; compact mini player with artwork/title/artist/play-pause; options `Icons and names` / `Icons only`, Separate last tab, Fade under the tab bar, Apple-style icons, Music app style, Artist under the title | CH-VR-017, 029, 041, 042 | High for options visible; other tab-bar settings unshown |
| Motion | Accent preview updates; font preview switches; glass preview; CD slides/spins; animated motion cover; artist header photos crossfade; landscape controls auto-hide; EQ drag; preset Apply→Applied; Spatial preview responds to sliders | CH-VR-001, 004, 009, 010, 011, 012, 014, 015, 021, 028, 030, 036, 042 | Observed High; durations/curves/frame rates not measured |

**Still unknown:** native logical point values, device scale, font weights/sizes, exact blur/tint parameters, shadows, separator colours, hit-target sizes, dark/light colour matrices (no light mode in any reference), animation timings, haptic patterns.

### 9.2 Observed screen composition and navigation

| Screen / flow | Observed composition | Observed transition | Evidence |
|---|---|---|---|
| Appearance (`CH-SCR-029`) | Scroll: song preview card → `Chroma` / `Spotify-like` look cards → ACCENT COLOUR swatches + Automatic toggle → TOP EDGE Blur/Solid/Off → APP ICON row (`All icons 35`) → FONT cards → LIQUID GLASS controls → restart banner `1 change needs a restart` | Swatches/font/glass/tab toggles update preview; `All icons 35 >` opens picker | CH-VR-001, 004, 015 |
| App icon picker (`CH-SCR-034`) | Rows/groups Spotify, Chroma (Flat, Dark, Cobalt, Mono, Rings, Palms, Palms Flat), Glass (Glass, White, Blue, Pink, Purple) | Appearance row → picker → back; selection not shown | CH-VR-004 |
| Tab bar editor (`CH-SCR-007`) | Live preview card; Icons and names / Icons only; toggles; MINI PLAYER options; TABS list (Playlists, Home, Your Library, Search, Create) with drag handles/checks; Add a tab; Use Spotify's tabs | Toggle Fade under tab bar changes preview; scroll | CH-VR-041, 042 |
| Audio effects (`CH-SCR-041`) | Effects switch; Presets (Custom); Headphones; Preset per output (Off >); Output control (Post gain, Limiter threshold/release); cards Multiband compander, Bass boost, Equalizer, Graphic EQ, Convolver (IR, Optimization Original/Trimmed/Minimum phase, ViPER DDC, Liveprog), Reverb, Crossfeed | Headphones row → list/search/select → returns with row updated; EQ drag | CH-VR-006, 007, 013, 014 |
| Audio presets (`CH-SCR-043`) | Browse / My presets; Search presets; Chroma section (Bass boost, Vocal, Clarity, Warm; See all 23); From the community (Popular/New/Favourites; hearts) | Tap preset → detail; back | CH-VR-030 |
| Audio preset detail (`CH-SCR-080`) | Title; parameter rows Post gain, Limiter, Bass boost, Equalizer, Reverb, Stereo widening; Apply preset → Applied; Remove from Library | List → detail → Apply/Applied → back | CH-VR-030 |
| Headphones/AutoEq (`CH-SCR-044`) | Search; None; list rows with type + measurement credit; search results with variants (AirPods Pro 2 51–91 dB + ANC) | Search; select variant; back | CH-VR-007 |
| Player/lyrics (`CH-SCR-016`, `019`) | Cover, title/artist, progress/times, transport, add/like, bottom row, lyric lines (active bold, context blurred), translate/wand, vertical Sing fader (inferred) | Landscape rotation split view + auto-hide controls; other gestures not shown | CH-VR-003, 016, 021, 027, 029, 034, 038, 043 |
| Album (`CH-SCR-011`) | Full-bleed header with title artwork/logo, Play pill, shuffle/add, track rows, song count/duration, mini player, page tint; animated/CD/motion covers | Scroll collapses header; cover animation plays | CH-VR-003, 009, 010, 028, 018, 031, 035, 039, 024 |
| Artist (`CH-SCR-012`) | Full-bleed cycling photos, logo/wordmark, monthly listeners, You liked, Popular with counts, Show more, Popular Releases | Scroll; photos cycle | CH-VR-005, 008, 011, 012, 019, 020, 023, 032 |
| Spatial voice (`CH-SCR-079`) | Orbit/head preview + caption; Spatial voice switch; Distance (m), Room (%), Back in front After (s), Instruments width (%); explanatory copy | Sliders drag; preview dots move; switch toggled; parent/path not shown (U-27) | CH-VR-036, 037 |
| Lock screen / Live Activity (`CH-SCR-024`) | Large lyric lines over blurred cover; media panel (waveform, star, prev/pause/next, AirPlay, times); flashlight/camera; Swipe up to open; still shows lower Queue pill + timer icon panel | Clip shows lock screen; no unlock/Dynamic Island/picker | CH-VR-025, 026, 027 |
| App language (`CH-SCR-065`) | Automatic (Spotify's language); ten languages each `100% translated · Machine translated`; Help translate | Scroll only; switching not shown | CH-VR-022 |
| Listening stats (`CH-SCR-056`) | November so far; total time/plays/mostly artist; Week/Month/Year/All; date range arrows; comparison; Today; bar chart; Top artists/songs | Scroll; Month selected; no entry/import/recap UI | CH-VR-040 |
| Vibrations (`CH-SCR-048`) | Pulsing ring preview; Tap it to feel button taps; BUTTONS: Button taps switch, Strength 100% | Preview animates; other rows unshown | CH-VR-044 |

### 9.3 Reusable UI components and state requirements

| Component | Used by | Required state / inputs | Native vs custom strategy (proposal only) |
|---|---|---|---|
| `SettingsCard` / grouped row | All settings pages | title, subtitle/value, leading icon, trailing chevron/switch/control, tap handler | SwiftUI `List`/`Form` section + custom row or UIKit cell; preserve existing `SGModPage` conventions; custom styling for dark cards |
| `SettingsToggleRow` / `SliderRow` / `SegmentedChips` | Appearance, Audio effects, Tab bar, Spatial voice, Vibrations, Stats | bool, binding/value label, enabled/disabled, optional Plus lock | SwiftUI `Toggle`, `Slider`, custom chip bar; UIKit equivalents if page is UIKit-hosted |
| `RestartBanner` | Appearance (bottom) | change count/needs-restart flag + action | Small SwiftUI/UIKit banner; persistence of pending change unresolved |
| `PreviewCard` | Appearance (song preview), Tab bar (live preview) | artwork, title/artist, accent, font, glass settings | Rendering composition; custom overlay for glass; reuse existing player card views where available |
| `AccentSwatchRow` | Appearance | selected swatch, six palette values + automatic toggle | Native buttons + colour circles; exact palette tokens in a single theme model |
| `IconPickerGrid` | App icon picker | icon preview assets, names/groups, selected state, count | Grid (SwiftUI `LazyVGrid`/UIKit collection) + existing icon assets; Chroma artwork needs authorization (not copied) |
| `FontChoiceCard` | Appearance font section | font display name, sample `Aa`, selected state, `More fonts`/import entry | Native font loading/registration with `UIFont`/SwiftUI `.font`; existing font manager reused |
| `GlassOptionControls` | Appearance Liquid Glass section | Glass/Tint regular/none, reacts-to-touch bool | Native pickers/toggles; glass material applied natively where iOS 26 API exists |
| `EffectCard` | Audio effects | title, subtitle, switch/chevron/parameter controls, active state | SwiftUI cards over existing audio-effect engine; do not rewrite DSP |
| `EQCurveEditor` | Graphic EQ | 15 band gains, frequency labels 25 Hz–16 kHz, ±12 dB scale, drag state, value tooltip, presets | **Custom rendering** (SwiftUI `Canvas`/`Shape` or UIKit `CAShapeLayer`/`UIBezierPath`), gesture handling separate from audio model |
| `PresetCard` / `PresetDetailRows` | Presets list/detail | name, source section, heart count, parameter rows, apply/applied/remove state | Native list/cards; state model must distinguish applied preset id, local library/library membership and server state |
| `HeadphoneSearchRow` | Headphones/AutoEq | search text, model variants, type, measurement credit, selected/None | Native searchable list; catalogue data provider behind a store/protocol |
| `ParameterSlider` | Spatial voice, Vibrations, | value, unit, range, on-change preview | Native Slider with labels; Spatial preview requires custom rendering |
| `SpatialOrbitPreview` | Spatial voice | head/orbit dots responding to sliders (Distance, Room, After, Instruments width) | **Custom rendering** (SwiftUI `Canvas`/TimelineView or Metal); no proprietary renderer copied |
| `PlayerSurface` / `LyricsRenderer` | Player, lyrics, landscape | artwork, playback state, lyric lines + active word/line index, blur states, translation/pronunciation flags, controls visibility | Transport/controls native; lyric karaoke/blur/shaders **custom rendering**; preserve existing lyrics pipeline |
| `AlbumArtistHeader` | Album/artist pages | artwork/logo/photo collection, collapse progress, page tint, play state | Custom header layout + scroll transition; artwork animation hooks; tint colour follower |
| `TabBarGlass` / `MiniPlayer` | Main shell | tab selection, tab layout/style options, mini player metadata/play state, fade setting | Preserve existing tab-bar/mini-player implementation; native materials plus custom glass where needed |
| `StatsChart` | Listening stats | period, date range, totals, bar series, top lists | Swift Charts if deployment target allows, else custom bars; data model local |
| `VibrationRingsPreview` | Vibrations | strength, active state | **Custom rendering** (SwiftUI/Core Animation); haptic engine separate |
| `LanguageList` | App language | language id, native name, translation status label, automatic flag | Native list; localization resources; restart behaviour unresolved |

**State-model notes (requirements, not established storage):** Appearance requires a single effective appearance model (look, accent/automatic, top edge, icon, font, glass options, pending restart); Audio effects needs master enable, preset/per-output selection, headphone selection, 15-band EQ, files/IR/DDC selection, and preset-apply state; Tab bar needs tab order/list, icon mode, mini-player options and bar toggles; Spatial voice needs enable + four numeric parameters with preview state; Listening stats needs period/date selection and aggregated data; Vibrations needs button/strength (other rows unobserved); App language needs current/automatic language. Storage keys, defaults, persistence and server sync are not established by visuals.

### 9.4 Native vs custom rendering guidance

- **Use native SwiftUI/UIKit controls** for grouped settings lists, toggles, sliders, chips, search fields, navigation push/back, switches, buttons, pickers and standard sheets. The Chroma screens use standard iOS interaction affordances in the observed clips; do not build custom controls without need.
- **Custom rendering is justified** where visuals cannot be expressed by stock controls: lyric karaoke/blur/word highlight and shader backgrounds (preserve existing Chroma/Spotium rendering pipeline); EQ curve editor; Spatial voice orbit preview; vibration ring visualiser; page colour follower and album/artist header transitions; glass overlays/materials where system APIs are insufficient; animated covers; stats bar chart if Swift Charts is unsuitable.
- **Preserve existing Spotium and PwEevee functionality:** reuse existing audio DSP, lyric/translation, head-gesture, Live Activity, Web Player, icon and settings infrastructure; add Chroma-specific views/adapters rather than forking engines. Do not copy compiled Chroma code, protected icon payloads or server content.
- **Unverified visuals:** Sources, entry points and Plus/free states for the screens above remain unknown; a visual component must not imply backend entitlement or runtime behaviour.

### 9.5 Platform, accessibility and localization requirements

- **iPhone portrait:** observed. **Landscape:** player/lyrics split view with auto-hidden controls (CH-VR-021); other screens not shown. **iPad / iPhone Duo:** no visual reference; keep existing inferred screens and treat layout as unverified. **Dynamic Island:** not shown; Live Activity views remain inferred. **Lock screen:** lyric line layout observed; style picker and Plus state not shown. **Widget/Live Activity extension:** existing Spotium Live Activity must be preserved/merged; U-29 applies to the queue/timer panel identity.
- **Accessibility (requirements; no accessibility evidence in the visual material):** all controls need VoiceOver labels/traits and visible focus; Dynamic Type support on settings/stat/list rows; contrast for text on cover-derived backgrounds and glass; minimum 44×44 pt hit targets; Reduce Motion alternatives for animated covers, pulsing rings, tab/glass effects and auto-hiding controls; Reduce Transparency fallback for glass; slider values exposed as adjustable; colour swatches need accessible names and not rely on colour alone; lyric lines should not be truncated under larger text; haptics require non-haptic equivalents.
- **Localization:** App language page lists ten languages + Automatic, each "100% translated · Machine translated", plus Help translate (CH-VR-022); settings labels in clips are English. Plan localizable strings for all new Chroma labels, RTL layout support for lyrics (documented in prior research), translation/pronunciation lines, and locale-aware dates/numbers for Listening stats (`November 1 – 19, 2026`, durations, percentages). Actual translations other than the status labels were not inspected.

### 9.6 Coverage after this intake (UI)

| Metric | Value |
|---|---:|
| Screens | 80 (2 added) |
| Screens with visual refs | 24 (19 `EVIDENCE_FOUND`, 3 `SUPPLEMENTARY_EVIDENCE`, 2 `PARTIAL_EVIDENCE`) |
| Screens without visual refs | 56 (`NOT_FOUND`) |
| Screenshot rows | 56 (3 added) |
| Rows with visual reference evidence | 25 (14 `EVIDENCE_FOUND`, 10 `PARTIAL_EVIDENCE`, 1 `SUPPLEMENTARY_EVIDENCE`) |
| Rows without visual reference | 31 (`NOT_FOUND`) |
| Real-device screenshots | 0 received, 0 analysed; all rows `PENDING_SCREENSHOT` / `NOT_STARTED` |
| Path status | 72 inferred, 5 partially observed, 2 observed, 1 observed inline |

**Highest-priority missing visual evidence** (full table and reasons in `docs/research/chroma/chroma-ui-evidence-analysis.md` §8): Chroma Settings root (CH-SS-001), Account/Plus (CH-SS-002), Themes/light mode (CH-SS-005), Looks (CH-SS-006), lock-screen styles picker (CH-SS-007), speed/pitch/reverb (CH-SS-015, resolves U-28), Stem mixer/Stage (CH-SS-017, U-06/U-27), lyrics sources (CH-SS-021, U-05), Sing models (CH-SS-016), Player settings (CH-SS-009), Live Activity/Dynamic Island (CH-SS-025, U-29), Home/Search results (CH-SS-035), full App icon picker (CH-SS-038, U-08), font import/Workshop fonts (CH-SS-047), iPad/Duo (CH-SS-046). Secondary gaps: Hub/search, hold-cover sheet, word timing, Music Recognition, Ambient, games, Shortcuts, Live, gestures, backup/export, compatibility alert, and all light-mode/iPad/onboarding/error/loading/dialog states.

### 9.7 Traceability

- `CH-VR-001..044` map files to screens, features, screenshot rows and observations in `outputs/chroma-evidence-register.json`; file-level provenance, sizes, hashes and decode notes are stored there and summarised in `docs/research/chroma/chroma-ui-evidence-analysis.md` §2.
- Screen records (`visual_evidence_status`, `visual_refs`, `path_status`, `observed_controls`) are in `outputs/chroma-screen-hierarchy.json`; feature records (`visual_evidence`, `research_status`) are in `outputs/chroma-feature-inventory.json`.
- **No runtime, Plus-gate, audio, persistence or Spotium-implementation claim may be derived from these visuals.**
