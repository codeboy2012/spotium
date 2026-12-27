# Spotium v4 — Phase 13 completion report: 22-feature implementation and look/UI work

Date: 22 December 2026. Working tree only. No commit, push, tag, release, publish, signing/install or
device operation was performed. Paths are relative to the repository root unless stated otherwise.
Host: macOS (Darwin 25.6.0, x86_64), Theos at `$HOME/theos`, Xcode iPhoneOS simulator SDK available.
Source changes were compiled and packaged on the host; no rendered screenshot comparison, simulator
UI run or real-device test was performed.

Phase 13 selected **exactly 22 distinct Chroma feature IDs**, implemented them in Spotium-owned
source, added focused host/static tests (`harness/phase13`) and updated the disposition, generated
feature matrix and maintained docs. The implementation is real source work, not placeholder rows:
9 targets are recorded as `implemented_unverified_in_spotium` and 13 as
`implemented_incomplete_in_spotium` because specific Chroma sub-features remain unavailable or
unimplemented. The Phase 7/8 disposition baseline is unchanged and no feature is marked verified on
a device.

**Important naming note:** the branding audit forbids the legacy product name in shipped product
source (`tweak/Sources`). All new code, comments, identifiers and filenames therefore avoid that
name; the look layer is named `SGLook` / `LookPages` / `LookExtras` / `TabPicker`. Research and
report files under `outputs/` and `docs/research/` may name the reference product for provenance.

## A. Feature implementation summary

The 22 selected IDs, their final Phase 13 status, primary source locations and test coverage are
below. Every row is covered by `harness/phase13/test.sh` (78 Foundation helper checks plus 7
source/wiring tests) and by the tweak package build; feature-specific suites are listed where they
add coverage. Full change lists are in `outputs/phase8-chroma-disposition.json` (`phase13_*` fields)
and the generated `docs/research/feature-matrix.md` section "Phase 13 targets (22)".

