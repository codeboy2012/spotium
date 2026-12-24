# Chroma 1.3.0 vs Chroma 1.2.0 — Version Comparison

**Date:** 21 December 2026
**Question answered:** What is known to be new or changed in Chroma 1.3.0 compared with the public Chroma 1.2.0 baseline, what components exist in 1.3.0 but not in the supplied 1.2.0 kit, and which parts cannot currently be reconstructed?
**Evidence nature:** Public official copy and release notes for 1.2.0; **no public 1.3.0 release notes, changelog, GitHub release or install offer were found on 21 Dec 2026**. Phase 2 found a first-party Patreon public post title **"Chroma 1.3.0 is out" (dated 2026-12-17, body locked)**; this confirms an announcement but gives no feature details or target version (S20). All 1.3.0 specifics come from the local compiled reference C13 (`out/chroma-1.3.0.ipa`, main dylib 1.3.0-beta.4, Spotify 9.2.8), its in-app What's New strings, prior read-only workspace artifacts, and one third-party AltStore beta.1 listing. Static evidence only; nothing was run on a device.

## 1. Artifact identity

| Item | Chroma 1.2.0 (public baseline, C12) | Chroma 1.3.0 (compiled reference, C13) |
|---|---|---|
| File | `out/chroma-1.2.0.ipa`; kit `out/spoti.pw-1.2.0-kit.zip` | `out/chroma-1.3.0.ipa` |
| IPA size / SHA-256 | 168,720,658 bytes; `7648319a…902ff9f3` | 174,006,779 bytes; `23b7fa30…a2ed29` |
| Kit size / SHA-256 | kit 118,084,424 bytes; `b40cc2d6…d28932fe` | No 1.3.0 kit exists in the workspace |
| Main dylib version | Chroma 1.2.0 | `1.3.0-beta.4` (string `Chroma 1.3.0 (https://chroma.pw)`) |
| Main dylib size / SHA-256 | 15,251,296 bytes; `73dfc87e…` | 19,059,088 bytes; `597068a7…e6d63198` |
| Spotify target | Spotify 9.2.4 (per public release notes, patcher, kit) | Spotify 9.2.8 (build 920802985) |
| Named Objective-C classes | 906 | 1,070 (1,056 `SG`/`SPT`-prefixed) per prior audit; net +164 |
| In-app What's New entries | 23 entries for 1.2.0 | 22 entries for 1.3.0 |
| Public availability | GitHub v1.2.0 release 3 Dec 2026; patcher offers “Chroma 1.2.0 for Spotify 9.2.4”; Patreon 1.2.0 post title 3 Dec 2026 | Phase 2: Patreon public post title **"Chroma 1.3.0 is out"** (index date 17 Dec 2026; body locked). **No public GitHub release, patcher offer, CHANGELOG entry, install link or release notes found**; public sources still present 1.2.0 as latest |

Reference hashes above were verified unchanged on 21 Dec 2026 (`shasum -a 256`). Clean-base note from prior audits: C12 = Spotify 9.2.4 base (`0cbca7e6…f9793`, 165,540,314 B); C13 = Spotify 9.2.8 base (`7d624cbd…fb87b`, 169,137,134 B).

## 2. Public Chroma 1.2.0 baseline

### 2.1 Official v1.2.0 release notes (GitHub, published 2026-12-03)

Source S6 (`https://github.com/skopevoj/spoti.pw/releases/tag/v1.2.0`):

