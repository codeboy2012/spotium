# Chroma 1.3.0 — Desktop UI Visual Evidence Analysis and Reconciliation

**Date:** 21 December 2026  
**Scope:** Phase 3 visual evidence intake for Chroma 1.3.0 (compiled reference C13, main dylib 1.3.0-beta.4, Spotify 9.2.8; public baseline 1.2.0 / Spotify 9.2.4).  
**Nature:** Research and documentation only. The Desktop folder was inspected read-only. No application source, binary, IPA, kit, Signing configuration, validation gate or Git history was changed; no real-device screenshots were fabricated; `docs/detailed/research-and-evidence/chroma/screenshots/` remains empty.  
**Machine-readable companions:** `outputs/chroma-evidence-register.json` (24 sources, 44 visual references, per-feature visual index), `outputs/chroma-screen-hierarchy.json` (80 screens), `outputs/chroma-feature-inventory.json` (85 features), `outputs/chroma-screenshot-index.md` (56 rows, evidence status annotated).  
**Separate evidence classes used throughout:**

| Class | Meaning | Can it upgrade a feature to `OBSERVED`? |
|---|---|---|
| Official visual evidence | 31 MP4 clips byte-identical (SHA-256) to live `https://chroma.pw/media/home/rest/*` official demo media | Yes, to `OBSERVED` (official homepage demonstration). Still not a real-device screenshot or runtime test. |
| Local reference artifact | 13 WebP device-framed stills (11 unique) with no origin metadata; also 5 IPA files and 1 kit ZIP not used as visual evidence | No. Recorded as visual reference only; provenance unconfirmed. |
| Inferred from static evidence | Navigation paths, runtime behaviour, Plus gating, audio results, hidden state | No. |
| Runtime / real-device verified | Device interaction, audio output, network/server behaviour, real 1.3.0 screenshots | None exists in this intake (0 / 56 screenshot rows). |

## 1. Source discovery

- **Actual Desktop inspection:** only one Chroma-related folder exists on the Desktop; the other folder (`Apple Music UI (iOS 27.0.1)`) is not Chroma and was excluded.
- **Exact folder path:** `~/Desktop/PwEevee UI's`
- **Folder name:** `PwEevee UI's`
- **Files:** 51 (recursive; no subdirectories)
- **Subdirectories:** 0
- **Total size:** 980,285,926 bytes (934.87 MiB)
- **File-type breakdown:** 31 `.mp4`, 13 `.webp`, 5 `.ipa`, 1 `.zip`, 1 `.DS_Store`
- **Relevant visual references:** 44 files = 31 official homepage clips + 13 device-framed stills (11 unique stills after two exact duplicates)
- **Exact duplicates:** 2 files (`album-1.webp` = `album.webp`, SHA-256 `88e87295…`; `sing-1.webp` = `sing.webp`) — linked to originals (CH-VR-002 → CH-VR-003, CH-VR-033 → CH-VR-034) and not counted as independent evidence
- **Inaccessible / unsupported / corrupted files:** none failed to open. One frame seek in `lock-screen-chroma.mp4` failed at ~6.23 s (AVFoundation `-11821 Cannot Decode`); 8 of 9 sampled frames decoded and the clip was analysed from those. No other decode failures in the other 30 clips (all 9 sampled frames decoded each).
- **Non-visual artifacts also present:** 5 IPA files and 1 ZIP archive. They were fingerprinted and inspected lightly (metadata/zip listing) but were not executed, installed, modified or used as a source of visual claims. See §2.3.

## 2. Inventory, provenance and classification

### 2.1 Visual references

| Group | Files | Unique | Format / dimensions | Provenance result |
|---|---:|---:|---|---|
| Official homepage clips | 31 | 31 | MP4, 720×1566, 30 fps, no audio, total duration ≈243.9 s | Every file's SHA-256 equals the live file at its `https://chroma.pw/media/home/rest/<name>` URL (verified 2026-12-21). Spotlight `WhereFroms` records chroma.pw as origin with download date 2026-12-18 for these clips. |
| Device-framed stills | 13 | 11 | WebP, 600×1227 | No origin metadata (`kMDItemWhereFroms` empty for all 13); none is byte-identical to the 38 current remote WebP posters (0/38 SHA-256 matches). Provenance unconfirmed (U-25). |
| **Total visual files** | **44** | **42** | | 44 stable IDs `CH-VR-001..044`; 2 duplicates carry `evidence_status: DUPLICATE`. |

All 44 files were opened visually: all 31 clips were sampled at 9 frames (0.0–100% of duration), contact sheets were generated for overview and individual full-resolution frames were inspected for dense settings pages (appearance/accent/font/app-icons/effects/presets/EQ/AutoEq/languages/tabs/vibrations/spatial-voice/glass/stats/landscape/lock screen). OCR was used only as a supplement and never as the sole basis for a finding. The 13 WebP stills were opened and inspected at full resolution.

### 2.2 Conclusions about what the folder is

The folder is a mixed local reference collection, not an official design kit:

1. Its 31 MP4 files are current official chroma.pw homepage media (byte-identical copies of the publicly served files); they are the strongest visual evidence in the folder and are usable as official demonstration evidence with the version caveat that the homepage says built/tested on Spotify 9.2.4 while the demo build is not stated.
2. Its 13 WebP stills look like device-framed captures/mockups (600×1227) and show UI not present in the official clips (e.g. `album.webp`, `player.webp`, `sing.webp`, `translate.webp`, `speed-pitch.webp`), but their origin and build are unconfirmed and none matches current official posters. They are recorded as local reference artifacts with Medium confidence and never upgrade feature status.
3. The 5 IPA files and kit are build artifacts, not visual evidence. They do not resolve version authorization (U-04, U-26).

### 2.3 Non-visual artifacts (fingerprinted read-only)

| File | Size (bytes) | SHA-256 | Notes |
|---|---:|---|---|
| `chroma-1.3.0.ipa` | 174,006,779 | `84ddd8664da1c2a9455c19be20e3da9db9a6366f8ec746633ec97a3c462c83dc` | Byte-identical to `chroma-1.3.0-no-duo.ipa`; Spotify 9.2.8; main dylib 19,059,088 B. Differs from workspace C13 reference (`23b7fa30…`, same size). |
| `chroma-1.3.0-no-duo.ipa` | 174,006,779 | `84ddd866…` (same as above) | Exact duplicate of `chroma-1.3.0.ipa`. |
| `chroma-1.3.0-only-duo.ipa` | 174,006,779 | `e2590cd822701d5a33f150fd90e2344e860853fa17b168b03d0d7e729bce0e4c` | Spotify 9.2.8 variant. |
| `chroma-1.3.0-pweevee.ipa` | 169,101,738 | `8c69b6bb57ccbe8acfd1e1ed12c539309500c2bb0d50e9c2c37d84757f4be396` | Spotify 9.2.8; main dylib 18,967,008 B. |
| `9tmvx3.ipa` | 138,223,149 | `6928cdfdad92a400534ee2ce91d0b8263a9fd405e9fac626867bca9502d2bcb7` | Spotify 9.1.90; `spotifyglass.dylib` 4,053,696 B; from catbox; not a 1.3.0 build. |
| `spoti.pw-1.2.0-kit.zip` | 118,084,424 | `b40cc2d6f1c08e2e8e74e65c714f29960c9fe5630f890c47ba4cb477d28932fe` | Byte-identical to workspace `out/spoti.pw-1.2.0-kit.zip`; still 1.2.0, not 1.3.0. |
| `.DS_Store` | 10,244 | `e94ec214…` | Finder metadata only. |

These files were not modified. Which Desktop IPA (if any) is the canonical 1.3.0 reference is unresolved (U-26); no conclusions about app behaviour were drawn from them.

### 2.4 Stable visual reference map (`CH-VR-001..044`)

IDs are alphabetical by filename. Duplicate entries point to their original. `CH-VR` IDs are stored in `outputs/chroma-evidence-register.json` under `visual_references`; the full observation text, interactions and limits are there.