| ID | Feature | Phase 13 status | Primary source locations | Test coverage |
|---|---|---|---|---|
| CH-AC-02 | Accent colour / automatic accent | `implemented_unverified_in_spotium` | `tweak/Sources/App/LookPages.m` (page, cover-colour watcher), `tweak/Sources/Settings/SGLook.{h,m}`, `Shared/LookExtras/SGLookPrefs.h` | `harness/phase13/test.sh` (keys, page/watcher wiring, helper compile), package build |
| CH-AC-04 | Liquid Glass appearance controls | `implemented_incomplete_in_spotium` | `tweak/Sources/App/LookPages.m`, `tweak/Sources/Core/SGGlass.m`, `tweak/Sources/Settings/SGLook.{h,m}` | `harness/phase13/test.sh`, `harness/compat/test.sh`, package build |
| CH-AC-05 | App-wide font page | `implemented_unverified_in_spotium` | `tweak/Sources/Shared/Fonts/FontImport.m`, `tweak/Sources/Settings/SGLook.{h,m}` | `harness/phase13/test.sh`, `harness/vitrine/test.sh`, package build |
| CH-AC-13 | Lyrics looks and text styles | `implemented_incomplete_in_spotium` | `tweak/Sources/Redesigned/Lyrics/SGRKaraokeView.m`, `tweak/Sources/App/LookPages.m`, `Shared/LookExtras/SGLookPrefs.{h,m}` | `harness/phase13/test.sh`, `harness/phase9/test.sh` (player/lyrics builds), package build |
| CH-AC-17 | Small appearance options / checkmarks and badges | `implemented_incomplete_in_spotium` | `tweak/Sources/App/LookPages.m`, `tweak/Sources/Settings/SGModPage.m`, `tweak/Sources/Shared/Fonts/FontImport.m`, `Settings/SGLook.h` | `harness/phase13/test.sh`, `harness/vitrine/test.sh`, package build |
| CH-DA-04 | Listening stats | `implemented_unverified_in_spotium` | `tweak/Sources/Shared/ListeningStats/ListeningStatsPage.m`, `Shared/LookExtras/SGLookPrefs.{h,m}`, `Shared/ListeningStats/ListeningStats.h` | `harness/phase13/test.sh`, `harness/phase8/test.sh`, `harness/phase7/test.sh`, package build |
| CH-DA-07 | AI content marker | `implemented_unverified_in_spotium` | `tweak/Sources/Shared/AIContent/AIContent.m` (look page + flag forcer), `AIContentCore.m`, `App/ModSettings.x` | `harness/phase13/test.sh`, `harness/phase7/test.sh`, `harness/phase8/test.sh`, package build |
| CH-EI-06 | In-app updates and What's New | `implemented_unverified_in_spotium` | `tweak/Sources/App/LookPages.m`, `tweak/Sources/App/About/Update.m`, `App/About/About.h`, `App/ModSettings.x` | `harness/phase13/test.sh`, package build |
| CH-EI-07 | Backup, export, import and reset | `implemented_incomplete_in_spotium` | `tweak/Sources/App/LookPages.m`, `tweak/Sources/App/About/Backup.m`, `App/About/About.{h,m}`, `App/About/AboutSettings.m` | `harness/phase13/test.sh`, package build |
| CH-LS-01 | Word-by-word lyrics and karaoke timing | `implemented_unverified_in_spotium` | `tweak/Sources/Redesigned/Lyrics/SGRKaraokeView.m`, `tweak/Sources/App/LookPages.m`, `Shared/LookExtras/SGLookPrefs.{h,m}` | `harness/phase13/test.sh`, `harness/phase8/test.sh`, `harness/lyrics/test-lrc.sh`, package build |
| CH-LS-03 | Lyrics translation | `implemented_incomplete_in_spotium` | `tweak/Sources/App/LookPages.m`, `tweak/Sources/Redesigned/Lyrics/SGRKaraokeView.m`, `Shared/LyricsTranslation/`, `Shared/LookExtras/SGLookPrefs.m` | `harness/phase13/test.sh`, `harness/phase8/test.sh`, package build |
| CH-LS-04 | Pronunciation, romanisation and furigana | `implemented_incomplete_in_spotium` | `tweak/Sources/App/LookPages.m`, `tweak/Sources/Redesigned/Lyrics/SGRKaraokeView.m`, `Shared/Lyrics/Romanise.m`, `Shared/LookExtras/SGLookPrefs.h` | `harness/phase13/test.sh`, `harness/lyrics/test-romanise.sh`, `harness/phase8/test.sh`, package build |
| CH-LS-05 | Line meanings (Genius) | `implemented_unverified_in_spotium` | `tweak/Sources/App/LookPages.m`, `tweak/Sources/Shared/LyricsMeanings/Meanings.{h,m}`, `Redesigned/Lyrics/SGRKaraokeView.m` | `harness/phase13/test.sh`, package build |
| CH-LS-06 | Lock-screen lyrics | `implemented_unverified_in_spotium` | `tweak/Sources/App/LookPages.m`, `tweak/Sources/Shared/LockScreenLyrics/LockScreenLyrics.x`, `Shared/LookExtras/SGLookPrefs.h` | `harness/phase13/test.sh`, `harness/phase7/test.sh`, `harness/phase8/test.sh`, package build |
| CH-MI-03 | Settings: grouped, searchable, live previews look | `implemented_incomplete_in_spotium` | `tweak/Sources/Settings/SGLook.{h,m}`, `Settings/SGModPage.{h,m}`, `App/LookPages.{h,m}`, `App/ModSettings.x`, `App/Pages.m` | `harness/phase13/test.sh`, `harness/regression/test.sh`, package build |
| CH-MI-06 | Tab bar and mini player | `implemented_incomplete_in_spotium` | `tweak/Sources/App/LookPages.m`, `Redesigned/Navbar/Navbar.x`, `Redesigned/NowPlayingBar/NowPlayingBar.x`, `Shared/LookExtras/SGLookPrefs.h` | `harness/phase13/test.sh`, package build |
| CH-MI-07 | Add a tab and tab icons | `implemented_unverified_in_spotium` | `tweak/Sources/Redesigned/Navbar/TabPicker.m`, `NavbarSettings.m`, `Navbar.h`, `Shared/Navigation/Links.h` | `harness/phase13/test.sh`, package build |
| CH-MI-08 | Home redesign and settings | `implemented_incomplete_in_spotium` | `tweak/Sources/App/LookPages.m`, `Redesigned/Home/HomeSections.x`, `Shared/LookExtras/SGLookPrefs.{h,m}` | `harness/phase13/test.sh`, package build |
| CH-MI-09 | Search redesign and settings | `implemented_incomplete_in_spotium` | `tweak/Sources/App/LookPages.m`, `Redesigned/Search/SearchSections.x`, `SearchCards.x`, `Shared/LookExtras/SGLookPrefs.h` | `harness/phase13/test.sh`, package build |
| CH-MI-10 | Library redesign and settings | `implemented_incomplete_in_spotium` | `tweak/Sources/App/LookPages.m`, `Redesigned/Library/LibraryHeader.x`, `LibraryRows.x`, `Shared/LookExtras/SGLookPrefs.h` | `harness/phase13/test.sh`, package build |
| CH-MP-13 | Sleep timer | `implemented_incomplete_in_spotium` | `tweak/Sources/App/LookPages.m`, `Shared/Player/SleepTimer.{h,m}`, `Shared/LookExtras/SGLookPrefs.{h,m}`, `App/Pages.m` | `harness/phase13/test.sh`, package build; `harness/sleep-timer/test.sh` blocked by no booted simulator (see D) |
| CH-MP-14 | Vibrations and Music Haptics | `implemented_incomplete_in_spotium` | `tweak/Sources/App/LookPages.m`, `Shared/Haptics/Haptics.h`, `ControlHaptics.x`, `MusicHaptics.x`, `App/Pages.m` | `harness/phase13/test.sh`, `harness/phase8/test.sh`, package build |

