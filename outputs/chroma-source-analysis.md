# Chroma 1.3.0 — Public Source Analysis

**Date:** 21 December 2026  
**Subject:** Public repository `skopevoj/spoti.pw` (default branch `main`) and its applicability to the Chroma 1.3.0 feature inventory.  
**Nature:** Read-only research. No repository was cloned, modified or built. No sign-in, paywall or licence-restricted content was accessed.  
**Key finding up front:** the public source is **Chroma 0.22.0 / 0.23.0-beta lineage**, not 1.2.0 or 1.3.0. The README states: “Since 0.50 Chroma is developed in a private repository; the source here is that of 0.22.0 and the 0.23.0 beta.” It is useful as the base-lineage reference and for reading public implementations of base features. It is **not** a source for 1.3.0-only features, Plus gates, server contracts, models, extensions or the 1.3.0 UI.

## 1. Repository identity and scope

| Item | Finding | Source |
|---|---|---|
| Repository | `https://github.com/skopevoj/spoti.pw`, default branch `main`, created 2026-09-07 | S5, S21 |
| `version.txt` / public tree | 0.22.0. Repository README was updated for the Chroma 1.2 name; code is 0.22.0-era | S5, S21 |
| Licence | **PolyForm Strict License 1.0.0** from 0.50 onward; releases up to 0.21.1 stay GPL-3.0; `vendor/` and `.agents/` keep their own licences | S5, S21 |
| CLA | Version 1.0 between contributor and Vojtěch Škopek; copyright assignment (2.1) or exclusive perpetual licence (2.2), owner may license contributions under any terms (2.3), no payment (4) | S21 |
| Public release history | v0.18–v0.23.0-beta (Sep 2026) through **v1.2.0 (3 Dec 2026)**; no v1.3.0 release or tag on GitHub | S6, S21 |
| Tags | `v1.2.0`, `v1.0.0-beta.1`, `v1.0.0-beta.2`, `v0.51.0`, `v0.51.0-beta.1`, `v0.50.0` all point to commit `425d68b` (`version.txt` 0.22.0); release-please tags were re-pointed | S21 |
| Public commits | Latest visible functional history ends around 2026-10-05 (`bfdd02b` merge, `879d69d` build-from-patcher, `099dd05` README for 0.50); repo `pushed_at` shows later docs activity | S21 |
| `CHANGELOG.md` | Release-please generated; ends at **0.22.0** | S7 |
| Private distribution | AGENTS.md: “Releases are made in the private repo, which publishes them here with the `.deb` and the kit that `build-ipa.yml` and chroma.pw/patch patch IPAs with.” | S21 |
| Public 1.3.0 status | Patreon public title “Chroma 1.3.0 is out” (dated 2026-12-17); no public GitHub release, changelog, install offer, source or kit. Patcher still offers 1.2.0 for Spotify 9.2.4 | S20, S4, S6 |

**What this means:** public code can support a *base-lineage* reconstruction and can be read for behaviour/API patterns. It cannot supply the compiled-only 1.3.0 delta, and PolyForm Strict forbids modifying, reusing or redistributing the code without permission. Any use in Spotium v4 needs explicit authorization and must respect the separate `vendor/` licences.

## 2. Repository structure, build, CI and dependencies

