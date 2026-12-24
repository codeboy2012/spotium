# Phase 10 — runtime readiness and compatibility audit

Date: 22 December 2026. **No feature has device verification.** No device was connected for this
phase, no app was installed or replaced, no pairing/trust/Apple Account state was changed, and no
canonical IPA was produced. This report records the static compatibility audit, Pixie/audio/stats
audit results and the remaining device blockers.

Status vocabulary used below: **Implemented** (source exists), **Implemented — unverified** (host/
static/build evidence only), **Partially implemented**, **Blocked**, **Missing**, **Device
verified** (none in Phases 5–10).

## 1. Spotify 9.2.4 compatibility audit

Static evidence from read-only inspection of the clean 9.2.4 reference executable (SHA-256
`0cbca7e6…`) and source/Logos generation checks:

| Name | Kind | 9.2.4 static evidence |
|---|---|---|
| `SPTEsperantoPlayer` | Objective-C class | present |
| `SPTPlayer` / `SPTPlayerState` | player protocol/state | player hooks and `state` calls used; `state` selector string present |
| `skipToNextTrack` | selector | present |
| `_TtC23Collection_PlatformImpl22CollectionPlatformImpl` | Swift class | present |
| `_TtC26AlignedCuration_CommonImpl21ACUCollectionPlatform` | Swift class | present |
| `stateProvider` | selector | present |
| `addURL:showUIConfirmation:completion:` | selector | present |
| `SPTNowPlayingPlaybackControllerImplementation` | Objective-C class | **absent** |
| `SPTCollectionPlatformImplementation` | Objective-C class | **absent** |
| `_TtC23Collection_PlatformImpl27CollectionPlatformMigration` | Swift class | **absent** |
| `initWithPlayer:testManager:inStreamClient:` | selector | **absent** |
| `skipToNextWhileDragging:` | selector | **absent** |

Existing `harness/pixie` coverage also records `SPTNowPlayingPlaybackControllerImplementation` as
absent from the inspected 9.2.4 and 9.2.8 executables. No replacement class or selector was guessed
for 9.2.4. Presence checks prove only that a name occurs in the binary; they do not prove selector
signature, ABI or runtime behaviour.

### 1.1 Gestures.x

- **Expected host class:** `SPTNowPlayingPlaybackControllerImplementation`.
- **Hooked selector:** `initWithPlayer:testManager:inStreamClient:` (captures the controller in
  `sg_player`).
- **Evidence:** both class and selector are absent from the inspected clean 9.2.4 executable. No
  runtime evidence exists that another 9.2.4 class hosts this selector.
- **Known versions:** targeted by existing source as a recorded playback-controller name; absent
  in the inspected 9.2.4 and 9.2.8 binaries; not separately verified in 9.1.90 in this phase.
- **Failure behavior after Phase 10:** the hook is inside `%group SGGesturesPlayback`; `%init` for
  that group runs only when `NSClassFromString(@"SPTNowPlayingPlaybackControllerImplementation")`
  exists. On 9.2.4 the group is not initialised, `SGRequireClasses` logs the missing class,
  `sg_player` stays `nil`, `perform()` returns before any action or observer callback. Double-tap
  recognizer attachment still requires the gesture switch and the host attach hook from each look.
- **Status:** **Inert on 9.2.4 — unverified**. Gesture actions cannot run until a real 9.2.4 host
  class is proven from device/binary evidence. The source does not pass a nil class to the Logos
  hooking API.

### 1.2 ArtistSkip.x

- **Expected host classes/selectors:**
  - `SPTNowPlayingPlaybackControllerImplementation` / `initWithPlayer:testManager:inStreamClient:`
    (captures optional controller for `canSkipNext` + `skipToNextWhileDragging:`);
  - `SPTEsperantoPlayer` / `state` (captures `sg_player`; primary track source);
  - `MPNowPlayingInfoCenter` / `setNowPlayingInfo:` (System MediaPlayer class; track-change
    trigger).