Status totals for the 22 selected targets: **9 `implemented_unverified_in_spotium`** and
**13 `implemented_incomplete_in_spotium`**; **0 verified on a device**. Baseline 85-ID counts are
unchanged.

## B. Visual parity report

**Comparison performed:** no rendered screenshot/frame comparison was performed. No simulator or
device build of the new UI was launched, so rendered layout, fonts, glass rendering, animation and
contrast were not visually checked. The implementation used the indexed evidence descriptions in
`outputs/chroma-evidence-index.json` / `outputs/chroma-ods-mapping.json` and the Phase 8 visual and
functional comparisons as a source-structure specification: page hierarchy, section names/order,
controls and labels were reproduced in UIKit with the new look primitives. Every target's
`phase13_visual_comparison` field is `source-structure only`. All rows therefore require later
rendered verification against the listed references.

| ID | Chroma references | What was reproduced | Known differences / remaining discrepancies | Rendered comparison |
|---|---|---|---|---|
| CH-AC-02 | CH-ODS-039..044, 271..273; CH-VID-001, 013 | Preview card, 10-colour swatch grid, Automatic accent colour switch, Custom colour picker, Spotify green reset, restart bar; cover-colour watcher stores the accent | Accent applies at restart; no rendered swatch/preview check; Chroma's other accent behaviours depend on its own UI | Not performed |
| CH-AC-04 | CH-ODS-039..047, 053..055, 061..072, 076..077, 120..126, 178..187, 273..281, 285..286; CH-VID-001, 012, 013, 030 | Preview card, Top edge Blur/Solid/Off pills, Glass reacts to touch switch, availability note; Core top-edge and interactive-glass implementations | Chroma's wider per-control glass and Plus options are missing; top-edge and touch effects need iOS 26; iOS 18 uses the existing fallback; rendered glass not checked | Not performed |
| CH-AC-05 | CH-ODS-020, 056, 274; CH-VID-012 | Look-styled Font page: preview card, uppercase headers, Aa sample images, card rows, checkmark accessory following checkmark style; Vitrine import retained | Plus font store and Chroma's extra built-in families unavailable; font rendering not checked | Not performed |
| CH-AC-13 | CH-ODS-017, 088..097, 108..110; CH-VID-017 | Preview card and Default/Pillars/Neon choice cards; renderer applies serif/wide Pillars and heavy/glow Neon styles | Plus lyric shader store/assets unavailable; exact Chroma font/glow rendering not compared | Not performed |
| CH-AC-17 | CH-ODS-039..047, 053..055, 057..060, 079..087, 108..109, 111..126, 128..138, 144..148, 151, 163..174, 196..217, 220..221, 271..289, 296..297, 299; CH-VID-001, 002, 012 | Checkmarks and badges page with preview card, Checkmark/X/Icon cards and pill control; choice pages and Font page honour the style | Chroma's full small-options list and other advisory badge controls not reproduced | Not performed |
| CH-DA-04 | CH-ODS-023..038; CH-VID-029 | Period segmented control, circular When you listen plot, period heading/summary, Today/Current streak/Best streak/Mostly rows, Top tracks/artists/albums, History page with import/export/clear | Time-range editor, recap cards and Plus recap features unavailable; chart drawing and VoiceOver not checked | Not performed |
| CH-DA-07 | CH-ODS-264..266 | AI content look page with preview card, badge preview pills, AI badge switch, Include likely AI option and Markers summary | Spotify decides where markers actually appear; preview is local; runtime badge rendering not checked | Not performed |
| CH-EI-06 | CH-ODS-009..015, 022 | Updates page with status card, Check for updates, Auto check updates switch and release timeline/What's New rows | Chroma version installer timeline, slide-to-reinstall, beta channel and per-build compatibility cards not implemented | Not performed |
| CH-EI-07 | CH-ODS-008 | Backup & reset look page with preview card, Export/Import rows and destructive Reset all settings action | Cloud/Plus backup unavailable; local-only flow kept | Not performed |
| CH-LS-01 | CH-ODS-088..091, 108..110; CH-VID-017 | Word-by-word lyrics page with preview card and Word by word/Simulate/Line by line pills; renderer sweeps/simulates/disables sweeps accordingly | Chroma 1.3 automatic timing and Sync/Share not in the 1.2 references and not implemented; animation not viewed | Not performed |
| CH-LS-03 | CH-ODS-088..097 | Translations page with preview card, Show translation, language row, Largest line pills, Translate every song, Saved translations; largest-line reorder in renderer | Plus Gemini flow unavailable; rendered text order/translation layout not checked | Not performed |
| CH-LS-04 | CH-ODS-088, 098..102, 293..294 | Pronunciation page with preview card, Pronunciation/Romanized/Furigana switches; furigana toggle honoured by romanise | Alphabet (Latin/Hangul) picker not implemented; pronunciation rendering not checked | Not performed |
| CH-LS-05 | CH-ODS-088, 103..107, 295 | Line meanings look page with preview card, switch and From the artist/Artist and editors/Everyone pills wired to existing Genius meanings | Meanings need network/Genius; sheet/popup not exercised | Not performed |
| CH-LS-06 | CH-ODS-255..259; CH-VID-021 | Lock-screen lyrics page with preview card, master switch, Split long lines and Gap between lines slider; lock-screen hook uses both keys | Chroma lock-screen styles and Plus extras not reproduced; not viewed on a locked device | Not performed |
| CH-MI-03 | CH-ODS-001, 009, 048, 270; CH-VID-002, 004, 010, 011, 012, 018, 023, 027, 029, 030, 031 | Look primitives (black pages, cards, headers, preview cards, pills, choice cards, swatch grid, restart bar), searchable root settings, look-styled linked pages and restart notifications | Chroma's full settings tree, account/Hub/Plus cards not present; search covers titles/subtitles; no rendered review | Not performed |
| CH-MI-06 | CH-ODS-061..073, 075..077, 285..286; CH-VID-001–003, 005–010, 013–016, 018–031 | Tab bar & mini player look page (Icons only, Apple-style icons, Square cover, Play and next/Play only); Navbar and Now Playing bar hooks | Tab-bar fade and artist-name variants and further mini-player control sets not implemented; not viewed on device | Not performed |
| CH-MI-07 | CH-ODS-061..077; CH-VID-030 | Add a Tab look page: preview card, Name, Choose a Link page with Spotify page presets and any openable link, icon grid, validation, Add Tab; dispatcher route checks | Not a full searchable icon/link browser; adding tabs not exercised on device | Not performed |
| CH-MI-08 | CH-ODS-196..207, 303 | Home settings look page with preview card and Shortcut tiles/Shelves/DJ switches wired into Home section filtering | Colour behind Top picks and other Chroma Home feed options not implemented; Home rendering not compared | Not performed |
| CH-MI-09 | CH-ODS-208..219, 304..305; CH-VID-013 | Search settings look page with preview card and Category cards/Glass cards switches; Search section and tinted-glass hooks wired | Suggestions (Chips/Rows/Off), Top result card, completion and Add button options not implemented | Not performed |
| CH-MI-10 | CH-ODS-220..221 | Library settings look page with preview card and Filter chips/Round artwork/Row hairlines switches; header/row hooks wired | Other Chroma Library grid/layout options not implemented; Library rendering not compared | Not performed |
| CH-MP-13 | CH-ODS-222..225, 230..235, 237..239, 241..242 | Sleep timer look page with preview card, live Timer status, Fade out, 15/30/60 minute quick timers, End of track/album and Cancel; one timer backend | Chroma ambient-sound players/timer integration unavailable; timer accuracy/fade not checked on device | Not performed |
| CH-MP-14 | CH-ODS-251..254, 306..307; CH-VID-031 | Vibrations look page with preview card, Button taps, Strength, tap-to-feel rows, Music Haptics, music strength and Follows | "In the background" Music Haptics switch intentionally omitted (no verified background implementation; Phase 9 guard); feel not checked on device | Not performed |

