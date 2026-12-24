# Phase 20 — Spotify 9.2.4 runtime integration readiness

Date: 2026-12-24. Target: Spotify **9.2.4**, build `920402656` (arm64). This audit reads the current
source and the Phase 20 test/build results; it does not modify any device.

## Overall result

**No subsystem has Spotify-runtime testing or physical-device testing.** The official source
foundation remains **BLOCKED** at **32/77** required Chroma 1.2 features complete, **45 unmet**
(19 incomplete, 10 missing source, 10 authorization-blocked, 2 reconstructable, 3 unknown, 1
Vitrine-only). The Phase 20 development IPA is packaging/static/simulator-verified only and is
ad-hoc/testing signed; it is not an official v4 candidate.

A host test, static check or simulator harness does not promote a subsystem to Spotify-runtime or
device status. The table below keeps those evidence levels separate.

### Evidence level definitions

- **Host-tested:** Foundation/model code compiled and executed on macOS against deterministic inputs.
- **Static/source-verified:** Source, wiring, symbols, generated checks or compiled binary inspected.
- **Simulator-tested:** Harness built and/or exercised on the booted iOS 26.3 simulator, without
  Spotify 9.2.4 and without a device.
- **Spotify-runtime-tested:** Exercised inside a running Spotify 9.2.4 app. **None.**
- **Physical-device-tested:** Exercised on a physical iPhone/iPad with recorded evidence. **None.**
- **Unverified:** No runtime evidence; includes all Spotify-runtime behavior listed below.

## Device availability audit (read-only)

Commands run during Phase 20 (no install, uninstall, reset, unlock, launch or settings change):

- `xcrun devicectl list devices` listed five devices. Three were `unavailable` (`Black Saphira II`,
  `iPhone` iPhone SE, `iPhone` iPhone 14). Two were `available (paired)`: `eyePhone 18`
  (iPhone 18 Pro Max, identifier `08DCA179-E149-5081-920C-DD3AEB3360CE`) and `STU-Lincoln.Chapman`
  (iPad 9th generation, identifier `B9ED3E9F-4C73-5440-9D97-088A2568D073`).
- Read-only `xcrun devicectl device info apps` on `eyePhone 18` opened a tunnel and returned exit 0,
  but the app list was empty (`apps` length 0), so a compatible Spotify 9.2.4 installation could not
  be confirmed.
- The same read-only query on the paired iPad failed with exit 1: `CoreDeviceError 10003` /
  `RemotePairingError 1016` — the device has not been unlocked recently and is locked. It was not
  unlocked or otherwise changed.
- No Spotium development build was installed; installing it would replace/modify the existing
  Spotify installation, which this phase does not authorize. No runtime or device tests were run.
- Simulator available: booted iPhone 16e, iOS 26.3, UDID `8DAE7A45-D729-4B0B-8798-F5EF893A55B2`.
  Simulator results below are harness-only, not Spotify-runtime results.

**Physical-device blocker:** there is no confirmed unlocked device with an authorized, non-destructive
Spotify 9.2.4 + Spotium preview test setup. The conservative checklist at the end is ready for when
one is provided.

## Subsystem evidence matrix

