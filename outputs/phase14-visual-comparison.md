# Phase 14 — Rendered Visual Comparison

Date: 2026-12-23. Captures: `outputs/phase14-screenshots/`. Device: iPhone 16e simulator, iOS 26.3, 390x844 pt (1170x2532 px), UDID `8DAE7A45-D729-4B0B-8798-F5EF893A55B2`, booted. Build: `harness/phase14/build.sh` debug simulator harness rendering the shipped settings pages/primitives (`SGLook`, `SGModPage`, `LookPages`, `FontImport`, `TabPicker`, `AIContent`) with Spotify/network stubs. Capture method: `xcrun simctl launch --terminate-running-process` with initial preferences cleared, then `xcrun simctl io screenshot`.

**Scope:** Reference images/videos are from `outputs/chroma-evidence-index.json` (source directory `chroma-reference/`); they show the closed-source Chroma tweak running inside Spotify, while Phase 14 captures show Spotium settings pages in a standalone harness. Comparisons therefore cover settings-page layout, hierarchy, surfaces, typography, controls, previews and restart indication — not in-player rendering. This comparison is not pixel-perfect; no pixel-perfect parity is claimed: Spotium uses its green accent, system fonts and stub content where Chroma uses its own assets and Spotify runtime data.

## Summary

| # | Feature ID | Feature | Rendered result | Key correction |
|---|---|---|---|---|
| 1 | CH-AC-02 | Accent colour | compared | added default swatch, responsive grid, distinct-identifier restart count and nav-hosted bar |
| 2 | CH-AC-04 | Liquid Glass appearance controls | compared | note moved to footer, pills card and hero preview added, restart count/bar visible and sticky. |
| 3 | CH-AC-05 | App-wide font | compared | header only rebuilt when width changes, footer only when text changes, inset preview, accent tint, Dots checkmark style |
| 4 | CH-AC-13 | Lyrics looks, text styles and lyric shaders | compared | lyric preview sample, responsive choice cards, live reload on selection, live no-restart footer. |
| 5 | CH-AC-17 | Small appearance and interface options | compared | four styles including filled accent Dot propagated to choice lists and Font page |
| 6 | CH-DA-04 | Listening stats | compared | Reviewed |
| 7 | CH-DA-07 | AI content marker | compared | dedicated badge preview, Off/On pills, info button, live likely row, detached-holder reload fixed |
| 8 | CH-EI-06 | In-app updates and What's New | compared | hero status preview with caption, auto-check marked live/noRestart, release cards fit the inset layout. |
| 9 | CH-EI-07 | Settings backup, export, import and reset | compared | dynamic preview caption sizing now wraps the footer |
| 10 | CH-LS-01 | Word-by-word lyrics and karaoke | compared | added real SGLyricsDelayRow section with output footer, lyric preview, live reload and card slider |
| 11 | CH-LS-03 | Lyrics translation | compared | live/noRestart semantics, translated preview, live page reload, duplicate keys alias the live redesign keys. |
| 12 | CH-LS-04 | Pronunciation, romanisation and right-to-left lyrics | compared | live switches, romanised/furigana preview, key aliases |
| 13 | CH-LS-05 | Line meanings (Genius) | compared | empty-section hiding removes heading/footer when off, annotation preview added, live lyric notification and reload fixed. |
| 14 | CH-LS-06 | Lock-screen lyrics | compared | removed restart intro, live footer, lock-screen preview |
| 15 | CH-MI-03 | Chroma Settings (grouped, searchable, live previews) | compared | responsive layout from cell bounds, inset card margins, card hosts, hero/lyric previews, counted distinct restart title and bar on nav controller, real restart callback, empty-section hiding, live/noRestart corrections, and page reload fixes. |
| 16 | CH-MI-06 | Tab bar and mini player | compared | tab bar switches are live and call SGRRefreshTabBar, hero preview and clear section footers added |
| 17 | CH-MI-07 | Add a tab and tab icons | compared | icon-only grid with accessibility labels, hero preview, wrapped caption |
| 18 | CH-MI-08 | Home redesign and settings | compared | all three live/noRestart, hero preview added |
| 19 | CH-MI-09 | Search redesign and settings | compared | both live/noRestart, hero preview |
| 20 | CH-MI-10 | Library redesign and settings | compared | all rows live/noRestart, hero preview added. |
| 21 | CH-MP-13 | Sleep timer | compared | booted iOS 26.3 simulator, real sleep-timer harness passes 0 failures |
| 22 | CH-MP-14 | Vibrations and Music Haptics | compared | live/noRestart, info buttons via switch-row alert, hero preview |

All 22 targets have at least one fixed render; the directory has 21 distinct fixed page renders + 2 state renders (`spotium-glass-restart-ios26.3-fixed.png`, `spotium-ai-on-ios26.3-fixed.png`) alongside 21 distinct pre-fix page captures (`spotium-*-ios26.3.png`) and `simulator-home-ios26.3.png` (45 files total). The 22 targets map onto 21 distinct pages because CH-MI-03 (shared settings look) is evidenced by the Accent, Glass, Checkmarks and Timing renders. Each target section below maps 2–3 curated reference records for the comparison; the broader matching reference list in `outputs/phase14-feature-audit.json` (`visual_evidence`) is a candidate set of records associated with that feature, not a claim that every listed record was individually compared. Each page was reached through the harness navigation; there are no unreachable settings screens. Unreachable or unverified **runtime surfaces** are listed in the per-feature notes and in `phase14-known-limitations.md` (real Spotify player, lock screen, tab bar composition, network services, Plus/shaders, physical device).

## Captures not tied to one target

- `simulator-home-ios26.3.png` — simulator home screen showing the installed harness app; confirms simulator/device only.
- `spotium-glass-restart-ios26.3-fixed.png` — shared restart bar above the tab bar ("1 change needs a restart" + Restart) captured on the Glass page; shared proof for CH-MI-03, CH-AC-02 and CH-AC-04.
- `spotium-ai-on-ios26.3-fixed.png` — AI page after enabling badge + likely badge, showing both AI/Likely AI badges and On pills; extra evidence for CH-DA-07.