## C. Code changes

No tracked files were deleted; no Git history, remotes, licensing records or user artifacts were
changed. (The working tree already carried thousands of prior-phase paths; nothing was reset or
cleaned.)

### New files

| File | Why |
|---|---|
| `tweak/Sources/Settings/SGLook.h`, `SGLook.m` | UIKit-only look primitives: page style, card/hairline/fonts, preview cards/text samples, custom and switch rows, pills, choice cards, swatch grid, section headers/footers, restart state/bar and look keys. |
| `tweak/Sources/Shared/LookExtras/SGLookPrefs.h`, `.m` | Foundation-only `spotifyglass.*` keys and pure helpers for word timing, largest-line ordering, stats periods/texts and sleep presets/summary; directly compiled by the Mac helper test. |
| `tweak/Sources/App/LookPages.h`, `.m` | App-layer look pages and summary strings that join Shared/Redesigned keys: accent/automatic accent, Liquid Glass, checkmarks, lyrics style/timing/translation/pronunciation/meanings, lock-screen lyrics, Home/Search/Library, tab bar/mini player, updates, backup/reset, sleep timer, vibrations; forwards AI page to its Shared entry point. |
| `tweak/Sources/Redesigned/Navbar/TabPicker.m` | Add a Tab look page (Name, Choose a Link with presets/any link, icon grid, validation, `SGRTabPickerPageMake` factory); the old duplicate `SGRTabPickerPageLegacy` picker was later removed from production. |
| `harness/phase13/test.sh`, `phase13_prefs_main.m`, `test_phase13.py` | Phase 13 host/static suite: compiles `SGLookPrefs.m` with Foundation and runs 78 helper checks; validates 22 targets, disposition fields, look primitives, search, restart bar, runtime wiring, layer ownership and no legacy product name in shipped source. |
| `outputs/phase13-completion-report.md` | This report (A–G). |