- **Evidence:** the playback-controller class and its selector are absent from 9.2.4;
  `skipToNextWhileDragging:` is absent. `SPTEsperantoPlayer`, `state` and `skipToNextTrack` are
  present in the 9.2.4 executable. `MPNowPlayingInfoCenter` is a system framework class, not in
  the Spotify executable; its hook behavior is unverified at runtime. `SPTPlayerTrack` metadata and
  `state`/`track` calls are declared in minimal private headers.
- **Known versions:** controller class absent in inspected 9.2.4/9.2.8; `SPTEsperantoPlayer` player
  selectors are checked by the existing Pixie host-symbol tests for the recorded reference IPAs;
  no runtime verification in any version.
- **Failure behavior after Phase 10:** controller hook is inside `%group SGArtistSkipPlayback`,
  initialised only when the class exists. On 9.2.4 the controller hook is not registered and
  `sg_controller` is nil. In `skip()` the controller branch is false, then the fallback checks
  `[player respondsToSelector:@selector(skipToNextTrack)]`: when `sg_player` was captured, it calls
  `skipToNextTrack`; otherwise it logs that the track cannot be skipped. Missing controller class
  still logs through `SGRequireClasses`; missing selector fails soft.
- **Status:** **Partially implemented — unverified**. Controller path is inert on 9.2.4; the
  `SPTEsperantoPlayer.skipToNextTrack` fallback has static evidence and is implemented, but hook
  delivery and skip behavior have not been observed on a device.

### 1.3 HeadGestures.x

- **Expected host classes/selectors:** `SPTCollectionPlatformImplementation`,
  `_TtC23Collection_PlatformImpl22CollectionPlatformImpl`,
  `_TtC23Collection_PlatformImpl27CollectionPlatformMigration`,
  `_TtC26AlignedCuration_CommonImpl21ACUCollectionPlatform`, each hooked at `stateProvider` to
  capture the collection platform; Like later checks and calls
  `addURL:showUIConfirmation:completion:`.
- **Evidence:** `CollectionPlatformImpl`, `ACUCollectionPlatform`, `stateProvider` and
  `addURL:showUIConfirmation:completion:` are present in 9.2.4. `SPTCollectionPlatformImplementation`
  and `CollectionPlatformMigration` are absent. Core Motion (`CMHeadphoneMotionManager`), audio
  cue playback and the motion detector are platform APIs; no Spotify-side device evidence exists.
- **Known versions:** checked statically against the 9.2.4 reference only in this phase; 9.2.8 and
  9.1.90 HeadGestures host classes were not verified.
- **Failure behavior after Phase 10:** each of the four classes has its own `%group` and guarded
  `%init` via `NSClassFromString`. On 9.2.4 the two present classes register the `stateProvider`
  hook; the two absent classes are skipped without an unguarded hook call. `SGRequireClasses` logs
  missing classes. `captureCollection` validates that the instance responds to
  `addURL:showUIConfirmation:completion:` before storing it; `SGLikePlayingTrack` returns NO and logs
  when URI/platform is missing. Detector, motion permission, cue audio and action execution fail
  soft on missing state/player.
- **Status:** **Partially implemented — unverified**. Like action depends on runtime capture of a
  present collection platform; motion capture and all actions remain device-unverified.

### 1.4 Hook guard change

`Gestures.x`, `ArtistSkip.x` and `HeadGestures.x` now wrap hooks for known-absent/optional classes
in Logos `%group` blocks and call `%init(Group)` only when `NSClassFromString(...)` finds the class.
Generated Logos output was checked to confirm each guarded hook has its own `NSClassFromString`
condition before `MSHookMessageEx`; top-level hooks are limited to present/system classes
(`SPTEsperantoPlayer`, `MPNowPlayingInfoCenter`). The Phase 9 per-hook table for all other host
hooks remains in [Phase 9 runtime readiness](phase9-runtime-readiness.md) §2; no other hook names
were changed.

## 2. Pixie 1.5 deep audit

Audited `PixieCore.{h,m}`, `PixieDownloads`, `PixieArtistMenu.x`, `OfflineLyrics.x`,
`OfflineLyricsDatabase.swift`, `OfflineLyricsStore.swift`, `PixieNetwork`/network rewrite and the
build/report/verify scripts.