| Subsystem | Key source and integration risk | Evidence actually available | Spotify-runtime-tested | Physical-device-tested | Status / main gap |
|---|---|---|---|---|---|
| Spotify hooks and method assumptions | `tweak/Sources/Headers/*`, `.x` hooks (`SPTEsperantoPlayer`, `StatefulPlayerImplementation`, `SPTPlayerState`, `SPTPlayerTrack`, `SPTDataLoaderService`, `SPNavigationController`, Settings/Now Playing classes); `Core/SGSpotifySupport.h` | **Static/source-verified**, **Host-tested** (`harness/compat` static + 38 host checks; `harness/phase19` 98/98 static; `harness/phase20` 106/106 static; `harness/regression` 8,782 checks, 0 failures; arm64 tweak build) | No | No | **Unverified** in Spotify 9.2.4. Private class/selector/method assumptions have not been exercised against the live runtime. |
| Audio-effects integration | `Shared/AudioEffects/AudioEffects.x` rebinds `AudioOutputUnitStart` and attaches a RemoteIO render notify; `PerSongAudio.x` observes player state; `AudioEffectsSettings.m`, `SGDSPEngine` | **Host-tested** (`harness/phase19/per_song_main.m` 48/48; `harness/phase7` 13/13 tests include audio-output host checks); **Simulator-tested** (`harness/phase19/reverb_restore_main.m` 20/20); **Static/source-verified**; DSP host/CLI checks in Phase 9 history | No | No | **Unverified** audio path, render-thread safety, effect quality and per-song restore timing in Spotify. The reverb-room restore helper is simulator-tested only. |
| Lyrics integration and synchronization | `Shared/Lyrics`, `Shared/LyricsSources` (`KaraokeSource.x` hooks/replacements for player and HTTP clients), `Native/Lyrics`, `Redesigned/Lyrics`, `LocalLyrics` | **Simulator-tested**: `harness/lyrics/test-lrc.sh` (0 failures), `harness/phase17` pasted/imported lyrics 42 checks (0 failures); **Host-tested**: `harness/lyrics/test-romanise.sh` 24 checks (0 failures); **Static/source-verified**; Phase 14 harness covers settings pages, not live sync | No | No | **Unverified** live line/word timing, source fallbacks, language handling and hook behavior against Spotify playback. |
| Local Files integration | `Shared/LocalFiles/LocalFiles.m`, `LocalFileInfo.x` (`SPTPlayerTrack`, `MPNowPlayingInfoCenter`, `SPTLocalAVAssetImageLoaderRequest`), `Shared/Pixie/OfflineLyricsStore` | **Simulator-tested**: `harness/phase18` Local Files harness (0 failures; 105 checks in its harness log), flag table 3 checks, seed tests 8 checks; **Static/source-verified** (92 Phase 18 checks, IPA verifier extension checks) | No | No | **Unverified** import, playback, artwork and queue behavior inside Spotify 9.2.4. |
| Live Activity integration | `Shared/LiveActivity/*`, `extension/LiveActivity`, `LiveActivity.x` (`ActivityKit` bridge, App Shortcuts, App Intents metadata) | **Static/source-verified**: IPA verifier confirms `SpotifyGlassLiveActivity` extension, App Intents metadata and widget App Group load; production/preview arm64 builds compile; Phase 17 static checks | No | No | **Unverified** ActivityKit start/update/end, Deep Link/intents and lock-screen behavior on a physical device. |
| Workshop selection and renderer | `Shared/Shader/*`, Workshop pages/store (`App/WorkshopPages.m`, `Settings` store), Metal renderer in `Redesigned/Player/PlayerField.x` | **Host-tested** (`harness/phase16` Workshop 118 checks, 0 failures; static 773 checks); **Static/source-verified**; **Simulator-tested** (`harness/phase14` settings cases; `harness/shader` host/static/simulator selftest and screenshots — see test results) | No | No | **Unverified** Metal rendering over live player/artwork/audio, and Workshop UI inside Spotify. Simulator harness is not in-Spotify proof. |
| Update-check integration | `App/About/UpdateChannel.*`, `UpdateParser.*`, `Update.m`, `UpdatePage.m`, `UpdateNotice.m`, `LookPages.m` | **Host-tested**: Phase 20 production build 53/53, preview build 119/119, compiled cache/state isolation PASS; Phase 19 parser 51/51 both builds; **Static/source-verified** 106/106; **Live GitHub API** 15/15 (preview) and 8/8 (Phase 19 filter); production arm64 build contains no preview repo/marker strings; preview arm64 IPA contains preview marker/endpoint and scoped cache key | No | No | **Unverified** in-app URLSession check, UI sheet/page, `NSUserDefaults` migration and notice behavior inside Spotify 9.2.4. Live temporary prerelease has no IPA asset, so it is honestly rejected (`missing_ipa_asset`); no download was tested. |
| App and tweak settings initialization | `App/ModSettings.x` (`%ctor`, Settings list/drawer hooks), `App/Banner/DevelopmentBanner.m`, `Settings/SGModPage.*`, `Shared/Localization/SGLocalization.*`, `SettingsSearch.m` | **Simulator-tested** (`harness/phase14`: 51 helper checks, 9/9 static/audit tests, 40/40 simulator cases on iOS 26.3); **Host-tested** (`harness/phase15b` localization 23, search 16, transition 5, source 35/35; banner layout 60/60 default + 60/60 Accessibility XXXL); **Static/source-verified** (`harness/regression` 8,782 checks) | No | No | **Unverified** Mod Settings hook injection, banner layout, language picker, search and transition hooks inside Spotify 9.2.4. |
| Pixie probe loading and compatibility | `vendor/vitrine-pixie`, `Shared/Pixie/*`, IPA `SpotifyAudioProbe.dylib` (`@rpath/SpotifyAudioProbe.dylib`) | **Static/package-verified**: `verify-pixie.py` PASS on IPA (`SpotifyAudioProbe.dylib` 2,234,512 bytes arm64, 9 exports, UUID `D7A6A3AE-1B3A-3F7C-9F90-29D39340D28E`); **Host-tested**: `harness/pixie/test.sh` 20/20; IPA verifier 29/29 | No | No | **Unverified** probe load, diagnostics and download/offline features in Spotify 9.2.4. Pipeline logs note unavailable diagnostics (queue flags, audio source graph, test-only provider lookup). |