- **Spotify 9.2.4 support.** Chroma 1.2 needs Spotify 9.2.4.
- **Podcasts in the redesign:** show and episode pages, and an episode player with skip 15, speed, a sleep timer, chapters, the transcript and the queue.
- **Covers:** hold an album's cover to pick what shows there — an animated cover from another edition, your own picture or clip — and animated covers can move everywhere, from the now playing bar to Home and Search.
- **Your own logos:** give any album or artist your own logo, still or animated, with an editor to remove the background, trim, recolour and resize it.
- **Sharing (Plus):** share your covers and logos, and pick from covers, logos and artist clips other people shared.
- **Tab bar and mini player free for everyone:** arrange the tabs and controls, and open the player out of the mini player.
- **Plus:** shaders around the tab bar; a landscape player with side-by-side and cinema layouts.
- **Player:** closer to the Music app — one sheet for background, cover and shader, a full-screen cover, and a devices button that shows what plays.
- **Lyrics:** hold the lyrics button to pick the song's lyrics source and adjust its timing.
- **Search/Home/Library:** search results take the top result's colour and suggest as you type; Home and Your Library can take the playing song's colours.
- **Pages:** album, playlist and artist pages get new header layouts with Liquid Glass controls; albums not out yet get a countdown.
- **Balance, icon, welcome, reports:** a left and right balance for each output in Audio effects, a Disco app icon, a new welcome screen, and a problem report offered after a screenshot or screen recording.
- **Fixes:** fewer crashes; no more freeze in Search on iOS 27.2; faster search results and lyrics; fixes for animated covers, album/artist/playlist pages, podcasts, queue, tab bar and mini player.

### 2.2 The 23 in-app 1.2.0 What's New entries (C12/C13 strings)

Sources S8/S14. Grouped by pre-release key:

| Key | Title | Copy / content summary |
|---|---|---|
| `1_2_0.free_tab_bar` | Tab bar for everyone | Chroma's own tab bar, its editor and the Music-app-style mini player no longer need Plus; shaders around the bar still need Plus. |
| `1_2_0_beta_1.own_logos` | Your own logos | Hold an album's title or artist's name to give it a still or animated logo from Photos or Files; with Plus you can share it, and shared logos come as a Community source. |
| `1_2_0_beta_1.animated_everywhere` | Animated covers everywhere | Album covers can move in the now playing bar and queue, artist pages, Home, Your Library and Search; switch on the Albums page. |
| `1_2_0_beta_1.page_headers` | Page headers | Album, playlist and artist pages pick a header layout, with Liquid Glass control switches and a Play button in the page's colour; artist pick on a card. |
| `1_2_0_beta_1.upcoming_albums` | Upcoming albums | Unreleased albums get the redesigned page with a release countdown. |
| `1_2_0_beta_1.balance` | Balance | Audio effects can shift sound left/right for each output (e.g., uneven AirPods without changing car/speaker settings). |
| `1_2_0_beta_1.look` | A fresh look | New welcome screen and new app icons; Jam, Private session and connection messages sit on small glass capsules. |
| `1_2_0_beta_1.more` | More | Your files plays WAV files; a settings backup brings downloaded audio presets along. |
| `1_2_0_beta_2.mini_player` | — | Music-app-style mini player can name the main artist, every artist or none, and show the cover as a square. |
| `1_2_0_beta_2.trim_recording` | Trim recordings | Screen recording in a problem report can be trimmed before sending. |
| `1_2_0_beta_3.covers` | Pick your covers | Hold an album's cover to choose an animated cover from another edition, your own picture/clip, or (Plus) one shared by others; the choice shows in lists; artist pages can play shared clips. |
| `1_2_0_beta_3.player` | — | Player looks more like the Music app: hold the cover for one sheet with background, cover and shader; cover can fill the screen; devices button shows what plays (AirPods, HomePod). |
| `1_2_0_beta_3.lyrics` | — | Hold the lyrics button to pick the song's source and shift timing; line-timed lyrics take word timing from another source when available. |
| `1_2_0_beta_3.tab_bar` | — | Chroma's own tab bar: arrange tabs and mini-player parts; pick mini-player controls; choose whether the bar shrinks when scrolling. |
| `1_2_0_beta_3.logo_editor` | Logo editor | Own logos can lose a plain background, be trimmed, take one colour and be resized. |
| `1_2_0_beta_3.playing_row` | Playing song | The playing song shows bars moving with the music on its number or cover in albums, playlists, artist pages and Liked Songs. |
| `1_2_0_beta_4.podcasts` | Podcasts | Show pages and episode player with skip 15, speed, sleep timer, chapters, transcript and queue. |
| `1_2_0_beta_4.landscape` | Landscape player | With Plus the player turns sideways: cover beside lyrics or cinema view, self-hiding controls; pick what turns under Turn sideways. |
| `1_2_0_beta_4.song_colours` | Song colours | Home and Your Library can take the playing song's colours as a slowly drifting background; toggle in Appearance; Home can hide the Friday shelves. |
| `1_2_0_beta_4.search` | Search | Results take the top result's colour, suggestions as you type, completion in the search field and a top-result card. |
| `1_2_0_beta_4.tab_bar` | Tab bar | Tab bar moves like the system's; player opens out of the mini player; fade/blur under the bar have sliders; Plus shader around the bar. |
| `1_2_0_beta_4.disco_icon` | Disco icon | A disco ball joins the app icons in eleven colours. |
| `1_2_0_beta_4.report` | — | After a screenshot or screen recording Chroma asks whether to report a problem with it; shaking the phone still works. |

