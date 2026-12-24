# Spotium v4 Phase 8 — Chroma-to-Spotium visual comparison report

Date: 22 December 2026. Target: **Spotify 9.2.4**. Evidence library: `outputs/chroma-evidence-index.json` / `.md`.
Per-feature machine-readable data: `outputs/phase8-chroma-disposition.json` and `docs/research/feature-matrix.md`.

## 1. Scope, evidence classes and limits

- **Primary evidence:** 307 on-device screenshots (`DEVICE_SCREENSHOT`, `CH-ODS-001`..`CH-ODS-307`) from
  `~/Desktop/Chroma ODS`, read-only. Every screenshot was inventoried, OCR-checked and reviewed at full
  resolution; category contact sheets were used for cross-checking screen groups, not instead of originals.
- **Secondary evidence:** 31 official Chroma homepage videos (`OFFICIAL_WEBSITE_VIDEO`, `CH-VID-001`..
  `CH-VID-031`, 243.875 s total, no audio) plus 13 WebP reference stills (`CH-IMG-001`..`CH-IMG-013`).
  The videos are **official promotional demonstrations, not recordings made on the user's device**.
- **Source evidence:** 29 `SOURCE_CODE` records (`CH-SRC-001`..`CH-SRC-029`) for Spotium and prior Chroma
  research; **7 `INFERENCE` records** (`CH-INF-001`..`CH-INF-007`). Provenance is kept separate in the
  index; no inference is presented as an observation.
- **Limits:** the archive shows Chroma, not Spotium. Statements about what Spotium displays come from
  Spotium source inspection and host tests, not from Spotium device screenshots. Screenshots prove
  appearance only; they do not prove runtime behaviour. No device runtime or UI check was done.

## 2. Evidence base

| Item | Value |
|---|---|
| Screenshots indexed | 307 `CH-ODS-001`..`CH-ODS-307` (1320×2868, PNG, 684,221,184 B total) |
| Archive contents verified | 351 files, 717,067,218 B (307 PNG, 31 MP4, 13 WebP) |
| Official website clips | 31 `CH-VID-001`..`CH-VID-031`, 243.875 s total; adaptive sampling extracted 750 JPEG frames (11-55 per clip; 70 state-change transitions; 0 missed target timestamps; 4 clips ended with an AVAssetReader tail error after all target frames were written: autoeq, cd, effects, glass) |
| Reference stills | 13 `CH-IMG-001`..`CH-IMG-013` (11 unique; 2 duplicates) |
| Contact sheets | 23 category sheets in `outputs/chroma-contact-sheets/` with `CH-ODS-###` labels |
| Features with screenshot evidence | 58 of 85 |
| Features with official-video evidence | 35 of 85 |
| Features with no visual evidence | 20 of 85 |
| Unclassified / other reference | 1 (`CH-ODS-236`, glass Now Playing display, not a Chroma settings screen; outside the 85-feature map as `other_reference`) |

Comparison classes (85 features): `MATCH` 0, `VISUAL_DIFFERENCE` 5, `FUNCTIONAL_DIFFERENCE` 0, `PARTIAL_MATCH` 34, `MISSING` 16, `UNVERIFIED` 3, `INSUFFICIENT_EVIDENCE` 27.

## 3. Most important visual discoveries

1. **The reference device runs Chroma 1.2.0 on Spotify 9.2.4.** The updates page reads
   "Chroma 1.2.0 Installed - works with Spotify 9.2.4", and 1.3.0 rows warn
   "Made for Spotify 9.2.8 • yours is 9.2.4" (`CH-ODS-009`, `CH-ODS-014`, `CH-ODS-011`, `CH-ODS-012`,
   `CH-ODS-022`). Chroma 1.2.0 is therefore the direct comparison baseline; 1.3.0-only assumptions from
   Phase 7 were corrected where the screenshots disagreed.
2. **Colour backgrounds ship in Chroma 1.2.0.** Song colours on Home/Library, Movement speed, Pulse to
   the beat and Top result colour in Search appear in `CH-ODS-276..281`. Phase 7 listed themes as
   1.3-only; the gap is real (`CH-AC-01` now `MISSING`, priority `later_ui`), not blocked by version.
3. **Player appearance has Background Visualizer and shader options in 1.2.0** ("When a song has no
   clip: Shaders") in `CH-ODS-079..087`; `CH-AC-14` is `MISSING`, priority `blocked` (shader assets and
   effects are not present in Spotium).
4. **An "In the background" Music Haptics switch exists** ("Keeps vibrating outside Spotify",
   "iOS Music Haptics") in `CH-ODS-306..307`. Spotium does not add it (no working implementation, no
   placeholder); the reports soften the earlier claim that iOS makes this impossible.
5. **Vibrations uses "Button taps" and an "In the background" Music Haptics row** (Vibrations pages,
   `CH-ODS-251..254`, `CH-ODS-306..307`). Spotium's old row label "Controls" was renamed to
   "Button taps" (key unchanged) as the selected Phase 8 fix.
6. **Stats are a full sub-app in Chroma**: period summaries, a circular "When you listen" plot
   ("Nights, most around 10PM"), Today/Mostly/streaks, top lists with the footnote "by plays, then by
   time listened", History with "Play as recap", "Import Spotify data", "Export history" and Plus-locked
   recaps (`CH-ODS-023..038`, official clip `CH-VID-029`). Spotium now shows a local 24-bar listening chart,
   Overview rows and four local-calendar period pages.
7. **Lyrics settings list eight sources** (Spicy Lyrics with a key field, Bini Lyrics, Musixmatch,
   Unison, NetEase, KuGou, QQ Music and LrcLib) in `CH-ODS-290..292`. Spotium keeps its own smaller
   source picker.
8. **Logo and icon tooling is visible in 1.2.0**: a CD page (`CH-ODS-114..119`), artist logo sources
   (Apple Music, Wikimedia, Fanart.tv, Community; `CH-ODS-149`), album logo sources (Wikimedia Commons,
   Community; `CH-ODS-127`), and app icon count "All icons 41" (`CH-ODS-045`).
9. **Settings are grouped and preview-rich**: grouped pages, live preview cards, a font list
   (Avenir Next, Helvetica Neue, Futura, Gill Sans, Optima and others; `CH-ODS-056`), and a Sleep
   Timer menu (Off / 15 / 30 / 60 minutes; `CH-ODS-242`). Spotium keeps its own simpler settings design.
