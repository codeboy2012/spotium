# Phase 14 — Chroma visual comparison (full reconstruction pass)

Date: 23 December 2026. Scope: rendered simulator harness (`Phase14LookHarness.app`) on a booted
iPhone 16e, iOS 26.3, UDID `8DAE7A45-D729-4B0B-8798-F5EF893A55B2`, host macOS 26.7.3 (x86_64),
Xcode 26.3 (17C529). The harness compiles the shipped settings sources (`SGLook`, `SGModPage`,
`LookPages`, `AIContent`, `FontImport`, `TabPicker`, `ListeningStatsPage`) against stubs for
Spotify and network calls. It is not the full Spotium tweak running inside Spotify.

Reference evidence: `outputs/chroma-contact-sheets/` (notably `03-appearance-01.jpg`,
`05-tab-bar-01.jpg`, `07-lyrics-01.jpg`, `12-home-search-library-01.jpg`,
`14-vibrations-lock-screen-01.jpg`, `15-privacy-ai-labs-flags-01.jpg`),
`outputs/chroma-evidence-index.json`, `outputs/phase8-chroma-visual-comparison.md`, and the
preserved earlier simulator captures in `outputs/phase14-screenshots/`.

## Why the earlier simulator appearance was not Chroma parity

The baseline screenshots in `outputs/phase14-screenshots/spotium-*-ios26.3-fixed.png` were
inspected directly. They showed a polished settings app, but not the Chroma experience:

1. **Wrong colour model.** Accent defaults and `SGLookAccent()` were saturated green
   (`#37F200`/`#1ED760`). Hero cards used a full green gradient wash, all standard switches were
   green, and the restart button matched the green accent. Chroma uses a rose-red/pink control
   accent (`~#FF375F`), blue action/link/restart tint (`~#0A84FF`), and neutral dark previews.
2. **Generic preview cards instead of live-UI mockups.** The old preview was a large gradient card
   with text and an accent art tile. Chroma previews show compact, near-black mock Spotify screens
   (mini-player/header, album art, play/checkmark/switch controls) on a dark card with a caption
   below.
3. **Missing Spotify context.** The harness page was standalone: no live mini-player and no tab bar
   under the settings page. Chroma settings sit over the live mini-player and tab bar, and the
   restart banner floats above the mini-player rather than over the safe area.
4. **Accent detail mismatch.** Section labels were 12pt semibold, checks/chevrons were white or
   accent-coloured, swatches were a 10-colour two-row grid, and segmented pills used an accent
   selection with black text. Chroma uses small spaced grey uppercase headers, blue chevrons and
   checkmarks, a single six-colour swatch row, and neutral grey selected pills with white text.
5. **Navigation mismatch.** The back control was the default iOS text/chevron item rather than a
   single round translucent/glass chevron button. The page title was standard navigation-bar size.
6. **Lyrics preview mismatch.** The old lyric preview was an accent-washed card with left-aligned
   text and a vertical accent bar; Chroma lyric previews are dark, centred, with one bright line
   and quieter secondary text.

## What was reconstructed in this pass

| Element | Change (source) |
|---|---|
| Palette | `SGLookAccent()` now reads the stored redesign accent with default `#FF375F`; `SGLookBlue()` (`#0A84FF`) added for actions/links; `SGRAccent.x` default changed to `#FF375F` (`tweak/Sources/Settings/SGLook.h/.m`, `Redesigned/Kit/SGRAccent.x/.h`, `App/LookPages.m`). |
| Accent swatches | Six-colour reference row: rose-red default, pink, green, purple, blue, amber; white selection ring/check; accent preview reflects stored selection (`App/LookPages.m`, `Settings/SGLook.m`). |
| Hero preview | Rebuilt as a compact mock Spotify screen on `#101012`: round back chip, centred title, warm orange-rose-violet cover tile, spotlight title/subtitle, accent circular symbol badge, inset mock setting row with accent switch (`Settings/SGLook.m`). |
| Lyric preview | Rebuilt as a centred near-black lyric sample: bold white active line, short accent underline, grey secondary line, spaced uppercase caption; no accent-washed background (`Settings/SGLook.m`). |
| Cards and typography | Pure black pages, `#1C1C1E` inset cards, 15pt/12pt text, 11pt spaced uppercase grey section headers, 11pt spaced captions, hairline borders, 14pt mock preview corner radius (`Settings/SGLook.m`, `Settings/SGModPage.m`). |
| Controls | Switches use the rose-red accent on look pages (including standard `SGSwitchRow` rows and sliders); segmented pills use a dark track with neutral grey selected pill and white text; blue chevrons for page rows; Font/choice rows now use blue checks (`Settings/SGModPage.m`, `Shared/Fonts/FontImport.m`). |
| Navigation | Standard bar button item with a white chevron replacing the default back button, giving a single round glass control on iOS 26; 15pt semibold page titles (`Settings/SGLook.m`). |
| Restart banner | Dark translucent capsule, rose-white title, blue `Restart` pill with white text; counts distinct changes; floats above the mini-player/tab bar using new `SGBarsHeight()` (`Settings/SGLook.m`, `Settings/SGPageStyle.h/.m`, `Settings/SGModPage.m`). |
| Live context in harness | Added a persistent mock mini-player (`Focus`, warm artwork, transport icons) and five-item tab bar (`Home`, `Search`, `Your Library`, `Premium`, `Create`) with the real `NowPlaying_BarPageImpl` class marker so `SGInsetForBars()` and restart-bar positioning behave as they do over Spotify's real bars (`harness/phase14/main.m`). |
| Other surfaces | Listening stats uses accent-coloured chart bars and neutral segmented track; AI badge contrast adjusted; Add-font action and Add Tab action use blue; `Picture-in-picture`/page copy unchanged (`Shared/ListeningStats/ListeningStatsPage.m`, `Shared/AIContent/AIContent.m`, `Redesigned/Navbar/TabPicker.m`). |