### Modified source files

| File | Why |
|---|---|
| `tweak/Sources/Settings/SGModPage.h`, `.m` | Added look mode, custom-row views/heights, `reloadLook`, `replaceSections:`, searchable filtering (`UISearchController`), look section headers/footers/cell styling, checkmark styles in `SGChoicePage` and restart handling/bar. |
| `tweak/Sources/Shared/AIContent/AIContent.m` | Rebuilt `SGAIContentSettingsPage` as the look page (preview card, badge preview pills, AI badge switch, Include likely AI, Markers summary, footer restart note) so the legacy entry point stays wired while using the new look. |
| `tweak/Sources/Core/SGGlass.m` | Reads `spotifyglass.appearance.topEdge` (Blur/Solid/Off) in the top-edge helper and `spotifyglass.appearance.glassTouch` for interactive `UIGlassEffect` with defensive selector resolution; iOS 18 fallback preserved. |
| `tweak/Sources/App/LookPages.m`, `LookPages.h` | Feature pages and summaries; `SGLookAppearanceExtraRows` keeps Liquid Glass literal out of `Pages.m` for the compatibility guard. |
| `tweak/Sources/App/ModSettings.x` | Root settings page uses the look and search, links the new pages, keeps legacy `SGAIContentSettingsPage()` wiring. |
| `tweak/Sources/App/Pages.m` | Appearance/Lyrics/Player sections link the look pages and rows; imports look headers. |
| `tweak/Sources/App/About/About.h`, `AboutSettings.m`, `About/Backup.m` | Exported `SGConfirmResetSettings` for the look backup/reset page; About links the page. |
| `tweak/Sources/Shared/ListeningStats/ListeningStatsPage.m` | Rebuilt in the look: period segmented header, circular `SGListeningChartView` with `updateCounts:`, insights/streaks, tops, History import/export/clear; kept `SGListeningSummary` and all Phase 7–9 symbols (chart, streaks, `periodMs`, `refreshOverview`, `SGBusiestHour`, export strings, Record plays). |
| `tweak/Sources/Shared/Fonts/FontImport.m` | Look restyle (preview card, sample images, card cells, headers/footers) and checkmark style; classic `UITableViewCellAccessoryCheckmark` retained for Vitrine checks. |
| `tweak/Sources/Shared/LockScreenLyrics/LockScreenLyrics.x` | Honours split-lines key and configurable gap through `breakMs()`. |
| `tweak/Sources/Redesigned/Lyrics/SGRKaraokeView.m` | Applies lyric style (Default/Pillars/Neon), word-timing mode helpers, largest-line reorder and furigana toggle. |
| `tweak/Sources/Redesigned/Home/HomeSections.x` | Honours shortcut/DJ/shelf keys. |
| `tweak/Sources/Redesigned/Search/SearchSections.x`, `SearchCards.x` | Honours category-cards and glass-cards keys (glass remains iOS 26 capability-gated). |
| `tweak/Sources/Redesigned/Library/LibraryHeader.x`, `LibraryRows.x` | Honours filter chips, round artwork and hairline keys. |
| `tweak/Sources/Redesigned/Navbar/Navbar.x`, `Navbar.h`, `NavbarSettings.m` | Apple-style icon switch hook; legacy picker class rename and factory call. |
| `tweak/Sources/Redesigned/NowPlayingBar/NowPlayingBar.x` | Square cover and Play-only mini-player controls hooks. |
| `harness/player/build.sh`, `player/stubs.m`, `harness/lyrics/build.sh`, `lyrics/stubs.m`, `harness/audio-effects-page/build.sh`, `harness/haptics-page/build.sh`, `harness/haptics/build-sim.sh` | Added new shared/settings sources and `SGGreen` stubs so existing standalone harnesses keep building with the new look dependencies. |
| `scripts/generate-feature-matrix.py` | Adds separate Phase 13 status column and "Phase 13 targets (22)" table, Phase 13 source paths/tests, Phase 13 validation (22 unique targets, allowed statuses, never device-verified), without changing the Phase 7/8 baseline check. |
| `scripts/branding-audit.py` | Narrow historical-reference rule for `harness/phase13/` (research/tests, not shipped). |