10. **A "Chroma on Discord" card appears in settings** (`CH-ODS-015`); `CH-EI-08` is `MISSING` and
    blocked, not an unknown item.

## 4. Visual comparison by feature (features with screenshot evidence)

Each row compares what Chroma displays against what Spotium's source currently renders. "Visual
inaccuracy / gap" names layout, control, typography or navigation differences; "Missing" names absent
elements. Evidence IDs point to the unified index.

### Appearance and customization

| ID | Feature | Class | Screenshot evidence | Chroma shows | Spotium shows (source) | Visual inaccuracy / gap | Missing |
|---|---|---|---|---|---|---|---|
| CH-AC-01 | Themes (light theme and page colour themes) | `MISSING` | CH-ODS-039, CH-ODS-276..281 | Appearance on Chroma 1.2.0 (installed on Spotify 9.2.4) has COLOUR BACKGROUNDS: Song colours on Home, Song colours in Library, Movement speed (Slow/Normal/Fast), Pulse to the beat, Top result colour in Search, plus Redesigned look cards (CH-ODS-039, 276..281). | No theme or colour-background system. | — | Colour backgrounds (song colours on Home/Library, movement speed, pulse to the beat, Top result colour) and any light theme. |
| CH-AC-02 | Accent colour | `PARTIAL_MATCH` | CH-ODS-039..044, CH-ODS-271..273 | Appearance accent colour swatches and Automatic accent colour toggle with live preview (CH-ODS-039..044, 271..272; video CH-VR-001). | Accent colour picker in Appearance (custom colour and Spotium accent options) via SGRAccent. | Spotium picker layout differs; no swatch grid. | Preset swatch row and automatic accent colour mode. |
| CH-AC-04 | Liquid Glass appearance controls | `PARTIAL_MATCH` | CH-ODS-039..047, CH-ODS-053..055, CH-ODS-061..072, CH-ODS-076, CH-ODS-077, CH-ODS-120..126, CH-ODS-178..187, CH-ODS-273..281, CH-ODS-285, CH-ODS-286 | Appearance previews with Liquid Glass controls, glass sheets, glass behind top buttons and top-edge Blur/Solid/Off (CH-ODS-053..055, 273..281; videos CH-VR-001/010/012/018/042). | Spotium's own Liquid Glass-styled redesign controls and transparency settings. | Intentional Spotium alternative look. | Chroma's full option set (per-control glass toggles, top edge presets) is not ported. |
| CH-AC-05 | App-wide font | `PARTIAL_MATCH` | CH-ODS-020, CH-ODS-056, CH-ODS-274 | Font picker: Default, San Francisco, SF Rounded, New York plus further fonts (CH-ODS-056; store lists Sans Serif/Mono categories, CH-ODS-020). | Font page reachable from Appearance with Default, San Francisco, SF Rounded, New York, SF Mono, imported font files and installed families. | Spotium uses the Vitrine-derived font page layout; no store. | Chroma's extra built-in families (Avenir Next, Helvetica Neue, Futura, Gill Sans, Optima, More fonts, CH-ODS-056) and the Plus font store (CH-ODS-020). |
| CH-AC-06 | Alternate app icons | `VISUAL_DIFFERENCE` | CH-ODS-048..052 | Alternate app icon picker with Chroma/Disco/Glass/Liquid/Music/Sunset/Paper families (CH-ODS-048..052). | Spotium app icon picker with search and 73 Spotium-branded icons. | Deliberate branding difference. | Chroma-branded icons are intentionally not copied. |
| CH-AC-07 | Player background and cover presentation | `PARTIAL_MATCH` | CH-ODS-079..087, CH-ODS-287..289 | Player settings on 1.2.0: BACKGROUND Cover art / Visualizer / Picture; Animated covers; Full screen cover; When a song has no clip: Still cover / Full screen / Shaders; Motion Default/Soft/Vivid; Switch to video (Beta); Up Next in the player; Landscape - Plus; TOP BAR Music app style / Glass behind the top buttons / Playing from; Buttons Shuffle/Repeat/Video; Volume slider; Gestures on the cover - Plus (CH-ODS-079..087, 287..289). | Spotium player settings and redesign player artwork/header/gesture code. | Own player design by intent. | Switch-to-video row, picture backgrounds, cover gesture options, Chroma motion presets. |
| CH-AC-08 | Animated covers and artwork | `PARTIAL_MATCH` | CH-ODS-114..119, CH-ODS-126, CH-ODS-128, CH-ODS-129, CH-ODS-148, CH-ODS-151, CH-ODS-152, CH-ODS-256, CH-ODS-258 | Album CD options Animated cover on the CD / Slide out on open / Shine follows tilt (CH-ODS-114..119); Animated cover / Animated covers everywhere (CH-ODS-126, 128..129); Animated photo on artists (CH-ODS-148, 151..152); animated lock screen (CH-ODS-256) and artwork sources (CH-ODS-258). | Lock screen artwork / animated artwork and Canvas handling modules. | — | Album-page animated cover/CD presentation and artwork-source ordering UI. |
| CH-AC-10 | Artist and album logos, logo editor, logo effects | `MISSING` | CH-ODS-127, CH-ODS-148..150, CH-ODS-152, CH-ODS-298 | Logo sources ordered list (albums: Wikimedia Commons/Community; artists: Apple Music/Wikimedia Commons), Name as logo, My logo uploads (sign-in) (CH-ODS-127, 149..150, 152, 298). | No logo editor or logo source system. | — | Logo fetch/order, uploads and logo effects. |
| CH-AC-12 | Lock-screen styles | `PARTIAL_MATCH` | CH-ODS-021, CH-ODS-255..259 | Lock screen: NOW PLAYING WIDGET rows Replace artist name with lyrics - Plus, Like and dislike buttons, Star button switches modes; full screen Animated lock screen; SOURCES asked in order (Spotify Canvas, Apple Music, ...); Artwork / Lyrics switch and Download in Low Data Mode; style store Plus-locked (CH-ODS-255..259, 021). | Lock screen artwork/animated artwork settings and lock screen lyrics wiring. | — | Lock screen style gallery, artwork-source order, full widget options. |
| CH-AC-13 | Lyrics looks, text styles and lyric shaders | `PARTIAL_MATCH` | CH-ODS-017, CH-ODS-088..097, CH-ODS-108..110 | Lyrics page: Style cards (Default, Pillars, Neon) and FINE-TUNE (Highlighted, Subtitles, Neon); SHADERS cards (Browse shaders - Plus, My shaders - Plus); preview card for Poster - Part of Chroma Plus (Sing, Lock screen lyrics, Audio effects and presets, AirPods gestures) (CH-ODS-088..091, 108..109). | Redesigned lyrics text/layout settings (sizes, alignment, karaoke view). | Spotium karaoke layout is its own design. | Chroma style cards, lyric shaders store and in-player hide-controls options. |
| CH-AC-14 | Player shaders, Visualizer and HDR | `MISSING` | CH-ODS-016, CH-ODS-079..083, CH-ODS-085..087 | Player settings on Chroma 1.2.0 expose BACKGROUND: Cover art / Visualizer / Picture, and "When a song has no clip: Still cover / Full screen / Shaders" (CH-ODS-079..083, 085..087); the Shaders store is Plus-locked (CH-ODS-016). No Visualizer or shader is shown rendering. | No player Visualizer or shader background. | — | Player Visualizer background and shader fallback (store Plus-gated). |
| CH-AC-15 | Tab-bar shaders and HDR | `INSUFFICIENT_EVIDENCE` | CH-ODS-016 | Only the general Shaders store entry is visible (CH-ODS-016); tab-bar shader controls are not captured. | No tab-bar shader store. | — | — |
| CH-AC-17 | Small appearance and interface options | `PARTIAL_MATCH` | CH-ODS-039..047, CH-ODS-053..055, CH-ODS-057..060, CH-ODS-079..087, CH-ODS-108, CH-ODS-109, CH-ODS-111..126, CH-ODS-128..138, CH-ODS-144..148, CH-ODS-151, CH-ODS-163..174, CH-ODS-196..217, CH-ODS-220, CH-ODS-221, CH-ODS-271..289, CH-ODS-296, CH-ODS-297, CH-ODS-299 | Many small options across settings: checkmarks/badges (CH-ODS-057..060, 282..284), top edge (CH-ODS-273), startup/restart batching, advisory badges, accent toggles. | Several small options under Appearance/Player settings from the shared lineage. | Spotium has fewer options; layout follows Spotium pages. | Chroma's full small-options list and checkmark/badge picker. |