| Area | Findings |
|---|---|
| Top level | `.agents/skills/`, `.claude/skills/`, `.github/`, `docs/`, `extension/`, `harness/`, `ipa/`, `plist/`, `scripts/`, `tweak/`, `vendor/`, `Makefile`, `CHANGELOG.md`, `CLA.md`, `LICENSE`, `README.md`, `version.txt`, release-please configs |
| Source layout | `tweak/Sources/{Core,Settings,Shared,Native,Redesigned,App,Diagnostics,Headers}` with the same layer rule (`Core <- Settings <- Shared <- Native \| Redesigned <- App`) used by Spotium |
| Build | Theos `tweak/Makefile`: `TWEAK_NAME := spotifyglass`; globs `.m/.x/.swift`; frameworks `UIKit QuartzCore UniformTypeIdentifiers MediaPlayer CoreImage AudioToolbox AVFoundation CoreHaptics Accelerate`; LOGOS internal generator; links vendored `vendor/audio/build/ios/libsgaudio.a`; runs `scripts/check-layers.sh`; version from `version.txt`; filter `com.spotify.client` |
| Plist override | `plist/liquid-glass.plist`: `UIDesignRequiresCompatibility=false`, `NSSupportsLiveActivities=true`, `NSSupportsLiveActivitiesFrequentUpdates=true` |
| Scripts | `pipeline.sh`, `build-extension.sh`, `merge-appintents.py`, `insert-dylib.py`, `install.sh`, `install`, `extract-flags.py`, `record-trees.py`, `record-session.py`, `dump-log.sh`, `check-layers.sh` |
| CI workflows | `.github/workflows/build-ipa.yml` (manual `workflow_dispatch`, inputs `ipa_url` + `upload_method`, hides URL, installs Theos + pyzule-rw, calls `make release`, uploads IPA) and `cla.yml` |
| Dependency manifests | No `Package.swift`, `Podfile`, `package.json`; Theos Makefile + `vendor/audio` own Makefile. Vendored C: libbs2b, WDL EEL2, eel2-parser/nseel, own DSP code. AutoFLEX `.deb` in `vendor/` |
| Extensions | `extension/AppGroups/AppGroups.m`; `extension/LiveActivity/{Info.plist,LiveActivityWidget.swift}`. **No Safari extension** in the public tree |
| Resource bundles | No `.bundle` or asset catalogs; SF Symbols via `SGSymbolView`/`SGRGlyph`; fonts are system fonts in base; DSP file libraries under `Documents/spoti.pw/Audio effects/{Convolver,DDC,Liveprog}` |
| Public harnesses | `harness/` contains album, artist, audio-effects, audio-effects-page, donate (historical), glass, haptics, haptics-page, library, lockart, lyrics, menu, morph, pitch, player, playlist, speed, tabbar, update and `download-mock.h` |
| Credits | cyan (inject), Theos (build), FLEX/AutoFLEX (inspector), AutoEq (headphone corrections); C13 additionally credits libbs2b, webgl-noise, kawarp, Spleeter, WDL, fluentui-emoji, SFSymbols, SCNet, monocypher in strings |

## 3. Public source map by feature area