The public GitHub release notes and the 23 in-app entries agree. Items 1.2.0 added to the earlier 0.50.0/0.51.0/1.0.0/1.1.0 baseline include: podcast redesign, cover picking and animated covers everywhere, own logos with editor and sharing, cover/logo/artist-clip community picks, free tab bar/editor/mini player, tab-bar shaders, landscape player, Music-app player sheet/full-screen cover/devices button, lyrics source picker/timing shift and word-timing merge, search colours/suggestions/top card, song colours, page header layouts, upcoming album countdown, audio balance per output, Disco icon, welcome screen and screenshot report prompt.

## 3. Chroma 1.3.0 additions and changes

### 3.1 The 22 in-app 1.3.0 What's New entries (C13)

Source S8/S14. There are **no** entries for alpha.2, alpha.3 or beta.3; only alpha.1 (9), alpha.4 (3), beta.1 (4), beta.2 (4) and beta.4 (2). One entry's message is missing from the extraction: `1_3_0_alpha_1.games.message` (title **Playlist games** is present; the key is followed directly by the next key in extracted order).

| Pre-release | Key | Title | Copy / content summary | Inventory IDs affected |
|---|---|---|---|---|
| alpha.1 | `music_recognition` | Music Recognition | With Plus, find the song playing nearby with the waveform button on Search or a tab of its own; its lyrics follow the music; every try is kept in Previous Finds. | CH-DA-01 (new) |
| alpha.1 | `light_theme` | Light theme | A light look for the redesign on the new Themes page, with album, playlist and artist pages coloured from their covers the way the Music app does it. Applying it comes with Plus. | CH-AC-01 (new) |
| alpha.1 | `liked_songs` | Liked Songs | Liked Songs has a blue look of its own, with buttons, filters and search field in Liquid Glass; pick the shade or turn it off on the Liked Songs page. | CH-MI-14 (new) |
| alpha.1 | `games` | Playlist games | **Message missing from extraction.** C13 keys name six games: Guess the Cover, Finish the Lyric, Pairs, Cover Puzzle, Guess the Song, Order by Year. | CH-DA-05 (new) |
| alpha.1 | `player` | — | Player background, text and controls drawn as the Music app draws them; karaoke lyrics pass line to line as it does; a cover the user added can fill the whole player. | CH-MI-21, CH-AC-07, CH-LS-01, CH-AC-08/09 |
| alpha.1 | `artists_albums` | Artists and albums | Artist pages can show albums, singles and compilations in rows of large covers with a round Play button; choose where artist photos and album covers come from, and in which order. | CH-MI-13, CH-MI-12, CH-AC-08 |
| alpha.1 | `home_tab_bar` | Home and tab bar | Top picks can show any of Home's shelves; shortcut tiles can leave Liquid Glass; tab bar and mini player can take a glass colour. | CH-MI-08, CH-MI-06, CH-AC-04 |
| alpha.1 | `hdr_shaders` | HDR shaders | On HDR screens, shaders made for HDR can shine brighter than white in the player and around the tab bar. Shaders come with Plus. | CH-AC-14, CH-AC-15 |
| alpha.1 | `hub` | Chroma Hub | Hub takes the look of the store on chroma.pw; Shared by You lists everything shared there with what is live and what waits for review. The Hub comes with Plus. | CH-MI-04, CH-MI-05 |
| alpha.4 | `stage` | Stage | Hear a song's instruments around you in a club, concert hall or arena; drag them where you like; with AirPods the band stays in place as you turn your head. Stage comes with Plus. | CH-MP-11 (new) |
| alpha.4 | `player` | Player | The line being sung can show over full-screen covers and clips; the X beside the title in some playlists can be hidden; Better animations turns the smooth song change on or off. | CH-MP-07, CH-MI-21, CH-AC-08 |
| alpha.4 | `tab_taps` | Tab bar taps | Tabs can give a light tap when pressed; turn it on with Tab bar taps on the Vibrations page. | CH-MP-14 |
| beta.1 | `sing_models` | — | Pick one model for Sing along and one for the Stem mixer, each shown by how clean and how fast it is, with Studio as the cleanest. Sing comes with Plus. | CH-MP-09, CH-MP-10 |
| beta.1 | `mini_player` | Mini player | Songs in the mini player move in depth as they change; a sideways swipe shows the next one coming in; turn off under Animated song changes. | CH-MI-06, CH-MI-21 |
| beta.1 | `player` | — | Spotify's AI chat button at the foot of the player can be hidden; playback faster than 1.2x no longer stutters. | CH-MP-05, CH-MI-21 |
| beta.1 | `safari` | Links from Safari | Turn on Open in Chroma among Safari's extensions, and Spotify links from Safari open in the app instead of the web player. | CH-EI-01 (new) |
| beta.2 | `word_timing` | Word timing | With Plus, the iPhone can time a song's lyrics word by word while it plays and share the timing so others get it too; turn on Time Lyrics Automatically on the Lyrics page or tap Sync and Share in the lyrics sources sheet. | CH-LS-09 (new) |
| beta.2 | `playlist_find` | Search in playlists | Search field on a playlist and in Liked Songs opens its search at once; pulling a playlist down from its top can open it with the keyboard up. | CH-MI-11, CH-MI-09 |
| beta.2 | `looks` | Looks | Hold the picture at the top of an artist or album page to pick a Look others made: a picture, a logo and an effect together. Heart liked Looks or make your own. Looks come with Plus. | CH-AC-11 (new) |
| beta.2 | `rhymes` | Lyrics | Words that rhyme in English songs can get a soft colour, one for each rhyme. Turn on with Highlight rhymes on the Lyrics page. It comes with Plus. | CH-LS-10 (new) |
| beta.4 | `sing` | Sing | The song plays on while Sing gets ready, then fades into the mix; the stem mixer and Stage open from a button at the bottom of the player. Sing and Stage come with Plus. | CH-MP-09, CH-MP-10, CH-MP-11 |
| beta.4 | `device_icon` | Device button | The player's device button can show Apple's icon for AirPods, HomePod or Mac while other buttons keep Spotify's; turn on Music app device icon on the Player page. | CH-MP-07 |