### Account and subscription

| ID | Feature | Class | Screenshot evidence | Chroma shows | Spotium shows (source) | Visual inaccuracy / gap | Missing |
|---|---|---|---|---|---|---|---|
| CH-AS-01 | Chroma account and sign-in | `MISSING` | CH-ODS-001, CH-ODS-002, CH-ODS-230..235, CH-ODS-240, CH-ODS-244..250, CH-ODS-261, CH-ODS-298 | Sign in to Chroma (Patreon email) and the account-linked features list (Sync, Visualizer, Lock screen lyrics, Audio presets, Website, App language, Licenses, Translations, Welcome tour); sign-in prompts on Your reports, My logo uploads, Rainy night and Focus ambient downloads and Hub pages (CH-ODS-001..002, 230, 240, 244..250, 261, 298). | No Chroma account system. | — | Account system (out of scope by design). |
| CH-AS-02 | Chroma Plus membership and pass | `MISSING` | CH-ODS-001, CH-ODS-002, CH-ODS-016..021, CH-ODS-035, CH-ODS-226..235, CH-ODS-237..240, CH-ODS-243..250, CH-ODS-255, CH-ODS-256, CH-ODS-287 | Plus locks and "Get Plus" on Shaders, Lyrics shaders, Audio presets, Headphones, Fonts, Lock screen styles, weekly recaps, ambient sounds and player gestures (CH-ODS-016..021, 035, 231..235, 237..239, 255, 287). | No paid gating; Spotium features are local. | — | Plus entitlement and catalogue (blocked_authorization). |
| CH-AS-03 | Account management, devices and data rights | `INSUFFICIENT_EVIDENCE` | CH-ODS-002 | Account page only shows signed-out sign-in prompt (CH-ODS-002); no device/data-rights screens captured. | No account management. | — | — |
| CH-AS-04 | Support and donations | `VISUAL_DIFFERENCE` | CH-ODS-003..005 | Licenses page listing Chroma PolyForm Strict License 1.0.0 and third-party licences such as Monocypher and libbs2b (CH-ODS-003..005). | Spotium has its own About/Licenses page (App/About/Licenses.m) and attribution records. | Spotium's own page layout. | Chroma's exact licence list is Chroma-specific and must not be copied. |
| CH-AS-05 | Privacy and usage controls | `PARTIAL_MATCH` | CH-ODS-260, CH-ODS-262, CH-ODS-263 | Privacy & tips page with Reports switches (crash reports, ask what happened, shake to report), Your reports and Tips and nudges ("Hide the Data Saver tip") (CH-ODS-260, 262..263). | Privacy settings (Shared/Privacy) and ad-blocking; no report upload or tips system. | — | Crash/problem reports and Tips & nudges. |

### Discovery and extras

