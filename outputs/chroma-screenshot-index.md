# Chroma 1.3.0 — Screenshot Index and Visual Evidence Mapping

**Date:** 21 December 2026
**State (21 December 2026, Phase 3 visual evidence intake):** **No real-device Chroma 1.3.0 screenshots have been supplied yet.** The capture `Status` column is `PENDING_SCREENSHOT` for all 56 rows and analysis status remains `NOT_STARTED`. Separately, the `Evidence status` column records whether the Desktop visual reference folder (`~/Desktop/PwEevee UI's`, S24) or official chroma.pw media contains a usable reference for that row: **14 `EVIDENCE_FOUND`**, **10 `PARTIAL_EVIDENCE`**, **1 `SUPPLEMENTARY_EVIDENCE`**, **31 `NOT_FOUND`**. Official demo clips can upgrade feature research evidence (34 features are now `OBSERVED`, all from official clips); local device-framed stills (CH-VR-002..044, unconfirmed provenance) never upgrade a feature to `OBSERVED`. Nothing here proves runtime behaviour or Spotium implementation.

**Purpose:** Map both (a) the Desktop visual references already inspected (stable IDs `CH-VR-001..044`; details in `docs/research/chroma/chroma-ui-evidence-analysis.md` and `outputs/chroma-evidence-register.json`) and (b) future real-device screenshots of Chroma 1.3.0 beta.4 to the 56 prepared rows. Visual-reference evidence and real-device capture status are kept separate so a marketing clip or unconfirmed still is never mistaken for a device screenshot.

## 1. Storage and naming convention

- **Folder (required, created empty):** `docs/research/chroma/screenshots/` — mandated by the Phase 2 task. The folder name contains "Chroma", so `scripts/branding-audit.py` has a narrow historical-reference allowlist rule for `docs/research/chroma/` only; research docs are not shipped, and binary images are skipped by the text audit. Put screenshots here; do not create placeholder images.
- **File names:** `CH-SS-001-<short-name>.png` (for example `CH-SS-014-lyrics-sources.png`). Keep the original image untouched; do not crop or annotate the stored file. Additional views of the same screen get a letter suffix (`CH-SS-014b-...`). Videos/GIFs: `CH-SS-###-clip.mov` / `.gif`.
- **Index ID:** `CH-SS-###` (three digits). IDs are never reused. A screenshot that covers several rows is listed on each row with the same file name.
- **Metadata to record for each screenshot:** date captured, device model, iOS version, Spotify version (expected 9.2.8), Chroma version/build (expected 1.3.0 beta.4), signed-in state (no account / free / Chroma Plus / Spotify Premium), language/region, and what action preceded the screen.
- **Privacy:** redact or avoid personal data (e-mail address, real names, friend activity, payment details, problem-report content) before filing; if redaction is needed, keep a note in the row.

## 2. Capture checklist before taking screenshots

1. Confirm the build: Chroma 1.3.0 beta.4 on Spotify 9.2.8 (record it in the sheet). Note whether the account has Chroma Plus and/or Spotify Premium.
2. Capture **free-state** views first. Do not unlock or bypass any Plus paywall to take a screenshot; locked rows/screens, including their "Part of Plus" or lock copy, are valid evidence of the gate itself. If a Plus screen cannot be reached legitimately, leave the related row pending and say so.
3. Prefer one screen per screenshot, portrait unless the feature is landscape-only; include the full navigation bar and any visible section headers.
4. For each settings page, scroll and capture all sections; capture any opened sheet/alert or picker in a separate screenshot.
5. For menus, capture the closed menu entry point and the opened sheet/menu.
6. Do not capture crash/problem-report upload flows with real content; an empty report page is enough.
7. Label the file immediately after capture so provenance is not lost.

## 3. Screenshot index rows (capture pending; evidence status annotated)

**Capture status values:** `PENDING_SCREENSHOT` · `RECEIVED` · `ANALYZED` · `NEEDS_CLARIFICATION` · `NOT_APPLICABLE`. **Analysis status:** `NOT_STARTED` for every row. Original 42 rows are retained; 11 rows (CH-SS-043..053) were added in Phase 2, and 3 rows (CH-SS-054..056) were added in the Phase 3 visual intake for App language, Listening stats and Spatial voice (screens CH-SCR-065, CH-SCR-056 and CH-SCR-079).

**Evidence status values (visual references only, not real-device capture):** `EVIDENCE_FOUND` = official clip or usable reference directly shows the row's screen/content; `PARTIAL_EVIDENCE` = related page/state is shown but key parts of the row are missing; `SUPPLEMENTARY_EVIDENCE` = indirect supporting detail only; `DUPLICATE` = exact duplicate file (not counted as independent evidence); `NOT_FOUND` = no usable reference found; `INSUFFICIENT_QUALITY` = reference exists but cannot support the row. **Visual refs** are stable `CH-VR-###` IDs from `outputs/chroma-evidence-register.json`; `—` means none.