### 3.2 Confirmed new feature groups in 1.3.0 (not present in 1.2.0 public notes)

1. **Themes and light theme** (CH-AC-01; `SGRTheme`, Themes page, `/api/app/themes` per prior audit; applying Plus).
2. **Chroma Hub redesign + Shared by You** (CH-MI-04/05; Hub detail/maker/search, `/api/app/me/shared`, `/api/app/workshop/{home,item,people,search}` per prior audit).
3. **Playlist games** (CH-DA-05; six games, `SGGame*`/`SGCoverGame`; free, "With Music" needs Sing/Plus).
4. **Music Recognition / Shazam** (CH-DA-01; `SGSongRecognitionController`, `SGRecognizeSongIntent`, ShazamKit, `/api/app/song-recognition/*` per prior audit; Plus).
5. **Stage** and **Sing model choices** (CH-MP-11, CH-MP-09, CH-MP-10; `SGRStage*`, venue/head-tracking/spatial voice strings; Plus).
6. **Word timing + Sync and Share** (CH-LS-09; timing model download, `/api/app/lyrics-timing/*`; Plus).
7. **Rhyme highlighting** (CH-LS-10; `/api/app/rhymes/dictionary`; Plus, English only).
8. **Looks** (CH-AC-11; Looks classes/keys, `/api/app/looks/*`; Plus; sharing paused server-side).
9. **Logo effects** and logo shader compile (CH-AC-10; `/api/app/logo-shaders/compile`; Plus). Present in compiled C13, but the prior audit cites both C12 and C13 evidence, so whether logo effects first shipped in 1.2.0 or 1.3.0 is unresolved (U-13); the logo editor and personal logos are confirmed 1.2.0 features.
10. **HDR shaders** for player and tab bar (CH-AC-14/15; Plus).
11. **Open in Chroma Safari web extension** (CH-EI-01; `SpotifyGlassLinks.appex`, bundle `com.spotify.client.links`, `SGLinksHandler`, manifest v3; new bundle in C13, absent from C12 and kit).
12. **Liked Songs blue look** (CH-MI-14), **device button Apple icon option** (CH-MP-07), **search in playlists** (CH-MI-11), **AI chat button hiding**, **faster-than-1.2x playback fix** (CH-MP-05), **mini player depth/swipe changes** (CH-MI-06), **tab bar taps** (CH-MP-14), **artists and albums rows/sources** (CH-MI-13/12), **Home/tab bar glass colour** (CH-MI-08/06), **Music-app player drawing** (CH-MI-21/CH-AC-07).
13. **New C13 classes** per prior audit (examples, not exhaustive): `SGRTheme`, `SGHubSearch`/`SGHubDetail`/`SGHubMaker`, `SGGame*`/`SGCoverGame`, `SGSongRecognitionController`/`SGRecognizeSongIntent`, `SGRStage*`/`SGStageVenue`/`SGRSpatialVoiceScene`/`SGRSpatialVoiceRenderer`, `SGStemSeparator`, `SGRLyricsTimingPiece`/`SGRTimingLook`/`SGWaveSync`/`SGSongSync`/`SGAlignModelLoader`, `SGRKaraokeWord` rhyme support, `SGLook*` Looks classes, `SGDSPPresetStore`/`SGDSPPresetTile`/`SGDSPPresetsCell`/`SGDSPMyPreset`, `SGLocal*`/`SGLocalTags`/`SGLocalMatch`, `SGRLocal*`, `SGHeadTrainSheet`/`SGHeadTrySheet`, `SGRStageFader`, `SGSleepLength`.
14. **New API endpoints in C13** per prior audit: `/api/app/themes*`, `/api/app/looks/*`, `/api/app/workshop/{home,item,people,search}`, `/api/app/me/shared`, `/api/app/song-recognition/*`, `/api/app/lyrics-timing/*`, `/api/app/rhymes/dictionary`, `/api/app/logo-shaders/compile`. (Endpoint paths are string evidence; server behaviour was not tested.)
15. **What's New key families** grew from 159 families overall in C13; entries for 1.3.0 are 22 vs 23 for 1.2.0.