| ID | Feature | Class | Screenshot evidence | Chroma shows | Spotium shows (source) | Visual inaccuracy / gap | Missing |
|---|---|---|---|---|---|---|---|
| CH-DA-02 | Ambient sounds | `MISSING` | CH-ODS-222..235, CH-ODS-237..250 | Ambient sounds: settings (Open Ambient, Switch in the player, Home card, Lower during loud music, Pause for podcasts, Sleep timer fade 10 seconds/1 minute/5 minutes, Sounds); Sounds list (Download all, search, built-in Rain/Rain on glass/Light rain/Thunder/Wind/Brown noise and Plus sounds Cabin/Seaside/Café/Night train/Forest/Flight/Library/Focus etc., Storage used); sound player (Light/Medium/Heavy, Timer/Mix/Spatial, Chroma Plus label); "Sounds not downloaded yet: Sign in required / Download sounds" on Rainy night and Focus; Now Playing sleep timer (CH-ODS-222..235, 237..250). | No Ambient sounds feature. | — | Entire Ambient sounds feature: catalogue, downloads, mix player, settings. |
| CH-DA-03 | Recaps | `MISSING` | CH-ODS-033..035 | All recaps: "2026 so far / 4 minutes", weekly recaps 13-19 Dec 2026 and 6-12 Dec 2026 marked Plus; History row "Play as recap" (CH-ODS-033..035). | No recaps. | — | Recap generation and list. |
| CH-DA-04 | Listening stats | `PARTIAL_MATCH` | CH-ODS-023..038 | Stats: Week/Month/Year/All segments with "This week so far / 3 min / 2 plays - mostly untitled", date range and Today; Top artists/songs/albums; When you listen radar chart ("Nights, most around 10PM", axes 12 AM/6 AM/12 PM/6 PM); current/best streak; History (Play as recap, All recaps, Announce recaps When Spotify opens/Off, Keep listening history, Import Spotify data, Export history, Clear history); Time range editor; top-list footnote "by plays, then by time listened"; All recaps with weekly Plus locks (CH-ODS-023..038; video CH-VR-040). | Phase 8 stats page: "When you listen" 24-hour chart banner, Overview (Today, Mostly, Current streak, Best streak), "This week/month/year/All time" period rows with date ranges, period pages with Listening time/Plays/Mostly and top tracks/artists/albums, plus Record plays, import, export and erase. | Spotium stats use standard SGModPage rows plus a drawn 24-bar chart banner; Chroma uses a period segmented control at the top, a circular "When you listen" plot and a preview card per period. | Time range editor, History/recaps list, "Play as recap" / All recaps (Plus), "Announce recaps", period segmented control and shareable recap cards. |
| CH-DA-06 | Podcasts and audiobooks | `MISSING` | CH-ODS-178..195, CH-ODS-300..302 | Redesigned podcast pages (new toggle) with live preview: Cover Small/Full screen, Controls in Liquid Glass, Play in the page's accent colour; EPISODES: Episodes, About and More Like This tabs, Episode pictures, Description lines 2/3/None, Played episodes Shown/Hidden/Dimmed, Sections All/None; PODCAST PLAYER: Speed and sleep timer (Bottom row / Beside the controls), Chapters on the progress bar, Transcript button; Sections page: Best place to start, Ratings, Host recommendations, More like this, Comments on episodes (CH-ODS-178..195, 300..302). | No redesigned podcast/episode pages. | — | All Chroma podcast page redesign options. |
| CH-DA-07 | AI content marker | `VISUAL_DIFFERENCE` | CH-ODS-264..266 | AI content page: AI badge switch, Include likely AI switch, preview pills "AI" and "Likely AI" with Off/On states (CH-ODS-264..266). | Spotium AI content page with "AI badge (i)" and "Include likely AI" switches; forces the Spotify flags on 9.2.4. | Spotium rows have different subtitles and no preview. | Chroma's preview pills and Off/On demo; runtime effect unverified. |

### Extensions and integrations

| ID | Feature | Class | Screenshot evidence | Chroma shows | Spotium shows (source) | Visual inaccuracy / gap | Missing |
|---|---|---|---|---|---|---|---|
| CH-EI-05 | Problem reports and crash reports | `MISSING` | CH-ODS-260, CH-ODS-261 | Privacy & tips REPORTS: Send crash reports, Ask what happened after a crash, Shake to report a problem, Ask to report a bug after a screenshot or screen recording, Your reports, Share anonymous usage; SPOTIFY TIPS: Tips and nudges; Your reports requires sign-in (CH-ODS-260..261). | No crash/problem report system. | — | Report capture/upload screens and account reports list. |
| CH-EI-06 | In-app updates and What's New | `PARTIAL_MATCH` | CH-ODS-009..015, CH-ODS-022 | Updates page: version timeline 1.1.0 / 1.2.0 / 1.3.0 with "Chroma 1.2.0 Installed - works with Spotify 9.2.4", target-version warnings for other builds, certificate/expiry row, Spotify 9.2.4, Auto Check Updates, Show Betas, Slide to Reinstall, What's New / Release Notes; 1.3.0 sheet and Hub Update available card (CH-ODS-009..015, 022). | Spotium update pages/notices checking the project's own update source, plus Mod Info version details. | Spotium's update UI is its own; no version timeline. | Chroma version timeline/build picker and compatibility card per build. |
| CH-EI-07 | Settings backup, export, import and reset | `VISUAL_DIFFERENCE` | CH-ODS-008 | Backup and reset page: Export to a file / Import from a file / Reset all settings (CH-ODS-008). | Settings export/import file support and Reset all settings in Mod Info (About/Backup.m, ModSettings). | Spotium puts these rows in Mod Info rather than a separate page. | Dedicated Backup and reset page grouping (placement only). |
| CH-EI-08 | Discord account linking | `MISSING` | CH-ODS-015 | Chroma Hub card "Chroma on Discord" ("Share shelves, get help and vote on features") (CH-ODS-015); no linking or account screen is captured. | No Discord integration. | — | Chroma community/Discord linking. |
| CH-EI-11 | Compatibility guards and environment checks | `PARTIAL_MATCH` | CH-ODS-009..014, CH-ODS-022 | Compatibility warnings for builds made for other Spotify versions: "Made for Spotify 9.1.98 - yours is 9.2.4", "Made for Spotify 9.2.8 - yours is 9.2.4", and 1.3.0 release notes requiring 9.2.8 (CH-ODS-010..013, 022). | Spotium environment warnings for unsupported Spotify versions/builds and missing conditions; 9.2.8 is fail-closed in hooks. | Spotium uses its own alert/warning rows. | Per-build target comparison cards (not applicable: Spotium is a single build). |

### Lyrics and singing