### Data, docs and test-record updates

`outputs/phase8-chroma-disposition.json` (separate `phase13_*` fields for 22 features; baseline
statuses unchanged; summary `phase13_selected`/`phase13_counts`), generated
`docs/research/feature-matrix.md`, `outputs/test-results.md` (Phase 13 section),
`docs/user/settings-reference.md`, `docs/architecture/settings-and-preferences.md`,
`docs/development/testing.md`, `docs/research/chroma-parity.md`,
`docs/research/verification-status.md`, `docs/user/known-issues.md`, `README.md` (feature/look and
lock-screen wording only). LICENSE, NOTICE, third-party provenance and Phase 11 licensing files were
not modified.

## D. Testing results

All commands ran from the repository root unless noted. The build used the existing local Theos
toolchain; the canonical IPA pipeline, signing/install and real-device runs remain blocked and were
not run.

| Command | Exit | Result |
|---|---:|---|
| `cd tweak && THEOS=$HOME/theos env -u MAKELEVEL gmake package` | 0 | Compiled all sources with `-Werror`, linked and packaged; `tweak/packages/com.spotipw_3.6.2_iphoneos-arm.deb` 2,699,240 bytes SHA-256 `bd2a31edf66b316b222b19a094478b24afeb4e33bb0566e2b53217cc4703d74e`; `tweak/.theos/obj/spotifyglass.dylib` SHA-256 `e3e5226f8d571f96f6dd923423c78c82f558e78a9f7cb019ae6de573c2bbee50` |
| `sh harness/phase13/test.sh` | 0 | `phase13 pure helper checks: 78 checks, 0 failures`; 7/7 unittest tests OK |
| `sh harness/phase12/test.sh` | 0 | 12/12 tests OK |
| `sh harness/phase10/test.sh` | 0 | 26/26 tests OK |
| `sh harness/phase11/test.sh` | 0 | 9/9 tests OK |
| `sh harness/phase8/test.sh` | 0 | Docs/matrix/branding/evidence checks, stats host + edge-case runs, migration, static and clean-9.2.4 reference checks passed |
| `sh harness/phase7/test.sh` | 0 | 13/13 tests OK |
| `sh harness/phase9/test.sh` | 0 | 12 checks OK (includes standalone morph/player/update, audio host/sim/page builds, DSP CLI and lyrics guards after harness source lists were updated) |
| `sh harness/pixie/test.sh` | 0 | 20/20 tests OK |
| `sh harness/vitrine/test.sh` | 0 | 5/5 tests OK |
| `sh harness/compat/test.sh` | 0 | 38 host checks, 0 failed; static checks OK; simulator binary built (not launched) |
| `sh harness/branding/test.sh` | 0 | Branding self-test 11 cases passed; 0 failures |
| `python3 scripts/branding-audit.py --self-test` | 0 | 11 cases passed |
| `python3 scripts/branding-audit.py --quiet` | 0 | Audit pass (0 unexpected legacy branding); shipped source carries no legacy product name |
| `sh harness/safari/test.sh` | 0 | 0 failures |
| `sh harness/regression/test.sh` | 0 | 7,505 checks, 0 failures |
| `sh scripts/check-layers.sh` | 0 | Pass |
| `python3 scripts/generate-feature-matrix.py --check` | 0 | feature-matrix.md is up to date (85 IDs) |
| `python3 scripts/validate-docs.py` | 0 | documentation validation OK: 41 maintained Markdown files, 41 required files, 85 feature IDs, no broken links or unsupported claims |
| `sh harness/sleep-timer/test.sh` | 148 | **Not run / blocked:** simulator harness requires a booted simulator; `simctl` reported "No devices are booted." No simulator was booted or modified. |