## Highest-risk integration points

1. **Audio-effects render hook and threading** — `AudioOutputUnitStart` rebinding and the RemoteIO
   render notify run on the audio path; a wrong assumption can cause silence or a crash. Only host
   store tests and simulator helper tests exist.
2. **Private Spotify hooks and selectors** — many `.x` hooks and Swift-mangled class names are
   static/source-verified, not ABI/runtime-verified. Selector or class drift in Spotify 9.2.4 is the
   largest crash risk.
3. **App/settings bootstrap** — `ModSettings.x` hooks `SettingsListViewController` and the side
   drawer, and wraps the top banner; failure here blocks all Spotium UI. Settings initialization was
   exercised only in the simulator harness.
4. **Per-song restore timing and reverb room** — the watcher retries speed/pitch/reverb restore while
   Spotify plugs in its audio output. `SGDSPSetReverbPresetRestore` preserves the Effects master and
   Reverb on/off switches, but restore timing against Spotify's actual player state is unverified.
5. **Lyrics sync and source hooks** — `KaraokeSource.x` hooks player and HTTP-client classes, and
   sources are network-backed. Timing, fallbacks and cold-start state have no runtime evidence.
6. **Local Files hooks and extensions** — private `SPTLocalAVAssetImageLoaderRequest` /
   `SPTPlayerTrack` behavior and App Group sharing are unverified in Spotify.
7. **Live Activity** — ActivityKit behavior, App Intents and frequency updates can only be verified
   on a physical device.
8. **Workshop/shader renderer** — Metal rendering over live player fields and audio/lyric uniforms
   is simulator-tested only.
9. **Update-check network/UI** — GitHub API parsing and cache isolation are well host-tested, but the
   in-app URLSession request, control row, notice sheet and `NSUserDefaults` persistence were not
   exercised inside Spotify.
10. **Pixie probe loading** — package and export verification pass, but the probe loading inside
    Spotify and its diagnostics remain unverified.

## Conservative physical-device test checklist (prepared, not run)

Do **not** uninstall the existing Spotify app, reset device trust, erase data, change unrelated
settings or install over an existing trusted installation without explicit owner authorization and a
backup/restore plan. Prefer a dedicated test device or a documented, reversible test setup.

### Preconditions to record

- Device model, iOS version, UDID/identifier, trust/unlocked state, and whether the device is
  dedicated to testing.