## Per-feature comparisons

### 1. CH-AC-02 — Accent colour

**Chroma references:**
- `CH-ODS-039` — `IMG_1103.PNG` (Appearance — Accent colour and preview; contact sheet `03-appearance-01.jpg`): Appearance page: "Redesigned" look cards, live preview, ACCENT COLOUR swatches + Automatic accent colour toggle, TOP EDGE Blur/Solid/Off; 040 Restart Spotify alert; 041-044 restart bars and accent changes.
- `CH-ODS-041` — `IMG_1105.PNG` (Appearance — Accent colour and preview; contact sheet `03-appearance-01.jpg`): Appearance page with live preview; colour swatches and Automatic accent colour toggle; restart banners on 041-042 after changes.
- `CH-ODS-271` — `IMG_1335.PNG` (Appearance — Automatic accent colour (Picked / Automatic); contact sheet `03-appearance-01.jpg`): Appearance preview with Automatic accent colour and a Picked / Automatic card (two picked colours vs an automatic gradient).

**Spotium screenshot(s):** `outputs/phase14-screenshots/spotium-accent-ios26.3-fixed.png`, `outputs/phase14-screenshots/spotium-glass-restart-ios26.3-fixed.png`

**Reference observed:** Reference Appearance groups ACCENT COLOUR swatches, Automatic accent colour and live preview; a restart banner appears after changes. Spotium separates the accent picker page, shows a hero player preview, a ten-swatch inset grid with the 0x37F200 default selected, Automatic accent colour switch row, and the floating restart bar.

**Comparison notes / identified discrepancy:** Initial render lacked the redesign default in the grid and the restart bar sat behind the table; page callbacks reloaded a detached holder.

**Disposition:** Fixed: added default swatch, responsive grid, distinct-identifier restart count and nav-hosted bar; verified swatch and auto selections store values.

**Remaining differences:** Remaining: reference blue restart button vs Spotium green; five-plus-multicolour swatches vs ten presets; cover sampling and Spotify launch not exercised.

**Result:** `incomplete` — rendered settings UI compared; runtime/device scope per `phase14-feature-audit.json`.

### 2. CH-AC-04 — Liquid Glass appearance controls

**Chroma references:**
- `CH-ODS-039` — `IMG_1103.PNG` (Appearance — Accent colour and preview; contact sheet `03-appearance-01.jpg`): Appearance page: "Redesigned" look cards, live preview, ACCENT COLOUR swatches + Automatic accent colour toggle, TOP EDGE Blur/Solid/Off; 040 Restart Spotify alert; 041-044 restart bars and accent changes.
- `CH-ODS-053` — `IMG_1117.PNG` (Appearance settings — Liquid Glass preview; contact sheet `03-appearance-01.jpg`): Appearance page: FONT row and LIQUID GLASS rows "Glass reacts to touch", "Glass sheets"; live preview.
- `CH-ODS-054` — `IMG_1118.PNG` (Appearance settings — Liquid Glass preview; contact sheet `03-appearance-01.jpg`): Appearance live preview showing glass/artwork controls.

**Spotium screenshot(s):** `outputs/phase14-screenshots/spotium-glass-ios26.3-fixed.png`, `outputs/phase14-screenshots/spotium-glass-restart-ios26.3-fixed.png`

**Reference observed:** Reference shows glass rows (Glass reacts to touch, Glass sheets) and live glass preview on the Appearance page. Spotium has a dedicated GLASS page with top-edge pills (Blur/Solid/Off), touch switch, availability note and hero preview; change triggers a counted restart bar.

**Comparison notes / identified discrepancy:** Initial render squeezed the availability note into a normal row and used generic preview; bar was hidden.

**Disposition:** Fixed: note moved to footer, pills card and hero preview added, restart count/bar visible and sticky.

**Remaining differences:** Remaining: only top-edge/touch controls exist; glass material is stubbed in harness; Plus glass options unavailable.

**Result:** `incomplete` — rendered settings UI compared; runtime/device scope per `phase14-feature-audit.json`.

### 3. CH-AC-05 — App-wide font

**Chroma references:**
- `CH-ODS-056` — `IMG_1120.PNG` (Font picker — Default, San Francisco, SF Rounded, New York, SF Mono, More fonts, …; contact sheet `03-appearance-01.jpg`): Font list: Default, San Francisco, SF Rounded, New York, SF Mono, More fonts, Avenir Next, Helvetica Neue, Futura, Gill Sans, Optima.
- `CH-ODS-274` — `IMG_1338.PNG` (Appearance — More fonts picker and Liquid Glass controls; contact sheet `03-appearance-02.jpg`): More fonts popup with Aa toggles over the Appearance page; LIQUID GLASS rows.
- `CH-VID-012` — `font.mp4` (; contact sheet ``): Appearance page scrolled: preview card (Starboy); FONT section cards San Francisco, New York, SF Mono, SF Rounded (rendered 'Aa'), More fonts; LIQUID GLASS section Glass (Regular/None), Tint (Regular/None), Glass reacts to touch; restart banner '1 change needs a restart'.

**Spotium screenshot(s):** `outputs/phase14-screenshots/spotium-font-ios26.3-fixed.png`

**Reference observed:** Reference font picker lists Default, system and extra families plus More fonts. Spotium matches the grouped list, adds a font sample preview card, built-in/family rows and an import entry.

**Comparison notes / identified discrepancy:** Initial render was black and appeared hung because the table header/footer were reassigned every layout pass; checkmark used legacy blue/green tint mismatch.

**Disposition:** Fixed: header only rebuilt when width changes, footer only when text changes, inset preview, accent tint, Dots checkmark style; row selection stores font=2.

**Remaining differences:** Remaining: Plus font store/more families unavailable; real font application and File import not run; preview subtitle not live after selection.

**Result:** `incomplete` — rendered settings UI compared; runtime/device scope per `phase14-feature-audit.json`.