- **Fixed:** `OfflineLyrics.x` `%ctor` previously returned early when `!SGLyricsEnabled()`, so its
  notification observers were never installed if a lyrics source was turned on later without a
  relaunch. The constructor now always calls `setup()` and installs the observers; the request,
  startup/imported-LRC/defaults refresh handlers check `SGLyricsEnabled()` before asking for
  lyrics. Removal notifications still clean saved lyrics while sources are off. Regression test:
  `RegressionFixTests.test_offline_lyrics_observers_install_with_lyrics_off`; existing `harness/pixie`
  checks remain green.
- **Reviewed without a new defect found:** URI validation (`SGPixieIsTrackURI` / exact 22-character
  base62), track-state code mapping, timeout clamp (`0..maximum`, NaN/negative/infinity), one-shot
  callback gate (`SGPixieOnce`), main-queue observer state, duplicate/empty removal handling,
  metadata type checks, Swift SQLite store schema/backup/save/restore/statistics isolation,
  network rewrite size limit (4 MiB pass-through), replayed 304 bodies from cached rewritten
  responses, image-scoped `dlsym` with `dladdr` check. Existing `harness/pixie` suite (20 tests,
  including PixieCore C host tests, offline-lyrics Swift+SQLite host test, and verifier failure
  modes) passes.
- **Build verification:** `harness/pixie/test-build.sh` passed on a temporary `/tmp` copy of
  `outputs/Spotium-v4-test.ipa` (9.2.4 profile `d7a6a3ae…`; Pixie 1.5; `SpotifyAudioProbe.dylib`
  2,234,512 bytes, arm64, 9 exports; linked to Spotify executable UUID
  `D7A6A3AE-1B3A-3F7C-9F90-29D39340D28E`; temp output deleted). This is a temporary build/verify
  run, not a canonical IPA.
- **Status:** **Implemented — unverified on a device**. Engine internals and patched Spotify
  behavior have build/static evidence only; the Phase 9 device checklist remains unexecuted.

## 3. Audio effects audit

Reviewed `AudioEffectsSettings.m`, `AudioEffectsPresets.m`, `AudioEffectsOutputs.m`/
`AudioEffectsOutputsCore.m`, `AudioEffectsFiles.m`, `AudioEffectsApply.h`, sleep fade, speed/pitch
and haptic wiring.

- Preset snapshot/restore includes `SGKeyDSP` (master switch) and restores built-in presets while
  preserving Graphic EQ curve/path/switch; per-output presets snapshot manual settings on the first
  route and restore the master state when a remembered/unremembered output connects. Choosing a
  preset for the current output turns effects on; deleting/forgetting a preset restores manual
  settings; imported/deleted selected files trigger `SGDSPApply` for the file effect; rebindings
  fall back safely when imports are missing. Existing host test
  `harness/phase7/audio_outputs_main.m` passes and the Phase 9 generated-WAV engine CLI reports
  `all passed: 0 failed`.
- Phase 10 found no new correctness defect in these paths. Haptic and audio lifecycle behavior
  remains host/simulator/static evidence only. **No real audio-device verification exists**;
  route-change audio, audible output, quality, latency and interruption behavior are unverified.

## 4. Listening Stats audit

Reviewed `SGPlayLog.{h,m}`, `ListeningStats.m` and `ListeningStatsPage.m`.

- **Fixed:** `timeIn` now requires the first character to be a digit (rejects leading whitespace
  and a sign that `%d` would accept) and requires at least one fractional digit after `.` (rejects
  `2026-01-01T10:00:00.Z`). Existing round-trip validation rejects invalid dates/times and numeric
  offsets. Tests: added cases in `harness/phase8/stats_edges_main.m` and
  `RegressionFixTests.test_listening_stats_strict_timestamp_edges`; phase 8 edge-case harness has
  293 `ok` lines across `TZ=America/New_York`, `TZ=Asia/Tokyo` and locale `en_GB` (first-weekday
  variants), 0 failures.