- Spotify version/build from the installed app: must be **9.2.4 (920402656)** and arm64.
- Clean input IPA SHA-256 `0cbca7e6761c71cb98ce87fd0d0f427d043a2c462842f7c581358ed587cf9793`.
- Development preview IPA SHA-256 `b22933bd73fe861951928643f7f851ec5ab33b4835d4b748bce3a0466fab16b5`,
  size 157,023,786 bytes, metadata `SpotiumDevelopmentPreview=true`,
  `SpotiumDevelopmentPreviewBuild=1`, designation `Spotium 3.6.2 — Development Preview (unstable)`.
- Signing status: ad-hoc/testing only, no distribution profile; installation method and rollback
  plan approved before touching the device.
- Capture device console log (`[spotifyglass]` prefix), screen recording/screenshots and exact test
  timestamps; never publish proprietary IPA or private device data.

### Non-destructive test order

1. **Install/launch smoke test:** launch Spotify, confirm no immediate crash, verify Mod Settings
   row and banner appear. Check exact warning: `Spotium 3.6.2 is not released to the public yet.
   This build is marked as unstable and should not be used for daily use.` Rotate/dark-light
   appearance/large text; confirm banner is non-dismissible and survives relaunch.
2. **Mod Info and localization:** open Mod Info (Development Preview row), App Language page; switch
   through Automatic and all ten languages; confirm Spotium-owned pages update, Spotify-owned pages
   keep Spotify's locale, and no clipped labels. Test Settings search for a root row and a nested row.
3. **Update policy UI (no download):** open Updates page; confirm preview build label includes
   “unstable development preview” and the temporary-repository copy. With the live prerelease having
   no asset, confirm the page reports no valid previews and does not offer an update; confirm the
   production build (separate build, do not overwrite without plan) contains no preview banner,
   preview repository or preview strings and rejects the preview. Do not upload an IPA to make a
   test pass.
4. **Audio effects and per-song memory:** enable Audio effects; test master switch, Reverb on/off,
   Reverb amount and room preset 0–8; play song A with distinct values, switch to song B, return to
   A; verify restore; background/terminate and relaunch; verify legacy entry behavior if fixture is
   available and that an off master switch is not turned on by restoring a song. Listen for silence,
   clipping or crashes on Bluetooth and speaker routes.
5. **Speed/pitch and output controls:** test speed/pitch sliders and sleep-timer fade with audio
   playing; verify state and timers through track changes.
6. **Lyrics:** play a known line-timed track and a word-timed track; verify line highlight, karaoke
   word timing, translation, pronunciation and lock-screen lyrics; test source fallback and
   background playback; verify no stuck/blank lyrics after track changes.
7. **Local Files:** import a small non-DRM local audio file, list/play it, check artwork/metadata and
   reload; verify queue interaction and no crash with Spotify files.
8. **Live Activity:** start playback, confirm Live Activity on lock screen/Dynamic Island, advance
   track/queue, exercise controls/App Intents and end activity; verify no stale activity and correct
   app-group sharing.
9. **Workshop and renderer:** open Workshop, select a built-in shader, verify Metal preview and
   in-player rendering with artwork/lyrics/audio active; switch to a fallback shader and confirm no
   crash when the player changes track.
10. **Pixie:** open Pixie settings, confirm probe load/diagnostics and one non-destructive offline
    lyrics/download flow; record unavailable diagnostics honestly.
11. **Production sanity:** confirm production build has no preview banner/strings and uses only the
    production update endpoint; verify no preview data leaks into production caches.
12. **Evidence close-out:** attach logs/screenshots, record pass/fail per subsystem, and update the
    verification matrix only from observed device evidence. Any failure stops further testing and
    is recorded as a blocker.

## Conclusion

Spotify 9.2.4 runtime integration is **not verified** for any subsystem. Host, static and simulator
evidence shows the source compiles and deterministic logic behaves as tested, but it cannot prove
in-Spotify hook compatibility, audio rendering, lyrics synchronization, file playback, Live
Activity, renderer behavior, update UI/network behavior or Pixie probe loading. Official Spotium v4
release readiness remains **BLOCKED** until the unchanged source-foundation gate passes and genuine
Spotify 9.2.4 runtime and physical-device evidence exists.