Expected navigation paths and settings strings come from C13 strings and release notes; they are **to be confirmed** by the screenshot, not asserted as seen. "Settings / strings to confirm" lists likely visible labels so the screenshot can be matched to the inventory feature.

| Screenshot ID | Screen / menu to capture | Navigation path (to confirm) | Visible controls to capture | Feature IDs | Settings / strings to confirm | Research entry | Unanswered questions | Status | Evidence status | Visual refs |
|---|---|---|---|---|---|---|---|---|---|---|
| CH-SS-001 | Chroma Settings root | Spotify Settings > Chroma (root of `SGModPage`) | Sections, rows, badges, search field if present, Plus/lock markers | CH-MI-03, CH-AS-02 | Grouped settings; lock/Plus rows | `chroma-research.md` §4.1, §4.7; CH-MI-03, CH-AS-02 | Is settings search present? Which rows show Plus? U-03, U-09 | PENDING_SCREENSHOT | NOT_FOUND | — |
| CH-SS-002 | Plus / account page | Chroma Settings > Account | Sign-in state, Plus pass/status, Get Plus, Pay once, I already have Plus, devices, Manage on chroma.pw | CH-AS-01, CH-AS-02, CH-AS-03 | `account.offer.*`, `account.pay_once`, `account.pass.*` (strings to confirm) | §4.7; CH-AS-01–03 | Pass visual, purchase buttons, device row labels; U-09 | PENDING_SCREENSHOT | NOT_FOUND | — |
| CH-SS-003 | Chroma Hub landing | Chroma Settings > Hub / Hub tab | Store layout, sections, Search entry, Shared by You, item cards, Plus locks | CH-MI-04, CH-MI-05 | `hub.*`, `hub.search`, "Shared by You", "Hub comes with Plus" | §4.1, CH-MI-04/05 | Is search visible or "Search isn't available yet"? U-03 | PENDING_SCREENSHOT | NOT_FOUND | — |
| CH-SS-004 | Hub/Workshop search or filter results | Hub > Search / filter | Search field, kinds, empty/error state, Plus requirement message | CH-MI-05 | "Search isn't available yet. Each kind's list can still search." / "Searching chroma.pw comes with Chroma Plus." | §4.1, §4.8; CH-MI-05 | Search live or disabled? U-03 | PENDING_SCREENSHOT | NOT_FOUND | — |
| CH-SS-005 | Themes page | Chroma Settings > Appearance > Themes (to confirm) | Theme list, Light theme preview, apply button/lock, page colour options | CH-AC-01, CH-AC-02, CH-AC-03, CH-AC-04 | Themes strings; "Applying it comes with Plus." | §4.2, CH-AC-01 | Which actions are Plus-gated? What can be edited? U-09 | PENDING_SCREENSHOT | NOT_FOUND | — |
| CH-SS-006 | Looks picker | Artist or album page > hold header picture | Look cards (picture + logo + effect), Heart, Make your own, paused-sharing notice | CH-AC-11 | "Sharing Looks is paused for now." / "Looks come with Plus." | §4.2, CH-AC-11 | Are older Looks still pickable? Is creation free? U-13 | PENDING_SCREENSHOT | NOT_FOUND | — |
| CH-SS-007 | Lock-screen styles / Lock screen settings | Chroma Settings > Lock screen / Lock-screen styles | Artwork or lyrics mode, style grid, plus/lock state | CH-AC-12, CH-LS-06 | "Sign in with Plus to use lock screen styles." / "Shared styles come with Plus." | §4.2, §4.4; CH-AC-12, CH-LS-06 | Exact Plus gate for lyrics mode vs styles; U-09, U-19 | PENDING_SCREENSHOT | PARTIAL_EVIDENCE | CH-VR-026, CH-VR-027 |
| CH-SS-008 | Tab bar editor / Tab bar page | Chroma Settings > Tab bar | Tabs list, add tab, icons, mini-player controls, glass/shader/colour toggles, Tab bar taps link | CH-MI-06, CH-MI-07, CH-AC-15 | Free tab bar copy; shaders Plus; glass colour | §4.1, §4.2; CH-MI-06/07, CH-AC-15 | Which 1.3 toggles exist; free vs Plus labels | PENDING_SCREENSHOT | PARTIAL_EVIDENCE | CH-VR-041, CH-VR-042 |
| CH-SS-009 | Player settings / appearance | Chroma Settings > Player | Music app style, cover/background/shader sheet, full-screen cover, device icon option, hide X, line over cover, Animated song changes, Better animations | CH-AC-07, CH-MP-07, CH-MI-21 | "Music app device icon", "Better animations", "Animated song changes" | §4.2–4.3, CH-AC-07, CH-MP-07 | Exact toggle names and defaults | PENDING_SCREENSHOT | NOT_FOUND | — |
| CH-SS-010 | Now-playing player (free) | Open player from mini player | Controls, device button, volume slider, lyrics preview/line, cover, added cover filling player | CH-MI-06, CH-MP-07, CH-AC-07, CH-AC-08 | Player controls; Apple device icon option | §4.1–4.3 | Which 1.3 player drawing changes are visible; volume/device behavior | PENDING_SCREENSHOT | EVIDENCE_FOUND | CH-VR-003, CH-VR-016, CH-VR-029, CH-VR-034, CH-VR-038, CH-VR-043 |
| CH-SS-011 | Player hold-cover sheet | Player > hold cover | Background, cover, shader, full-screen cover controls; pick cover/clip/logo entries | CH-AC-07, CH-AC-08, CH-AC-09, CH-AC-10 | Cover/shader sheet strings | §4.2, CH-AC-07–09 | Which sheet options are Plus-locked | PENDING_SCREENSHOT | NOT_FOUND | — |
| CH-SS-012 | Audio effects page | Chroma Settings > Audio effects | Effects master switch, Graphic EQ curve, cards (Bass boost, Compander, Convolver, Reverb, Balance, Output control), files entry, Presets, Headphones | CH-MP-01, CH-MP-02, CH-MP-03, CH-MP-04, CH-MP-05, CH-MP-06 | "Plus is required to use audio effects."; audio_effects.* rows | §4.3, CH-MP-01–06 | Free state (locked page?) vs Plus; per-output/per-song entries; speed/pitch placement | PENDING_SCREENSHOT | EVIDENCE_FOUND | CH-VR-006, CH-VR-007, CH-VR-013, CH-VR-014 |
| CH-SS-013 | Audio presets / preset store | Audio effects > Presets | Chroma presets (Warm, Bass, Vocal, Electronic, Late night), community presets, Like counts, Save as preset | CH-MP-03 | `audio_effects.store.*`; "Presets come with Plus"; "Shared presets come with Plus" | §4.3, CH-MP-03 | Buttons available without Plus | PENDING_SCREENSHOT | EVIDENCE_FOUND | CH-VR-030 |
| CH-SS-014 | AutoEq headphones list | Audio effects > Headphones | Headphone list/search, AutoEq apply/reset, per-output memory | CH-MP-04 | Headphones list strings; AutoEq credit | §4.3, CH-MP-04 | Whether list loads only with Plus/network | PENDING_SCREENSHOT | EVIDENCE_FOUND | CH-VR-007 |
| CH-SS-015 | Speed, pitch and reverb | Player ⋯ menu or Audio effects | Speed slider, Pitch slider, Pitch follows speed, Reverb slider, per-song/per-output settings | CH-MP-05, CH-MP-06, CH-MP-07 | Speed/pitch/reverb strings | §4.3, CH-MP-05/06 | Plus-gated or free? U-12, U-16 | PENDING_SCREENSHOT | NOT_FOUND | — |
| CH-SS-016 | Sing controls / Sing models | Player > microphone/Sing; Settings > Sing | Sing toggle, vocal level, model choices for Sing along and Stem mixer, cleanliness/speed labels, Studio, download/remove model | CH-MP-09, CH-MP-10 | "Pick one model for Sing along and one for the Stem mixer…"; "Sing comes with Plus." | §4.3, CH-MP-09/10 | Model names and sizes; free state; iOS/device requirements | PENDING_SCREENSHOT | PARTIAL_EVIDENCE | CH-VR-034 |
| CH-SS-017 | Stem mixer / Stage | Player bottom button or Sing pill > Stem mixer / Stage | Stem faders and names, venue selector, head tracking, room, Sing/Model, stage scene | CH-MP-10, CH-MP-11 | Stage > Spatial, Venue, Head tracking, Bring back in front after, Room; "Stage comes with Plus." | §4.3, CH-MP-10/11 | Actual stem list (conflict U-06); Stage control labels; effects paused message | PENDING_SCREENSHOT | PARTIAL_EVIDENCE | CH-VR-036, CH-VR-037 |
| CH-SS-018 | Vibrations page | Chroma Settings > Vibrations | Controls switch/strength, Music Haptics switch/strength, Follows (Everything/Beat/Bass), Tab bar taps | CH-MP-14 | Tab bar taps copy; Vibrations strings | §4.3, CH-MP-14 | Presence of Tab bar taps row and its defaults | PENDING_SCREENSHOT | EVIDENCE_FOUND | CH-VR-044 |
| CH-SS-019 | Lyrics page controls | Player > Lyrics | Lyrics look/language/translation, Highlight rhymes, Time Lyrics Automatically, Show Pronunciation, source picker entry, lock-screen/Live Activity links | CH-LS-01, CH-LS-02, CH-LS-03, CH-LS-04, CH-AC-13 | "Highlight rhymes"; "Time Lyrics Automatically"; "It comes with Plus." | §4.4, CH-LS-01–04, CH-LS-10 | Which controls are free vs Plus; labels | PENDING_SCREENSHOT | PARTIAL_EVIDENCE | CH-VR-043 |
| CH-SS-020 | Lyrics in player (karaoke) | Player with a song playing | Word-level highlight, line blur, rhyme colours (if Plus), translation lines, pronunciation, line meaning bubble | CH-LS-01, CH-LS-03, CH-LS-04, CH-LS-05, CH-LS-10 | Karaoke rendering strings | §4.4, CH-LS-01–05 | Real appearance of rhymes/meanings/pronunciation; U-15 | PENDING_SCREENSHOT | EVIDENCE_FOUND | CH-VR-016, CH-VR-021, CH-VR-034, CH-VR-038, CH-VR-043 |
| CH-SS-021 | Lyrics sources sheet (hold lyrics button) | Player > hold lyrics button | Source list/order, per-song source picker, timing shift, Import / Paste Lyrics / Remove Imported Lyrics, Sync and Share, locked alignment row | CH-LS-02, CH-LS-08, CH-LS-09 | `lyrics_sources.import.*`; "Sync and Share" | §4.4, CH-LS-02/08/09 | Which import actions are Plus-locked (U-19); actual source list (U-05) | PENDING_SCREENSHOT | NOT_FOUND | — |
| CH-SS-022 | Line meanings sheet | Lyrics > tap/hold annotated line | Meaning text, bubble/underline indicator, hold menu (Meaning, Copy, Share) | CH-LS-05 | Meaning sheet strings | §4.4, CH-LS-05 | Genius attribution text and free/Plus state | PENDING_SCREENSHOT | NOT_FOUND | — |
| CH-SS-023 | Word timing settings | Lyrics > Time Lyrics Automatically / Sync and Share | Time Lyrics Automatically, Listen From Each Song's Start, Word Timing Model, Download the timing model, Sync and Share | CH-LS-09 | Word timing copy; privacy note | §4.4, CH-LS-09 | Model download UI and Plus lock state | PENDING_SCREENSHOT | NOT_FOUND | — |
| CH-SS-024 | Landscape player | Rotate device while lyrics are up | Cover beside lyrics / cinema view, auto-hiding controls, Turn sideways setting | CH-LS-07 | "Turn sideways"; "With Plus the player turns sideways…" | §4.4, CH-LS-07 | Which layouts are Plus-gated; free state | PENDING_SCREENSHOT | EVIDENCE_FOUND | CH-VR-021 |
| CH-SS-025 | Lock screen and Live Activity | Lock the phone during playback | Lock-screen lyrics/artwork, Live Activity in Dynamic Island/lock screen (Lyrics, Queue, Controls views), timer controls | CH-LS-06, CH-EI-02, CH-MP-13 | Live Activity settings strings; lock style copy | §4.2, §4.4, §4.6; CH-EI-02 | Which parts need Plus; view names; iOS 17+ behavior | PENDING_SCREENSHOT | EVIDENCE_FOUND | CH-VR-025, CH-VR-026, CH-VR-027 |
| CH-SS-026 | Music Recognition | Search > waveform/tab; Settings > Music Recognition | Listening waveform, match/no-match, Previous Finds, Listen Now, settings list | CH-DA-01 | song_recognition.* keys; "With Plus, find the song playing nearby…" | §4.5, CH-DA-01 | Entry point (Search button vs own tab); free/locked state | PENDING_SCREENSHOT | NOT_FOUND | — |
| CH-SS-027 | Ambient sounds | Chroma Settings > Ambient sounds; Home card | Scenes, sounds, My mix, Timer, Download all, Lower during loud music, Home card, Switch in the player | CH-DA-02 | "Part of Chroma Plus" / "Plus required"; ambient.* keys | §4.5, CH-DA-02 | Full scene/sound list (U-20); free state; playback controls | PENDING_SCREENSHOT | NOT_FOUND | — |
| CH-SS-028 | Recaps and Listening stats | Chroma Settings top / Listening stats | Ready recap card, recap story cards (weekly/monthly/yearly), poster, archive, Import Spotify data | CH-DA-03, CH-DA-04 | "Weekly and monthly recaps come with Plus. The yearly one is free."; stats.import.sheet.title | §4.5, CH-DA-03/04 | Which recaps are reachable free; archive labels | PENDING_SCREENSHOT | PARTIAL_EVIDENCE | CH-VR-040 |
| CH-SS-029 | Playlist games | Playlist ⋯ menu > Games; game screens | Games list (six titles), board, timer/streak/score, results, With Music mode (Finish the Lyric) | CH-DA-05 | playlist_games.* keys; "Games" | §4.5, CH-DA-05 | Rules/board details; free vs With Music gate (U-07) | PENDING_SCREENSHOT | NOT_FOUND | — |
| CH-SS-030 | Podcasts / audiobooks | Show and episode pages, episode player | Show page, Play newest episode, skip 15, speed, sleep timer, chapters, transcript, queue; hide from Home/Search switches | CH-DA-06, CH-MP-13 | Podcast settings page strings | §4.5, CH-DA-06 | Which parts are Chroma UI vs stock; labels | PENDING_SCREENSHOT | NOT_FOUND | — |
| CH-SS-031 | Shortcuts / Action Button / Control Center | Shortcuts app or Chroma Settings > Shortcuts | Available actions (Like, Play/Pause, Next, Previous, Sing, Sleep timer, Recognize song, Queue, Live Activity), Plus labels | CH-EI-03, CH-MP-13 | "This needs Chroma Plus."; "the sleep timer needs Plus" | §4.6, CH-EI-03 | Which actions appear and which show Plus; Control Center tiles | PENDING_SCREENSHOT | NOT_FOUND | — |
| CH-SS-032 | Chroma Live / Web Player | Chroma Settings > Web Player; chroma.pw/live in a browser | Status "Needs Plus", link/code/QR, who can open/control, layout, lyrics size, Up Next, Visualizer background; browser live view | CH-EI-04 | web_player.settings.* keys | §4.6, CH-EI-04 | Free state; browser layout appearance | PENDING_SCREENSHOT | NOT_FOUND | — |
| CH-SS-033 | AirPods gestures | Chroma Settings > Gestures / AirPods gestures | Head gestures switch, Teach your gestures, Try a nod and a shake, Sensitivity, Chime on activation, double-tap zones | CH-EI-10 | gestures.* keys | §4.6, CH-EI-10 | Plus lock state; free state | PENDING_SCREENSHOT | NOT_FOUND | — |
| CH-SS-034 | Problem reports / Crash and privacy | Chroma Settings > Privacy & tips; shake-to-report sheet; Report a problem; Your reports | Report form, Screenshot, Screen layout, Settings, Screen recording/Trim, Shake to report, Send crash reports, Share anonymous usage | CH-EI-05, CH-AS-05 | about.bug_report.* keys; privacy strings | §4.6–4.7, CH-EI-05, CH-AS-05 | Exact toggle names/locations; whether account sign-in is required before the form | PENDING_SCREENSHOT | NOT_FOUND | — |
| CH-SS-035 | Search results and Home | Search tab; Home tab | Top-result card/colour, suggestions, completion, Home shelves/top picks, shortcut tiles, song colours | CH-MI-08, CH-MI-09, CH-AC-04 | 1.2/1.3 Home and Search copy | §4.1, CH-MI-08/09 | Which 1.2/1.3 layout changes are present; settings labels | PENDING_SCREENSHOT | PARTIAL_EVIDENCE | CH-VR-017 |
| CH-SS-036 | Liked Songs page | Library > Liked Songs | Blue look, shade picker/off switch, Liquid Glass buttons/filters/search, search-in-playlist field | CH-MI-14, CH-MI-11 | Liked Songs copy | §4.1, CH-MI-14 | Whether the look is free; shade options | PENDING_SCREENSHOT | NOT_FOUND | — |
| CH-SS-037 | Artist and album pages | Open an artist page and an album page | Rows of large covers, round Play button, header layout, photo/cover source settings, upcoming album countdown, Looks/logo entry points | CH-MI-12, CH-MI-13, CH-AC-01, CH-AC-08 | Artists and albums copy | §4.1–4.2, CH-MI-12/13 | Source-order settings labels; which parts are Plus | PENDING_SCREENSHOT | EVIDENCE_FOUND | CH-VR-003, CH-VR-005, CH-VR-008, CH-VR-009, CH-VR-010, CH-VR-011, CH-VR-012, CH-VR-018, CH-VR-019, CH-VR-020, CH-VR-023, CH-VR-024, CH-VR-028, CH-VR-031, CH-VR-032, CH-VR-035, CH-VR-039 |
| CH-SS-038 | Alternate app icons | Chroma Settings > App icon | Icon grid, Disco icon colours, 41 looks, primary icon | CH-AC-06 | App-icon strings | §4.2, CH-AC-06 | Actual icon count/names in 1.3.0 | PENDING_SCREENSHOT | EVIDENCE_FOUND | CH-VR-004 |
| CH-SS-039 | Local Files / Your Files | Chroma Settings > Local files / Your Files page | Your Files page, ratings, Add files, Edit Info, Find Tags/Suggest Tags (Plus), imported LRC, local lyrics | CH-MP-12 | redesign.local_files.*, local_files.settings.* | §4.3, CH-MP-12 | Find Tags/Suggest Tags Plus state; folder/album/artist page layout | PENDING_SCREENSHOT | NOT_FOUND | — |
| CH-SS-040 | AutoMix | AutoMix/player settings | AutoMix status, Premium requirement message, transition controls, preview, queue/progress-bar entries | CH-MP-08 | "Needs Spotify Premium"; transitions copy | §4.3, CH-MP-08 | Whether the screen is reachable without Premium; toggle names | PENDING_SCREENSHOT | NOT_FOUND | — |
| CH-SS-041 | Open in Chroma Safari extension | iOS Settings > Safari > Extensions > Open in Chroma | Extension enable switch, app icon/name in Safari | CH-EI-01 | Extension bundle/display name | §4.6, CH-EI-01 | Whether the extension is listed on this iOS version | PENDING_SCREENSHOT | NOT_FOUND | — |
| CH-SS-042 | AI content and other small pages | Chroma Settings > AI content; App language; Welcome tour; Profile; About/What's New | AI content page/marking, App language list, tour pages, profile page, What's New rows | CH-DA-07, CH-MI-19, CH-MI-20, CH-MI-16, CH-EI-06, CH-AS-04 | ai_content.settings.title; about.whats_new.* | §4.1, §4.5–4.6 | Whether AI content page exists in the build and what it says (U-20) | PENDING_SCREENSHOT | PARTIAL_EVIDENCE | CH-VR-022 |
| CH-SS-043 | Redesigned vs native look | Chroma Settings > Appearance > Redesigned look (to confirm) | Look switch, ⓘ info, restart alert, native-only page rows, before/after appearance | CH-MI-01, CH-MI-02 | Redesigned look; Native-only pages (Now playing bar, Queue & devices, Home & Library, Glass lyrics) | §4.1, CH-MI-01/02 | Exact switch label and info copy; U-15 | PENDING_SCREENSHOT | PARTIAL_EVIDENCE | CH-VR-001 |
| CH-SS-044 | Library tab | App shell > Your Library tab | Large title, filter/search, rows, Liked Songs entry, library colours | CH-MI-10, CH-MI-14 | Library strings; 1.2/1.3 library copy | §4.1, CH-MI-10 | 1.3 Library changes; layout | PENDING_SCREENSHOT | NOT_FOUND | — |
| CH-SS-045 | Queue / Up Next / devices | Player > Queue / device button (to confirm) | Queue list, device button, device list, labels | CH-MI-15, CH-MP-07 | Queue and devices strings | §4.1, CH-MI-15 | Device button label and behaviour; U-15 | PENDING_SCREENSHOT | SUPPLEMENTARY_EVIDENCE | CH-VR-025 |
| CH-SS-046 | iPad and iPhone Duo layouts | Run on iPad / iPhone Duo (to confirm) | iPad layout, full-screen player, hardware keyboard layout, Duo layout option | CH-MI-17, CH-MI-18 | iPad/Duo strings and keys | §4.1, CH-MI-17/18 | What changes on iPad/Duo; U-15 | PENDING_SCREENSHOT | NOT_FOUND | — |
| CH-SS-047 | Fonts page | Chroma Settings > Appearance > Font (to confirm) | Font list, app-wide choice, Add a font file, Browse more fonts, Workshop fonts (Plus) | CH-AC-05 | Add a font file; Browse more fonts; Workshop fonts come with Plus | §4.2, CH-AC-05 | Font names, free vs Plus fonts, location | PENDING_SCREENSHOT | PARTIAL_EVIDENCE | CH-VR-015, CH-VR-016 |
| CH-SS-048 | Shaders: player picker, tab-bar picker, editor and debug | Player / Tab bar settings / browser editor (to confirm) | Built-in and shared shaders, HDR, per-song shuffle, previews, code editor, variables, device debug tabs | CH-AC-13, CH-AC-14, CH-AC-15, CH-AC-16 | Shared shaders come with Plus; Shared tab bar shaders come with Plus | §4.2, CH-AC-14/15/16 | Which shader names appear in 1.3; editor access; U-15 | PENDING_SCREENSHOT | NOT_FOUND | — |
| CH-SS-049 | Small appearance and interface options | Chroma Settings > Appearance / Interface (to confirm) | Small toggles and options; glass controls; page colour follower; player hide options | CH-AC-04, CH-AC-17, CH-MI-21 | Small option labels | §4.2, CH-AC-17 | Full list of small options in 1.3; U-20 | PENDING_SCREENSHOT | EVIDENCE_FOUND | CH-VR-001, CH-VR-004, CH-VR-015 |
| CH-SS-050 | Settings backup, export, import and reset | Chroma Settings > Account (to confirm) | Back up to account, restore, export, import, reset, version/device info | CH-EI-07 | Back up settings to your account | §4.6, CH-EI-07 | Which buttons are free vs Plus; file format | PENDING_SCREENSHOT | NOT_FOUND | — |
| CH-SS-051 | Discord linking | Chroma Settings > Account (to confirm) | Link/unlink Discord, linked name, Plus role state | CH-EI-08 | Discord link strings | §4.6, CH-EI-08 | Entry label and state | PENDING_SCREENSHOT | NOT_FOUND | — |
| CH-SS-052 | Hardware keyboard shortcuts | iPad with hardware keyboard (to confirm) | Keyboard shortcuts, discoverability overlay if any | CH-EI-09 | Keyboard shortcut strings | §4.6, CH-EI-09 | Which shortcuts exist | PENDING_SCREENSHOT | NOT_FOUND | — |
| CH-SS-053 | Compatibility / unsupported-environment alert | Launch on unsupported Spotify version or environment | Alert text and controls; LiveContainer/EeveeSpotify warnings | CH-EI-11 | Unsupported version strings | §4.6, CH-EI-11 | Exact copy and conditions | PENDING_SCREENSHOT | NOT_FOUND | — |
| CH-SS-054 | App language | Chroma Settings > App language (inferred) | Automatic (Spotify's language), ten-language list, "100% translated · Machine translated" labels, Help translate card | CH-MI-19, CH-MI-03 | `app_language.*`; "Help translate" | §4.1, CH-MI-19 | Whether switching needs a restart; translation completeness beyond the ten listed languages (U-20); real-device state | PENDING_SCREENSHOT | EVIDENCE_FOUND | CH-VR-022 |
| CH-SS-055 | Listening stats | Chroma Settings > Listening stats (inferred; entry not shown) | Period segmented control (Week/Month/Year/All), date range with arrows, totals, Today, bar chart, Top artists and Top songs, cover-coloured background | CH-DA-04, CH-MI-21, CH-AC-01 | stats strings; "November so far" | §4.5, CH-DA-04 | Entry path; import/recap/archive UI; range/state behaviour (U-15, U-20) | PENDING_SCREENSHOT | EVIDENCE_FOUND | CH-VR-040 |
| CH-SS-056 | Spatial voice settings | Chroma Settings > Spatial voice (inferred; may sit under Sing/Stage) | Dotted orbit/head preview with caption, Spatial voice switch, Distance (m), Room (%), Back in front After (s), Instruments width (%), explanatory copy | CH-MP-11, CH-MP-09, CH-MI-03 | "Preview. With Sing on and AirPods in, it follows your head"; sliders | §4.3, CH-MP-11 | Parent screen/entry path; relation to Stage (CH-SCR-047); Plus lock state; voice-follow behaviour (U-27) | PENDING_SCREENSHOT | EVIDENCE_FOUND | CH-VR-036, CH-VR-037 |

## 4. Entry template for each supplied screenshot

Copy this block into the row's detail section (or a new row) and fill it only from the image:

```
Screenshot ID: CH-SS-### (file: CH-SS-###-name.png)
Captured: date/time | Device: iPhone model | iOS: version | Spotify: 9.2.8 (build) | Chroma: 1.3.0 beta.4
Account context: signed out / account only / Chroma Plus / Spotify Premium (record what the UI shows)
Menu / screen name: (as shown)
Navigation path: (exact path to reach it in the app; mark each step "confirmed" or "inferred from copy")
Visible controls: (list every visible button, switch, slider, row, label; quote text verbatim)
Associated feature(s): CH-XX-## (from outputs/chroma-feature-inventory.json)
Relevant settings / values shown: (verbatim labels + current values/state)
Existing research entry: (section/ID in chroma-research.md and JSON entry)
Unanswered questions raised or answered: (reference chroma-unknowns.md IDs; add new U-## if needed)
Contradicts prior source? (yes/no + which one, e.g. "Search isn't available yet")
Status: PENDING_SCREENSHOT (set RECEIVED when the image arrives and ANALYZED after review; use NEEDS_CLARIFICATION or NOT_APPLICABLE as needed)
```

## 5. Update procedure when screenshots arrive

1. File the images in `docs/research/chroma/screenshots/` with the agreed names; never alter the originals.
2. Complete the row's detail block from the image only; quote labels exactly; do not guess unreadable text.
3. For each associated feature ID in `outputs/chroma-feature-inventory.json`: add the screenshot ID to `screenshot_refs` and `evidence`, update `location`/`settings`/`user_interaction` only where the screenshot supports it, upgrade the research status to `OBSERVED` only if the screen itself is genuine visual evidence of that feature (an open settings page shows the controls; it does not prove the underlying behaviour works). For Desktop visual references, record `visual_evidence` and `CH-VR-###` separately; do not reuse the real-device `screenshot_status`/`analysis_status` fields for clips or unconfirmed stills. If the screenshot solves an unknown, update that U-ID in `chroma-unknowns.md` (mark it answered, with the screenshot ID) and adjust the catalog entry in `chroma-research.md` (§5 generated catalog must be regenerated from the JSON, or edited identically), the relevant rows in `chroma-feature-matrix.md` and the affected work packages in `chroma-reconstruction-roadmap.md`.
4. Re-run the same consistency checks used for this documentation set (JSON valid; every CH ID valid; status/count totals updated; branding audit; reference hashes unchanged).
5. Never mark a feature as implemented, parity-verified or runtime-working from a screenshot; screenshots only confirm UI and copy. Runtime verification remains a separate step.

## 6. Current count

| Item | Value |
|---|---:|
| Prepared rows | 56 |
| Real-device screenshots received | 0 |
| Real-device screenshots reviewed | 0 |
| Pending capture rows | 56 |
| Analysis status (real-device) | NOT_STARTED (all rows) |
| Rows with visual reference evidence | 25 |
| — `EVIDENCE_FOUND` | 14 |
| — `PARTIAL_EVIDENCE` | 10 |
| — `SUPPLEMENTARY_EVIDENCE` | 1 |
| — `NOT_FOUND` | 31 |
| Visual references inspected | 44 files (42 unique; 2 exact duplicates) |
| Official homepage clips (SHA-256 verified) | 31 |
| Device-framed WebP stills (provenance unconfirmed) | 13 (11 unique) |

## Phase 7 Chroma ODS screenshot intake status (21 December 2026)

- Expected folder `~/Desktop/Chroma ODS/` was **not present** on 21 December 2026. No real-device Chroma ODS
  screenshots were received, indexed, mapped or compared; every row above keeps its capture status
  (`PENDING_SCREENSHOT` where not received) and analysis status `NOT_STARTED`.
- Intake tool: `scripts/chroma-ods-intake.py` (read-only inventory with SHA-256, formats, dimensions, duplicate
  grouping, optional reviewed mapping to `CH-SCR-*`/`CH-*`, JSON + Markdown output; exits 2 and writes nothing
  when the directory is missing; synthetic temp-fixture `--self-test` passes).
- Workflow: `docs/research/chroma/chroma-ods-intake-workflow.md`. Current status record:
  `outputs/chroma-ods-intake-status.md`.
- No `outputs/chroma-ods-evidence-index.json` / `.md` exists yet; it will be generated only after the folder
  arrives. No screenshot evidence was fabricated or substituted, and no feature was marked visually verified.
- When the folder arrives: run the intake script, review provenance (Chroma on-device vs Spotium vs other
  reference vs unidentified), map to `CH-SCR-*`/`CH-*`, compare with Chroma 1.3.0 research and Spotium UI,
  write the visual gap report, and update this index plus the evidence index. Screenshots never prove runtime
  behaviour.

## Phase 8 Chroma ODS evidence library (22 December 2026)

- `~/Desktop/Chroma ODS/` **arrived and was indexed read-only**: 351 files, 717,067,218 B — 307 PNG
  screenshots (`CH-ODS-001`..`CH-ODS-307`, 684,221,184 B), 31 official website MP4 clips
  (`CH-VID-001`..`CH-VID-031`, 243.875 s, reused by hash from the earlier inventory) and 13 WebP
  reference stills (`CH-IMG-001`..`CH-IMG-013`). All originals are unchanged (SHA-256 re-validated).
- The Phase 5/7 rows in §3 above are kept as the historical capture plan; they are **superseded for
  status** by the reviewed mapping in `outputs/chroma-ods-mapping.json` and the unified evidence
  index `outputs/chroma-evidence-index.json` / `.md` (403 evidence records, 85 feature comparisons).
- The reference device runs Chroma 1.2.0 on Spotify 9.2.4 (`CH-ODS-009`, `CH-ODS-014`).
- Evidence IDs, hashes, metadata, screen/feature mappings, confidence and observations for all 307
  screenshots are in `outputs/chroma-screenshot-inventory.csv` and the unified index; contact sheets
  are in `outputs/chroma-contact-sheets/` (23 sheets), extracted frames and strips in
  `outputs/chroma-video-frames/` (750 adaptively sampled frames, 31 strips, `manifest.json` v2;
  70 state-change transitions, 0 missed target timestamps; 4 clips ended with a decoder tail error
  after all target frames were written).
- `CH-ODS-236` is a glass Now Playing display (ambient/Focus active), not a Chroma settings screen;
  it stays outside the feature map as `other_reference` / `unclassified`. `CH-ODS-006`,
  `CH-ODS-267` and `CH-ODS-269` have no confident feature ID and carry no feature claim.
- Comparison reports: `outputs/phase8-chroma-visual-comparison.md` and
  `outputs/phase8-chroma-functional-comparison.md`. Updated disposition and priorities:
  `outputs/phase8-chroma-disposition.json` (statuses unchanged; no feature verified on a device).
- Tools: `scripts/chroma-evidence-intake.py` (intake, `--self-test` passes),
  `scripts/chroma-video-frames.swift` (read-only adaptive frame extractor),
  `scripts/validate-chroma-evidence.py` (validator, **OK**),
  `scripts/phase8-chroma-reports.py` (visual/functional report generator), `harness/phase8/test.sh`.