## 4. Artifact and component differences (C12 → C13)

| Measure | C12 / 1.2.0 | C13 / 1.3.0-beta.4 | Source |
|---|---|---|---|
| Main dylib size | 15,251,296 B | 19,059,088 B | S8/S9; verified 21 Dec 2026 |
| Named classes | 906 | 1,070 (+164) | S8/S10 |
| Extracted strings | — | about 23,467 unique strings beyond 1.2.0 | S10 (`CHROMA-PLUS-FEATURE-AUDIT.md`) |
| Spotify target | 9.2.4 | 9.2.8 | S8/S9 |
| Helper dylibs | `SpotifyGlassAutoMix.dylib`, `SpotifyGlassAutoMix26.dylib`, `SpotifyGlassAppGroups.dylib` | Same names and **byte-identical hashes** in C12, C13 and the kit (three of the five kit members that match C13) | S10 preservation report §2.1 |
| Safari Links appex | Absent from C12 and kit | Present: `SpotifyGlassLinks.appex`, 10 files, binary 66,752 B, 5 icon PNGs, `content.js` 1,886 B | S10 |
| Live Activity appex | `SpotifyGlassLiveActivity.appex`, 492,016 B C12 | Same bundle/executable, **492,048 B** C13 (+32 B) | S10 |
| Live Activity action metadata | 9 action entries in kit (prior audit) | **10 action entries** in C13 metadata | S10 |
| Host App Intents metadata | 9 `SG*` actions in kit | 9 host `SG*` actions (`SGLiveActivityActionIntent`, `SGLikeSongIntent`, `SGNextTrackIntent`, `SGPlayPauseIntent`, `SGPlayQueuedTrackIntent`, `SGPreviousTrackIntent`, `SGRecognizeSongIntent`, `SGSingIntent`, `SGSleepTimerIntent`); metadata differs from kit | S10 |
| LocalFilesShareExtension | Absent from 9.2.4 C12 | Stock Spotify 9.2.8 `LocalFilesShareExtension.appex` (not a Chroma extension) | S10 |
| Extensions total | 6 in C12 | **7** in C13 | S10 |
| Alternate icons | 41 icon entries (C12) | 41 phone/iPad icon entries; 206 `SGAppIcon` PNG assets (164 frames + 42 previews) | S10 |
| Component inventory | — | **230 expected Chroma C13 components = 225 added + 5 changed stock**; 278 delta entries; 48 removed stock files | S10 (`outputs/chroma-1.3.0-component-preservation-report.md`, `outputs/chroma-1.3.0-component-inventory.json`) |
| Licensing/protection | Kit has a protection profile with one decoder absent | Prior audit: 1 decoder missing from kit; not modified | S10 |