### 4. CH-AC-13 — Lyrics looks, text styles and lyric shaders

**Chroma references:**
- `CH-ODS-089` — `IMG_1153.PNG` (Lyrics — Style preview; contact sheet `07-lyrics-01.jpg`): Lyrics Style page: style cards (Default, Pillars, Neon) and FINE-TUNE (Highlighted, Subtitles, Neon); SHADERS: Browse shaders - Plus / My shaders - Plus.
- `CH-ODS-090` — `IMG_1154.PNG` (Lyrics — Style preview; contact sheet `07-lyrics-01.jpg`): Lyrics Style page with live karaoke preview, English lines and Spanish translations.
- `CH-ODS-017` — `IMG_1080.PNG` (Chroma Hub — Lyrics shaders (Plus locked); contact sheet `01-setup-account-licenses-updates-01.jpg`): "Lyrics - community-made lyric shaders": Browse / Search lyrics shaders / Popular; Part of Plus / Get Plus.

**Spotium screenshot(s):** `outputs/phase14-screenshots/spotium-lyrics-style-ios26.3-fixed.png`

**Reference observed:** Reference Style page has a karaoke preview, Default/Pillars/Neon style cards, FINE-TUNE and SHADERS sections. Spotium renders a lyric-line preview and three responsive choice cards in a grouped CARD section; selected card has accent border/tint.

**Comparison notes / identified discrepancy:** Initial sample card was generic and selection callbacks refreshed a detached holder page; choice rows used a plain layout.

**Disposition:** Fixed: lyric preview sample, responsive choice cards, live reload on selection, live no-restart footer.

**Remaining differences:** Remaining: shader store, exact lyric font assets, fine-tune options (Highlighted/Subtitles/Neon) and Hide controls/Keep title and cover extras are not implemented.

**Result:** `incomplete` — rendered settings UI compared; runtime/device scope per `phase14-feature-audit.json`.

### 5. CH-AC-17 — Small appearance and interface options

**Chroma references:**
- `CH-ODS-057` — `IMG_1121.PNG` (Checkmarks and badges; contact sheet `03-appearance-01.jpg`): Checkmarks and badges page: "Plain checkmark", "Dots instead of checkmarks", "Prettier icons", "Explicit mark", with album-page preview.
- `CH-ODS-058` — `IMG_1122.PNG` (Checkmarks and badges; contact sheet `03-appearance-01.jpg`): Checkmarks and badges settings with album-page preview.
- `CH-ODS-059` — `IMG_1123.PNG` (Checkmarks and badges; contact sheet `03-appearance-01.jpg`): Checkmarks and badges settings with album-page preview.

**Spotium screenshot(s):** `outputs/phase14-screenshots/spotium-checkmarks-ios26.3-fixed.png`

**Reference observed:** Reference Checkmarks and badges page shows Checkmark/Dots-style options and an album preview. Spotium maps the concept to one four-card picker (Checkmark, Dots, X, Icon) plus hero preview and restart bar, avoiding the earlier duplicate pill row.

**Comparison notes / identified discrepancy:** Initial page used a single generic card plus a duplicated pill row; Dots was not available.

**Disposition:** Fixed: four styles including filled accent Dot propagated to choice lists and Font page; removed duplicate pill row; card selection stores checkmarks=1 and counts one restart change.

**Remaining differences:** Remaining: reference exposes four independent switches and Prettier icons/Explicit mark badges; Spotium's four mutually exclusive glyph styles approximate only the checkmark/badge behavior.

**Result:** `incomplete` — rendered settings UI compared; runtime/device scope per `phase14-feature-audit.json`.

### 6. CH-DA-04 — Listening stats

**Chroma references:**
- `CH-ODS-023` — `IMG_1086.PNG` (Listening stats — This week so far; contact sheet `02-listening-stats-01.jpg`): Week / Month / Year / All segments; "3 min", "2 plays - mostly untitled", range "December 20 - 21, 2026".
- `CH-ODS-025` — `IMG_1088.PNG` (Listening stats — 2026 so far (year); contact sheet `02-listening-stats-01.jpg`): Year segment; range "January 1 - December 21, 2026".
- `CH-ODS-027` — `IMG_1090.PNG` (Listening stats — Time range editor; contact sheet `02-listening-stats-01.jpg`): Custom range editor: month/year picker, total time and plays, J/O 2026 strip, "Drag the edges, or scroll back to December 2026".

**Spotium screenshot(s):** `outputs/phase14-screenshots/spotium-stats-ios26.3-fixed.png`

**Reference observed:** Reference shows period segments, listening-time summary, chart, top items and a range editor. Spotium renders period pills, overview card, clock chart, streaks, top lists and History on a pure-black page with inset cards and uppercase section headings.

**Comparison notes / identified discrepancy:** No blocking visual defect found on the fixed render; layout fills the 390pt width and sample data is legible.

**Disposition:** Reviewed; no code change required in Phase 14.

**Remaining differences:** Remaining: time-range editor, recap sharing, plus weekly recap and ambient integration are not implemented; live play recording was not verified in Spotify.

**Result:** `incomplete` — rendered settings UI compared; runtime/device scope per `phase14-feature-audit.json`.

### 7. CH-DA-07 — AI content marker

**Chroma references:**
- `CH-ODS-264` — `IMG_1328.PNG` (AI content — AI badge, Include likely AI; contact sheet `15-privacy-ai-labs-flags-01.jpg`): "AI badge" and "Include likely AI" switches; preview badges "AI", "Likely AI" with Off / On states.
- `CH-ODS-265` — `IMG_1329.PNG` (AI content — AI badge, Include likely AI; contact sheet `15-privacy-ai-labs-flags-01.jpg`): "AI badge" and "Include likely AI" switches; preview badges "AI", "Likely AI" with Off / On states.
- `CH-ODS-266` — `IMG_1330.PNG` (AI content — AI badge, Include likely AI; contact sheet `15-privacy-ai-labs-flags-01.jpg`): "AI badge" and "Include likely AI" switches; preview badges "AI", "Likely AI" with Off / On states.