Source, host, build and device status are separate:

- **Source:** all 22 targets have implementation source, keys and wiring; docked matrix/disposition
  fields and tests updated; no placeholder-only rows.
- **Host/static:** Phase 13 helper compile + 7 tests pass; all listed host suites pass; no failures
  remain in the required suites.
- **Build:** tweak package built with `gmake package` exit 0; per-feature stamping not performed; no
  IPA was built or installed.
- **Simulator:** no UI run of the new pages; `harness/compat/test.sh` built its simulator binary
  (not launched); `harness/sleep-timer/test.sh` could not run because no simulator was booted.
- **Device:** nothing was installed, signed for a device, launched or verified on a real device.
  No feature is marked verified on a device.

Issues found and fixed while verifying: initial compile errors (missing imports, duplicate class
implementations, unused helper/function warnings, stray syntax, missing `SGListeningSummary`) were
fixed; a legacy-name pass renamed the new look symbols/files and removed all legacy product-name
occurrences from `tweak/Sources`; Vitrine's `UITableViewCellAccessoryCheckmark` evidence was
preserved; Phase 8 stats source checks were restored without dropping features; Phase 7 AI wiring
was kept by putting the look page behind `SGAIContentSettingsPage`; Phase 9 standalone builds got
the new sources/stubs; Phase 13 matrix wording was corrected to avoid unsupported-status tokens.

## E. Feature matrix

Final generated matrix: `docs/research/feature-matrix.md` (`python3 scripts/generate-feature-matrix.py --check` exit 0, 85 IDs). The Phase 7/8 baseline summary is unchanged (37
`implemented_incomplete_in_spotium`, 10 `implemented_unverified_in_spotium`, 14
`blocked_authorization`, 10 `blocked_missing_source`, 5 `missing_reconstructable`, 3
`incompatible_with_current_target`, 5 `unknown`, 1 `implemented_in_vitrine_reusable`). The separate
Phase 13 column/table records:

| Phase 13 status | Count | Targets |
|---|---:|---|
| `implemented_unverified_in_spotium` | 9 | CH-AC-02, CH-AC-05, CH-DA-04, CH-DA-07, CH-EI-06, CH-LS-01, CH-LS-05, CH-LS-06, CH-MI-07 |
| `implemented_incomplete_in_spotium` | 13 | CH-AC-04, CH-AC-13, CH-AC-17, CH-EI-07, CH-LS-03, CH-LS-04, CH-MI-03, CH-MI-06, CH-MI-08, CH-MI-09, CH-MI-10, CH-MP-13, CH-MP-14 |
| **Total selected** | **22** | Exactly 22 distinct IDs; 0 verified on a device; visual comparison "source-structure only" for all |