| ID | File | Class | Dimensions / media | Status | Screens | Screenshot rows | Observed content (summary) |
|---|---|---|---|---|---|---|---|
| CH-VR-001 | `accent.mp4` | official clip | 720×1566, 9.6 s, 30.0 fps, no audio | EVIDENCE_FOUND | CH-SCR-029, CH-SCR-006 | CH-SS-049, CH-SS-043 | Appearance page: preview card; Chroma / Spotify-like look cards; ACCENT COLOUR six swatches (blue, pink, orange, red, green, rainbow +); Automatic accent colour toggle (off); TOP EDGE Blur/Solid/Off preview; restart banner. Accent changes preview and Restart button. |
| CH-VR-002 | `album-1.webp` | device-framed still | 600×1227 | DUPLICATE → CH-VR-003 | — | — | Exact duplicate (same SHA-256) of album.webp (CH-VR-003); counted once. |
| CH-VR-003 | `album.webp` | device-framed still | 600×1227 | EVIDENCE_FOUND | CH-SCR-011, CH-SCR-006 | CH-SS-037, CH-SS-010 | Album page (NF, FEAR): full-color header with cover/title, EP · 14. 11. 2025; Play pill; shuffle and check circles; track rows with playing/check markers; mini player (Rave Revolue / Smack One); glass tab bar; '6 songs · 21 min'. |
| CH-VR-004 | `app-icons.mp4` | official clip | 720×1566, 5.734 s, 30.0 fps, no audio | EVIDENCE_FOUND | CH-SCR-029, CH-SCR-034, CH-SCR-006 | CH-SS-038, CH-SS-049 | Appearance page inline APP ICON row (Spotify, Chroma, Glass, Green, Paper; All icons 35) and App icon page: Spotify, Chroma (Chroma Flat, Chroma Dark, Chroma Cobalt, Chroma Mono, Chroma Rings, Chroma Palms, Chroma Palms Flat), Glass (Glass, White, Blue, Pink, Purple). |
| CH-VR-005 | `artist-chroma.mp4` | official clip | 720×1566, 6.767 s, 30.0 fps, no audio | EVIDENCE_FOUND | CH-SCR-012 | CH-SS-037 | 'Compare / Artist' clip: Post Malone artist page with custom POST MALONE logo over header photos; 60.8M monthly listeners; You liked (2 songs · Post Malone); Popular list with plays (Sunflower, Circles, I Had Some Help, rockstar, Fortnight, Congratulations); Show more. |
| CH-VR-006 | `audio-effects.webp` | device-framed still | 600×1227 | EVIDENCE_FOUND | CH-SCR-041, CH-SCR-042 | CH-SS-012 | Audio effects page (device-framed still): Effects off; Presets Custom; Headphones AutoEq; Output control (Post gain 0 dB, Limiter threshold -0.3 dB, Limiter release 100 ms); Multiband compander, Bass boost, Equalizer, Graphic EQ cards. |
| CH-VR-007 | `autoeq.mp4` | official clip | 720×1566, 10.934 s, 30.0 fps, no audio | EVIDENCE_FOUND | CH-SCR-044, CH-SCR-041, CH-SCR-006 | CH-SS-014, CH-SS-012 | Headphones page: search field, None option, scrollable headphone list with type and measurement credit; search 'AirPods Pro 2' reveals Apple AirPods Pro 2 variants (51dB, 56dB, 60dB, 65dB, 69dB, 73dB, 77dB, 81dB, 84dB, 88dB, 91dB + ANC); select 51dB + ANC, returns to Audio effects showing chosen headphone. |
| CH-VR-008 | `billie-eilish.mp4` | official clip | 600×1304, 6.2 s, 30.0 fps, no audio | EVIDENCE_FOUND | CH-SCR-012 | CH-SS-037 | Artist page: BILLIEEILISH logo over full-bleed photo; 78.2M monthly listeners; You liked (1 song); Popular list (BIRDS OF A FEATHER, WILDFLOWER, lovely, ocean eyes, CHIHIRO, Happier Than Ever); Show more; Popular Releases. |
| CH-VR-009 | `cd.mp4` | official clip | 720×1566, 10.766 s, 30.0 fps, no audio | EVIDENCE_FOUND | CH-SCR-011 | CH-SS-037 | Graduation album page with CD cover animation: disc slides out of/into jewel case, spins, and shows reflective/back printing; Play/Pause pill, shuffle, add; tracks (Good Morning playing, Champion, Stronger); mini player. |
| CH-VR-010 | `cover-chroma.mp4` | official clip | 720×1566, 6.033 s, 30.0 fps, no audio | EVIDENCE_FOUND | CH-SCR-011 | CH-SS-037 | 'Compare / Cover' clip: Graduation album page with animated bear cover in the header, scroll/collapse behavior, Play pill, tracks and mini player. |
| CH-VR-011 | `doja-cat.mp4` | official clip | 600×1304, 6.8 s, 30.0 fps, no audio | EVIDENCE_FOUND | CH-SCR-012 | CH-SS-037 | Artist page: script 'Doja Cat' logo over cycling full-bleed photos; 55.9M monthly listeners; Popular list (Woman, Streets, Kiss Me More, Agora Hills, Paint The Town Red, Freak); Popular Releases (Single · 2026). |
| CH-VR-012 | `dua-lipa.mp4` | official clip | 600×1304, 6.2 s, 30.0 fps, no audio | EVIDENCE_FOUND | CH-SCR-012 | CH-SS-037 | Artist page: white 'dua lipa' wordmark over photos that change/crossfade; 69.1M monthly listeners; Popular list (Training Season, Cold Heart, Don't Start Now, Levitating, One Kiss); Popular Releases. |
| CH-VR-013 | `effects.mp4` | official clip | 720×1566, 13.567 s, 30.0 fps, no audio | EVIDENCE_FOUND | CH-SCR-041, CH-SCR-042 | CH-SS-012 | Audio effects page scrolled: Effects switch off; Presets Custom; Headphones Apple AirPods 3; Preset per output Off; Output control (Post gain -4 dB, Limiter threshold -1 dB, Limiter release 100 ms); cards Multiband compander, Bass boost, Equalizer, Graphic EQ (Response 127 points), Convolver (Impulse response, Optimization Original/Trimmed/Minimum phase, VIPER DDC 'Chroma Through The Wall.vdc', Liveprog), Reverb, Crossfeed. |
| CH-VR-014 | `eq.mp4` | official clip | 720×1566, 9.267 s, 30.0 fps, no audio | EVIDENCE_FOUND | CH-SCR-041 | CH-SS-012 | Equalizer card: Custom / Reset; 15-band curve (25 Hz–16 kHz), +12/-12 dB scale, draggable points showing -0.1 dB / -3.1 dB tooltip; presets Flat, Bass, Loudness, Treble, Vocal; other effect cards below. |
| CH-VR-015 | `font.mp4` | official clip | 720×1566, 9.867 s, 30.0 fps, no audio | EVIDENCE_FOUND | CH-SCR-029, CH-SCR-035, CH-SCR-006 | CH-SS-047, CH-SS-049 | Appearance page scrolled: preview card (Starboy); FONT section cards San Francisco, New York, SF Mono, SF Rounded (rendered 'Aa'), More fonts; LIQUID GLASS section Glass (Regular/None), Tint (Regular/None), Glass reacts to touch; restart banner '1 change needs a restart'. |
| CH-VR-016 | `font.webp` | device-framed still | 600×1227 | EVIDENCE_FOUND | CH-SCR-016, CH-SCR-019 | CH-SS-010, CH-SS-020, CH-SS-047 | Player/lyrics screen (Liked Songs queue): serif lyric line 'And I feel so helpless here', blurred context lines, translate and wand buttons, progress 2:16 / -1:26, transport and bottom row; illustrates app-wide font in lyrics. |
| CH-VR-017 | `glass.mp4` | official clip | 720×1566, 7.6 s, 30.0 fps, no audio | EVIDENCE_FOUND | CH-SCR-004, CH-SCR-006 | CH-SS-035 | Search tab: large 'Search' title, profile avatar, field 'What do you want to listen to?', two-column category grid (Music, Live Events, Fitness, Made For You, Upcoming Releases, New Releases, Happy Holidays, Hip-Hop, Pop, Rock, Dance/Electronic, Charts, Educational, Documentary), scrolling; glass mini player and tab bar. |
| CH-VR-018 | `hit-me-hard-and-soft.mp4` | official clip | 720×1566, 5.434 s, 30.0 fps, no audio | EVIDENCE_FOUND | CH-SCR-011 | CH-SS-037 | Album page (Billie Eilish, HIT ME HARD AND SOFT): full-bleed underwater cover and stylized album logo; Play/Pause pill, shuffle, add; track list (SKINNY playing, LUNCH, CHIHIRO, BIRDS OF A FEATHER, WILDFLOWER, THE GREATEST, L'AMOUR DE MA VIE, THE DINER, BITTERSUITE); scroll. |
| CH-VR-019 | `hozier.mp4` | official clip | 600×1304, 5.834 s, 30.0 fps, no audio | EVIDENCE_FOUND | CH-SCR-012 | CH-SS-037 | Artist page: HOZIER logo over cycling header photos (mouth/daisy photo, blurred bright image); 40.1M monthly listeners; Popular list (Take Me To Church, Too Sweet, Northern Attitude, Work Song, Do I Wanna Know?, Would That I); Show more. |
| CH-VR-020 | `lana-del-rey.mp4` | official clip | 600×1304, 6.834 s, 30.0 fps, no audio | EVIDENCE_FOUND | CH-SCR-012 | CH-SS-037 | Artist page: gold script Lana Del Rey logo over black-and-white photo header that changes between portraits; 75.1M monthly listeners; Popular list (Young And Beautiful, Lies, Cinnamon Girl, Summertime Sadness, Brooklyn Baby, Video Games); Popular Releases. |
| CH-VR-021 | `landscape.mp4` | official clip | 1565×720, 12.5 s, 30.0 fps, no audio | EVIDENCE_FOUND | CH-SCR-023, CH-SCR-019, CH-SCR-016, CH-SCR-006 | CH-SS-024, CH-SS-020 | Portrait lyrics player rotates to landscape split view: cover/title left, large karaoke lines right; controls hidden after a delay and shown on touch (shuffle, prev/pause/next, repeat, progress, queue, device, wand, •••, back). |
| CH-VR-022 | `languages.mp4` | official clip | 720×1566, 6.334 s, 30.0 fps, no audio | EVIDENCE_FOUND | CH-SCR-065, CH-SCR-006 | CH-SS-054, CH-SS-042 | App language page: Automatic (Spotify's language: English), English Built in, Chinese Simplified, Dutch, French, German, Italian, Korean, Portuguese (Brazil), Spanish, Vietnamese — each '100% translated · Machine translated'; 'Help translate' card. |
| CH-VR-023 | `laufey.mp4` | official clip | 600×1304, 5.867 s, 30.0 fps, no audio | EVIDENCE_FOUND | CH-SCR-012 | CH-SS-037 | Artist page: cursive Laufey logo over full-bleed photo; 23.8M monthly listeners; Popular list (From The Start, Lover Girl, Promise, Let You Break My Heart Again, Falling Behind, Too Little, Too Late); Show more; Popular Releases/New releases. |
| CH-VR-024 | `life-of-a-showgirl.mp4` | official clip | 720×1566, 5.8 s, 30.0 fps, no audio | EVIDENCE_FOUND | CH-SCR-011 | CH-SS-037 | Album page (Taylor Swift, THE LIFE OF A SHOWGIRL): full-bleed green/teal cover with title typography; accent/background match cover; Play/Pause pill, shuffle, add; 12-track list (The Fate of Ophelia playing, Elizabeth Taylor, Opalite, Father Figure, Eldest Daughter, Ruin The Friendship, Actually Romantic…); scroll. |
| CH-VR-025 | `live-activity.webp` | device-framed still | 600×1227 | EVIDENCE_FOUND | CH-SCR-024, CH-SCR-014, CH-SCR-078 | CH-SS-025, CH-SS-045 | Lock screen (O2.CZ, Sun 4. 10., 11:41): media panel (I Need Your Love (feat. Ellie Goulding) / Calvin Harris, Ellie Goulding; 1:55 / -1:49; waveform, star, prev, pause, next, AirPlay) and dark panel below with sliders icon, green 'Queue' pill, timer icon, two queue rows; flashlight/camera. |
| CH-VR-026 | `lock-screen-chroma.mp4` | official clip | 720×1566, 8.334 s, 30.0 fps, no audio | EVIDENCE_FOUND | CH-SCR-024 | CH-SS-025, CH-SS-007 | 'Compare / Lock screen' clip: Lock Screen with big lyric lines 'You can kiss a hundred boys in bars' / 'Shoot another shot, try to stop the feeling' over blurred warm red cover background; media panel Good Luck, Babe! / Chappell Roan with waveform icon, star, prev, pause, next, AirPlay, 0:47 / -2:51; flashlight/camera; Swipe up to open. |
| CH-VR-027 | `lock-screen-lyrics.webp` | device-framed still | 600×1227 | EVIDENCE_FOUND | CH-SCR-024 | CH-SS-025, CH-SS-007 | Lock screen (O2.CZ, Sun 4. 10., 11:38): FEAR artwork wallpaper; media panel 'FEAR / NF', 0:12 / -4:10 with star, prev, pause, next and AirPlay; flashlight/camera. |
| CH-VR-028 | `motion-cover.mp4` | official clip | 720×1566, 6.167 s, 30.0 fps, no audio | EVIDENCE_FOUND | CH-SCR-011 | CH-SS-037 | Album page (Juice WRLD, LEGENDS NEVER DIE): animated motion cover in header; curved/typed album logo; track list (Anxiety - Intro, Conversations, Titanic, Bad Energy, Righteous, Blood On My Jeans, Smile, …); pink/purple page colour; scroll. |
| CH-VR-029 | `player.webp` | device-framed still | 600×1227 | EVIDENCE_FOUND | CH-SCR-016, CH-SCR-006 | CH-SS-010 | Portrait player: Graduation header; Good Morning / Kanye West E badge, add button, 0:42 / -2:24, shuffle, prev, pause, next, repeat; bottom quote, red headphones, queue icons. |
| CH-VR-030 | `presets.mp4` | official clip | 720×1566, 14.667 s, 30.0 fps, no audio | EVIDENCE_FOUND | CH-SCR-043, CH-SCR-080, CH-SCR-006, CH-SCR-041 | CH-SS-013 | Audio presets page: Browse / My presets; Search presets; Chroma section (Bass boost, Vocal, Clarity, Warm; 'See all 23'); From the community (Popular/New/Favourites; hearts 26, 16); preset detail 'AirPods Pro 3 (Bass Boost)' with Post gain 0 dB, Limiter -0.3 dB / 100 ms, Bass boost 7 dB, Equalizer Loudness, Reverb Chamber, Stereo widening 74%; Apply preset → Applied; Remove from Library. |
| CH-VR-031 | `radical-optimism.mp4` | official clip | 720×1566, 5.367 s, 30.0 fps, no audio | EVIDENCE_FOUND | CH-SCR-011 | CH-SS-037 | Album page (Dua Lipa, radical optimism): teal full-bleed water cover with title styling; Play/Pause pill, shuffle, add; track list (End Of An Era playing, Houdini, Training Season, These Walls, Whatcha Doing, French Exit, Illusion, …); scroll/collapse. |
| CH-VR-032 | `rosalia.mp4` | official clip | 600×1304, 6.867 s, 30.0 fps, no audio | EVIDENCE_FOUND | CH-SCR-012 | CH-SS-037 | Artist page: white serif ROSALÍA wordmark over cycling tour photos; 26M monthly listeners; Popular list (Where Is Gone?, La Perla, DESPECHÁ, BESO, LA NOCHE DE ANOCHE, Berghain); Popular Releases (Single · 2026). |
| CH-VR-033 | `sing-1.webp` | device-framed still | 600×1227 | DUPLICATE → CH-VR-034 | — | — | Exact duplicate (same SHA-256) of sing.webp (CH-VR-034); counted once. |
| CH-VR-034 | `sing.webp` | device-framed still | 600×1227 | EVIDENCE_FOUND | CH-SCR-016, CH-SCR-019, CH-SCR-046 | CH-SS-016, CH-SS-020, CH-SS-010 | Portrait player with lyrics: 'Legends Never Die' header; Righteous / Juice WRLD; lyric lines with blur; right-side vertical fader with sparkle icon; bottom row. |
| CH-VR-035 | `sos.mp4` | official clip | 720×1566, 5.4 s, 30.0 fps, no audio | EVIDENCE_FOUND | CH-SCR-011 | CH-SS-037 | Album page (SZA, SOS): blue ocean full-bleed cover with SOS logo; Play/Pause pill, shuffle, add; track list (SOS playing, Kill Bill, Seek & Destroy, Low, Love Language, Blind, Used, Snooze, Notice Me); blue page colour; scroll. |
| CH-VR-036 | `spatial-voice.mp4` | official clip | 720×1566, 10.634 s, 30.0 fps, no audio | EVIDENCE_FOUND | CH-SCR-079, CH-SCR-006 | CH-SS-056, CH-SS-017 | Spatial voice settings page: animated dotted orbit/head preview; caption 'Preview. With Sing on and AirPods in, it follows your head'; Spatial voice switch on; sliders Distance 2.5–4.0 m, Room 100%, Back in front After 5 s, Instruments width 140%; explanatory copy; mini player Beautiful Things / Benson Boone. |
| CH-VR-037 | `spatial-voice.webp` | device-framed still | 600×1227 | EVIDENCE_FOUND | CH-SCR-079 | CH-SS-056, CH-SS-017 | Spatial voice settings page: dotted orbit preview with caption 'Preview. With Sing on and AirPods in, it follows your head'; Spatial voice switch on; Distance 2.5 m, Room 70%, Back in front After 13 s; explanatory copy. |
| CH-VR-038 | `speed-pitch.webp` | device-framed still | 600×1227 | EVIDENCE_FOUND | CH-SCR-016, CH-SCR-019 | CH-SS-010, CH-SS-020 | Portrait player (Liked Songs) with cover/title, progress, transport and a large translucent circular glass overlay at upper right containing blurred content; no speed/pitch sliders or values visible. |
| CH-VR-039 | `starboy.mp4` | official clip | 720×1566, 5.267 s, 30.0 fps, no audio | EVIDENCE_FOUND | CH-SCR-011 | CH-SS-037 | Album page (The Weeknd, STARBOY): full-bleed red/blue cover with STARBOY typography; Play/Pause pill, shuffle, add; track list (Starboy playing, Party Monster, False Alarm, Reminder, Rockin', Secrets, True Colors, Stargirl Interlude, Sidewalks); red page tint; pivot/scrolling cover. |
| CH-VR-040 | `stats.mp4` | official clip | 720×1566, 9.2 s, 30.0 fps, no audio | EVIDENCE_FOUND | CH-SCR-056, CH-SCR-006 | CH-SS-055, CH-SS-028 | Listening stats page: 'November so far', 22 h 50 min, 812 plays · mostly The Weeknd; Week/Month/Year/All segmented (Month selected); date range November 1 – 19, 2026 with arrows; +152% vs October; Today 4 h 26 min; bar chart; Top artists (The Weeknd 1 h 5 min, Juice WRLD 41 min, Ben Cristovao 34 min) and Top songs with play counts; cover-coloured background. |
| CH-VR-041 | `tab-bar.webp` | device-framed still | 600×1227 | EVIDENCE_FOUND | CH-SCR-007, CH-SCR-006 | CH-SS-008 | Tab bar settings page: live preview; 'Icons and names' / 'Icons only'; TABS list (Playlists, Home, Your Library, Search, Create) with checks and drag handles; 'Add a tab'; 'Use Spotify's tabs'. |
| CH-VR-042 | `tabs.mp4` | official clip | 720×1566, 6.267 s, 30.0 fps, no audio | EVIDENCE_FOUND | CH-SCR-007, CH-SCR-006 | CH-SS-008 | Tab bar settings page: live glass preview with stacked covers, mini player and tab bar; 'Icons and names' / 'Icons only'; toggles Separate last tab (on), Fade under the tab bar (off→on), Apple-style icons (on); MINI PLAYER: Music app style (on), Artist under the title (off); TABS list (Playlists, Home, Your Library, Search, Create) with checks, chevrons, drag handles; instruction. |
| CH-VR-043 | `translate.webp` | device-framed still | 600×1227 | EVIDENCE_FOUND | CH-SCR-016, CH-SCR-019 | CH-SS-010, CH-SS-020, CH-SS-019 | Portrait player with lyrics (Liked Songs; Rest In Piss / Dollar Prync): Czech lyric lines with active line and blur; translate button and wand button; progress 0:15 / -2:07; transport and bottom row. |
| CH-VR-044 | `vibrations.mp4` | official clip | 720×1566, 7.767 s, 30.0 fps, no audio | EVIDENCE_FOUND | CH-SCR-048, CH-SCR-006 | CH-SS-018 | Vibrations page: concentric pulsing pink/white ring visualizer; 'Tap it to feel button taps'; BUTTONS section: Button taps switch on; Strength 100% slider; mini player/tab bar. |

## 3. Screenshot and screen reconciliation

### 3.1 Summary counts

| Item | Before intake | After intake |
|---|---:|---:|
| Feature IDs | 85 | 85 (unchanged) |
| Screens (`CH-SCR-###`) | 78 | 80 (+`CH-SCR-079` Spatial voice settings, +`CH-SCR-080` Audio preset detail) |
| Screenshot rows (`CH-SS-###`) | 53 | 56 (+`CH-SS-054` App language, +`CH-SS-055` Listening stats, +`CH-SS-056` Spatial voice) |
| Real-device screenshots received | 0 | 0 (all 56 remain `PENDING_SCREENSHOT`) |
| Rows with visual reference evidence | not tracked | 25 (`EVIDENCE_FOUND` 14, `PARTIAL_EVIDENCE` 10, `SUPPLEMENTARY_EVIDENCE` 1) |
| Rows with no visual reference | 53 pending | 31 `NOT_FOUND` |
| Screens with visual evidence | 14 demo-only | 24 (19 `EVIDENCE_FOUND`, 3 `SUPPLEMENTARY_EVIDENCE`, 2 `PARTIAL_EVIDENCE`); 56 `NOT_FOUND` |
| Screens whose visible appearance is supported | 14 demo-only | 24 (still not real-device verified) |

Evidence status in the screenshot index and screen hierarchy describes **reference availability**, not real-device capture. Capture status remains `PENDING_SCREENSHOT` / `analysis_status: NOT_STARTED` for every screen.

### 3.2 Mapped screenshot rows (25 with visual evidence)

| Row | Evidence status | Visual refs | Screens |
|---|---|---|---|
| CH-SS-007 | PARTIAL_EVIDENCE | CH-VR-026, CH-VR-027 | CH-SCR-024, CH-SCR-033 |
| CH-SS-008 | PARTIAL_EVIDENCE | CH-VR-041, CH-VR-042 | CH-SCR-006, CH-SCR-007 |
| CH-SS-010 | EVIDENCE_FOUND | CH-VR-003, CH-VR-016, CH-VR-029, CH-VR-034, CH-VR-038, CH-VR-043 | CH-SCR-006, CH-SCR-016 |
| CH-SS-012 | EVIDENCE_FOUND | CH-VR-006, CH-VR-007, CH-VR-013, CH-VR-014 | CH-SCR-041, CH-SCR-042 |
| CH-SS-013 | EVIDENCE_FOUND | CH-VR-030 | CH-SCR-043, CH-SCR-080 |
| CH-SS-014 | EVIDENCE_FOUND | CH-VR-007 | CH-SCR-044 |
| CH-SS-016 | PARTIAL_EVIDENCE | CH-VR-034 | CH-SCR-046 |
| CH-SS-017 | PARTIAL_EVIDENCE | CH-VR-036, CH-VR-037 | CH-SCR-047 |
| CH-SS-018 | EVIDENCE_FOUND | CH-VR-044 | CH-SCR-048 |
| CH-SS-019 | PARTIAL_EVIDENCE | CH-VR-043 | CH-SCR-019, CH-SCR-040 |
| CH-SS-020 | EVIDENCE_FOUND | CH-VR-016, CH-VR-021, CH-VR-034, CH-VR-038, CH-VR-043 | CH-SCR-019 |
| CH-SS-024 | EVIDENCE_FOUND | CH-VR-021 | CH-SCR-023 |
| CH-SS-025 | EVIDENCE_FOUND | CH-VR-025, CH-VR-026, CH-VR-027 | CH-SCR-024, CH-SCR-078 |
| CH-SS-028 | PARTIAL_EVIDENCE | CH-VR-040 | CH-SCR-055, CH-SCR-056 |
| CH-SS-035 | PARTIAL_EVIDENCE | CH-VR-017 | CH-SCR-002, CH-SCR-004 |
| CH-SS-037 | EVIDENCE_FOUND | CH-VR-003, CH-VR-005, CH-VR-008, CH-VR-009, CH-VR-010, CH-VR-011, CH-VR-012, CH-VR-018, CH-VR-019, CH-VR-020, CH-VR-023, CH-VR-024, CH-VR-028, CH-VR-031, CH-VR-032, CH-VR-035, CH-VR-039 | CH-SCR-011, CH-SCR-012 |
| CH-SS-038 | EVIDENCE_FOUND | CH-VR-004 | CH-SCR-034 |
| CH-SS-042 | PARTIAL_EVIDENCE | CH-VR-022 | CH-SCR-015, CH-SCR-058, CH-SCR-065, CH-SCR-066, CH-SCR-067, CH-SCR-076 |
| CH-SS-043 | PARTIAL_EVIDENCE | CH-VR-001 | CH-SCR-001, CH-SCR-003, CH-SCR-077 |
| CH-SS-045 | SUPPLEMENTARY_EVIDENCE | CH-VR-025 | CH-SCR-014 |
| CH-SS-047 | PARTIAL_EVIDENCE | CH-VR-015, CH-VR-016 | CH-SCR-035 |
| CH-SS-049 | EVIDENCE_FOUND | CH-VR-001, CH-VR-004, CH-VR-015 | CH-SCR-029 |
| CH-SS-054 | EVIDENCE_FOUND | CH-VR-022 | CH-SCR-065 |
| CH-SS-055 | EVIDENCE_FOUND | CH-VR-040 | CH-SCR-056 |
| CH-SS-056 | EVIDENCE_FOUND | CH-VR-036, CH-VR-037 | CH-SCR-079 |

New rows added: `CH-SS-054` (App language, `CH-SCR-065`, refs CH-VR-022), `CH-SS-055` (Listening stats, `CH-SCR-056`, ref CH-VR-040), `CH-SS-056` (Spatial voice settings, `CH-SCR-079`, refs CH-VR-036/037). Existing rows CH-SS-043..053 were retained.

### 3.3 Screenshot rows still without visual reference (31)

CH-SS-001, CH-SS-002, CH-SS-003, CH-SS-004, CH-SS-005, CH-SS-006, CH-SS-009, CH-SS-011, CH-SS-015, CH-SS-021, CH-SS-022, CH-SS-023, CH-SS-026, CH-SS-027, CH-SS-029, CH-SS-030, CH-SS-031, CH-SS-032, CH-SS-033, CH-SS-034, CH-SS-036, CH-SS-039, CH-SS-040, CH-SS-041, CH-SS-044, CH-SS-046, CH-SS-048, CH-SS-050, CH-SS-051, CH-SS-052, CH-SS-053

These remain `NOT_FOUND` for visual reference and `PENDING_SCREENSHOT` for real-device capture.

### 3.4 Screens with visual evidence (24 of 80)

| Screen | Name | Visual status | Path status | Visual refs |
|---|---|---|---|---|
| CH-SCR-004 | Search tab and results | EVIDENCE_FOUND | INFERRED_UNCONFIRMED | CH-VR-017 |
| CH-SCR-006 | Tab bar and mini player | EVIDENCE_FOUND | PARTIALLY_OBSERVED | CH-VR-001, CH-VR-003, CH-VR-004, CH-VR-007, CH-VR-015, CH-VR-017, CH-VR-021, CH-VR-022, CH-VR-029, CH-VR-030, CH-VR-036, CH-VR-040, CH-VR-041, CH-VR-042, CH-VR-044 |
| CH-SCR-007 | Tab bar editor / Tab bar settings | EVIDENCE_FOUND | INFERRED_UNCONFIRMED | CH-VR-041, CH-VR-042 |
| CH-SCR-011 | Album page | EVIDENCE_FOUND | INFERRED_UNCONFIRMED | CH-VR-003, CH-VR-009, CH-VR-010, CH-VR-018, CH-VR-024, CH-VR-028, CH-VR-031, CH-VR-035, CH-VR-039 |
| CH-SCR-012 | Artist page | EVIDENCE_FOUND | INFERRED_UNCONFIRMED | CH-VR-005, CH-VR-008, CH-VR-011, CH-VR-012, CH-VR-019, CH-VR-020, CH-VR-023, CH-VR-032 |
| CH-SCR-014 | Queue, Up Next and devices | SUPPLEMENTARY_EVIDENCE | INFERRED_UNCONFIRMED | CH-VR-025 |
| CH-SCR-016 | Now-playing player (portrait) | EVIDENCE_FOUND | INFERRED_UNCONFIRMED | CH-VR-016, CH-VR-021, CH-VR-029, CH-VR-034, CH-VR-038, CH-VR-043 |
| CH-SCR-019 | Lyrics page (karaoke) | EVIDENCE_FOUND | INFERRED_UNCONFIRMED | CH-VR-016, CH-VR-021, CH-VR-034, CH-VR-038, CH-VR-043 |
| CH-SCR-023 | Landscape player and lyrics | EVIDENCE_FOUND | PARTIALLY_OBSERVED | CH-VR-021 |
| CH-SCR-024 | Lock screen and Live Activity | EVIDENCE_FOUND | PARTIALLY_OBSERVED | CH-VR-025, CH-VR-026, CH-VR-027 |
| CH-SCR-029 | Appearance settings | EVIDENCE_FOUND | INFERRED_UNCONFIRMED | CH-VR-001, CH-VR-004, CH-VR-015 |
| CH-SCR-034 | App icon picker | EVIDENCE_FOUND | OBSERVED | CH-VR-004 |
| CH-SCR-035 | Font picker (inline Appearance section; separate Fonts page unconfirmed) | PARTIAL_EVIDENCE | OBSERVED_INLINE | CH-VR-015 |
| CH-SCR-041 | Audio effects page | EVIDENCE_FOUND | PARTIALLY_OBSERVED | CH-VR-006, CH-VR-007, CH-VR-013, CH-VR-014, CH-VR-030 |
| CH-SCR-042 | Audio effect files page | SUPPLEMENTARY_EVIDENCE | INFERRED_UNCONFIRMED | CH-VR-006, CH-VR-013 |
| CH-SCR-043 | Audio presets / preset store | EVIDENCE_FOUND | INFERRED_UNCONFIRMED | CH-VR-030 |
| CH-SCR-044 | AutoEq headphones list | EVIDENCE_FOUND | PARTIALLY_OBSERVED | CH-VR-007 |
| CH-SCR-046 | Sing controls and model choices | PARTIAL_EVIDENCE | INFERRED_UNCONFIRMED | CH-VR-034 |
| CH-SCR-048 | Vibrations settings | EVIDENCE_FOUND | INFERRED_UNCONFIRMED | CH-VR-044 |
| CH-SCR-056 | Listening stats | EVIDENCE_FOUND | INFERRED_UNCONFIRMED | CH-VR-040 |
| CH-SCR-065 | App language | EVIDENCE_FOUND | INFERRED_UNCONFIRMED | CH-VR-022 |
| CH-SCR-078 | Sleep timer controls | SUPPLEMENTARY_EVIDENCE | INFERRED_UNCONFIRMED | CH-VR-025 |
| CH-SCR-079 | Spatial voice settings | EVIDENCE_FOUND | INFERRED_UNCONFIRMED | CH-VR-036, CH-VR-037 |
| CH-SCR-080 | Audio preset detail | EVIDENCE_FOUND | OBSERVED | CH-VR-030 |

**Screens still lacking visual reference (56 of 80):** CH-SCR-001 (Spotify launch / app shell (Redesigned or Native look)), CH-SCR-002 (Redesigned UI Home tab), CH-SCR-003 (Native look Home tab with Chroma extras), CH-SCR-005 (Library tab), CH-SCR-008 (Playlist page), CH-SCR-009 (Playlist games menu), CH-SCR-010 (Playlist game screen), CH-SCR-013 (Liked Songs page), CH-SCR-015 (Profile page), CH-SCR-017 (Player hold-cover sheet), CH-SCR-018 (Player more menu: speed, pitch, reverb), CH-SCR-020 (Lyrics sources sheet), CH-SCR-021 (Line meanings sheet), CH-SCR-022 (Word timing settings / Sync and Share), CH-SCR-025 (Chroma Settings root), CH-SCR-026 (Chroma Settings search), CH-SCR-027 (Account page), CH-SCR-028 (Plus membership / pass screen), CH-SCR-030 (Themes page), CH-SCR-031 (Looks picker sheet), CH-SCR-032 (Look editor), CH-SCR-033 (Lock-screen styles settings), CH-SCR-036 (Player settings), CH-SCR-037 (Player shader picker), CH-SCR-038 (Shader editor and on-device debug), CH-SCR-039 (Logo editor and logo effects), CH-SCR-040 (Lyrics settings / Lyrics look controls), CH-SCR-045 (Speed, pitch and reverb controls), CH-SCR-047 (Stem mixer and Stage), CH-SCR-049 (Chroma Hub landing), CH-SCR-050 (Hub/Workshop search or filter results), CH-SCR-051 (Hub item detail), CH-SCR-052 (Hub maker profile / Shared by You), CH-SCR-053 (Music Recognition), CH-SCR-054 (Ambient sounds), CH-SCR-055 (Recaps), CH-SCR-057 (Podcasts and audiobooks pages), CH-SCR-058 (AI content settings), CH-SCR-059 (Web Player / Chroma Live settings), CH-SCR-060 (Chroma Live browser page), CH-SCR-061 (Shortcuts, Action Button and Control Center actions), CH-SCR-062 (AirPods gestures / head gestures), CH-SCR-063 (Problem reports, crash prompt and privacy controls), CH-SCR-064 (Settings backup, export, import and reset), CH-SCR-066 (Welcome tour / first-run), CH-SCR-067 (What's New / updates), CH-SCR-068 (Local Files / Your Files), CH-SCR-069 (AutoMix controls), CH-SCR-070 (Open in Chroma Safari extension settings), CH-SCR-071 (iPad layout), CH-SCR-072 (iPhone Duo layout), CH-SCR-073 (Discord linking), CH-SCR-074 (Hardware keyboard shortcuts), CH-SCR-075 (Compatibility / unsupported-environment alert), CH-SCR-076 (About, licenses and support), CH-SCR-077 (Native-only pages (Now playing bar, Queue & devices, Home & Library, Glass lyrics)).

### 3.5 Screens added or changed by this intake

| Screen | Change | Basis |
|---|---|---|
| `CH-SCR-079` Spatial voice settings | Added | `spatial-voice.mp4` (CH-VR-036) and `spatial-voice.webp` (CH-VR-037): orbit preview, on/off switch, Distance/Room/Back in front After/Instruments width sliders. Parent is inferred as Chroma Settings/Sing (U-27). |
| `CH-SCR-080` Audio preset detail | Added; path status `OBSERVED` | `presets.mp4` (CH-VR-030) shows tap preset card → detail → Apply preset → Applied → Back. |
| `CH-SCR-034` App icon picker | Path status `OBSERVED`; picks up `All icons 35` vs 41 compiled alternates | `app-icons.mp4` (CH-VR-004). |
| `CH-SCR-035` Font picker | Renamed inline/…; path status `OBSERVED_INLINE` | `font.mp4` (CH-VR-015) shows font cards inline on Appearance; a separate Fonts page is unconfirmed. |
| `CH-SCR-041` Audio effects | Path status `PARTIALLY_OBSERVED` | `effects.mp4` (CH-VR-013), `autoeq.mp4` (CH-VR-007): returning from Headphones updates the Audio effects row; entry from Chroma Settings root not shown. |
| `CH-SCR-044` AutoEq headphones list | Path status `PARTIALLY_OBSERVED` | `autoeq.mp4` (CH-VR-007). |
| `CH-SCR-023` Landscape player/lyrics | Path status `PARTIALLY_OBSERVED` | `landscape.mp4` (CH-VR-021) shows portrait→landscape rotation and auto-hiding controls. |
| `CH-SCR-024` Lock screen and Live Activity | Path status `PARTIALLY_OBSERVED` | `lock-screen-chroma.mp4` (CH-VR-026), `lock-screen-lyrics.webp` (CH-VR-027), `live-activity.webp` (CH-VR-025). |
| `CH-SCR-006` Tab bar and mini player | Path status `PARTIALLY_OBSERVED` | visible across clips/stills; tab-bar editor content shown in CH-VR-041/042. |
| `CH-SCR-042` Audio effect files | Supplementary visual refs only (CH-VR-006/013 show Convolver/Liveprog rows) | no separate files page. |

## 4. Visual design findings

### 4.1 Global interface and navigation structure

- **Shell:** Chroma runs inside Spotify. The official clips show the Redesigned look (Apple Music-style pages, glass tab bar and mini player) across Home/Search/Album/Artist/Settings/Player. No Native-look full-screen capture exists in the folder; only a `Spotify-like` look preview card in Appearance (`accent.mp4`).
- **Tab bar and mini player:** The tab bar hover in a glass capsule over content; a compact mini player with artwork/title/artist and play/pause sits above it; the mini player can show a quote/lyric line (`player.webp`) and queue/devices icons (`player.webp`). The Tab bar settings page shows a live preview plus `Icons and names` / `Icons only`, toggles `Separate last tab`, `Fade under the tab bar`, `Apple-style icons`, `Music app style` mini-player style, `Artist under the title`; tabs list `Playlists, Home, Your Library, Search, Create` with drag handles/checks; `Add a tab` and `Use Spotify's tabs` (`tab-bar.webp`, `tabs.mp4`).
- **Headers and navigation:** Large titles on Search (`glass.mp4`) and Library; album/artist pages use full-bleed header imagery that collapses on scroll; standard back navigation is visible in push flows (`App icon`, `Headphones`, preset detail). No iPad layout, hardware-keyboard overlay, sheet detents, context menus, alerts or onboarding are shown in the folder.
- **Search:** `glass.mp4` shows the Search tab with profile avatar, field `What do you want to listen to?`, and a two-column category grid (Music, Live Events, Fitness, Made For You, Upcoming Releases, New Releases, Happy Holidays, Hip-Hop, Pop, Rock, Dance/Electronic, Charts, Educational, Documentary). No search results/suggestions/recents are shown.
- **Settings pattern:** Grouped cards on a black page, section headers in uppercase/tracking, each row a rounded dark card with title, subtitle/value, chevron; switch rows, segmented chips, sliders, preview cards, and a bottom restart banner (`1 change needs a restart`). The Appearance page scrolls through preview → look cards → Accent colour → Top edge → App icon → Font → Liquid Glass.

### 4.2 Design system: what is observed vs estimated

These measurements come from sampled 720×1566 video frames (and 600×1227 WebP frames). No device model, native scale or iOS logical point size is recorded, so **no value below is a confirmed point specification**. Pixel values are measured/sampled from frames; rounded values and hardware-point conversions are estimates.

| Token / element | Observed / measured | Confidence |
|---|---|---|
| Overall mode in official clips | Dark appearance only; pure/near-black page background in settings; colourful cover-derived page backgrounds on album/artist/player (Starboy red/blue, SOS blue, Life of a Showgirl green, Radical Optimism teal, NF, etc.) | High for clips; **no light-mode reference exists** |
| Settings page background | `#000000` (sampled) | Medium (frame colour sample) |
| Settings card surface | ≈ `rgb(27,29,28)` / `#1B1D1C` in sampled frames | Medium (frame colour sample, may include compression) |
| Primary text | White / near-white; secondary text grey/translucent | Medium (visual; exact values not sampled) |
| Accent colour swatches | Six visible swatches ≈ blue `#0A85FE`, pink `#FF385F`, orange `#FEA108`, red `#FD2E48`, green `#22D55F`, plus rainbow/multicolour; selected accent in clips is red/pink (`accent.mp4`); `Automatic accent colour` switch shown off | Medium for swatches; low for exact default |
| Card geometry | Settings cards have side margins ≈29 px at 720 px width; corner radius ≈30–36 px (estimate) | Estimate from sampled frames; not native points |
| Typography | Font cards show `San Francisco`, `New York` (serif), `SF Mono`, `SF Rounded` (each as `Aa`), plus `More fonts`; `font.mp4` switches preview between sans and serif. Display titles on album/artist pages are large, heavy and often page-specific artwork typography. Exact weights/sizes unknown. | High for font names; Low for sizes/weights |
| Icons | SF Symbols-style line icons throughout (chevrons, sliders, waveform, star, transport); app icon picker shows 15 icon names across Spotify/Chroma/Glass groups and `All icons 35` | High for visible names; 35 vs 41 discrepancy unresolved (U-08) |
| Controls | Rounded cards and pills; switches (green when on); horizontal slider with value labels (Vibrations Strength 100%; Spatial voice Distance/Room/After/Instruments width); segmented chips (`Flat/Bass/Loudness/Treble/Vocal`; `Week/Month/Year/All`; `Browse/My presets`); `Custom / Reset` header | High (visible), exact sizes unknown |
| Glass | Liquid Glass material on tab bar, mini player, controls, player circular overlay (`speed-pitch.webp`), `Glass (Regular/None)`, `Tint (Regular/None)`, `Glass reacts to touch` options in Appearance | High for presence; exact material parameters unknown |
| Haptics | Vibrations page shows pulsing concentric ring visualiser, `Tap it to feel button taps`, Button taps switch on, Strength 100% | High for UI; haptic feel unverified |
| Live Activity / lock screen | Lock-screen lyric lines in large bold text over blurred red artwork; media panel with waveform icon, star, prev/pause/next, AirPlay, elapsed/remaining time; flashlight/camera; `Swipe up to open`. `live-activity.webp` shows a separate lower dark panel with Queue pill and timer icon (identity unresolved, U-29). | Medium (clips official; stills provenance unconfirmed) |
| Motion | Album header cover animation (spinning CD in `cd.mp4`, animated bear in `cover-chroma.mp4`, motion cover in `motion-cover.mp4`); artist header photos cycle; landscape controls auto-hide; accent preview updates on tap; preset Apply→Applied; EQ band drag; Spatial preview dots move when sliders drag; tab-bar preview changes on toggle | High for demo interactions; timings/curves not measured |

**Exact measurements vs estimates:** measurable from frames are pixel positions/colours and labels (reported as sampled values); logical point sizes, font weights, radii in points, shadows, blur radii, animation durations and device scale are **unknown** and must not be treated as specifications until real-device screenshots/metadata are captured.

### 4.3 Screen-area findings

#### Appearance and settings
- **Appearance page** (`accent.mp4`, `font.mp4`, `app-icons.mp4`): preview card using the current song (Starboy) and selected accent/font; two look cards labelled `Chroma` and `Spotify-like`; `ACCENT COLOUR` six swatches + `Automatic accent colour`; `TOP EDGE` Blur / Solid / Off; `APP ICON` row with icon thumbnails and `All icons 35`; `FONT` cards `San Francisco`, `New York`, `SF Mono`, `SF Rounded`, `More fonts`; `LIQUID GLASS` with `Glass Regular/None`, `Tint Regular/None`, `Glass reacts to touch`; bottom banner `1 change needs a restart` and restart action. No Themes page, light theme, Plus lock or save/apply confirmation is visible in the clips.
- **App icon picker** (`app-icons.mp4`): `Spotify`, `Chroma` group (Chroma Flat, Chroma Dark, Chroma Cobalt, Chroma Mono, Chroma Rings, Chroma Palms, Chroma Palms Flat), `Glass` group (Glass, White, Blue, Pink, Purple) visible while scrolling; back returns to Appearance. Selection/applying not shown.
- **Tab bar editor** (`tab-bar.webp`, `tabs.mp4`): described in §4.1. No shader or glass-colour controls visible in these frames.

#### Audio effects
- **Audio effects page** (`effects.mp4`, `audio-effects.webp`, `eq.mp4`, `autoeq.mp4`): `Effects` master switch (off in clips), `Presets` row (`Custom`), `Headphones` row (`AutoEq` / `Apple AirPods 3`), `Preset per output` row (`Off >`), `Output control` with `Post gain`, `Limiter threshold`, `Limiter release`, then cards `Multiband compander`, `Bass boost`, `Equalizer` (15 bands, presets), `Graphic EQ` (Response 127 points), `Convolver` (impulse response file `Bathroom (Aalto Acoustics Lab, CC BY).wav`, optimization `Original/Trimmed/Minimum phase`, ViPER DDC `Chroma Through The Wall.vdc`, `Liveprog`), `Reverb`, `Crossfeed`. Changing an EQ band shows a value tooltip (`-0.1 dB`, `-3.1 dB`).
- **Graphic EQ detail** (`eq.mp4`): `Custom / Reset`; 15-band curve 25 Hz–16 kHz with +12/−12 dB scale; preset chips `Flat`, `Bass`, `Loudness`, `Treble`, `Vocal`; dragging a point updates the curve/tooltip.
- **Presets** (`presets.mp4`): `Browse / My presets`, `Search presets`, `Chroma` section (Bass boost, Vocal, Clarity, Warm; `See all 23`), `From the community` (Popular/New/Favourites; hearts e.g. 26, 16); preset detail `AirPods Pro 3 (Bass Boost)` with rows Post gain 0 dB, Limiter −0.3 dB / 100 ms, Bass boost 7 dB, Equalizer Loudness, Reverb Chamber, Stereo widening 74%; `Apply preset` → `Applied`; `Remove from Library`; back to list. Audio result and Plus gating are not shown.
- **Headphones / AutoEq** (`autoeq.mp4`): search field, `None`, scrollable headphone list with type and measurement credit; searching `AirPods Pro 2` shows Apple AirPods Pro 2 variants (51/56/60/65/69/73/77/81/84/88/91 dB + ANC); tapping `Apple AirPods Pro 2 (51dB + ANC)` returns to Audio effects with the row updated.

#### Player, lyrics, Sing and Spatial voice
- **Player** (`player.webp`, `album.webp`, `sing.webp`, `translate.webp`, `font.webp`, `speed-pitch.webp`, official album clips): cover/header, title/artist, progress and elapsed/remaining time, shuffle/prev/pause/next/repeat, add/like, bottom row with quote/lyrics, device/queue icons; on lyrics view the active line is bold with blurred context lines and a right-side sparkle/fader (`sing.webp`), translate button (character glyph) and wand button (`translate.webp`, `font.webp`).
- **Lyrics/player stills** show serif lyrics (`font.webp`: `And I feel so helpless here`) illustrating the app-wide font, and Czech lyrics (`translate.webp`: `Rest In Piss` / Dollar Prync) with no legible translation line. Singer/rhyme/meaning sheets are not shown. Landscape clip (`landscape.mp4`) shows split view: cover/title left, large karaoke lines right, controls hidden after a delay and shown on touch.
- **Sing:** `sing.webp` shows a vertical right-side fader with a sparkle icon; no Sing on/off switch, model picker, download state or stem list is visible.
- **Spatial voice** (`spatial-voice.mp4`, `spatial-voice.webp`): page with animated dotted orbit/head preview; caption `Preview. With Sing on and AirPods in, it follows your head`; `Spatial voice` switch on; sliders `Distance` (m), `Room` (%), `Back in front After` (s), `Instruments width` (%); explanatory paragraph about Sing's voice staying in front with headphones and not playing the song twice; mini player. Video drags sliders (Distance 2.5→4.0 m, Room 100%, After 5 s, Instruments width 140%); still shows 2.5 m, Room 70%, After 13 s. No entry path, parent, Plus lock or relation to Stage is shown (U-27).
- **`speed-pitch.webp` mismatch:** the file shows a Liked Songs player with progress/transport and a large translucent circular glass overlay at upper right, not speed or pitch sliders/values. Meaning of the overlay and real speed/pitch UI location are unknown (U-28).

#### Album and artist pages
- **Album pages** (`album.webp`, `cd.mp4`, `cover-chroma.mp4`, `motion-cover.mp4`, `hit-me-hard-and-soft.mp4`, `life-of-a-showgirl.mp4`, `radical-optimism.mp4`, `sos.mp4`, `starboy.mp4`): full-bleed header artwork with title typography/logo, `Play` pill, shuffle and add/check controls, track rows with playing indicator, `n songs · n min`, mini player, and page tint/background matching cover colour. Header animation: CD sliding out/spinning (`cd.mp4`), animated bear (`cover-chroma.mp4`), motion cover (`motion-cover.mp4`); scroll collapses the header.
- **Artist pages** (`artist-chroma.mp4`, `billie-eilish.mp4`, `doja-cat.mp4`, `dua-lipa.mp4`, `hozier.mp4`, `lana-del-rey.mp4`, `laufey.mp4`, `rosalia.mp4`): custom logo/wordmark over full-bleed photos that cycle/crossfade, monthly listeners, `You liked` row (where present), `Popular` list with play counts, `Show more`, `Popular Releases`. No Looks/photo-source/logo editor controls visible.

#### Lock screen, Live Activity, app language, listening stats, vibrations
- **Lock screen** (`lock-screen-chroma.mp4`, `lock-screen-lyrics.webp`): lyric lines in large bold font over blurred cover/wallpaper; media panel with title/artist, waveform/star/prev/pause/next/AirPlay, times; `Swipe up to open`. No Dynamic Island, style picker, lock-state selector, timer UI or Plus lock shown.
- **Live Activity still** (`live-activity.webp`): lock screen with media panel and a lower panel (sliders icon, green `Queue` pill, timer icon, two queue rows). Whether that panel is Chroma Live Activity, system UI or another app is unresolved (U-29); the green accent differs from the red default in official clips.
- **App language** (`languages.mp4`): `Automatic (Spotify's language: English)` plus ten languages (English built in, Chinese Simplified, Dutch, French, German, Italian, Korean, Portuguese (Brazil), Spanish, Vietnamese), each `100% translated · Machine translated`; `Help translate` card; Automatic row checked. Switching/restart not shown.
- **Listening stats** (`stats.mp4`): `November so far`, `22 h 50 min`, `812 plays · mostly The Weeknd`; segmented `Week/Month/Year/All` (Month selected); date range `November 1 – 19, 2026` with arrows; `+152% vs October`; `Today 4 h 26 min`; bar chart; Top artists and Top songs with times/play counts; cover-coloured background. Entry path, import, recaps and archive not shown.
- **Vibrations** (`vibrations.mp4`): pulsing concentric ring visualiser, `Tap it to feel button taps`, `BUTTONS` section, `Button taps` on, `Strength 100%` slider. Other settings rows (Music Haptics, Follows, Tab bar taps) not visible in this clip.

## 5. Navigation and interaction findings

Path status was updated only where a transition is directly shown. Counts in `chroma-screen-hierarchy.json`: **72 `INFERRED_UNCONFIRMED`**, **5 `PARTIALLY_OBSERVED`**, **2 `OBSERVED`**, **1 `OBSERVED_INLINE`** (80 screens).

**Observed transitions / interactions (official clips):**

| Observation | Evidence | Confidence |
|---|---|---|
| Appearance inline `APP ICON` row → App icon picker → scroll → back | CH-VR-004 (`app-icons.mp4`) | High (observed) |
| Appearance font cards: tapping New York/SF Rounded updates preview; glass toggles; restart banner | CH-VR-015 (`font.mp4`) | High (observed); no apply/restart confirmation |
| Appearance accent swatches update preview/Restart button colour | CH-VR-001 (`accent.mp4`) | High (observed) |
| Audio effects → Headphones → search `AirPods Pro 2` → select variant → back to Audio effects with row updated | CH-VR-007 (`autoeq.mp4`) | High (observed) |
| Audio presets list → tap preset → detail → `Apply preset` → `Applied` → back | CH-VR-030 (`presets.mp4`) | High (observed); audio result unverified |
| Equalizer band drag changes curve/tooltip | CH-VR-014 (`eq.mp4`) | High (observed) |
| Tab bar settings: toggling `Fade under the tab bar` changes live preview; scroll tabs list | CH-VR-042 (`tabs.mp4`) | High (observed) |
| Portrait player → rotate to landscape split view; controls auto-hide then appear on touch | CH-VR-021 (`landscape.mp4`) | High (observed); timing not measured |
| Spatial voice sliders drag and preview dots respond; switch toggled | CH-VR-036 (`spatial-voice.mp4`) | High (observed); function (voice stays in front) unverified |
| `Compare` clips show lock screen and lyric lock screen; elapsed time advances | CH-VR-026 (`lock-screen-chroma.mp4`) | High for visible state; no unlock/navigation |
| App language list scroll; no language change completed | CH-VR-022 (`languages.mp4`) | Partial (scroll only) |
| Listening stats scroll; period segment Month selected; date arrows visible | CH-VR-040 (`stats.mp4`) | Partial (tap outcome not shown) |

**Still inferred / unresolved navigation:** the Chroma Settings root entry, Account/Plus, Hub/Workshop, Themes, Looks, lock-style settings, Player settings, hold-cover sheet, speed/pitch/reverb, Sing model picker, stem mixer/Stage, lyrics sources/word timing, Music Recognition, Ambient, Recaps, games, Shortcuts, Live, gestures, backup/export, language switch flow, and all iPad/iPhone Duo/keyboard/error flows. Spatial voice's parent is unknown (U-27). The fact that a control is visible does not establish what tapping it does; e.g. `Apply preset → Applied` is shown, but persistence and audio effect are unverified.

## 6. Feature reconciliation (all 85 features)

- IDs: **85 / 85 preserved** (no feature added, removed or renamed).
- Research status counts after intake: **34 `OBSERVED`**, **46 `DOCUMENTED`**, **2 `INFERRED`**, **3 `CONFLICTING`**, **0 `UNKNOWN`**.
- **23 features upgraded `DOCUMENTED` → `OBSERVED`** through official clips only: CH-MI-01, CH-MI-03, CH-MI-07, CH-MI-09, CH-MI-12, CH-MI-19, CH-MI-21, CH-AC-02, CH-AC-04, CH-AC-05, CH-AC-06, CH-AC-07, CH-AC-10, CH-AC-17, CH-MP-01, CH-MP-02, CH-MP-04, CH-MP-06, CH-MP-07, CH-MP-11, CH-MP-14, CH-LS-06, CH-DA-04. None was upgraded from local WebP stills.
- **Visual evidence classification (85 features):** `OFFICIAL_DEMO_OBSERVED` 31, `OFFICIAL_DEMO_PARTIAL` 1, `SUPPLEMENTARY` 4, `LOCAL_REFERENCE_PARTIAL` 3, `NONE` 46. **39 features** have at least one visual reference; **46** have none. Of the 39, 35 cite at least one official clip and 26 cite at least one local still; **4 are local-reference-only** (CH-MI-15, CH-MP-05, CH-LS-03, CH-EI-02).
- **Runtime-verified features: 0.** Visual presence never proves an audio/DSP/network/Plus behaviour, persistence, or Spotium implementation.

### 6.1 Features with visual evidence (39)

| Feature | Name | Research status | Visual status | Visual refs | Observed (selected) | Limits / unresolved |
|---|---|---|---|---|---|---|
| CH-MI-01 | Redesigned UI (Liquid Glass look) | OBSERVED | OFFICIAL_DEMO_OBSERVED | CH-VR-001, CH-VR-015, CH-VR-004, CH-VR-017, CH-VR-042, CH-VR-029, CH-VR-006, CH-VR-041 | Redesigned look visible across Search, album/artist pages, player stills and settings. Appearance preview has two look cards labelled 'Chroma' and 'Spotify-like'. Glass tab bar, mini player, rounded cards, cover-coloured | Look-switch interaction and restart not shown; native look not shown; build/version not stated; stills' provenance unconfirmed. |
| CH-MI-02 | Native look with Chroma extras | DOCUMENTED | SUPPLEMENTARY | CH-VR-001 | Only a 'Spotify-like' preview card on the Appearance look selector is visible; no native-look screen is shown in these assets. | Native UI and native-only pages not observed. |
| CH-MI-03 | Chroma Settings (grouped, searchable, live previews) | OBSERVED | OFFICIAL_DEMO_OBSERVED | CH-VR-001, CH-VR-004, CH-VR-015, CH-VR-013, CH-VR-014, CH-VR-030, CH-VR-007, CH-VR-042, CH-VR-044, CH-VR-022, CH-VR-036, CH-VR-040, CH-VR-006, CH-VR-041, CH-VR-037 | Grouped settings pages with large rounded cards on black: Appearance, Audio effects, Audio presets, Headphones, Tab bar, Vibrations, App language, Spatial voice, Listening stats. Pages include live previews and explanato | Chroma Settings root and settings search not shown; entry paths not shown; some stills unconfirmed provenance. |
| CH-MI-06 | Tab bar and mini player | OBSERVED | OFFICIAL_DEMO_OBSERVED | CH-VR-042, CH-VR-041, CH-VR-017, CH-VR-001, CH-VR-015, CH-VR-004, CH-VR-040, CH-VR-036, CH-VR-029, CH-VR-003, CH-VR-044 | Floating glass mini player and tab bar visible throughout official clips. Observed layouts include: pill with Home + Library and separate circular Search; Home circle + wide mini player + Search circle. Mini player shows | Player morph not observed; glass colour/shader controls not shown; still-only details use unconfirmed provenance. |
| CH-MI-07 | Add a tab and tab icons | OBSERVED | OFFICIAL_DEMO_OBSERVED | CH-VR-042, CH-VR-041 | TABS list rows (Playlists, Home, Your Library, Search, Create) with checkmark, icon, chevron and drag handle; 'Tap a tab to rename it or change its icon.'; buttons 'Add a tab' and 'Use Spotify's tabs' in the still. | Add-tab/rename/icon-picker flows not shown; Create row content not shown. |
| CH-MI-09 | Search redesign and settings | OBSERVED | OFFICIAL_DEMO_OBSERVED | CH-VR-017 | Search tab: large 'Search' title, profile avatar top-right, 'What do you want to listen to?' field, two-column category cards (Music, Live Events, Fitness, Made For You, Upcoming Releases, New Releases, Happy Holidays, H | No search results, completion, suggestions or Search settings shown. |
| CH-MI-12 | Album pages | OBSERVED | OFFICIAL_DEMO_OBSERVED | CH-VR-003, CH-VR-009, CH-VR-010, CH-VR-018, CH-VR-024, CH-VR-028, CH-VR-031, CH-VR-035, CH-VR-039 | Album pages: full-bleed cover/header, stylized album title/logo over cover, back and ••• circular glass buttons, Play/Pause pill, shuffle and add circles, track list with playing indicator, album meta, cover-coloured pag | Cover-source order, countdown, hold gestures, edits/sharing not shown; FEAR details from local still. |
| CH-MI-13 | Artist pages | OBSERVED | OFFICIAL_DEMO_OBSERVED | CH-VR-005, CH-VR-008, CH-VR-011, CH-VR-012, CH-VR-019, CH-VR-020, CH-VR-023, CH-VR-032 | Artist pages: full-bleed photo header (some cycling between photos), artist logo/wordmark over it, monthly listeners, circular info/play/pause/add buttons, 'You liked' card, Popular rows with play counts, Show more, Popu | Photo-source order, Looks/clips, settings not shown; artist logo artwork belongs to artists/rights holders. |
| CH-MI-15 | Queue, Up Next and devices button | DOCUMENTED | SUPPLEMENTARY | CH-VR-025, CH-VR-029 | A Queue panel with two rows appears in the Lock Screen still; player bottom row shows a queue icon. | In-app Queue/Up Next list and device picker not shown; Live Activity panel identity unresolved (U-29). |
| CH-MI-19 | App language | OBSERVED | OFFICIAL_DEMO_OBSERVED | CH-VR-022 | App language page: Automatic (Spotify's language: English) selected; English (Built in); Chinese (Simplified), Dutch, French, German, Italian, Korean, Portuguese (Brazil), Spanish, Vietnamese, each '100% translated · Mac | Switch/confirm flow and restart requirement not shown; only ten languages visible. |
| CH-MI-21 | Page transitions and interface polish | OBSERVED | OFFICIAL_DEMO_OBSERVED | CH-VR-017, CH-VR-021, CH-VR-009, CH-VR-010, CH-VR-028, CH-VR-042, CH-VR-040, CH-VR-024, CH-VR-003 | Observed motion/polish: glass tab bar and mini player floating over scrolling content, fade toggle updating the live preview, rotation from portrait player to landscape split view with controls hidden until touched, albu | Durations, curves, frame rates not measured; no full navigation transition shown. |
| CH-AC-01 | Themes (light theme and page colour themes) | DOCUMENTED | OFFICIAL_DEMO_PARTIAL | CH-VR-001, CH-VR-040, CH-VR-024, CH-VR-039, CH-VR-035, CH-VR-031 | Appearance preview and album/stats pages show cover-coloured backgrounds and rounded-theme preview cards ('Chroma' vs 'Spotify-like'); no Themes page or light theme control is shown. | Themes page, light theme, apply/Plus lock not shown; cover-coloured pages may be page-colour follower rather than Themes. |
| CH-AC-02 | Accent colour | OBSERVED | OFFICIAL_DEMO_OBSERVED | CH-VR-001 | ACCENT COLOUR section: six circular swatches (blue, pink, orange, red, green, rainbow +) and 'Automatic accent colour' switch (off) with info button. Demo selects blue, pink/red, orange; preview buttons and Restart butto | Default accent and persistence/restart behaviour not verified; Plus lock not shown. |
| CH-AC-04 | Liquid Glass appearance controls | OBSERVED | OFFICIAL_DEMO_OBSERVED | CH-VR-015, CH-VR-017, CH-VR-001, CH-VR-042 | Appearance LIQUID GLASS section: Glass (Regular/None), Tint (Regular/None), 'Glass reacts to touch' switch; TOP EDGE: preview with Blur / Solid / Off; glass mini player, tab bar, search field and cards in use. | No glass colour, fade/blur sliders or shader controls shown; glass values are demo state, not defaults. |
| CH-AC-05 | App-wide font | OBSERVED | OFFICIAL_DEMO_OBSERVED | CH-VR-015, CH-VR-016 | Appearance FONT section: horizontal cards 'San Francisco', 'New York', 'SF Mono', 'SF Rounded' each with 'Aa'; 'More fonts'; selecting a card changes preview typography; restart banner appears. font.webp shows a serif ly | Add a font file, Workshop fonts (Plus), Browse more fonts detail not shown; still provenance unconfirmed. |
| CH-AC-06 | Alternate app icons | OBSERVED | OFFICIAL_DEMO_OBSERVED | CH-VR-004 | App icon page: Spotify row; Chroma variants (Chroma, Chroma Flat, Chroma Dark, Chroma Cobalt, Chroma Mono, Chroma Rings, Chroma Palms, Chroma Palms Flat); Glass variants (Glass, White, Blue, Pink, Purple); Appearance row | Only 15 names seen in frames; '35' differs from C13's 41 alternates (U-08); selection/apply and Disco colours not shown. |
| CH-AC-07 | Player background and cover presentation | OBSERVED | OFFICIAL_DEMO_OBSERVED | CH-VR-029, CH-VR-016, CH-VR-043, CH-VR-034, CH-VR-038, CH-VR-021, CH-VR-003 | Portrait player: cover/artwork, title/artist, explicit badge, add button, progress with elapsed/remaining, shuffle/prev/play-pause/next/repeat, bottom row (quote, headphones, queue); background derived from artwork; land | Volume slider, device button, hold-cover sheet, full-screen cover option not shown; still details unconfirmed provenance. |
| CH-AC-08 | Animated covers and artwork | OBSERVED | OFFICIAL_DEMO_OBSERVED | CH-VR-009, CH-VR-028, CH-VR-010, CH-VR-026, CH-VR-027 | Animated covers: Graduation CD slides/spins/shows reverse printing; Graduation bear animation; Legends Never Die motion cover; lock-screen artwork wallpaper; lock-screen lyric background. | How covers are added/chosen/shared not shown; still provenance unconfirmed. |
| CH-AC-10 | Artist and album logos, logo editor, logo effects | OBSERVED | OFFICIAL_DEMO_OBSERVED | CH-VR-005, CH-VR-008, CH-VR-011, CH-VR-012, CH-VR-019, CH-VR-020, CH-VR-023, CH-VR-032, CH-VR-018, CH-VR-024, CH-VR-028, CH-VR-035, CH-VR-039, CH-VR-031, CH-VR-003 | Artist pages show artist-specific logos/wordmarks over header photos (BILLIEEILISH, dua lipa, Laufey script, Lana Del Rey gold script, ROSALÍA serif, HOZIER, Doja Cat script, POST MALONE). Album pages show album-title lo | Logo editor, background removal, recolouring, logo effects, community/share states not shown; artwork rights remain with artists/labels. |
| CH-AC-12 | Lock-screen styles | OBSERVED | OFFICIAL_DEMO_OBSERVED | CH-VR-026, CH-VR-027 | Lock screen shown in two states: lyric line as artwork on blurred cover background; full artwork wallpaper with media panel. | Style grid/picker and Plus lock not shown; only two styles/states visible; still provenance unconfirmed. |
| CH-AC-13 | Lyrics looks, text styles and lyric shaders | OBSERVED | OFFICIAL_DEMO_OBSERVED | CH-VR-021, CH-VR-016, CH-VR-043, CH-VR-034, CH-VR-038 | Lyrics typography: large bold sans-serif (landscape) and serif (font.webp) styles; active line white, surrounding lines blurred; active word/line emphasis; wand/effects button; page background from cover. | Style picker, lyric shader names/gallery, text-size controls not shown; still provenance unconfirmed. |
| CH-AC-17 | Small appearance and interface options | OBSERVED | OFFICIAL_DEMO_OBSERVED | CH-VR-001, CH-VR-015, CH-VR-004, CH-VR-042 | Small appearance/interface options observed: red/blue accent swatches, Automatic accent colour, TOP EDGE Blur/Solid/Off, Liquid Glass Glass/Tint/'Glass reacts to touch', font cards, App icon row, Tab bar options (Separat | Full 1.3 list of small options not shown; defaults not verified. |
| CH-MP-01 | Audio effects engine and controls | OBSERVED | OFFICIAL_DEMO_OBSERVED | CH-VR-013, CH-VR-014, CH-VR-006, CH-VR-007, CH-VR-030 | Audio effects page: Effects switch, Presets, Headphones, Preset per output, Output control (Post gain, Limiter threshold, Limiter release), Multiband compander, Bass boost, Equalizer (15-band curve, presets Flat/Bass/Lou | Effects switch is Off in sampled frames; no audio in clips, so audible processing unverified; Plus lock message not shown. |
| CH-MP-02 | Audio effect files (DDC, impulse responses, scripts) | OBSERVED | OFFICIAL_DEMO_OBSERVED | CH-VR-013, CH-VR-006 | Convolver card lists Impulse response 'Bathroom (Aalto Acoustics Lab, CC BY).wav', Optimization Original/Trimmed/Minimum phase, ViPER DDC 'Chroma Through The Wall.vdc >' and Liveprog. | Files page, imports, download state and file formats not shown; still provenance unconfirmed. |
| CH-MP-03 | Audio presets and preset library | OBSERVED | OFFICIAL_DEMO_OBSERVED | CH-VR-030 | Audio presets page: Browse/My presets; Search presets; Chroma presets (Bass boost, Vocal, Clarity, Warm; 'See all 23'); From the community (Popular/New/Favourites; heart counts); detail 'AirPods Pro 3 (Bass Boost)' with  | No Plus lock state visible; audio result not audible; list of all 23 not shown. |
| CH-MP-04 | AutoEq headphone corrections | OBSERVED | OFFICIAL_DEMO_OBSERVED | CH-VR-007, CH-VR-013, CH-VR-006 | Headphones page: search field, None option, scrollable headphone list with type and measurement credit (e.g., crinacle, HypetheSonics, DHRME, Innerfidelity), variants such as 'Apple AirPods Pro 2 (51dB + ANC)'; selection | Correction is not audible; download state/network not shown; still provenance unconfirmed. |
| CH-MP-05 | Speed, pitch and reverb | DOCUMENTED | SUPPLEMENTARY | CH-VR-038 | No speed/pitch/reverb controls visible. The file named speed-pitch.webp shows the player with a circular glass overlay and no sliders/values. | Filename is misleading; circular overlay unidentified (U-28); feature still documented from S6/S8 only. |
| CH-MP-06 | Per-song and per-output settings | OBSERVED | OFFICIAL_DEMO_OBSERVED | CH-VR-013, CH-VR-007, CH-VR-006 | Per-output preset row 'Preset per output — Off >' shown on Audio effects; selecting a headphone updates both Headphones and Preset per output. | Per-song/per-output persistence and settings UI not shown. |
| CH-MP-07 | Volume and output controls | OBSERVED | OFFICIAL_DEMO_OBSERVED | CH-VR-013, CH-VR-006 | Output control card (Gain and limiter, always on): Post gain -4 dB/0 dB, Limiter threshold -1 dB/-0.3 dB, Limiter release 100 ms. | Player volume slider, device/output picker and per-output behaviour not shown; values are demo states. |
| CH-MP-09 | Sing | DOCUMENTED | LOCAL_REFERENCE_PARTIAL | CH-VR-034, CH-VR-037, CH-VR-036 | sing.webp shows a right-side vertical fader with sparkle icon in the lyrics player; Spatial voice copy says 'With Sing on and AirPods in, it follows your head'. | No Sing toggle, model picker, download or vocal-level label shown; fader interpretation needs confirmation. |
| CH-MP-11 | Stage and spatial voice | OBSERVED | OFFICIAL_DEMO_OBSERVED | CH-VR-036, CH-VR-037 | Spatial voice page: dotted orbit/head preview, caption 'Preview. With Sing on and AirPods in, it follows your head', Spatial voice switch, Distance, Room, Back in front After, Instruments width; explanation of AirPods he | Venue selector/head-tracking controls from Stage not shown; relation to CH-SCR-047 Stage unresolved; Plus lock not shown. |
| CH-MP-13 | Sleep timer | DOCUMENTED | SUPPLEMENTARY | CH-VR-025 | A clock/timer icon appears in the Lock Screen queue/timer panel; no label or timer state. | Sleep-timer UI/options not shown; panel identity unresolved (U-29). |
| CH-MP-14 | Vibrations and Music Haptics | OBSERVED | OFFICIAL_DEMO_OBSERVED | CH-VR-044 | Vibrations page: pulsing ring visualizer, 'Tap it to feel button taps', BUTTONS section with Button taps switch (on) and Strength 100% slider. | Music Haptics, Follows and Tab bar taps controls not visible; haptic feel not verifiable from video. |
| CH-LS-01 | Word-by-word lyrics and karaoke | OBSERVED | OFFICIAL_DEMO_OBSERVED | CH-VR-021, CH-VR-016, CH-VR-043, CH-VR-034, CH-VR-038 | Karaoke lyrics in player/landscape: active line bright, previous/next lines blurred, word-level emphasis visible; tap-line seek not shown. | No line tap, multi-language, translation/pronunciation details shown. |
| CH-LS-03 | Lyrics translation | DOCUMENTED | LOCAL_REFERENCE_PARTIAL | CH-VR-043, CH-VR-016, CH-VR-034 | Translate (character) button and wand button visible on lyrics stills; translate.webp shows Czech lyrics but no legible translated line. | Translated text/provider/Plus state not shown; local still provenance unconfirmed. |
| CH-LS-06 | Lock-screen lyrics | OBSERVED | OFFICIAL_DEMO_OBSERVED | CH-VR-026, CH-VR-027 | Lock screen with current lyric line 'You can kiss a hundred boys in bars' and next line 'Shoot another shot, try to stop the feeling' over blurred cover background; second still shows full artwork and media panel. | Style picker, multiple lyric styles, Live Activity/Dynamic Island line not shown for this feature; local still unconfirmed. |
| CH-LS-07 | Landscape lyrics and player (Turn sideways) | OBSERVED | OFFICIAL_DEMO_OBSERVED | CH-VR-021 | Landscape split view: square cover with title/artist left, large lyric lines right, cover-derived dark background; controls auto-hide and appear on touch (rotated transport, progress, shuffle/repeat, queue/device/quote i | Plus gate not shown; cinema/other layout not shown; no audio. |
| CH-DA-04 | Listening stats | OBSERVED | OFFICIAL_DEMO_OBSERVED | CH-VR-040 | Listening stats page: 'November so far', 22 h 50 min, 812 plays · mostly The Weeknd; Week/Month/Year/All; date range with arrows; +152% vs October; Today 4 h 26 min; bar chart; Top artists and Top songs with minutes/play | Recap/archive/import and settings entry not shown; data shown is demo content. |
| CH-EI-02 | Live Activity | DOCUMENTED | LOCAL_REFERENCE_PARTIAL | CH-VR-025, CH-VR-026, CH-VR-027 | Media panels on the Lock Screen: 0:47 / -2:51, Good Luck, Babe! / Chappell Roan with waveform icon, star, prev, pause, next, AirPlay; a second still adds a dark queue/timer panel. lock-screen-lyrics.webp shows a system-s | Dynamic Island, separate Chroma Live Activity views (Lyrics/Queue/Controls) and app ownership are not confirmed; still provenance unconfirmed. |

### 6.2 Features with no visual evidence (46)

CH-MI-04, CH-MI-05, CH-MI-08, CH-MI-10, CH-MI-11, CH-MI-14, CH-MI-16, CH-MI-17, CH-MI-18, CH-MI-20, CH-AC-03, CH-AC-09, CH-AC-11, CH-AC-14, CH-AC-15, CH-AC-16, CH-MP-08, CH-MP-10, CH-MP-12, CH-LS-02, CH-LS-04, CH-LS-05, CH-LS-08, CH-LS-09, CH-LS-10, CH-DA-01, CH-DA-02, CH-DA-03, CH-DA-05, CH-DA-06, CH-DA-07, CH-EI-01, CH-EI-03, CH-EI-04, CH-EI-05, CH-EI-06, CH-EI-07, CH-EI-08, CH-EI-09, CH-EI-10, CH-EI-11, CH-AS-01, CH-AS-02, CH-AS-03, CH-AS-04, CH-AS-05

All 46 retain `visual_evidence.status = NONE` in the inventory and evidence register; they remain documented/inferred from non-visual evidence only.

### 6.3 Findings that changed previous conclusions or added precision

1. **23 research statuses upgraded** to `OBSERVED` from official demo clips (list above), taking OBSERVED from 11 to 34.
2. **Two screens and three screenshot rows added:** Spatial voice settings (`CH-SCR-079`, `CH-SS-056`) and Audio preset detail (`CH-SCR-080`, `CH-SS-013` mapping), App language (`CH-SS-054`), Listening stats (`CH-SS-055`).
3. **Font settings are inline in Appearance** (`font.mp4` shows San Francisco/New York/SF Mono/SF Rounded/More fonts cards and Liquid Glass controls in the same scroll view). A separate Fonts page is unconfirmed; `CH-SCR-035` is renamed and marked `OBSERVED_INLINE`. `font.webp` shows the font applied to lyrics, not the Font settings page.
4. **App icon picker shows `All icons 35`**, whereas C13 has 41 compiled alternates / 42 preview names; prior expectation was 41. 15 names are visible in sampled frames. The discrepancy (count UI vs compiled payload) remains open in U-08; protected icon payload was not decoded.
5. **Spatial voice is a distinct settings page** with an orbit preview, toggle and four sliders, not the stem mixer/Stage view; the relation to Stage and entry path remain unresolved (U-27). It was added as `CH-SCR-079`/`CH-SS-056` rather than forced into CH-SS-017.
6. **`speed-pitch.webp` does not show speed or pitch controls** (player with circular glass overlay); it cannot be used as evidence for CH-MP-05. The mismatch is U-28, and CH-MP-05 stays `SUPPLEMENTARY` only.
7. **Audio effects details are richer than strings alone:** Effects off, `Preset per output Off`, 15-band EQ presets Flat/Bass/Loudness/Treble/Vocal, Graphic EQ Response 127 points, Convolver file/optimization/ViPER DDC/Liveprog, Reverb, Crossfeed; presets `See all 23`; AutoEq variants and search; preset detail parameters and Apply→Applied.
8. **Lock-screen lyrics and queue/timer panel:** official clip shows a lyric lock screen with bold lyric lines and a media panel; `live-activity.webp` adds a lower Queue/timer panel whose identity is not clear and whose green accent differs from the official red accent (U-29). `lock-screen-lyrics.webp` shows no lyric text despite its filename; the clip is the stronger evidence for CH-LS-06.
9. **Listening stats page observed** (`November so far`, Week/Month/Year/All, date range, totals, bar chart, Top artists/songs); recaps/import/archive UI not shown, so CH-DA-03 evidence is unchanged and `CH-SS-028` is only `PARTIAL_EVIDENCE`.
10. **App language list observed** (10 languages, each `100% translated · Machine translated`, Automatic row, Help translate); switching behaviour/restart unverified.
11. **Local stills cannot be treated as official:** 0/38 remote poster hashes match; provenance unknown; they add supplementary/corroborating observations only and never upgrade feature status.
12. **Desktop IPA variants recorded** (U-26), including a 1.3.0 build not byte-identical to the workspace C13 reference; none was used to alter the C13 reference or feature evidence.

## 7. Confidence, evidence limitations and non-claims

**Confidence:**

- **High for the visible content, labels and demonstrated interactions of the 31 official clips.** Each is byte-identical to live chroma.pw media.
- **Medium for version applicability of official clips.** The homepage says built/tested on Spotify 9.2.4 and the 1.3.0 public release status is unresolved (U-01, U-02); the demo build is not stated. Clips could show 1.2.x, 1.3.0, or a newer unreleased build.
- **Medium/low for the 13 WebP stills.** They are visually usable but provenance, build and capture device are unconfirmed (U-25).
- **Low for all navigation paths not directly shown and for all runtime behaviour.**

**What the visual material does not establish:**

- No real-device Chroma 1.3.0 screenshots (0/56); no device model/iOS/scale metadata; no logical point measurements.
- No runtime verification of Chroma or Spotium; no audio output heard/measured; no persistence or server/network behaviour.
- No free vs Plus states (no lock badges or paywall screens visible); no sign-in/account/Plus screens; **no light-mode reference; no iPad/iPhone Duo reference; no onboarding; no error/loading/empty states; no dialogs/alerts/context menus; no Dynamic Island; no Android/other**.
- No full catalogues: 15 of 35 icon names visible; 23 presets not enumerated; full headphone/AutoEq list not shown; 10 languages shown; EQ presets 5 visible; Stage/stems, games, Ambient, Hub, Looks, shaders, Live, Shortcuts, gestures, Local Files, backup, compatibility alerts not shown.
- No implementation conclusions: visual evidence improves reconstruction requirements only; Spotium v4 implementation status remains unchanged (0 `VERIFIED_IMPLEMENTED`).

## 8. Missing evidence and prioritized additional captures

Coverage gaps by requested category: **light mode** — 0 references; **iPad** — 0; **iPhone Duo** — 0; **onboarding/first-run** — 0; **error/loading/empty states** — 0; **dialogs/alerts/context menus/sheets** — 0 (except inline banner in Appearance); **Dynamic Island** — 0; **Plus/free gates** — 0; **real-device screenshots** — 0; **incomplete settings sections**: Appearance (lower options/themes), Audio effects (free/locked state, per-output detail), Tab bar (shader/glass colour), Spatial voice (parent/Plus), Vibrations (Music Haptics/Follows/Tab bar taps); **missing interaction states**: toggle off/on pairs, preset edit/save, search results, downloads, model picker.

### 8.1 Prioritized screenshot requests

These are the most useful captures to request next. Rows already well represented by official clips are not repeated except where a specific missing state matters (e.g. Plus lock, saved state).

| Priority | Screenshot ID | Screen ID | Feature IDs | What must be visible | Why / uncertainty resolved |
|---:|---|---|---|---|---|
| 1 | CH-SS-001 | CH-SCR-025 | CH-MI-03, CH-AS-02 | Chroma Settings root, all sections, search field if present, Plus/lock markers | Only UI entry point not visually supported; confirms structure, settings search and gate placement; U-03, U-15, prior strings |
| 2 | CH-SS-002 | CH-SCR-027/028 | CH-AS-01, CH-AS-02, CH-AS-03 | Account/Plus page in signed-out and (legitimately) free/Plus states, purchase/pass rows | Zero account/Plus visual evidence; confirms pass UI and gate copy; U-09 |
| 3 | CH-SS-005 | CH-SCR-030 | CH-AC-01, CH-AC-02, CH-AC-03, CH-AC-04 | Themes page, light/dark variants, page colour options, apply/lock state | Themes/light mode completely unseen; resolves CH-AC-01 partial and light-mode gap; U-09, U-12 |
| 4 | CH-SS-006 | CH-SCR-031/032 | CH-AC-11 | Looks sheet cards, Heart, Make your own, paused-sharing notice, free/Plus states | Looks feature has no visual reference; U-13 |
| 5 | CH-SS-007 | CH-SCR-033 | CH-AC-12, CH-LS-06 | Lock-screen styles settings grid, lyric/artwork mode, Plus/lock state | Only one lock-screen style seen; no picker or gate; U-19; completes PARTIAL row |
| 6 | CH-SS-015 | CH-SCR-045 | CH-MP-05, CH-MP-06, CH-MP-07 | Speed, pitch, Pitch follows speed, reverb controls and values | `speed-pitch.webp` mismatch leaves CH-MP-05 without direct evidence; resolves U-28/U-16 |
| 7 | CH-SS-017 | CH-SCR-047 | CH-MP-10, CH-MP-11 | Stem mixer/stage view, stem names, venue selector, head tracking/room controls | Only Spatial voice page seen; stem list and Stage labels unresolved; U-06, U-27 |
| 8 | CH-SS-021 | CH-SCR-020 | CH-LS-02, CH-LS-08, CH-LS-09 | Lyrics sources sheet: roster/order, import/paste/remove, Sync and Share, locked alignment row | Source conflict U-05 and gate U-19 remain fully unresolved |
| 9 | CH-SS-016 | CH-SCR-046 | CH-MP-09, CH-MP-10 | Sing toggle, model choices for Sing/Stem mixer, download/remove, Studio | `sing.webp` only shows an unlabelled fader; model UI and gating unseen |
| 10 | CH-SS-009 | CH-SCR-036 | CH-AC-07, CH-MP-07, CH-MI-21 | Player settings page, music app style, cover/background/shader, animations, hides | Player settings page has no reference; U-15/U-20 |
| 11 | CH-SS-025 | CH-SCR-024 | CH-LS-06, CH-EI-02, CH-MP-13 | Live Activity on Dynamic Island and lock screen (Queue/Controls/Lyrics), timer controls, Plus/free state | Dynamic Island and timer/queue identity unresolved (U-29); current evidence mostly partial |
| 12 | CH-SS-035 | CH-SCR-002/004 | CH-MI-08, CH-MI-09, CH-AC-04 | Home tab shelves/top picks and Search results/suggestions (not only category grid) | Only Search category grid observed; Home redesign and search states missing |
| 13 | CH-SS-038 | CH-SCR-034 | CH-AC-06 | Full App icon grid with `All icons 35`/actual count and selection state | Resolves 35 vs 41 discrepancy context; U-08 |
| 14 | CH-SS-047 | CH-SCR-035 | CH-AC-05 | Font settings including `More fonts`, Add a font file, Workshop fonts (Plus) | Only inline cards observed; separate page/import/Plus unknown |
| 15 | CH-SS-046 | CH-SCR-071/072 | CH-MI-17, CH-MI-18 | iPad layout/player and iPhone Duo option | Zero iPad/Duo references; U-15 |

**Secondary requests (NOT_FOUND or specific missing states):** CH-SS-003/004 (Hub and Hub search, U-03), CH-SS-008 lower states (shader/glass colour controls), CH-SS-011 (hold-cover sheet), CH-SS-019/020 additional states (rhyme, meanings, pronunciation controls), CH-SS-023 (word timing/Plus), CH-SS-026 (Music Recognition), CH-SS-027 (Ambient), CH-SS-029 (playlist games, U-07), CH-SS-031 (Shortcuts/Control Center actions), CH-SS-032 (Chroma Live), CH-SS-033 (AirPods gestures), CH-SS-036 (Liked Songs blue look), CH-SS-040 (AutoMix Premium gate), CH-SS-048 (shaders/editor), CH-SS-050 (backup/export), CH-SS-053 (compatibility alert), plus any light-mode, iPad, onboarding, error/loading and lock-state screenshots.

## 9. Outstanding questions

### 9.1 New unknowns added

| ID | Question | Why unresolved | Impact | Resolve by |
|---|---|---|---|---|
| U-25 | What is the origin/build/device of the 13 WebP stills? | 600×1227, no `WhereFroms`, 0/38 SHA-256 matches with current remote posters; some show screens absent from official clips | Whether stills can ever be treated as official/1.3.0 evidence | Supply origin/capture metadata or replace with authorized captures |
| U-26 | What are the 5 Desktop IPA variants, and which is the canonical 1.3.0 reference? | `chroma-1.3.0.ipa` = `no-duo` (`84ddd866…`, Spotify 9.2.8) differs from workspace C13 (`23b7fa30…`); `only-duo` (`e2590cd8…`), `pweevee` (`8c69b6bb…`), `9tmvx3.ipa` (Spotify 9.1.90) and 1.2.0 kit copy; none executed | Which build/source is authoritative for 1.3.0 parity | Project-owner/maintainer clarification; authorized artifact review |
| U-27 | How does Spatial voice relate to Stage (`CH-SCR-047`) and what is its entry path/parent? | Official clip shows a Spatial voice settings page (toggle, Distance, Room, Back in front After, Instruments width) with Sing/AirPods caption; no parent/path/Plus lock; Stage remains a separate inferred screen | CH-MP-11/CH-MP-09 navigation, gate and parity scope | Real-device navigation screenshots, source/release notes |
| U-28 | Why does `speed-pitch.webp` show a player with a circular glass overlay and no speed/pitch controls? | Filename mismatches content; no controls/values visible; overlay function unknown | CH-MP-05 visual evidence and speed/pitch UI location | Real-device speed/pitch screenshots (CH-SS-015) |
| U-29 | What is the lower Queue/timer panel in `live-activity.webp`? | Lower dark panel with sliders icon, green `Queue` pill, timer icon and two rows; unclear whether Chroma Live Activity, system UI or another app; green accent differs from official red clips | Live Activity Queue/timer design and sleep-timer UI | Real-device Live Activity / lock-screen screenshots (CH-SS-025/031) |

### 9.2 Updates to existing unknowns

| ID | Update from this intake |
|---|---|
| U-08 | New evidence: icon picker UI reads `All icons 35` and shows 15 names in sampled frames, while C13 has 41 compiled alternates/42 preview names; discrepancy remains and protected payload was not decoded. |
| U-15 | 80 screens (2 new), 56 screenshot rows (3 new); 72 paths `INFERRED_UNCONFIRMED`, 5 `PARTIALLY_OBSERVED`, 2 `OBSERVED`, 1 `OBSERVED_INLINE`; 25 rows have some visual reference, 31 `NOT_FOUND`; 0 real-device captures. |
| U-16 | `effects.mp4` shows `Preset per output Off` and `Output control`; per-output storage/behaviour still unknown; speed/pitch remains unobserved (U-28). |
| U-19 | Lock-screen lyrics are visually confirmed in an official clip, but no Plus lock is shown; gate scope remains open. |
| U-20 | Partial lists now observed: 10 UI languages, 23 presets (not enumerated), five EQ presets, 35-icon label, 15 icon names, spatial-voice sliders; full catalogues remain incomplete. |
| U-01/U-02 | Desktop artifacts add 1.3.0 variants (`84ddd866…`, `e2590cd8…`, `8c69b6bb…`, all 9.2.8) and an older 9.1.90 build, but no release notes; release/target status remains unresolved (U-26). |
| U-13 | Spatial voice page now observed and clearly separate from the stem-mixer/Stage screen, but whether it is a Stage sub-page or a Sing-related page remains unresolved (U-27). |
| U-25/U-26 | New rows above. |

## 10. Preservation and traceability

- Original Desktop folder files were read only: no file in `~/Desktop/PwEevee UI's` was modified, renamed, moved or deleted. Hashes recorded in §2.3 and the evidence register were computed read-only.
- Reference artifacts (workspace C13 IPA `23b7fa30…`, C12 IPA, 1.2.0 kit `b40cc2d6…`, test IPA `9a613853…`) were not changed.
- No app source, resource, extension, build script, signing configuration, gate or Git history was changed; no commit, push, tag or IPA build was performed.
- `docs/detailed/research-and-evidence/chroma/screenshots/` remains empty.
- Every finding above cites `CH-VR-###` (files mapped in §2.4) and/or `S24`; machine-readable detail is in `outputs/chroma-evidence-register.json`. Screen/row/feature mappings are consistent across `chroma-screen-hierarchy.json`, `chroma-feature-inventory.json`, `chroma-feature-matrix.md`, `chroma-ui-specification.md`, `chroma-reconstruction-roadmap.md`, `spotium-v4-gap-analysis.md` and `chroma-research.md`.

## 11. Validation record (21 December 2026)

- JSON parse: all `outputs/*.json` pass.
- IDs: 85 features, 80 screens, 56 screenshot rows, 44 visual references (42 unique), 24 sources; sequential and unique; all mappings (screen ↔ visual ref ↔ screenshot row ↔ feature ↔ VR) resolve; no broken references found.
- Cross-document checks: feature inventory / matrix / research catalog / gap analysis / UI spec / test plan / unknowns counts consistent; v4 implementation statuses unchanged (0/6/22/9/12/29/7); research statuses 34 `OBSERVED`, 46 `DOCUMENTED`, 2 `INFERRED`, 3 `CONFLICTING`.
- Tables in all modified Markdown files checked for column consistency; local links/paths checked.
- `python3 scripts/branding-audit.py --quiet`: exit 0. `python3 scripts/verify-reconstruction.py`: exit 5, expected `BLOCKED`. `python3 scripts/verify-foundation.py out/chroma-1.3.0.ipa`: exit 5, expected compiled-only foundation blocked. No validation rules edited.
- Reference hashes unchanged (C13/C12/kit/test IPA); all 51 Desktop files re-hashed unchanged; `docs/detailed/research-and-evidence/chroma/screenshots/` empty; no source/build/signing/Git operations performed.

---

## 12. Phase 4 IPA forensics addendum (21 December 2026)

The five Desktop IPAs fingerprinted in §2.3 were extracted read-only and catalogued in `docs/detailed/research-and-evidence/chroma/chroma-ipa-forensics.md` (S25/S26; `outputs/ipa-forensics/`). This does not change any visual finding, screenshot status or research/v4 feature status.

- **U-26 partially resolved:** `chroma-1.3.0.ipa` and `chroma-1.3.0-no-duo.ipa` are byte-identical archives; their extracted payload — and `chroma-1.3.0-only-duo.ipa`'s — is file-for-file byte-identical to workspace C13 reference (`23b7fa30…`), differing only in 7 ZIP entry timestamps. `chroma-1.3.0-pweevee.ipa` differs only in the main dylib's two embedded WebP banners/lettering and signature; `9tmvx3.ipa` is legacy Taurus 0.60.6 on Spotify 9.1.90, not Chroma 1.3.0. Official authority/authorization remains open (U-30).
- **Artifact notes:** 16 component records `CH-IPC-001..016`; 4,871 extracted files with 0 errors/symlinks/extra files; every inspected Mach-O file `cryptid = 0`; no IPA was executed, rebuilt, re-signed or repackaged; compiled components remain proprietary. The 13 WebP stills' provenance (U-25) is unaffected by this artifact pass.
- **Preservation:** all 51 Desktop files and reference hashes remain unchanged; `docs/detailed/research-and-evidence/chroma/screenshots/` remains empty.