| Area | Public files / classes / functions | Responsibility | Dependencies / entry points | Applicability to 1.3.0 |
|---|---|---|---|---|
| Lyrics providers | `Shared/LyricsSources/`: `LyricsSources.{h,m}` (`SGLyricsProvider`, `SGLyricsResult`, `SGLyricsQuery`, `SGLyricsAllProviders()`, `SGLyricsFetch/Prefetch/MayHave`, `SGLyricsForcedFlag`, `SGLyricsTranslationLanguages()`), `BiniLyrics.m`, `Musixmatch.m`, `Unison.m`, `NetEase.m`, `LrcLib.m`, `SGTTML.m` (`SGTTMLLines`), `LyricsSourcesPage.m`, `LocalLyrics.*` | Provider registry and fetching; Apple TTML with second voice/backing vocals/translation/word-timed pronunciation; ordered source page; local/imported lyrics | Keys `spotifyglass.lyricsProviders`, `…lyricsAllTracks`, `…lyricsCredit`, `…lyricsTranslationLanguage`; `LyricsHook.x` swaps into Spotify `color-lyrics`; harness `lyrics` | **Base only.** Public roster: BiniLyrics, Musixmatch, Unison, NetEase, LRCLIB (+ Local). C13 adds/references Spicy Lyrics, KuGou, QQ Music, Genius meanings and changed order; 1.3 word timing/alignment is absent publicly |
| Karaoke rendering | `Shared/Lyrics/Lyrics.h` (`SGKaraokeLine`, `SGKaraokeWord`, `SGKaraokeTiming`, `SGKaraokeAlign`, `SGKaraokeLeadLine`, `SGKaraokeAlignVoices`, `SGKaraokeLinesFromBody`, `SGKaraokeEstimatedLines`, `SGKaraokeStaticLines`), `KaraokeTiming.m`, `KaraokeSource.x`, `LyricsSettings.m`; `Redesigned/Lyrics/{SGRKaraokeView.m,KaraokePage.x,LyricsPage.x,LyricsText.*,LyricsTextSettings.m}`; `Redesigned/Player/PlayerLyrics.x`; `Native/Lyrics/LyricsPage.x`, `Native/Player/LyricsCard.x` | Word/line timing model, alignment helpers, RTL/CJK joining, karaoke renderer, settings, native/redesigned presentation | Player clock; keys under `spotifyglass`; harness `lyrics` | **Base plus partial 1.2/1.3 lineage.** 1.3 adds lyric shaders, rhyme highlighting (Plus), word timing model/Sync and Share, lock-screen styles, landscape Plus layouts; absent publicly |
| Translation / pronunciation | `SGTTML.m` translation/pronunciation fields; `SGLyricsTranslationLanguages()` (30 tags); `LyricsTextSettings.m`; `Shared/LyricsTranslation/*` | Target-language selection; line translation/romanized presentation | User key/third-party APIs in full build | **Base partial.** Musixmatch community + Gemini user-key translation and `Highlight rhymes`/pronunciation toggles are compiled/private-documented |
| Line meanings | `Shared/LyricsMeanings/{Meanings.h,Meanings.m}` (`SGLyricsMeaning`, `SGLyricsMeaningsFor`, `SGLyricsMeaningsLevel`, `spotifyglass.lyricsMeanings`), `Redesigned/Lyrics/MeaningSheet.{h,m}` | Genius meanings by text match, cached; sheet UI | Genius web endpoints; per-track cache | **Base lineage**, likely carried into 1.3.0 |
| Lock-screen lyrics / artwork | `Shared/LockScreenLyrics/LockScreenLyrics.x`; `Shared/LockScreenArtwork/{LockScreenArtwork.x,.m,.h,LockScreenArtworkSettings.m,SGCanvas.*,SGAppleArtwork.*,SGArtworkFile.*}` | Current lyric line in now-playing; Canvas and Apple Music animated cover; cache; settings | MediaPlayer now-playing; Canvas/Apple endpoints; harness `lockart` | **Base partial.** 1.3 lock-screen styles/Workshop and Plus gating are absent publicly |
| Live Activity / sleep timer / App Intents | `Shared/LiveActivity/{LiveActivity.h,LiveActivity.x,LiveActivityBridge.swift,LiveActivityShared.swift,LiveActivitySettings.m}`; `extension/LiveActivity/*`; `scripts/merge-appintents.py` | Poll player, push ActivityKit state, shared attributes + tap intents, widget views, App Intents metadata merge | ActivityKit/WidgetKit; bundle `com.spotify.client.liveactivity`; sleep timer lives in Live Activity panel in base | **Base partial.** 1.3 adds 10 action entries, sleep timer changes, Siri/Shortcuts Plus actions (`SG*` intents) absent publicly |
| Audio effects / DSP | `Shared/AudioEffects/`: `AudioEffects.{h,x}`, `SGDSPEngine.{h,m}`, `SGDSPFilters.m`, `SGDSPReverb.m`, `SGDSPDynamics.m`, `SGDSPTone.m`, `SGDSPConvolver.*`, `SGDSPLiveprog.m`, `SGDSPCrossfeed.m`, `SGDSPEffects.h`, `SGDSPCurveView.*`, `AudioEffectsApply.h`, `AudioEffectsPage.h/.m`, `AudioEffectsSettings.m`, `AudioEffectsLibraryPage.m`, `AudioEffectsFiles.m` | 15-band EQ, AutoEq GraphicEQ, compander, bass boost, convolver, ViPER DDC, Liveprog EEL2, reverb, stereo widening, crossfeed, tube/analog modelling, limiter; audio unit hook | Rebinds `AudioOutputUnitStart`, render notify on RemoteIO; keys `spotifyglass.dsp.*`; vendored `vendor/audio`; harnesses audio-effects | **Base present; 1.2/1.3 additions partial/absent.** Public source has extensive DSP; Plus gate, preset store/community endpoint, waveform/Stage/Sing hooks and 1.3 changes are not in public snapshot |
| Speed/pitch | `Shared/Player/SpeedPitch.{h,x}`, `SpeedPitchMenu.x`, `SGTimePitch.{h,m}` | AVAudioUnitTimePitch between mixer and RemoteIO; menu | Player/audio hooks; harnesses pitch/speed/menu | **Base present.** 1.3 per-song/per-output behavior and gate scope not in public snapshot |
| Haptics | `Shared/Haptics/{Haptics.h,HapticsSettings.m,ControlHaptics.x,MusicHaptics.x,SGFeedback.m,SGMusicAnalyzer.h/.m}` | Control feedback, Core Haptics following audio, strength/Follows | Audio hook; harnesses haptics | **Base present.** 1.3 `Tab bar taps` and changed options are C13-only |
| Tab bar / editor | `Native/Navbar/{Navbar.x,NavbarLayout.m,NavbarSettings.m,TabBarHooks.x}`; `Redesigned/Navbar/{TabBar.x,Navbar.x,NavbarLayout.m,NavbarSettings.m,SearchField.x}`; `Settings/SGOrderPage` | Glass tab bar, layout/order, search field, "Hide labels", add tab with Encore glyphs | Harness tabbar; keys; language change resets order per docs | **Base present.** 1.2 free-for-everyone and 1.3 glass colours/tab-bar shaders/navigation changes are not in public snapshot |
| Redesigned pages | `Redesigned/{Home,Search,Library,Playlist,Album,Artist,Player,NowPlayingBar,Kit}/…` (e.g., `HomeCards.x`, `HomeSections.x`, `HomeTiles.m`, `SearchCards.x`, `LibraryRows.x`, `PlaylistHeader.x`, `AlbumField.x`, `ArtistSections.x`, `PlayerMorph.x`, `PlayerGestures.x`, `PlayerScroll.x`, `SGRGlass.m`, `SGRPalette.m`, `SGRTokens.m`, `SGRRestyle.m`, `SGRFlow`, `SGRHeaderInfo`, `SGRActionRow`, `SGRDownload`) | Redesigned Liquid Glass pages and shared kit; Native counterparts under `Native/` | Layer rule; Spotify view hooks; harnesses album/artist/library/playlist/player/morph | **Base present, 1.2/1.3 changes absent.** C13 adds ~190 classes across pages, Hub, themes, games, recognition, Stage, etc. |
| Appearance | `Native/Appearance/{Accent.x,Amoled.x,EdgeEffect.x,Repaint.*,Appearance.h,AppearanceSettings.m}`; `Native/Home/HomeGradient.x`, `HomeGradientChoices.m`; `Redesigned/Kit/{SGRAccent.x,SGRAmoled.x,SGRPalette.*,SGRTokens.*,SGRRestyle.m,SGRGlass.m,SGRGlassDesign.x}` | Accent, AMOLED, edge effect, repaint, home gradient, glass palette/tokens | Separate native/redesign keys and classes | **Base present.** Themes/light theme, page colour themes, Looks, app icons, app font, custom shaders, HDR are absent publicly |
| Covers / logos | Base lock-screen artwork + artwork hooks; C13 classes `SGRCoverScheme/Source`, `SGLook*`, `SGRLogoEffect*`; public has no custom cover/logo editor | — | — | **Absent from public snapshot** (1.2/1.3 additions) |
| Hub / Workshop / UI search | No public source files; only website and media | — | — | **Absent** (private); C13 classes/endpoints listed in component doc |
| Sing / stems / Stage / AutoMix | No public source files; PR #170 touched `SGSingController.m` historically; docs media only | — | — | **Absent** (private); C13 classes/helpers listed in component doc |
| Local Files | No public Local Files module (base had local file playback limitation fixes only) | — | — | **Absent** (1.2/1.3 additions) |
| Stats / Recaps / Ambient / Games / Recognition | No public module; media only | — | — | **Absent** (post-0.22 additions) |
| Account / Plus / privacy / problem reports | No account/Plus gate in public tree; no report module (welcome tour links to bug reporting; diagnostics only) | — | — | **Absent / private.** Prior audit (S10) maps 103 `plusLocked` call sites in C13 |
| Settings backup / updates | `App/About/Backup.m` (`SGExportSettings`, `SGImportSettings`); `App/About/{Update.m,UpdatePage.m,UpdateNotice.m,Licenses.m,Signing.m,Usage.m}`; diagnostics `Diagnostics/*` | Local JSON export/import `{mod, spotify, settings}`, restart; update check/notice/licenses/signing/usage | `spotifyglass.*` keys; harness update | **Base present.** Chroma cloud backup (`/api/app/settings-backup`, Plus) and 1.3 What's New rows absent publicly |
| App language / welcome | No language feature in public source; `App/Onboarding/{Tour.m,Onboarding.x}` exists | Tour/welcome only | — | **Absent** (ten languages added later); tour base exists |
| Landscape player | No landscape-named file in public tree | — | — | **Absent** (1.2/1.3 addition; Spotium has its own) |
| Safari extension | No Safari extension in public tree | — | — | **Absent** (new in C13) |