- **Reviewed behavior:** UTC-only timestamp parsing and truncation of fractional seconds; local
  calendar day/week/month/year boundaries; DST-safe day arithmetic (calendar `dateByAddingUnit` /
  `nextDayStart`); hour buckets and busiest-hour ties; 30-second/half-track play threshold and
  counted-short marker; duplicate merge (same track/title within 90 s; malformed incoming rows
  dropped); corrupted log lines skipped on reload; erase/forget; export/import round-trip and zip
  member filtering; overview and chart cache invalidation on record/import/erase/day turnover and
  selected-period cache keyed by count/period.
- **Known documented limits (not fixed):** repeat-one does not change the player-state track, so
  replays on repeat-one are not counted; a play cut off by an unexpected process kill (rather than
  `UIApplicationWillTerminateNotification`, which flushes) is lost; the in-memory history is
  dropped on background/memory warning and reloaded on next page read. These limits are recorded
  in `ListeningStats.m` comments and remain limitations; fixing them needs a position-polling
  design and is not claimed here.
- **Status:** **Implemented — unverified on a device**. No stats rendering, chart refresh, SQLite/
  local-file or device lifecycle behavior has been observed on a phone.

## 5. Runtime readiness summary

| Area | Status | Evidence |
|---|---|---|
| Canonical IPA pipeline | **Blocked** | Foundation gate: clean 9.2.4 exits 3; compiled-only Chroma exits 5; test IPA exits 4. Preflight passes on clean 9.2.4; no IPA written. |
| Unified IPA verifier / preflight | **Implemented — host-tested** | 25 Phase 10 tests pass; real clean-9.2.4 preflight PASS (23/23 checks); test IPA verifier reports 24 PASS/5 FAIL; clean reference FAILs as v4 output. |
| Tweak package | **Implemented — build verified** | `gmake clean package` exit 0; package SHA-256 `73ec9543…`; unit/host tests pass; device unverified. |
| Pixie 1.5 engine build | **Implemented — temporary build verified** | `test-build.sh` passes on `/tmp` copy; engine exports/UUID verified; no canonical IPA or device run. |
| Gestures.x | **Inert on 9.2.4 — unverified** | Host class/selector absent; conditional Logos group not initialised; logs missing class. |
| ArtistSkip.x | **Partially implemented — unverified** | Controller path inert; `SPTEsperantoPlayer.skipToNextTrack` fallback statically backed but unobserved. |
| HeadGestures.x | **Partially implemented — unverified** | Two present collection classes hooked; two absent skipped; Like action/device motion unverified. |
| All other Phase 5–9 hooks/features | **Implemented — unverified** (varies) | Static/host/build evidence; see Phase 9 runtime readiness §2; no device verification. |
| Signing, install, device tests | **Blocked / not run** | No canonical IPA or signing profile run; device trust preserved; checklists unexecuted. |

## 6. Device readiness prerequisites

Before any device step, the project still needs:

1. An authorized, buildable Chroma 9.2.4 foundation that passes `verify-foundation.py --mode v4`
   (or an explicit owner-approved gate contract change).
2. A canonical pipeline run that passes preflight, build, Pixie verify, `verify-ipa.py` and
   `check-publishable.sh`; signed-build entitlement checks must then return PASS rather than
   `NOT_VERIFIABLE`.
3. A signing identity/profile and explicit authorization for any install/sign operation. Existing
   installed apps and trust state must never be uninstalled, replaced, re-signed or reset; no device
   step may be performed merely because an iPhone is present.
4. Execution of the recorded device checklists with logs, including 9.2.4 evidence for the absent
   playback-controller/collection classes and Audio/Pixie lifecycle; update feature statuses only
   with recorded results.

## Related records

- [Phase 10 completion report](phase10-completion-report.md)
- [Phase 10 pipeline verification](phase10-pipeline-verification.md)
- [Phase 10 test results](phase10-test-results.md)
- [Phase 9 runtime readiness](phase9-runtime-readiness.md)
- [Spotify 9.2.4 compatibility research](../docs/detailed/spotify-compatibility/spotify-9.2.4-compatibility.md)