## Target-by-target comparison (22 Phase 13 features)

All captures below are in `outputs/phase14-simulator-evidence/`; the earlier harness renders remain
in `outputs/phase14-screenshots/`. Status: **reconstructed** means rendered settings UI matches the
reference structure at the listed level; none is pixel-perfect, and no capture verifies live
Spotify surfaces or physical-device behavior.

| ID | Feature | New render | Reference evidence | Result / remaining discrepancy |
|---|---|---|---|---|
| CH-AC-02 | Accent colour | `spotium-accent-reconstruction-ios26.3.png`, `spotium-accent-restart-reconstruction-ios26.3.png` | CH-ODS-039..044, 271..273; `03-appearance-01.jpg` | Reconstructed: rose-red default, six swatches, neutral preview, blue Restart. Runtime accent swap inside Spotify unverified. |
| CH-AC-04 | Liquid Glass | `spotium-glass-reconstruction-ios26.3.png` | CH-ODS-039..047, 053..055; `03-appearance-01.jpg` | Reconstructed: hero, grey pill, red switch, availability footer. Real glass material/background not rendered in harness. |
| CH-AC-05 | App-wide font | `spotium-font-reconstruction-ios26.3.png` | CH-ODS-056; `03-appearance-01.jpg` | Reconstructed: preview card, grouped font rows, blue ticks/Add font. Plus font store unavailable. |
| CH-AC-13 | Lyrics style | `spotium-lyrics-style-reconstruction-ios26.3.png` | `07-lyrics-01.jpg`; CH-AC-13 refs | Reconstructed: centred dark lyric preview, accent underline, option cards. Shader store/font assets unavailable. |
| CH-AC-17 | Checkmarks and badges | `spotium-checkmarks-reconstruction-ios26.3.png` | CH-AC-17 refs; `03-appearance-01.jpg` | Reconstructed: four option cards, preview badge, list ticks blue. Full cross-Spotify marking unverified. |
| CH-DA-04 | Listening stats | `spotium-stats-reconstruction-ios26.3.png` | `02-listening-stats-01.jpg`; CH-DA-04 refs | Reconstructed: grey period pill, rose chart, grouped rows, back/dock context. Recap/Plus UI unavailable. |
| CH-DA-07 | AI content marker | `spotium-ai-reconstruction-ios26.3.png` | CH-ODS AI refs; `15-privacy-ai-labs-flags-01.jpg` | Reconstructed: preview cards with rose badges, live likely row. Spotify marker rendering unverified. |
| CH-EI-06 | Updates / What's New | `spotium-updates-reconstruction-ios26.3.png` | CH-EI-06 refs | Reconstructed page shell/preview; testing channel boundary added in source. Multi-version installer timeline unavailable. |
| CH-EI-07 | Backup & reset | `spotium-backup-reconstruction-ios26.3.png` | CH-EI-07 refs | Reconstructed page shell/actions. Cloud backup unavailable. |
| CH-LS-01 | Word-by-word lyrics | `spotium-timing-reconstruction-ios26.3.png` | `07-lyrics-01.jpg`; CH-LS-01 refs | Reconstructed: lyric preview, grey pills, rose slider. Real sweep animation unverified. |
| CH-LS-03 | Lyrics translation | `spotium-translations-reconstruction-ios26.3.png` | `07-lyrics-01.jpg`; CH-LS-03 refs | Reconstructed: lyric preview, compact rows. Plus Gemini flow unavailable. |
| CH-LS-04 | Pronunciation | `spotium-pronunciation-reconstruction-ios26.3.png` | CH-ODS-088, 098..102, 293..294 | Reconstructed: Japanese/romaji preview, live rows. Alphabet picker still missing. |
| CH-LS-05 | Line meanings | `spotium-meanings-reconstruction-ios26.3.png` | `07-lyrics-01.jpg`; CH-LS-05 refs | Reconstructed: meanings preview, master row and source pills. Genius sheet not exercised. |
| CH-LS-06 | Lock-screen lyrics | `spotium-lock-reconstruction-ios26.3.png` | `14-vibrations-lock-screen-01.jpg`; CH-LS-06 refs | Reconstructed: lyric preview and live split/gap rows. Locked-device rendering unverified. |
| CH-MI-03 | Chroma Settings / look | `spotium-accent-reconstruction-ios26.3.png`, `spotium-home-reconstruction-ios26.3.png` | Settings refs across contact sheets | Reconstructed shared design system and page shell with circular back button, dock and restart bar. Full account/Plus/Hub tree unavailable. |
| CH-MI-06 | Tab bar & mini player | `spotium-tabbar-reconstruction-ios26.3.png` | `05-tab-bar-01.jpg`; CH-MI-06 refs | Reconstructed page shell/preview and live dock context. Fade/artist options still unwired; real bar unverified. |
| CH-MI-07 | Add a Tab | `spotium-addtab-reconstruction-ios26.3.png` | `05-tab-bar-01.jpg`; CH-MI-07 refs | Reconstructed: hero preview, grouped fields, icon grid with rose selection, blue Add Tab. Full link browser/presets reduced. |
| CH-MI-08 | Home | `spotium-home-reconstruction-ios26.3.png` | `12-home-search-library-01.jpg`; CH-MI-08 refs | Reconstructed: hero preview, grouped red switches. Extra Chroma Home options missing; runtime unverified. |
| CH-MI-09 | Search | `spotium-search-reconstruction-ios26.3.png` | `12-home-search-library-01.jpg`; CH-MI-09 refs | Reconstructed: preview and grouped switches. Suggestions/top-result options missing; runtime unverified. |
| CH-MI-10 | Library | `spotium-library-reconstruction-ios26.3.png` | `12-home-search-library-01.jpg`; CH-MI-10 refs | Reconstructed: preview and grouped switches. Grid/layout options missing; runtime unverified. |
| CH-MP-13 | Sleep timer | `spotium-sleep-reconstruction-ios26.3.png` | `14-vibrations-lock-screen-01.jpg`; CH-MP-13 refs | Reconstructed shell, blue Fade-out chevron, grey pills; harness re-run passes. Ambient integration/device timing unverified. |
| CH-MP-14 | Vibrations & Music Haptics | `spotium-vibrations-reconstruction-ios26.3.png` | `14-vibrations-lock-screen-01.jpg`; CH-MP-14 refs | Reconstructed preview and rose slider/controls. Background haptics intentionally omitted; device unverified. |