## 4. Feature-by-feature public-source applicability (all 85 IDs)

Status values: `BASE_PRESENT` (public 0.22-era source has directly relevant base code), `BASE_PARTIAL` (some base code, later parts absent), `ABSENT_PUBLIC` (no relevant public source; compiled/private/release-note only), `MEDIA_ONLY` (marketing image only).

| ID | Public source applicability | Public files / evidence (if any) |
|---|---|---|
| CH-MI-01 | BASE_PRESENT | `Redesigned/*`, `Redesigned/Kit/*`; README/AGENTS two-look rules |
| CH-MI-02 | BASE_PRESENT | `Native/*`; README iOS 16.1+ |
| CH-MI-03 | BASE_PRESENT | `Settings/{SGPage,SGPageStyle,SGModPage,SGGlowSwitch,SGOrderPage}`, `App/ModSettings.x`, `App/Pages.m` |
| CH-MI-04 | ABSENT_PUBLIC | No Hub/Workshop source; `docs/media` only |
| CH-MI-05 | ABSENT_PUBLIC | No Hub search source |
| CH-MI-06 | BASE_PRESENT | `Native/Navbar/*`, `Redesigned/Navbar/*`, `Redesigned/NowPlayingBar/*` |
| CH-MI-07 | BASE_PRESENT | `Settings/SGOrderPage`, `NavbarLayout/Settings` |
| CH-MI-08 | BASE_PRESENT | `Redesigned/Home/*`, `Native/Home/*` |
| CH-MI-09 | BASE_PRESENT | `Redesigned/Search/*` |
| CH-MI-10 | BASE_PRESENT | `Redesigned/Library/*` |
| CH-MI-11 | BASE_PRESENT | `Redesigned/Playlist/*`, `Native/Playlist/*` |
| CH-MI-12 | BASE_PRESENT | `Redesigned/Album/*`, `Native/Album/*` |
| CH-MI-13 | BASE_PRESENT | `Redesigned/Artist/*`, `Native/Artist/*` |
| CH-MI-14 | ABSENT_PUBLIC | No Liked Songs blue look in public source (1.3) |
| CH-MI-15 | BASE_PRESENT | `Redesigned/NowPlayingBar/*`, `Native/NowPlayingBar/*`, player queue classes |
| CH-MI-16 | ABSENT_PUBLIC | No profile page source found |
| CH-MI-17 | BASE_PARTIAL | iPad resources/base layout; 1.2 iPad full-screen player note only |
| CH-MI-18 | ABSENT_PUBLIC | No Duo code; community PR #243 only |
| CH-MI-19 | ABSENT_PUBLIC | No app-language feature in public source |
| CH-MI-20 | BASE_PRESENT | `App/Onboarding/{Tour.m,Onboarding.x}` (1.2 welcome changes absent) |
| CH-MI-21 | BASE_PARTIAL | Player morph/transitions base; 1.2/1.3 polish strings only |
| CH-AC-01 | ABSENT_PUBLIC | No Themes page; accent/AMOLED only |
| CH-AC-02 | BASE_PRESENT | `Native/Appearance/Accent.x`, `Redesigned/Kit/SGRAccent.x` |
| CH-AC-03 | BASE_PRESENT | `Native/Appearance/Amoled.x`, `Redesigned/Kit/SGRAmoled.x` |
| CH-AC-04 | BASE_PRESENT | `SGRGlass.m`, `SGRGlassDesign.x`, `Redesigned/Kit/*` |
| CH-AC-05 | ABSENT_PUBLIC | No font system in public source |
| CH-AC-06 | ABSENT_PUBLIC | No alternate icon system in public source (added 0.23 beta, private later) |
| CH-AC-07 | BASE_PRESENT | `Redesigned/Player/*`, `Native/Player/*` |
| CH-AC-08 | BASE_PARTIAL | `Shared/LockScreenArtwork/*` Canvas/Apple artwork; custom animated cover system absent |
| CH-AC-09 | ABSENT_PUBLIC | No cover/clip editor/share source |
| CH-AC-10 | ABSENT_PUBLIC | No logo editor/effects source |
| CH-AC-11 | ABSENT_PUBLIC | No Looks source |
| CH-AC-12 | ABSENT_PUBLIC | No lock-screen styles source (base has lock-screen lyrics/artwork only) |
| CH-AC-13 | BASE_PARTIAL | `Redesigned/Lyrics/LyricsText*`, `SGRKaraokeView`; no shader stores |
| CH-AC-14 | ABSENT_PUBLIC | No shader/Visualizer source; media only |
| CH-AC-15 | ABSENT_PUBLIC | No tab-bar shader source |
| CH-AC-16 | ABSENT_PUBLIC | No shader editor/debug source |
| CH-AC-17 | BASE_PARTIAL | Scattered small appearance options in base; 0.50–1.3 list absent |
| CH-AS-01 | ABSENT_PUBLIC | No account/sign-in source |
| CH-AS-02 | ABSENT_PUBLIC | `ModSettings.x` references stock "Your plan" only; no Plus gates |
| CH-AS-03 | ABSENT_PUBLIC | No device/data-rights UI |
| CH-AS-04 | BASE_PARTIAL | `App/Donate` existed historically; current public source has no Chroma donate sheet |
| CH-AS-05 | ABSENT_PUBLIC | No Chroma privacy/usage/report controls in public source (diagnostics only) |
| CH-DA-01 | ABSENT_PUBLIC | No recognition source |
| CH-DA-02 | ABSENT_PUBLIC | No ambient source |
| CH-DA-03 | ABSENT_PUBLIC | No Recaps source |
| CH-DA-04 | ABSENT_PUBLIC | No Listening stats source |
| CH-DA-05 | ABSENT_PUBLIC | No games source |
| CH-DA-06 | ABSENT_PUBLIC | No redesigned podcast/audiobook pages in public source |
| CH-DA-07 | ABSENT_PUBLIC | No AI content marker source |
| CH-EI-01 | ABSENT_PUBLIC | No Safari extension in public tree (new in C13) |
| CH-EI-02 | BASE_PRESENT | `Shared/LiveActivity/*`, `extension/LiveActivity/*`, `scripts/merge-appintents.py` (1.3 changes absent) |
| CH-EI-03 | BASE_PARTIAL | Base Live Activity tap intents and metadata merge; `SG*` Siri/Shortcuts Plus actions absent |
| CH-EI-04 | ABSENT_PUBLIC | No Web Player/Live source in public tree |
| CH-EI-05 | ABSENT_PUBLIC | No problem/crash report module |
| CH-EI-06 | BASE_PRESENT | `App/About/{Update.m,UpdatePage.m,UpdateNotice.m}` (1.3 What's New rows absent) |
| CH-EI-07 | BASE_PRESENT | `App/About/Backup.m` local export/import (cloud backup absent) |
| CH-EI-08 | ABSENT_PUBLIC | No Discord linking source |
| CH-EI-09 | ABSENT_PUBLIC | No dedicated keyboard shortcut source found |
| CH-EI-10 | ABSENT_PUBLIC | No head-gesture source in public tree |
| CH-EI-11 | ABSENT_PUBLIC | No compatibility guard source found |
| CH-LS-01 | BASE_PRESENT | `Shared/Lyrics/*`, `Redesigned/Lyrics/SGRKaraokeView.m`, `KaraokeTiming.m`, `KaraokeSource.x` |
| CH-LS-02 | BASE_PRESENT | `Shared/LyricsSources/*` (provider roster differs from C13; see §3) |
| CH-LS-03 | BASE_PARTIAL | TTML translation fields + language list; community/Gemini translation absent publicly |
| CH-LS-04 | BASE_PRESENT | `SGKaraokeAlign*`, `SGKaraokeUnspacedScript`, alignment model; RTL changelog 0.20.0 |
| CH-LS-05 | BASE_PRESENT | `Shared/LyricsMeanings/*`, `MeaningSheet.*` |
| CH-LS-06 | BASE_PRESENT | `Shared/LockScreenLyrics/LockScreenLyrics.x`, lock artwork base (styles absent) |
| CH-LS-07 | ABSENT_PUBLIC | No landscape player source |
| CH-LS-08 | BASE_PRESENT | `Shared/LyricsSources/LocalLyrics.*`, `SGLyricsForgetAll`; imported local LRC PR #153 |
| CH-LS-09 | ABSENT_PUBLIC | No alignment model/Sync and Share in public tree; only estimated word timing |
| CH-LS-10 | ABSENT_PUBLIC | No rhyme highlighting source |
| CH-MP-01 | BASE_PRESENT | `Shared/AudioEffects/*` extensive DSP engine and pages; C13 `SGDSP*` evolved |
| CH-MP-02 | BASE_PRESENT | `AudioEffectsFiles.m`, `AudioEffectsLibraryPage.m`; DDC/Convolver/Liveprog folders |
| CH-MP-03 | BASE_PARTIAL | Base local presets page/classes; community preset store (Plus) absent |
| CH-MP-04 | BASE_PRESENT | AutoEq support in `AudioEffects`/`SGDSP*`; public README credit |
| CH-MP-05 | BASE_PRESENT | `Shared/Player/SpeedPitch.*`, `SGTimePitch.*` |
| CH-MP-06 | ABSENT_PUBLIC | No per-song/per-output memory found |
| CH-MP-07 | BASE_PARTIAL | Player volume/output base framing; 1.2 devices button label/1.3 device icon changes absent |
| CH-MP-08 | ABSENT_PUBLIC | No AutoMix source in public tree |
| CH-MP-09 | ABSENT_PUBLIC | No Sing source; historical PR #170 only |
| CH-MP-10 | ABSENT_PUBLIC | No stem mixer source |
| CH-MP-11 | ABSENT_PUBLIC | No Stage/spatial voice source |
| CH-MP-12 | ABSENT_PUBLIC | No Local Files discovery/edit module in public snapshot |
| CH-MP-13 | BASE_PARTIAL | Base sleep timer in Live Activity panel; 1.2 episode timer and 1.3 Plus actions/Spotium-style timer absent |
| CH-MP-14 | BASE_PRESENT | `Shared/Haptics/*` (1.3 tab bar taps absent) |

*(This table covers all 85 inventory IDs.)*
## 5. Corroborating C13 binary evidence for source findings

- **Lyrics providers observed in C13 strings:** URLs for Musixmatch (`apic-appmobile.musixmatch.com`), LRCLIB (`lrclib.net/api/get`, `/search`), Genius (`genius.com/api/search/song`, `/songs/`, `/referents`), Spicy Lyrics (`api.spicylyrics.org/v1/lyrics/`, `developers.spicylyrics.org`), KuGou (`krcs.kugou.com/search`, `lyrics.kugou.com/download`), QQ Music (`u.y.qq.com`, `y.qq.com`), NetEase (`music.163.com`), BiniLyrics (`lyrics-api.binimum.org`), Unison (`unison.boidu.dev`), Apple Music catalog (`amp-api.music.apple.com`). This does not prove active order or defaults; see U-05.
- **Translation:** `generativelanguage.googleapis.com/v1beta/models/` and `aistudio.google.com/apikey` strings support the user-Gemini-key path; the privacy page names Google as a recipient.
- **Recognition:** Shazam discovery URLs (`amp.shazam.com/discovery/v5/...`) and ShazamKit linkage; public tree has no recognition source.
- **Learning/model lineage:** credited URLs include `github.com/better-lyrics/kawarp`, `github.com/deezer/spleeter`, `github.com/starrytong/SCNet`, `github.com/jaakkopasanen/AutoEq`, `github.com/justinfrankel/WDL`, `github.com/alexmarsev/libbs2b`, `github.com/ashima/webgl-noise`, `github.com/microsoft/fluentui-emoji`, `github.com/Rspoon3/SFSymbols`. These are credits, not proof of which code is compiled in or under what licence.
- **Server strings:** C13-only endpoint families relative to C12 are listed in `chroma-component-architecture.md` §3.1 (Looks, logo shaders/logos, lyrics timing, rhymes, Hub/Workshop, Shared by You).
- **Spotify callbacks/URLs:** `spclient.wg.spotify.com` color-lyrics/canvases/metadata/playlist endpoints, `api.spotify.com`, `open.spotify.com/track/`, `i.scdn.co`, `p.scdn.co/mp3-preview`. These are runtime hooks, not user-facing services.

## 6. Public issues, pull requests and community reports

Collected from GitHub issues/PR pages and community threads on 21 Dec 2026 (S17, S18, S23). These are **unverified user reports**, not authoritative technical documentation.

| Item | Type / date | Relevance |
|---|---|---|
| Issue #256: Sing best quality mode “can't catch up” on iPhone 15 Pro | Bug, open, 2026-12-16 | Sing model/performance reliability lead (CH-MP-09) |
| Issue #250: Glass lyrics view fails to open on iOS 27.2.1; long-press shows providers | Bug, 2026-12-04 | Lyrics UI regression on 1.2.0 / Spotify 9.2.4 (CH-LS-01/02) |
| Issue #251: Canvas in unsupported countries | Bug, 2026-12-07 | Canvas/artwork region limits (CH-AC-08) |
| Issues #242, #216, #227, #222, #235, #238 | Bugs, Oct–Nov 2026 | Local files/artist latency, speed pause, album freeze on iOS 17, no Liquid Glass, crashes (runtime quality leads) |
| Issue #230 | Feature request, 2026-10-10 | Music Haptics in background/lock screen (CH-MP-14) |
| Issues #225, #213 | Feature requests, Oct 2026 | Localization requests; precedes “ten languages” (CH-MI-19) |
| PRs #170/#169 | Sing/heat override, 2026-09-28 | Historical public `SGSingController.m` touch only |
| PR #153 | Imported local LRC lyrics and artwork fallback, 2026-09-26 | Base for imported lyrics (CH-LS-08) |
| PR #243 | Feat/iphone duo support, open, 2026-11-09 | Community Duo work (CH-MI-18) |
| PR #253 | Low Power Mode static cover + remove AI DJ from redesigned Home, open, 2026-12-11 | Community change; not in C13 evidence unless verified |
| Community ecosystem | AltStore listing for “Chroma 1.3.0-beta.1 (Spotify 9.2.4 build 30)” 2026-12-08; `taurus` fork described as Chroma alternative; Reddit threads | Confirms community builds exist; not official; not inspected |

**Important:** issue/PR reports mostly reference the public 1.2.0 build and Spotify 9.2.4. They do not confirm 1.3.0 behavior or Spotify 9.2.8 support.

## 7. What the public repository does not establish

1. No 1.3.0 source, tag, release or changelog. Public source cannot confirm 1.3.0 feature internals or the 190 C13-added classes.
2. No private features: Hub/Workshop, shaders/Visualizer/HDR, logos/Looks, Sing/Stage/stems, AutoMix, word timing/rhyme, ambient, recaps/stats, recognition, games, account/Plus, Live Web Player, Safari extension, Local Files additions, app language, problem reports, cloud backup.
3. No server contracts or entitlement checks. Endpoint strings in C13 prove only that URLs exist in the binary.
4. The public `v1.2.0` tag is not a 1.2.0 source tag; it points to 0.22.0 code (`425d68b`).
5. Licence terms: PolyForm Strict forbids modifying, reusing in other projects or redistributing; GPL-3.0 applies only to releases up to 0.21.1. Spotium v4 cannot copy public Chroma code without permission; the existing Spotium source descends from the same base lineage and must be handled under the project's own rules.

## 8. Limitations of this source analysis

- GitHub content was read through web/API pages; commit/branch lists may be snapshots.
- The public repository has 262 commits; not every commit was read. Functional tree analysis focused on `tweak/Sources`, `extension/`, `scripts/`, `harness/`, CI and build files.
- The public snapshot at `main` reports `version.txt` 0.22.0; some release-please tags point at the same commit.
- Media files under `docs/media` and `docs/screenshots` are marketing art; they were noted but not treated as evidence of runtime behaviour.
- No clone, build or execution was performed.

---

## 9. Phase 3 visual evidence note (21 December 2026)

The Desktop UI intake (`~/Desktop/PwEevee UI's`, S24) was added to the evidence register as a local reference source (24 sources total). It contains 31 official chroma.pw homepage clips (SHA-256-verified) and 13 device-framed WebP stills with unconfirmed provenance; see `docs/research/chroma/chroma-ui-evidence-analysis.md`.

- **No change to public-source conclusions.** The public repository snapshot remains 0.22.0/0.23.0-beta (`425d68b` lineage); it contains no 1.3.0 source, no 1.3.0-specific Hub/Shaders/Sing/Stage/AutoMix/Plus/Local Files/Recaps/recognition/Safari extension implementation, and no licence to copy code into Spotium. The public repo's `docs/media`/`docs/screenshots` are marketing art and were not treated as runtime evidence; the Desktop official clips are similarly official demonstrations, not source or runtime tests.
- **Visual evidence does not fill source gaps.** Appearance/Audio effects/Tab bar/player/album/artist/Spatial voice/Listening stats/App language screens observed in the clips confirm UI composition for the 85-feature inventory, but do not establish private hook implementations, server contracts, models, gates or 1.3.0 source structure.
- **Feature statuses:** 23 features moved from `DOCUMENTED` to `OBSERVED` on official visual demonstration only (not runtime); 39 features have visual refs; 4 are local-still-only (CH-MI-15, CH-MP-05, CH-LS-03, CH-EI-02). No source-applicability status in §4 changes.
- **New constraints for clean-room work:** observed labels/layouts (e.g. `All icons 35` vs 41 compiled alternates, Spatial voice settings, Audio effects card set, preset detail) refine requirements in `spotium-v4-architecture-proposal.md` §10 and `chroma-ui-specification.md` §9, but Chroma artwork, code, icons, fonts and server content may not be copied without written permission. Unknowns U-25..U-29 record provenance/navigation/asset mismatches.

---

## 10. Phase 4 IPA forensics note (21 December 2026)

The five Desktop IPAs were independently extracted and catalogued read-only (4,871 files; 16 component records `CH-IPC-001..016`; S25) and xkvm was reviewed from source only (S26; not used). Full report: `docs/research/chroma/chroma-ipa-forensics.md`.

- **No public-source conclusion changes.** The public repository remains 0.22.0/0.23.0-beta (`425d68b` lineage) with no 1.3.0 source or licence to copy code. The extracted C13-matching payload confirms the compiled 1.3.0 delta (main dylib, 3 helpers, Links, Live Activity, 206 icon PNGs, 5 modified stock files, 7 appex), but does not supply source, server contracts, models or a reuse licence.
- **9tmvx3 is not Chroma 1.3.0.** Extracted strings identify **Taurus 0.60.6** (`github.com/samj-exe/taurus` update URLs, spoti.pw paths) on **Spotify 9.1.90**; it bundles ElleKit 1.1.3 as `CydiaSubstrate.framework`, `SpotifyAudioProbe.dylib` (Taurus/PwEevee native Downloads engine, outside the 85-feature parity set), a legacy AppGroups helper, `TaurusOpenSpotify.appex` (manifest v2.0.0), an older Live Activity extension and 8 icon alternates. It is architectural lineage evidence only.
- **PwEevee Desktop IPA is a branding variant.** `chroma-1.3.0-pweevee.ipa` differs from C13 in only `spotifyglass.dylib` (two embedded 1260×306 WebP banners changed to "PwEevee" lettering; same classes, exports/imports, LC_UUID and long strings); the other 1,032 files are byte-identical. It adds no new source-level feature evidence.
- **Variant identity (U-26 partially resolved):** Desktop standard/no-duo/only-duo contain payload bytes identical to C13 reference; variant names do not indicate Duo/iPad payload differences. Authority/authorization remains open (U-30). No source files, build config, signing config or public-source applicability statuses in §4 changed.