**Spotium screenshot(s):** `outputs/phase14-screenshots/spotium-ai-ios26.3-fixed.png`, `outputs/phase14-screenshots/spotium-ai-on-ios26.3-fixed.png`

**Reference observed:** Reference AI content page has AI badge and Include likely AI switches plus a preview with AI / Likely AI badges and Off/On states. Spotium renders a two-row search-result preview, local Off/On badge preview, master switch with info button and live Include likely AI row.

**Comparison notes / identified discrepancy:** Initial render reused a generic card and duplicated a toggle; enabling master did not reveal likely row or refresh preview because of detached holder page.

**Disposition:** Fixed: dedicated badge preview, Off/On pills, info button, live likely row, detached-holder reload fixed; On screenshot shows both badges and selected On pills.

**Remaining differences:** Remaining: real badge display depends on Spotify flags/regional artist data; badge shape/region wording is an approximation.

**Result:** `incomplete` — rendered settings UI compared; runtime/device scope per `phase14-feature-audit.json`.

### 8. CH-EI-06 — In-app updates and What's New

**Chroma references:**
- `CH-ODS-009` — `IMG_1071.PNG` (Updates — Chroma 1.2.0 installed, works with Spotify 9.2.4; contact sheet `01-setup-account-licenses-updates-01.jpg`): Updates page: Chroma 1.2.0 selected, "Installed - works with Spotify 9.2.4", version timeline 1.1.0/1.2.0/1.3.0, certificate/expiry row, "Spotify 9.2.4", Auto Check Updates, Show Betas, Slide to Reinstall; What's New and Release Notes. Direct evidence of the installed reference build.
- `CH-ODS-012` — `IMG_1074.PNG` (What's New — Chroma 1.3.0 release notes; contact sheet `01-setup-account-licenses-updates-01.jpg`): 1.3.0 notes read "Spotify 9.2.8 support. Chroma 1.3 needs Spotify 9.2.8" and describe Stage; seen from the 1.2.0 install.
- `CH-ODS-014` — `IMG_1076.PNG` (Updates — Chroma 1.2.0-beta.4 works with Spotify 9.2.4; contact sheet `01-setup-account-licenses-updates-01.jpg`): Version row 1.2.0 B4; "Works with your Spotify 9.2.4"; "You have 1.2.0".

**Spotium screenshot(s):** `outputs/phase14-screenshots/spotium-updates-ios26.3-fixed.png`

**Reference observed:** Reference Updates/What's New pages show installed version, compatibility and release notes timeline. Spotium renders a status hero card, check-for-updates row, live auto-check switch, and release-note cards with titles/dates/changes from stub service.

**Comparison notes / identified discrepancy:** Generic preview duplicated status text; Auto check incorrectly counted as a restart change.

**Disposition:** Fixed: hero status preview with caption, auto-check marked live/noRestart, release cards fit the inset layout.

**Remaining differences:** Remaining: live GitHub check, error/rate-limit states and opening release links were not exercised; harness uses sample releases.

**Result:** `incomplete` — rendered settings UI compared; runtime/device scope per `phase14-feature-audit.json`.

### 9. CH-EI-07 — Settings backup, export, import and reset

**Chroma references:**
- `CH-ODS-008` — `IMG_1070.PNG` (Backup and reset; contact sheet `01-setup-account-licenses-updates-01.jpg`): Export to a file / Import from a file / Reset all settings.

**Spotium screenshot(s):** `outputs/phase14-screenshots/spotium-backup-ios26.3-fixed.png`

**Reference observed:** Reference Backup and reset page lists Export to a file, Import from a file, Reset all settings with explanatory footer. Spotium mirrors these three inset rows with icons, a hero preview and a wrapped privacy caption.

**Comparison notes / identified discrepancy:** Privacy footer was clipped/truncated because the preview caption height was fixed.

**Disposition:** Fixed: dynamic preview caption sizing now wraps the footer; simulator actions reach export/import/reset callbacks.

**Remaining differences:** Remaining: document picker and full destructive reset round-trip not run in harness; reset terminates Spotify.

**Result:** `incomplete` — rendered settings UI compared; runtime/device scope per `phase14-feature-audit.json`.

### 10. CH-LS-01 — Word-by-word lyrics and karaoke

**Chroma references:**
- `CH-ODS-110` — `IMG_1174.PNG` (Lyrics — Timing (Delay, Simulate word timing); contact sheet `07-lyrics-02.jpg`): Timing page: Delay slider (-1 s to +1 s; 0 ms) with note that each audio output keeps its own delay, and "Simulate word timing" toggle; Chroma 1.2.0 only, no automatic timing/Sync and Share.
- `CH-ODS-088` — `IMG_1152.PNG` (Lyrics — preview and Extras (Style, Text size, Translations, Pronunciation, Line meanings); contact sheet `07-lyrics-01.jpg`): Lyrics preview; Style, text size; EXTRAS: Translations, Pronunciation, Line meanings; Plus card lists Sing, Lock screen lyrics, Audio effects and presets, AirPods gestures.
- `CH-ODS-090` — `IMG_1154.PNG` (Lyrics — Style preview; contact sheet `07-lyrics-01.jpg`): Lyrics Style page with live karaoke preview, English lines and Spanish translations.

**Spotium screenshot(s):** `outputs/phase14-screenshots/spotium-timing-ios26.3-fixed.png`

**Reference observed:** Reference Timing page shows Delay slider (-1s..+1s) and Simulate word timing controls. Spotium shows a lyric preview, Mode pills (Word by word / Simulate / Line by line) and the real Delay slider (0..1000ms, step 25).

**Comparison notes / identified discrepancy:** Delay control was missing from the look page; mode selection refreshed a detached page.

**Disposition:** Fixed: added real SGLyricsDelayRow section with output footer, lyric preview, live reload and card slider; slider stores 500ms and mode selection stores wordTiming=1 without restart.

**Remaining differences:** Remaining: backend range is 0..1000ms, not -1s..+1s; automatic timing, Sync and Share, and real karaoke sweep were not verified.

**Result:** `incomplete` — rendered settings UI compared; runtime/device scope per `phase14-feature-audit.json`.

### 11. CH-LS-03 — Lyrics translation

**Chroma references:**
- `CH-ODS-092` — `IMG_1156.PNG` (Lyrics — Translations settings and preview; contact sheet `07-lyrics-01.jpg`): Translations page: translated lines in the preview, Translations toggle, Language Any, Largest line Lyrics; GENIUS: Translate with Gemini - Plus, API key - Plus, Model - Plus; explanatory note on Gemini terms and on-device key storage.
- `CH-ODS-093` — `IMG_1157.PNG` (Lyrics — Translations settings and preview; contact sheet `07-lyrics-01.jpg`): Translations page: translated lines shown under the original in the preview; 095-097 show the "Largest line" option.
- `CH-ODS-095` — `IMG_1159.PNG` (Lyrics — Largest line preview; contact sheet `07-lyrics-01.jpg`): Largest line: choice Lyrics / Translation / Pronunciation; "The largest line in the lyric corner shows or hides pronunciation and translation."

**Spotium screenshot(s):** `outputs/phase14-screenshots/spotium-translations-ios26.3-fixed.png`

**Reference observed:** Reference Translations page shows translated lyric preview, Translations toggle, Language Any, Largest line control and Genius/Plus section. Spotium renders a translated-line preview card, Show translation switch, language row, Largest line pills (Lyrics/Translation/Pronunciation), and saved-link rows.

**Comparison notes / identified discrepancy:** Show translation was treated as restart-required; Largest line callback refreshed a detached page; duplicate legacy lyric keys existed.

**Disposition:** Fixed: live/noRestart semantics, translated preview, live page reload, duplicate keys alias the live redesign keys.

**Remaining differences:** Remaining: Plus Gemini translation, API key/model and Genius terms rows unavailable; real translation fetch not verified.

**Result:** `incomplete` — rendered settings UI compared; runtime/device scope per `phase14-feature-audit.json`.

### 12. CH-LS-04 — Pronunciation, romanisation and right-to-left lyrics

**Chroma references:**
- `CH-ODS-098` — `IMG_1162.PNG` (Lyrics — Pronunciation (Alphabet Latin / Hangul, Furigana over kanji); contact sheet `07-lyrics-01.jpg`): Pronunciation: preview (furigana above Japanese lines), Pronunciation toggle, Alphabet Latin / Hangul, Furigana over kanji.
- `CH-ODS-099` — `IMG_1163.PNG` (Lyrics — Pronunciation (Alphabet Latin / Hangul, Furigana over kanji); contact sheet `07-lyrics-01.jpg`): Pronunciation page with preview, Alphabet choice (Latin / Hangul) and "Furigana over kanji" toggle.
- `CH-ODS-100` — `IMG_1164.PNG` (Lyrics — Pronunciation (Alphabet Latin / Hangul, Furigana over kanji); contact sheet `07-lyrics-01.jpg`): Pronunciation page with preview, Alphabet choice (Latin / Hangul) and "Furigana over kanji" toggle.

**Spotium screenshot(s):** `outputs/phase14-screenshots/spotium-pronunciation-ios26.3-fixed.png`

**Reference observed:** Reference Pronunciation page shows a Japanese/furigana preview, Pronunciation toggle, Alphabet (Latin/Hangul) and Furigana over kanji. Spotium renders a Japanese line with romanised reading, the three live switches and a pronunciation preview.

**Comparison notes / identified discrepancy:** Switches were falsely restart-required and the preview was generic; duplicate stored keys for pronunciation/translation existed.

**Disposition:** Fixed: live switches, romanised/furigana preview, key aliases; persistence check passes.

**Remaining differences:** Remaining: Alphabet choice/picker is not implemented; exact ruby layout and RTL lyrics on device were not checked.

**Result:** `incomplete` — rendered settings UI compared; runtime/device scope per `phase14-feature-audit.json`.

### 13. CH-LS-05 — Line meanings (Genius)

**Chroma references:**
- `CH-ODS-103` — `IMG_1167.PNG` (Lyrics — Line meanings preview; contact sheet `07-lyrics-01.jpg`): Line meanings preview and controls on the lyrics preview.
- `CH-ODS-105` — `IMG_1169.PNG` (Lyrics — Line meanings preview; contact sheet `07-lyrics-01.jpg`): Line meanings preview and controls on the lyrics preview.
- `CH-ODS-295` — `IMG_1359.PNG` (Lyrics — Line meanings preview; contact sheet `07-lyrics-02.jpg`): Line meanings preview with popup: "Line meanings - Explanations from Genius. Tap the bubble after a line, or hold the line."

**Spotium screenshot(s):** `outputs/phase14-screenshots/spotium-meanings-ios26.3-fixed.png`

**Reference observed:** Reference Line meanings page shows an annotation bubble in the lyric preview, master Line meanings switch, Meaning source/Anyone and Genius note. Spotium renders a lyric/annotation preview, master source pills and a live footer.

**Comparison notes / identified discrepancy:** Source section stayed visible with a dangling heading when meanings were off; source pills did not refresh a detached page.

**Disposition:** Fixed: empty-section hiding removes heading/footer when off, annotation preview added, live lyric notification and reload fixed.

**Remaining differences:** Remaining: Genius fetch/error handling and inline bubble interaction not run in Spotify; annotation styling approximates reference.

**Result:** `incomplete` — rendered settings UI compared; runtime/device scope per `phase14-feature-audit.json`.

### 14. CH-LS-06 — Lock-screen lyrics

**Chroma references:**
- `CH-ODS-255` — `IMG_1319.PNG` (Lock screen — Now Playing widget settings; contact sheet `14-vibrations-lock-screen-01.jpg`): "NOW PLAYING WIDGET": Replace artist name with lyrics - Plus, Like and dislike buttons, Star button switches modes; lock screen preview.
- `CH-ODS-257` — `IMG_1321.PNG` (Lock screen — preview; contact sheet `14-vibrations-lock-screen-01.jpg`): Lock screen preview: Monday, December 21 / Starboy / The Weeknd; Now Playing widget card.
- `CH-ODS-259` — `IMG_1323.PNG` (Lock screen — Artwork / Lyrics preview; contact sheet `14-vibrations-lock-screen-01.jpg`): Lock screen preview with lyric line and Artwork / Lyrics switch; SOURCES: Spotify Canvas x2; Download in Low Data Mode.

**Spotium screenshot(s):** `outputs/phase14-screenshots/spotium-lock-ios26.3-fixed.png`

**Reference observed:** Reference lock-screen settings shows Now Playing widget options and a lock-screen preview with lyric line. Spotium renders a lock-screen lyric preview, Replace artist name with lyrics switch, and Split long lines/Gap rows that appear when enabled.

**Comparison notes / identified discrepancy:** Restart intro was misleading for live settings; generic card did not preview the lock screen.

**Disposition:** Fixed: removed restart intro, live footer, lock-screen preview; split toggle stores 0 and rows expand without restart.

**Remaining differences:** Remaining: real lock screen/Dynamic Island/Control Center/CarPlay presentation not verified; artwork source ordering and background Music Haptics unimplemented.

**Result:** `incomplete` — rendered settings UI compared; runtime/device scope per `phase14-feature-audit.json`.

### 15. CH-MI-03 — Chroma Settings (grouped, searchable, live previews)

**Chroma references:**
- `CH-ODS-001` — `IMG_1063.PNG` (Chroma Settings root; contact sheet `01-setup-account-licenses-updates-01.jpg`): Root: Chroma title, Sign in / Your account and Plus, Updates 1.3.0 is out, Chroma Hub and settings list.
- `CH-ODS-270` — `IMG_1334.PNG` (Flags — search 2256 flags; contact sheet `15-privacy-ai-labs-flags-01.jpg`): "Search 2256 flags", "Auto keeps Spotify's value. Changes apply after you restart Spotify."; shows a flag search, not a settings/Hub search.
- `CH-VID-030` — `tabs.mp4` (; contact sheet ``): Tab bar settings page: live glass preview with stacked covers, mini player and tab bar; 'Icons and names' / 'Icons only'; toggles Separate last tab (on), Fade under the tab bar (off→on), Apple-style icons (on); MINI PLAYER: Music app style (on), Artist under the title (off); TABS list (Playlists, Home, Your Library, Search, Create) with checks, chevrons, drag handles; instruction.

**Spotium screenshot(s):** `outputs/phase14-screenshots/spotium-accent-ios26.3-fixed.png`, `outputs/phase14-screenshots/spotium-glass-restart-ios26.3-fixed.png`, `outputs/phase14-screenshots/spotium-checkmarks-ios26.3-fixed.png`, `outputs/phase14-screenshots/spotium-timing-ios26.3-fixed.png`

**Reference observed:** Reference root/settings pages use pure black, grouped inset cards, uppercase section headers, tight row density, live previews and a restart banner. Spotium's look layer matches those conventions across 18 pages; screenshots and simulator logs confirm shared primitives, aligned headers/footers, cards and nav-hosted restart bar.

**Comparison notes / identified discrepancy:** Initial look layer had 320pt hardcoded frames, controls clipped on 390pt screens, restart bar hidden under the table, detached page callbacks, and several non-restart settings counted as restart changes.

**Disposition:** Fixed: responsive layout from cell bounds, inset card margins, card hosts, hero/lyric previews, counted distinct restart title and bar on nav controller, real restart callback, empty-section hiding, live/noRestart corrections, and page reload fixes.

**Remaining differences:** Remaining: search not exercised in simulator harness; restart count does not decrement when a value is reverted before restart; reference has richer bespoke previews/options; green accent/system font instead of reference assets.

**Result:** `incomplete` — rendered settings UI compared; runtime/device scope per `phase14-feature-audit.json`.

### 16. CH-MI-06 — Tab bar and mini player

**Chroma references:**
- `CH-ODS-061` — `IMG_1125.PNG` (Tab bar settings — live preview and options; contact sheet `05-tab-bar-01.jpg`): Tab bar page with live preview, searchable/scrollable options, HID/+ controls in the capture.
- `CH-ODS-065` — `IMG_1129.PNG` (Tab bar settings — live preview; contact sheet `05-tab-bar-01.jpg`): Tab bar preview: icons, labels, mini player area.
- `CH-ODS-073` — `IMG_1137.PNG` (Add a Tab — name, link and icon; contact sheet `05-tab-bar-01.jpg`): "Name", "Link Choose", icon source options "Spotify / SF Symbols".

**Spotium screenshot(s):** `outputs/phase14-screenshots/spotium-tabbar-ios26.3-fixed.png`

**Reference observed:** Reference Tab bar page has a live preview of icons/labels and mini player, plus options such as Fade and Artist under title. Spotium renders a hero preview, icons-only and Apple-style icons switches (live, call SGRRefreshTabBar), square cover and mini-player controls pills (restart-required).

**Comparison notes / identified discrepancy:** Tab bar rows wrongly triggered restart bookkeeping and did not refresh immediately; page had a generic sample.

**Disposition:** Fixed: tab bar switches are live and call SGRRefreshTabBar, hero preview and clear section footers added; toggles store values with 0 restart changes.

**Remaining differences:** Remaining: Fade under the tab bar and Artist under the title keys exist but have no control/hook; mini-player styling needs restart; real Spotify tab bar/mini player not run.

**Result:** `incomplete` — rendered settings UI compared; runtime/device scope per `phase14-feature-audit.json`.

### 17. CH-MI-07 — Add a tab and tab icons

**Chroma references:**
- `CH-ODS-073` — `IMG_1137.PNG` (Add a Tab — name, link and icon; contact sheet `05-tab-bar-01.jpg`): "Name", "Link Choose", icon source options "Spotify / SF Symbols".
- `CH-ODS-074` — `IMG_1138.PNG` (Add a Tab — Choose a Link (Spotify's pages); contact sheet `05-tab-bar-01.jpg`): Link picker listing "SPOTIFY'S PAGES" with destinations such as Home (spotify:home).
- `CH-ODS-075` — `IMG_1139.PNG` (Add a Tab — Liked Songs example; contact sheet `05-tab-bar-01.jpg`): "Liked Songs", link spotify:collection:tracks, Spotify / SF Symbols icon choice.

**Spotium screenshot(s):** `outputs/phase14-screenshots/spotium-addtab-ios26.3-fixed.png`

**Reference observed:** Reference Add a Tab has Name, Link Choose, Spotify/SF Symbols icon source and an icon grid; Choose a Link lists Spotify's pages. Spotium renders Name, Link, a link picker with Spotify pages plus Any link, and an icon-only 5-column responsive grid in an inset card.

**Comparison notes / identified discrepancy:** Initial icon grid clipped text labels under 20 tiny icons; caption was cut off and there was no hero preview.

**Disposition:** Fixed: icon-only grid with accessibility labels, hero preview, wrapped caption; simulator flow opens link picker, selects Home and Add Tab sends Home -> spotify:home to the stub store.

**Remaining differences:** Remaining: no separate Spotify/SF Symbols icon-source picker; real Spotify route dispatch and tab bar insertion not exercised.

**Result:** `incomplete` — rendered settings UI compared; runtime/device scope per `phase14-feature-audit.json`.

### 18. CH-MI-08 — Home redesign and settings

**Chroma references:**
- `CH-ODS-196` — `IMG_1260.PNG` (Home — settings and preview (Top picks, Colour behind Top picks, Shortcuts, DJ, album preview, Episodes for you, Your playlists); contact sheet `12-home-search-library-01.jpg`): Home preview and TOP OF THE PAGE rows: Top picks, Colour behind Top picks; SHOW ON HOME rows below.
- `CH-ODS-201` — `IMG_1265.PNG` (Home — settings and preview (Top picks, Colour behind Top picks, Shortcuts, DJ, album preview, Episodes for you, Your playlists); contact sheet `12-home-search-library-01.jpg`): DJ preview card; SHOW ON HOME toggles: Shortcuts, DJ, Song suggestions, Video and playlist previews, Podcasts and audiobooks, Hide Friday shelves ("Hides shelves with 'Friday' in their English heading").
- `CH-ODS-303` — `IMG_1367.PNG` (Home — page preview; contact sheet `12-home-search-library-02.jpg`): Home preview with Recents and Home shortcut rows.

**Spotium screenshot(s):** `outputs/phase14-screenshots/spotium-home-ios26.3-fixed.png`

**Reference observed:** Reference Home settings shows a Home preview and SHOW ON HOME toggles (Shortcuts, DJ, Song suggestions, Video previews, Podcasts/audiobooks etc.). Spotium renders a hero Home preview, Shortcut tiles, Shelves and DJ switches, with a relayout footer.

**Comparison notes / identified discrepancy:** Switches counted as restart changes even though Home relayouts live; preview was generic.

**Disposition:** Fixed: all three live/noRestart, hero preview added; shortcuts toggle stores 0 with 0 restart changes.

**Remaining differences:** Remaining: Colour behind Top picks and extra Home option toggles are not implemented; real Home feed not run.

**Result:** `incomplete` — rendered settings UI compared; runtime/device scope per `phase14-feature-audit.json`.

### 19. CH-MI-09 — Search redesign and settings

**Chroma references:**
- `CH-ODS-208` — `IMG_1272.PNG` (Search — settings and preview (Redesigned search results, Chips, Suggestions, Top result card, RESULTS); contact sheet `12-home-search-library-01.jpg`): Search preview cards; RESULTS rows: Redesigned search results, Suggestions (Chips/Rows/Off), Top result card (Big/Compact), Completion in the search field, Add button on rows, Recent searches.
- `CH-ODS-210` — `IMG_1274.PNG` (Search — settings and preview (Redesigned search results, Chips, Suggestions, Top result card, RESULTS); contact sheet `12-home-search-library-01.jpg`): Search preview; Suggestions choice card (Chips / Rows / Off).
- `CH-ODS-217` — `IMG_1281.PNG` (Search — settings and preview (Redesigned search results, Chips, Suggestions, Top result card, RESULTS); contact sheet `12-home-search-library-02.jpg`): Search preview; Suggestions Off; Top result card; Completion in the search field; Add button on rows; Recent searches; SHOW IN SEARCH: Short video carousels, Podcasts and audiobooks.

**Spotium screenshot(s):** `outputs/phase14-screenshots/spotium-search-ios26.3-fixed.png`

**Reference observed:** Reference Search settings shows live search preview, Chips/Suggestions and results options. Spotium renders a hero Search preview, Category cards and Glass cards switches in a single grouped card.

**Comparison notes / identified discrepancy:** Switches counted as restart changes and preview was generic.

**Disposition:** Fixed: both live/noRestart, hero preview; static live checks pass.

**Remaining differences:** Remaining: Suggestions (Chips/Rows/Off), Top result card (Big/Compact), Completion, Add button and Related options are not implemented; real Search not run.

**Result:** `incomplete` — rendered settings UI compared; runtime/device scope per `phase14-feature-audit.json`.

### 20. CH-MI-10 — Library redesign and settings

**Chroma references:**
- `CH-ODS-220` — `IMG_1284.PNG` (Library — settings and preview (Your Library, filter chips, Liked Songs); contact sheet `12-home-search-library-02.jpg`): Library settings preview: Your Library grid, chips Playlists / Podcasts / Albums / Artists, Liked Songs and playlist tiles, SHOW IN LIBRARY: Filter chips.
- `CH-ODS-221` — `IMG_1285.PNG` (Library — settings and preview (Your Library, filter chips, Liked Songs); contact sheet `12-home-search-library-02.jpg`): Library settings with preview; "Your Library", filter chips Playlists / Podcasts / Albums / Artists; Liked Songs shown.

**Spotium screenshot(s):** `outputs/phase14-screenshots/spotium-library-ios26.3-fixed.png`

**Reference observed:** Reference Library settings shows a Your Library grid preview with filter chips and options. Spotium renders a hero Your Library preview with Filter chips, Round artwork and Row hairlines switches.

**Comparison notes / identified discrepancy:** Switches counted as restart changes and preview was generic.

**Disposition:** Fixed: all rows live/noRestart, hero preview added.

**Remaining differences:** Remaining: additional reference layout/grid options are not implemented; real Library rendering not run.

**Result:** `incomplete` — rendered settings UI compared; runtime/device scope per `phase14-feature-audit.json`.

### 21. CH-MP-13 — Sleep timer

**Chroma references:**
- `CH-ODS-242` — `IMG_1306.PNG` (Ambient sounds — Now Playing (Spatial, Sleep Timer, Sounds menu); contact sheet `13-ambient-sounds-01.jpg`): Sleep Timer submenu: Off / 15 minutes / 30 minutes / 1 hour.
- `CH-ODS-224` — `IMG_1288.PNG` (Ambient sounds — settings (Open Ambient, Switch in the player, Home card); contact sheet `13-ambient-sounds-01.jpg`): Ambient sounds settings with Sleep timer fade options (10 seconds / 1 minute / 5 minutes).
- `CH-ODS-241` — `IMG_1305.PNG` (Ambient sounds — Now Playing (Spatial, Sleep Timer, Sounds menu); contact sheet `13-ambient-sounds-01.jpg`): Now Playing overlay over the Focus sound: "Can't Help Falling"; menu with Spatial, Sleep Timer, Sounds.

**Spotium screenshot(s):** `outputs/phase14-screenshots/spotium-sleep-ios26.3-fixed.png`

**Reference observed:** Reference Sleep Timer submenu shows Off/15 minutes/30 minutes/1 hour (via Ambient/Now Playing) and fade options; Spotium's dedicated page renders a hero timer preview, quick timers 15/30/60, End of track/album, Cancel, Fade out pills and live Timer status row.

**Comparison notes / identified discrepancy:** Page was judged on source structure only in Phase 13; harness test could not run because no simulator was booted, and the preview was generic.

**Disposition:** Fixed/verified: booted iOS 26.3 simulator, real sleep-timer harness passes 0 failures; quick-timer page action stores mode=1/900s; hero preview added.

**Remaining differences:** Remaining: ambient sound players and their timer integration unavailable; real countdown, fade and pause on device/audio output not verified.

**Result:** `verified` — rendered settings UI compared; runtime/device scope per `phase14-feature-audit.json`.

### 22. CH-MP-14 — Vibrations and Music Haptics

**Chroma references:**
- `CH-ODS-251` — `IMG_1315.PNG` (Vibrations — Button taps, strength, Music Haptics, Strength, Follows; contact sheet `14-vibrations-lock-screen-01.jpg`): Tap-to-feel preview; BUTTONS: Button taps, Strength (100% / 20% captured); MUSIC: Music Haptics, Strength, Follows, In the background.
- `CH-ODS-306` — `IMG_1371.PNG` (Vibrations — Button taps, Music Haptics, Strength, Follows, In the background; contact sheet `14-vibrations-lock-screen-01.jpg`): "Tap it to feel button taps"; BUTTONS: Button taps, Strength 100%; MUSIC: Music Haptics, Strength 100%, Follows, In the background (on; "Keeps vibrating outside Spotify", "iOS Music Haptics").
- `CH-ODS-307` — `IMG_1372.PNG` (Vibrations — Button taps, Music Haptics, Strength, Follows, In the background; contact sheet `14-vibrations-lock-screen-01.jpg`): MUSIC section: In the background switch and info popup ("Keeps vibrating outside Spotify / iOS Music Haptics") with Off / On cards.

**Spotium screenshot(s):** `outputs/phase14-screenshots/spotium-vibrations-ios26.3-fixed.png`

**Reference observed:** Reference Vibrations page has tap-to-feel preview, Button taps + Strength, Music Haptics + Strength + Follows and an In the background switch. Spotium renders a hero preview, Button taps with info and Strength slider, tap-to-feel rows, Music Haptics with info, strength and Follows pills (Everything/Beat/Bass).

**Comparison notes / identified discrepancy:** Switches were restart-required, no info explanations, generic preview; background music haptics omitted.

**Disposition:** Fixed: live/noRestart, info buttons via switch-row alert, hero preview; toggles store controls=0/music=1, invoke SGSetMusicHapticsEnabled and reveal/hide rows with 0 restart changes.

**Remaining differences:** Remaining: In the background Music Haptics intentionally omitted (no verified implementation); hardware feel/calibration/audio sync requires a physical device.

**Result:** `incomplete` — rendered settings UI compared; runtime/device scope per `phase14-feature-audit.json`.

## Unavailable screens and references

- **Full Spotium app scenes (player, Home feed, Search, Library, lock screen, system tab bar):** not reachable. The foundation gate blocks a usable signed/decrypted IPA (`verify-source-foundation.py` exit 3, no `ipa/` input), so only the standalone harness could launch. The corresponding settings pages are compared; the Chroma references showing in-Spotify surfaces are not compared.
- **Plus/server features shown in references:** shader store, font store, Gemini translation, ambient sounds, recap cards, colour behind Top picks, and other Plus-locked rows are not present in Spotium source and were not fabricated.
- **iOS 18 fallback:** the iPhone 16e iOS 18.6 simulator (`AF90B292-A486-4A33-8A67-E54E18E1CBDC`) was available but not booted/captured; fallback is covered by compile-time guards, the compat harness and the package build, not by a rendered screenshot.
- **Physical device:** not used in Phase 14; all rendered evidence is simulator-only.