## 5. What the 1.2.0 kit lacks (relative to 1.3.0)

The supplied `out/spoti.pw-1.2.0-kit.zip` is a 1.2.0/Spotify 9.2.4 package. It is **not** a 1.3.0 implementation and must not be presented as one.

- **Kit contents:** 54 files/members; only **5 of 54** members match C13 by SHA-256 — the three helper dylibs (`SpotifyGlassAppGroups.dylib`, `SpotifyGlassAutoMix.dylib`, `SpotifyGlassAutoMix26.dylib`) and two `version.json` metadata files; the main dylib differs completely (different size, classes, version, Spotify target); the kit's 42 packaged icon blobs match **0 of 42** of the kit's own declared hashes (protected payload with no decoder in the kit) and the kit's icon blobs do not match C13 (S10).
- **Missing entirely from the kit:** the 1.3.0 main dylib (all 1.3.0 classes, strings, settings, gates and endpoints); `SpotifyGlassLinks.appex` (Open in Chroma); the stock Spotify 9.2.8 `LocalFilesShareExtension.appex`; C13 Live Activity appex bytes and its extra action metadata; host App Intents metadata differences; the C13 icon payload set and whatever else the prior component inventory classifies as Chroma-added (225 added + 5 changed stock components expected for C13); the protection-profile decoder already noted missing from the kit.
- **Consequences:** every feature marked in `chroma-research.md`/`chroma-feature-inventory.json` as introduced in 1.3.0 (CH-AC-01 themes, CH-DA-01 Music Recognition, CH-DA-05 games, CH-AC-11 Looks, CH-LS-09 timing, CH-LS-10 rhymes, CH-MP-11 Stage, CH-EI-01 Open in Chroma, CH-MI-14 Liked Songs blue look, plus 1.3 changes to CH-MP-09/10 Sing models, CH-MP-07 device icon, CH-MI-04/05 Hub/Shared by You, CH-AC-14/15 HDR shaders) **cannot currently be reconstructed from the supplied materials**. Their strings/keys can inform a specification and screenshot review, but no source exists for them.
- **Also missing from the kit (1.2.0-era 1.3 dependencies):** Chroma server contracts and assets (Hub, Looks, timing, ambient catalog, live sessions, themes, recognition, rhymes, logo-shader compile), model files for Sing/stems/word timing, and any 9.2.8-compatible source. The 1.2.0 kit's main dylib targets Spotify 9.2.4 hooks, so even its 1.2.0 behaviour is not evidence of 9.2.8 runtime compatibility.