All 21 distinct pages were also rendered in the new evidence folder: `timing`, `translations`,
`pronunciation`, `meanings`, `lock`, `home`, `search`, `library`, `updates`, `backup`, `sleep`,
`vibrations`, `ai`, `addtab`, `font`, `stats`, `accent`, `glass`, `checkmarks`, `lyrics-style`,
`tabbar`.

## Remaining visual discrepancies (honest list)

- **No full Spotify screens.** The harness stubs the app; actual Home/Search/Library/Player/
  lyrics/lock-screen surfaces and the real Liquid Glass materials are not shown or verified.
- **Mock dock, not Spotify's bar.** The mini-player/tab-bar context in the harness is a mock used
  to reproduce the reference composition and exercise `SGBarsHeight()`; real Spotify bar classes,
  fonts, glass, artwork and animations remain unverified.
- **Not pixel-perfect.** Fonts, tracking, exact paddings, tick glyph shapes, live artwork and
  Chroma's bespoke animations/transitions are approximated from reference screenshots; no frame-by-
  frame video comparison was performed in this pass.
- **Page transitions and interface polish (CH-MI-21)** are not reconstructed; the harness uses
  standard navigation push/pop and `animated:NO` captures.
- **Remaining missing controls/features** are listed per feature in
  `outputs/phase14-full-feature-audit.json` and the continuation plan; they are not implied by
  this visual reconstruction.
- **No completion percentage** is claimed. Source, host/static, simulator-harness and physical-
  device verification are distinct levels; only source, host/static and simulator-harness checks
  passed in this pass.