| ID | Feature | Class | Screenshot evidence | Chroma shows | Spotium shows (source) | Visual inaccuracy / gap | Missing |
|---|---|---|---|---|---|---|---|
| CH-LS-01 | Word-by-word lyrics and karaoke | `PARTIAL_MATCH` | CH-ODS-088..091, CH-ODS-108..110 | Karaoke preview with enlarged current line and translated lines; Style/Timing/In-the-player options (CH-ODS-088..091, 108..110). | Redesigned karaoke view and lyrics text settings with word timing, delay and romanisation. | Karaoke layout is Spotium's own design. | Chroma 1.3 automatic timing / Sync and Share (not in 1.2.0 captures). |
| CH-LS-02 | Lyrics sources and source picker | `PARTIAL_MATCH` | CH-ODS-290..292 | Lyrics sources page: Show source; "ASKED IN THIS ORDER" list: 1 Spicy Lyrics (Needs a key / Add key), 2 Bini Lyrics (Apple Music timed), 3 Musixmatch (built into Spotify), 4 Unison, 5 NetEase, 6 KuGou (word timing, Chinese app), 7 QQ Music (word timing, Asian app), 8 LrcLib; Spicy Lyrics key dialog (sl_pk_... publishable key, Save / Remove / Cancel) (CH-ODS-290..292). | Lyrics sources page with ordered providers (e.g. Musixmatch, NetEase, LrcLib, Bini, Unison, local/imported) and Show source in redesigned lyrics. | Spotium list has its own row layout, no key-entry step. | Spicy Lyrics source + publishable key field, KuGou and QQ Music sources (Spotium's provider files cover Bini, LrcLib, Musixmatch, NetEase, Unison and local/imported lyrics). |
| CH-LS-03 | Lyrics translation | `PARTIAL_MATCH` | CH-ODS-088..097 | Translations page: translated lines in the preview (original + translation), Translations toggle, Language Any (language list), Largest line Lyrics/Translation/Pronunciation; GENIUS: Translate with Gemini - Plus, API key - Plus, Model - Plus; note on Gemini terms and key kept on the iPhone (CH-ODS-092..097). | Spotium translation modules (LyricsTranslation/CloudTranslation/SavedTranslations) wired into lyrics settings. | Spotium translation UI differs. | Chroma's largest-line control and its Plus translation flow. |
| CH-LS-04 | Pronunciation, romanisation and right-to-left lyrics | `PARTIAL_MATCH` | CH-ODS-088, CH-ODS-098..102, CH-ODS-293, CH-ODS-294 | Pronunciation page: Alphabet Latin/Hangul toggle, "Furigana over kanji", pronunciation preview (CH-ODS-098..102, 293..294). | Romanise.m and lyrics settings for romanised lyrics. | Spotium has switch rows, no pronunciation preview. | Alphabet picker (Latin/Hangul) and Furigana over kanji. |
| CH-LS-05 | Line meanings (Genius) | `PARTIAL_MATCH` | CH-ODS-088, CH-ODS-103..107, CH-ODS-295 | Line meanings: switch, MEANINGS FROM choices From the artist / Artist and editors / Everyone, preview with meaning line and popup "Explanations from Genius. Tap the bubble after a line, or hold the line." (CH-ODS-103..107, 295). | Shared/LyricsMeanings and redesigned MeaningSheet with a line-meaning sheet. | — | Chroma's "MEANINGS FROM" source filter (artist/editors/everyone) is not evidenced in Spotium source review. |
| CH-LS-06 | Lock-screen lyrics | `PARTIAL_MATCH` | CH-ODS-255..259 | Lock screen: Now Playing widget rows Replace artist name with lyrics - Plus, Like and dislike buttons, Star button switches modes, Full screen Animated lock screen; Artwork / Lyrics switch; SOURCES Spotify Canvas x2, Download in Low Data Mode (CH-ODS-255..259). | Current-line lock-screen lyrics row/wiring plus lock screen artwork modules. | Layout depends on Spotify lock screen artwork, not Chroma styles. | Chroma lock screen styles and Plus-gated extras; "Like/dislike/star" rows from prior research are not evidenced in Spotium. |
| CH-LS-07 | Landscape lyrics and player (Turn sideways) | `PARTIAL_MATCH` | CH-ODS-079..087 | Landscape lyric/player mode in homepage clips (video evidence for this feature); device captures only show player preview rows (CH-ODS-079..087). | Redesigned/Player/PlayerLandscape.m landscape controller. | — | Chroma-specific landscape styling/settings. |
| CH-LS-09 | Automatic lyric timing and Sync and Share | `MISSING` | CH-ODS-110 | Chroma 1.2.0 Timing page has only manual Delay and Simulate word timing (CH-ODS-110); automatic timing / Sync and Share is 1.3 only and not captured. | Delay and simulated word timing in Lyrics settings. | — | Automatic timing and Sync and Share (blocked_authorization, 1.3-only). |

### Main interface

| ID | Feature | Class | Screenshot evidence | Chroma shows | Spotium shows (source) | Visual inaccuracy / gap | Missing |
|---|---|---|---|---|---|---|---|
| CH-MI-01 | Redesigned UI (Liquid Glass look) | `VISUAL_DIFFERENCE` | CH-ODS-045..047, CH-ODS-053..055, CH-ODS-273 | Every settings screen uses Chroma's Liquid Glass look with live previews, rounded glass cards and glass controls. | Spotium's own Redesigned and Native looks built from SGModPage/SGPage rows, Spotium banner and Spotium accent. | Deliberate Spotium alternative design (cards, banner, branding, typography); not a Chroma clone. | No Chroma live preview cards or batched restart bar. |
| CH-MI-03 | Chroma Settings (grouped, searchable, live previews) | `PARTIAL_MATCH` | CH-ODS-001, CH-ODS-009, CH-ODS-048, CH-ODS-270 | Grouped settings root with account/Plus card, Updates 1.3.0, Chroma Hub card and grouped settings lists (CH-ODS-001, 009, 048). | Grouped Mod Settings root from SGModPage sections with Spotium banner and rows for AI content, Listening stats, Pixie, etc. | Spotium uses its own section layout and banner by design; no live preview cards. | No settings search, no Account/Hub/Plus cards (blocked account/Hub features). |
| CH-MI-04 | Chroma Hub and Workshop store | `MISSING` | CH-ODS-015..021 | Chroma Hub landing with Update available card; Shaders, Lyrics shaders, Audio presets, Headphones, Fonts and Lock screen styles stores (CH-ODS-015..021). | No Hub or store. | — | Entire Hub, store catalogue and account-backed item lists. |
| CH-MI-05 | Hub, Workshop and settings search/discovery | `MISSING` | CH-ODS-016..021, CH-ODS-270 | Flags page has "Search 2256 flags" (CH-ODS-270); Hub stores have search fields (CH-ODS-016..021). No settings-root search screenshot. | All flags page with search; app icon picker with search. | — | Settings-wide search (and Hub search, blocked with Hub). |
| CH-MI-06 | Tab bar and mini player | `PARTIAL_MATCH` | CH-ODS-061..073, CH-ODS-075..077, CH-ODS-285, CH-ODS-286 | Tab bar settings with live preview: Icons and names / Icons only, Fade under the tab bar, Apple-style icons; MINI PLAYER rows (Chroma's own tab bar, Artist All/Main artist, Artist under the title, Square cover, Controls Play and next / Play only / Previous, play and next / Play and like); TABS list with drag handles (CH-ODS-061..072, 285..286; video CH-VR-042). | Tab bar editor under both looks: live preview, order, hide labels, extra tabs, add-tab rows. | Spotium uses its own tab bar design under each look; no glass preview card. | Chroma mini-player rows (own tab bar, artist options, square cover, controls, fade under tab bar, Apple-style icons) are not ported. |
| CH-MI-07 | Add a tab and tab icons | `PARTIAL_MATCH` | CH-ODS-061..077 | Add a Tab with Name, "Link Choose" and icon source Spotify / SF Symbols plus icon search grid; Choose a Link lists SPOTIFY'S PAGES (Home, Search, Your Library, Liked Songs, Playlists, Albums, Artists, Podcasts, Audiobooks, Downloads, Your Episodes, Browse, Made For You, Concerts, Settings) (CH-ODS-073..075). | Add a Tab presets plus custom Any-link rows with name, URI and icon field; no icon grid or link picker. | Spotium uses text-field rows, not Chroma's picker pages. | Icon picker grid (SF Symbols/Spotify art) and a link browser. |
| CH-MI-08 | Home redesign and settings | `PARTIAL_MATCH` | CH-ODS-196..207, CH-ODS-303 | Home redesign settings with live preview: Top picks, Colour behind Top picks; SHOW ON HOME: Shortcuts, DJ, Song suggestions, Video and playlist previews, Podcasts and audiobooks ("Also takes them off Search"), Hide Friday shelves ("Hides shelves with Friday in their English heading"); previews of top-pick tiles, DJ, Episodes for you, Songs you might like, Your playlists (CH-ODS-196..207, 303). | Redesigned Home with its own cards/headers (Redesigned/Home) and native-look Home options. | Spotium Home layout is its own design, not Chroma's. | Chroma-style Home settings page, Colour behind Top picks, Shortcuts/DJ shelf toggles. |
| CH-MI-09 | Search redesign and settings | `PARTIAL_MATCH` | CH-ODS-208..219, CH-ODS-304, CH-ODS-305 | Search settings with live preview: RESULTS Redesigned search results, Suggestions (Chips / Rows / Off), Top result card (Big / Compact), Completion in the search field, Add button on rows, Recent searches (Shown / Hidden); SHOW IN SEARCH Short video carousels, Podcasts and audiobooks; category tabs Music / Podcasts / Audiobooks / Live Events (CH-ODS-208..219, 304..305). | Redesigned Search cards/sections and a search header (Redesigned/Search). | Spotium search layout is its own design. | Search settings page with those option rows. |
| CH-MI-10 | Library redesign and settings | `PARTIAL_MATCH` | CH-ODS-220, CH-ODS-221 | Library settings with preview: Your Library grid, Liked Songs, filter chips Playlists/Podcasts/Albums/Artists (CH-ODS-220..221). | Redesigned Library header/rows/search (Redesigned/Library). | Spotium uses its own Library layout. | Library settings page and filter-chip options. |
| CH-MI-11 | Playlist pages | `PARTIAL_MATCH` | CH-ODS-163..177, CH-ODS-299 | Playlist settings with live preview: TOP OF THE PAGE Cover Small/Full screen, Header Classic / Round Play / Play on the right; Controls in Liquid Glass; Play in the page's accent colour; Creator and length; Creator picture; Description; SHOW ON THE PAGE Add, Edit, Sort and Mix buttons, Recommended songs (CH-ODS-163..177, 299). | Redesigned Playlist header/rows/menu (Redesigned/Playlist). | Spotium playlist layout is an intentional alternative. | Playlist settings page and preview. |
| CH-MI-12 | Album pages | `PARTIAL_MATCH` | CH-ODS-111..143, CH-ODS-296, CH-ODS-297 | Album settings with live preview: Cover Small/Full screen/With CD; Header Classic / Round Play / Play on the right; Controls in Liquid Glass; Play in the page's accent colour; Artist picture; Title as logo; Logo sources; My logo uploads; Animated cover; Animated covers everywhere; Download in Low Data Mode; Track numbers; Album artist on every track; Play count; Album notes; Under tracks (Off/Under tracks/In menu) with More by the artist, Related music videos, Concerts, Merch, You might also like; CD print page (From cover/Silver/Album colour/Hide the CD, Animated cover on the CD, Slide out on open, Shine follows tilt) (CH-ODS-111..143, 296..297). | Redesigned Album header/rows/sections (Redesigned/Album). | Spotium album layout is its own design. | Album settings page, CD print/animated cover options, logo sources, Under the tracks toggles. |
| CH-MI-13 | Artist pages | `PARTIAL_MATCH` | CH-ODS-144..162 | Artist settings with live preview: Header Classic/Portrait; Controls in Liquid Glass; Play in the page's accent colour; Name as logo; Logo sources (Apple Music, Wikimedia Commons, Fanart.tv, Community); My logo uploads; Apple Music photo; Animated photo; Artist pick on top; header layout cards (Card, Under the name, Card with covers, Beside Popular, Liked Songs placements); SHOW ON THE PAGE Concerts and merch tabs, Music videos, Artist pick, Release countdown, About (CH-ODS-144..162). | Redesigned Artist header/follow/sections (Redesigned/Artist). | Own layout by design. | Artist settings page, logo effects/sources, section toggles. |
| CH-MI-14 | Liked Songs blue look | `INSUFFICIENT_EVIDENCE` | CH-ODS-220, CH-ODS-221 | Liked Songs is visible inside the Library preview (CH-ODS-220..221); the special blue look from Chroma 1.3 is not shown. | Spotium shows Liked Songs through Spotify's standard Library page; no blue look. | — | — |
| CH-MI-19 | App language | `MISSING` | CH-ODS-078 | App language page: Automatic, "Spotify's language: English", and a language list (CH-ODS-078). | No app-language page; Spotium strings are English. | — | App language page and localisation set. |
| CH-MI-20 | Welcome tour and first-run experience | `PARTIAL_MATCH` | CH-ODS-007 | "Welcome to Chroma", "Hold Home to open settings.", "Start listening" (CH-ODS-007). | Spotium onboarding (SGLookCard) and its own welcome/tour flow. | Different branding and content by design. | Chroma copy/gesture hint; Spotium uses its own branded onboarding (intentional). |
| CH-MI-21 | Page transitions and interface polish | `UNVERIFIED` | CH-ODS-041, CH-ODS-042, CH-ODS-079..087, CH-ODS-111..113, CH-ODS-120..126, CH-ODS-130..135, CH-ODS-144..147, CH-ODS-153..174, CH-ODS-178..190, CH-ODS-193..219, CH-ODS-262, CH-ODS-263, CH-ODS-288, CH-ODS-289, CH-ODS-301..305 | Static captures cannot show transitions; Chroma batching restart bar is visible (CH-ODS-041..042, 262..263). | Spotium has its own page transitions and live settings updates. | — | — |

### Playback and audio

| ID | Feature | Class | Screenshot evidence | Chroma shows | Spotium shows (source) | Visual inaccuracy / gap | Missing |
|---|---|---|---|---|---|---|---|
| CH-MP-03 | Audio presets and preset library | `PARTIAL_MATCH` | CH-ODS-018 | Audio presets store page is Plus-locked (CH-ODS-018); homepage clip shows Browse/My presets and Chroma presets (video evidence). | Local audio presets page from adapted Vitrine files. | — | Store catalogue and account-backed presets. |
| CH-MP-04 | AutoEq headphone corrections | `PARTIAL_MATCH` | CH-ODS-019 | Headphones store page is Plus-locked with "What you set up here is kept for when Plus is on" (CH-ODS-019). | AutoEq module and library/outputs pages. | — | Chroma headphone list/Plus store. |
| CH-MP-11 | Stage and spatial voice | `INSUFFICIENT_EVIDENCE` | CH-ODS-241, CH-ODS-242 | No Stage/spatial voice page in this archive; ambient players show a Spatial control (CH-ODS-241..242) mapped under CH-DA-02. | No Stage/spatial voice; sleep timer and player exist. | — | — |
| CH-MP-12 | Local files and Your Files | `PARTIAL_MATCH` | CH-ODS-268 | Labs option "Local files from the Files app" alongside sleep-timer-style options (CH-ODS-268, medium confidence). | Shared/LocalFiles module (local file support/pages). | — | No evidence of missing local-file parity in this archive. |
| CH-MP-13 | Sleep timer | `PARTIAL_MATCH` | CH-ODS-222..225, CH-ODS-230..235, CH-ODS-237..239, CH-ODS-241, CH-ODS-242 | Ambient Now Playing menu with Spatial, Sleep Timer and Sounds; Sleep Timer options Off / 15 minutes / 30 minutes / 1 hour; Ambient sound players with Timer/Mix/Spatial controls; Ambient settings Sleep timer fade 10 seconds / 1 minute / 5 minutes (CH-ODS-222..225, 230..235, 237..239, 241..242). | Spotium sleep timer (SleepTimer/SpotifySleepTimer) with player menu options. | — | Ambient-sound sleep integration and fade-out options; podcast-player timer placement. |
| CH-MP-14 | Vibrations and Music Haptics | `PARTIAL_MATCH` | CH-ODS-251..254, CH-ODS-306, CH-ODS-307 | Vibrations: tap-to-feel preview, BUTTONS Button taps + Strength; MUSIC Music Haptics + Strength + Follows + "In the background" ("Keeps vibrating outside Spotify", "iOS Music Haptics") (CH-ODS-251..254, 306..307; homepage clip CH-VR-044). | Vibrations sections: "Button taps" (renamed in Phase 8 from "Controls"), Strength; Music Haptics with Strength and Follows (Everything/Beat/Bass). | Spotium uses standard switch/choice rows, no pulsing tap-to-feel card. | "In the background" Music Haptics option and the tap-to-feel preview card. Chroma offers the switch; whether background haptics work on a device is not demonstrated by a screenshot. |

## 5. Features without screenshot evidence

These features have no `CH-ODS` screenshot in the archive. They are not marked missing or matching from
absence; official website videos and source records may still cover them.

| ID | Feature | Class | Video evidence | Priority | Evidence note |
|---|---|---|---|---|---|
| CH-AC-03 | AMOLED and true black | `INSUFFICIENT_EVIDENCE` | — | `verify_existing` | no visual evidence; source record only |
| CH-AC-09 | Your own covers, clips and sharing | `INSUFFICIENT_EVIDENCE` | — | `blocked` | no visual evidence; source record only |
| CH-AC-11 | Looks | `INSUFFICIENT_EVIDENCE` | — | `blocked` | no visual evidence; source record only |
| CH-AC-16 | Shader authoring and on-device debugging | `INSUFFICIENT_EVIDENCE` | — | `blocked` | no visual evidence; source record only |
| CH-DA-01 | Music Recognition (Shazam) | `INSUFFICIENT_EVIDENCE` | — | `blocked` | no visual evidence; source record only |
| CH-DA-05 | Playlist games | `INSUFFICIENT_EVIDENCE` | — | `blocked` | no visual evidence; source record only |
| CH-EI-01 | Open in Chroma Safari web extension | `INSUFFICIENT_EVIDENCE` | — | `verify_existing` | no visual evidence; source record only |
| CH-EI-02 | Live Activity | `INSUFFICIENT_EVIDENCE` | CH-VID-021 | `verify_existing` | official website video only |
| CH-EI-03 | Siri, Shortcuts, Action Button and Control Center | `INSUFFICIENT_EVIDENCE` | — | `verify_existing` | no visual evidence; source record only |
| CH-EI-04 | Web Player (Chroma Live) | `INSUFFICIENT_EVIDENCE` | — | `verify_existing` | no visual evidence; source record only |
| CH-EI-09 | Hardware keyboard shortcuts | `INSUFFICIENT_EVIDENCE` | — | `verify_existing` | no visual evidence; source record only |
| CH-EI-10 | AirPods gestures and head gestures | `INSUFFICIENT_EVIDENCE` | — | `verify_existing` | no visual evidence; source record only |
| CH-LS-08 | Imported lyrics | `INSUFFICIENT_EVIDENCE` | — | `next_small` | no visual evidence; source record only |
| CH-LS-10 | Rhyme highlighting | `INSUFFICIENT_EVIDENCE` | — | `blocked` | no visual evidence; source record only |
| CH-MI-02 | Native look with Chroma extras | `INSUFFICIENT_EVIDENCE` | CH-VID-001 | `verify_existing` | official website video only |
| CH-MI-15 | Queue, Up Next and devices button | `INSUFFICIENT_EVIDENCE` | — | `needs_evidence` | no visual evidence; source record only |
| CH-MI-16 | Profile page | `INSUFFICIENT_EVIDENCE` | — | `later_ui` | no visual evidence; source record only |
| CH-MI-17 | iPad layout | `INSUFFICIENT_EVIDENCE` | — | `needs_evidence` | no visual evidence; source record only |
| CH-MI-18 | iPhone Duo compatibility | `INSUFFICIENT_EVIDENCE` | — | `needs_evidence` | no visual evidence; source record only |
| CH-MP-01 | Audio effects engine and controls | `UNVERIFIED` | CH-VID-010, CH-VID-011, CH-VID-023 | `verify_existing` | official website video only |
| CH-MP-02 | Audio effect files (DDC, impulse responses, scripts) | `MISSING` | CH-VID-010 | `blocked` | official website video only |
| CH-MP-05 | Speed, pitch and reverb | `UNVERIFIED` | — | `verify_existing` | no visual evidence; source record only |
| CH-MP-06 | Per-song and per-output settings | `INSUFFICIENT_EVIDENCE` | CH-VID-004, CH-VID-010 | `verify_existing` | official website video only |
| CH-MP-07 | Volume and output controls | `INSUFFICIENT_EVIDENCE` | CH-VID-010 | `needs_evidence` | official website video only |
| CH-MP-08 | AutoMix | `MISSING` | — | `blocked` | no visual evidence; source record only |
| CH-MP-09 | Sing | `INSUFFICIENT_EVIDENCE` | CH-VID-027 | `blocked` | official website video only |
| CH-MP-10 | Stem mixer | `INSUFFICIENT_EVIDENCE` | — | `blocked` | no visual evidence; source record only |

## 6. Deliberate Spotium design differences

Spotium does not clone Chroma's layout, branding or shader stack. These features are recorded as
differences on purpose, not as defects:

- **CH-AC-06 Alternate app icons** (`VISUAL_DIFFERENCE`): Chroma shows Alternate app icon picker with Chroma/Disco/Glass/Liquid/Music/Sunset/Paper families (CH-ODS-048..052). Spotium shows Spotium app icon picker with search and 73 Spotium-branded icons.
- **CH-AS-04 Support and donations** (`VISUAL_DIFFERENCE`): Chroma shows Licenses page listing Chroma PolyForm Strict License 1.0.0 and third-party licences such as Monocypher and libbs2b (CH-ODS-003..005). Spotium shows Spotium has its own About/Licenses page (App/About/Licenses.m) and attribution records.
- **CH-MI-01 Redesigned UI (Liquid Glass look)** (`VISUAL_DIFFERENCE`): Chroma shows Every settings screen uses Chroma's Liquid Glass look with live previews, rounded glass cards and glass controls. Spotium shows Spotium's own Redesigned and Native looks built from SGModPage/SGPage rows, Spotium banner and Spotium accent.

`VISUAL_DIFFERENCE` features keep the same function with a different presentation:

- **CH-AC-06 Alternate app icons** — Deliberate branding difference. Evidence: CH-ODS-048..052; video CH-VID-002; source CH-SRC-019.
- **CH-AS-04 Support and donations** — Spotium's own page layout. Evidence: CH-ODS-003..005.
- **CH-DA-07 AI content marker** — Spotium rows have different subtitles and no preview. Evidence: CH-ODS-264..266; source CH-SRC-007, CH-SRC-015.
- **CH-EI-07 Settings backup, export, import and reset** — Spotium puts these rows in Mod Info rather than a separate page. Evidence: CH-ODS-008; source CH-SRC-017, CH-SRC-021.
- **CH-MI-01 Redesigned UI (Liquid Glass look)** — Deliberate Spotium alternative design (cards, banner, branding, typography); not a Chroma clone. Evidence: CH-ODS-045..047, CH-ODS-053..055, CH-ODS-273; video CH-VID-001, CH-VID-012.

## 7. Unclassified and out-of-map screenshots

- `CH-ODS-236` is a glass Now Playing display (ambient/Focus active; "Can't Help Falling" by Gustixa)
  and is **not** a Chroma settings screen. It stays outside the feature map as `other_reference` in
  category `unclassified`.
- `CH-ODS-006`, `CH-ODS-267` and `CH-ODS-269` were reviewed with no confident feature ID; they retain
  their observations in the mapping and add no feature claim.
- Every other screenshot has a reviewed feature mapping; all 307 entries carry a SHA-256 recorded at
  intake. The validator re-hashes the archive and confirms that no original changed.

## 8. Visual gaps worth doing next

Ordered by user-visible value and safe local scope (details in `outputs/phase8-chroma-functional-comparison.md`):

1. **Device-verify the Phase 8 stats page and Vibrations rename** on Spotify 9.2.4 (`CH-DA-04`, `CH-MP-14`).
2. **Settings backup/export/import presentation** (`CH-EI-07`, `VISUAL_DIFFERENCE`, `next_small`).
3. **Settings organization and search/discovery** (`CH-MI-03`, `CH-MI-05`, `next_small`): Spotium has
   grouped pages but no live preview cards or search.
4. **Tab bar, mini player and add-tab UI** (`CH-MI-06`, `CH-MI-07`, `next_small`): 18 screenshots show
   Chroma's tab customization; Spotium has a partial implementation.
5. **Lyrics presentation settings** (`CH-AC-13`, `CH-LS-06`, `next_small`): looks/text styles and
   lock-screen styles.
6. **Player background and cover presentation** (`CH-AC-07`, `later_ui`): 12 screenshots and 8 clips show
   options Spotium only partly offers; larger UI work on 9.2.4.
7. **Colour backgrounds/themes** (`CH-AC-01`, `later_ui`): confirmed in 1.2.0, needs artwork colour
   extraction and rendering work.

## 9. Reproduction and tooling

- `scripts/chroma-evidence-intake.py` scans the archive read-only, assigns IDs, records hashes, metadata,
  duplicates, generates contact sheets, video strips and the CSV/JSON/MD indexes. `--self-test` passes.
- `scripts/chroma-video-frames.swift` extracts the official-clip frames read-only with AVFoundation:
  sequential `AVAssetReader` decode, adaptive sampling (coarse grid plus 0.2 s steps around detected
  state changes and clip ends), per-clip retries and a manifest in `outputs/chroma-video-frames/manifest.json`.
- `scripts/validate-chroma-evidence.py` re-checks archive hashes, unique IDs, mapping validity, evidence
  classes, video dimensions/frame files, the Phase 8 disposition against the index and every evidence
  citation in the Phase 8 narrative fields.
- `harness/phase8/test.sh` runs both checks plus the documentation validator, matrix freshness, branding
  audit, the stats host test and static source checks.
- Originals in `~/Desktop/Chroma ODS` were never modified, renamed, compressed, deleted or reorganised.
  All generated images live under `outputs/chroma-contact-sheets/` and `outputs/chroma-video-frames/`.