## 6. Features that cannot currently be reconstructed

| Area | Feature IDs | Why blocked now |
|---|---|---|
| Compiled Chroma-only core | CH-MI-04, CH-MI-05, CH-MI-14, CH-MI-16, CH-MI-19, CH-MI-21; CH-AC-01, CH-AC-05, CH-AC-08, CH-AC-09, CH-AC-10, CH-AC-11, CH-AC-12, CH-AC-13, CH-AC-14, CH-AC-15, CH-AC-16; CH-MP-01, CH-MP-02, CH-MP-03, CH-MP-04, CH-MP-06, CH-MP-08, CH-MP-09, CH-MP-10, CH-MP-11; CH-LS-05, CH-LS-06, CH-LS-09, CH-LS-10; CH-DA-01, CH-DA-02, CH-DA-03, CH-DA-05, CH-DA-07; CH-EI-05, CH-EI-06, CH-EI-08; CH-AS-01, CH-AS-02, CH-AS-03, CH-AS-04 | No Chroma source; not in the 1.2.0 kit; several need server APIs/assets; AutoMix helper dylibs are compiled binaries that cannot be rebuilt from the kit |
| Server-backed Plus/cloud features | Hub search/Shared by You, Looks, timing share, ambient catalog/files, Chroma Live (`/api/app/live/*`), themes, logo-shader compile, recognition, rhyme dictionary, account/Plus checks | Server contracts and content are not in any available source; must not be imitated or bypassed |
| Device-only pieces | Sing/stem/word-timing models; Live Activity and Safari extensions at 1.3.0 bytes; 1.3.0 icon payload | Not in kit; compiled C13 versions exist only in the reference IPA, which this project must not copy without permission and separate reconstruction records |

## 7. Version and target conflicts

| Claim | Source A | Source B | Status |
|---|---|---|---|
| Latest public Chroma version | Official homepage/GitHub releases/patcher: **1.2.0** for Spotify 9.2.4 (S1, S4, S6) | Local C13 reference: **1.3.0-beta.4** for Spotify 9.2.8 (S8) | Open (U-01) |
| 1.3.0 for Spotify 9.2.4 | Third-party AltStore listing: `chroma-1.3.0-beta.1-spotify-9.2.4-build30`, published 2026-12-08 (S11) | C13: beta.4 requires Spotify 9.2.8 (S8) | Open (U-02); third-party build not inspected |
| Official 1.3.0 notes | None found on GitHub, patcher, CHANGELOG or Patreon public index (S4, S6, S7, S12) | C13 contains 22 1.3.0 in-app entries including alpha.1–beta.4 (S8/S14) | 1.3.0 exists as compiled beta; no official public announcement found |
| 1.3.0 kit/source availability | None public | Prior note: public repo source only up to 0.22.0/0.23.0-beta; kit is 1.2.0 | Blocked |
| 1.3.0 beta naming | C13 dylib `1.3.0-beta.4`; entries for alpha.1, alpha.4, beta.1, beta.2, beta.4 | No alpha.2/alpha.3/beta.3 entries; AltStore build is beta.1 | Informational; beta.3 and alpha.2/3 either had no What's New entries or were not included in the string extraction |