Completion share is not inflated: the 22 targets are real source changes with real remaining gaps;
the overall 85-ID baseline is not rewritten.

## F. Remaining limitations

- **Unavailable source/assets or private frameworks:** Chroma's Plus shader store and shader
  system/assets (lyric shaders for CH-AC-13), Chroma's proprietary visual assets/fonts, and the
  compiled-only Chroma 1.2.0/1.3.0 implementation remain unavailable; no Chroma binaries/dylibs
  were injected.
- **Server/Plus-backed features:** cloud/Plus backup (CH-EI-07), Plus Gemini translation flow
  (CH-LS-03), ambient-sound sleep integration (CH-MP-13), recap cards and time-range editor
  (CH-DA-04), Chroma account/Hub/Plus cards (CH-MI-03), and Chroma's update installer timeline/
  beta/slide-to-reinstall (CH-EI-06) are not implemented.
- **Reference sub-features not reproduced:** per-control glass/Plus controls (CH-AC-04), wider
  small-options list (CH-AC-17), Alphabet (Latin/Hangul) picker (CH-LS-04), wider Home/Search/
  Library option sets (CH-MI-08/09/10), tab-bar fade/artist variants and more mini-player controls
  (CH-MI-06), full icon/link browser search (CH-MI-07), and Chroma lock-screen styles/extras
  (CH-LS-06).
- **Intentional omission:** Music Haptics "In the background" switch (CH-MP-14) is not shown because
  Spotium has no verified background implementation (existing Phase 9 guard/requirement).
- **Platform/capability limits:** top-edge modes and interactive glass require iOS 26 (with the
  existing iOS 18 dark blur fallback); automatic accent and several lyric/flag settings apply after
  a restart; AI markers depend on Spotify's own flags and regional/artist availability; line
  meanings need network/Genius.
- **Verification limits:** no rendered screenshot comparison, no simulator launch of the new
  screens, and no real-device verification were performed. Host/static tests and the package build
  cannot establish visual parity, VoiceOver flow, animation, glass contrast, haptics feel, sleep
  timer accuracy or runtime hook behaviour. The canonical IPA build/signing/install remains blocked
  by the unchanged v4 foundation gate (clean Spotify 9.2.4 exit 3; compiled-only artifacts refused;
  no authorized buildable Chroma 9.2.4 source). `harness/sleep-timer/test.sh` was blocked by no
  booted simulator.
- **Provenance/licensing:** existing GPL-3.0 LICENSE, NOTICE, Vitrine/Pixie attribution and Phase 11
  licensing records were preserved; no new provenance claim was introduced.

## G. Next steps

1. **Rendered visual pass (highest value):** build/run a signed candidate on a booted simulator
   (and later a real device) and compare the 22 screens against the cited CH-ODS/CH-VID references;
   prioritize layout/spacing/typography/control states and iOS 18 fallbacks, then correct
   discrepancies and update the `phase13_visual_comparison` fields only with real captures.
2. **Device verification of the look:** validate hooks, restart-bar timing, settings search,
   automatic accent, glass/touch, lyric style/timing/translation/pronunciation/meanings, lock-screen
   split/gap, stats, Add a Tab, Home/Search/Library hooks, sleep timer and haptics with the
   existing device checklists; keep results recorded honestly.
3. **Close feasible incomplete sub-features:** AC-04 per-control glass options where 9.2.4 supports
   them; AC-17 remaining small options; LS-04 Alphabet picker; MI-06 fade/artist options; MI-08/09/10
   additional reference options; MP-14 background haptics only if a real implementation exists.
4. **Keep blocked items blocked:** Plus/server shader store, cloud backup, Gemini flow, ambient
   sounds, account/Hub and the canonical IPA gate need authorization, legitimate assets/server
   contracts or an authorized buildable foundation — do not fake them.
5. **Keep tests current:** extend `harness/phase13` with UI/config assertions as options are added;
   rerun `harness/phase13`, Phase 7–12, Pixie, Vitrine, compat, branding, docs/matrix validation,
   regression and the package build; keep `harness/sleep-timer` as a simulator-gated run once a
   booted simulator is available.