## 8. Mapping to the inventory

All 22 in-app 1.3.0 entries are reflected in the 85-feature inventory (see the "Inventory IDs affected" column in §3.1). New 1.3.0 features have `applies_to: ["1.3.0-beta.4"]`; changed features that also existed in 1.2.0 have `applies_to: ["1.2.0", "1.3.0-beta.4"]` and record their introduction history in the "Introduced" field. `chroma-unknowns.md` lists every unresolved point from this comparison (notably U-01, U-02, U-04, U-06, U-07, U-08, U-11).


## 9. Phase 2 measured differences and release-status update (21 December 2026)

All figures below were re-derived read-only from `out/chroma-1.3.0.ipa` and `out/chroma-1.2.0.ipa` (extracted to `/tmp` temporarily) and the kit.

| Metric | C12 | C13 | Delta | Evidence |
|---|---:|---:|---:|---|
| Top-level Objective-C classlist entries | 906 (889 `SG`) | 1,070 (1,056 `SG`) | +164 net: **+190 added, −26 removed** | `otool -ov` `__objc_classlist` name entries |
| Unique `spotifyglass.*` literal keys in strings | 658 | 731 | +73 | `strings -a` extraction |
| Unique `/api` path literals new in C13 | — | 23 new paths | Looks, logo-shaders, logos, lyrics-timing, me/shared, rhymes, workshop families | `strings -a` extraction; list in `chroma-component-architecture.md` §3.1 |
| Extensions | 5 appex | 7 appex | + SpotifyGlassLinks (new) and stock LocalFilesShareExtension (9.2.8) | IPA `PlugIns` |
| Main dylib | 15,251,296 B | 19,059,088 B | +3,807,792 B | component inventory |
| Kit members matching C13 | — | 5 of 54 | 3 helper dylibs + 2 `version.json` | kit manifest |
| Kit icon hashes | 0/42 match declared | — | 41 blob sizes match declared; high-entropy protected payload; IV/format=2/profile=1; not decoded | `chroma-component-architecture.md` §4 |

**New C13 classes (190) and removed classes (26):** full lists are in `chroma-component-architecture.md` §8. The delta includes alignment/timing (`SGAlign*`, `SGAWord`, `SGATables`), Hub/store (`SGHub*`, `SGStore*`, `SGShared*`), Looks (`SGLook*`, `SGRLook*`), games (`SG*Game*`), Stage/Sing (`SGRStage*`, `SGRSing*`), themes/Liked look (`SGRTheme*`, `SGRLikedBackdrop`), player polish (`SGRPlayerChange*`), recognition (`SGSongRecognition*`, `SGWaveSync`), and logo shader classes (`SGLogoShader*`). Removed include old mixer/vocal/SpatialVoice classes, old store headers and old logo upload classes.

**Public availability (Phase 2):** Patreon public post title "Chroma 1.3.0 is out" dated 17 Dec 2026 (S20); body locked. No public GitHub release/tag, CHANGELOG entry, patcher offer or source exists for 1.3.0; the patcher still offers 1.2.0 for Spotify 9.2.4. A third-party AltStore build labelled 1.3.0-beta.1 for Spotify 9.2.4 (8 Dec 2026) remains uninspected. U-01/U-02 remain open.

**Kit icon mismatch (Phase 2):** see `chroma-research.md` §8 C-02 and `chroma-component-architecture.md` §4. The cause is narrowed to protected payload/manifest representation, not extraction/compression; unproven without decoding.
