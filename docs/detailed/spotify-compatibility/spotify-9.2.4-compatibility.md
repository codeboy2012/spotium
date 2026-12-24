# Spotify 9.2.4 compatibility record

This is the research/compatibility record for the primary target. The implementation-facing summary
is [docs/detailed/architecture/spotify-compatibility.md](../architecture/spotify-compatibility.md). Nothing
in this record is a runtime verification on a device.

## Target profile

| Item | Value | Source |
|---|---|---|
| Spotify version | **9.2.4** | `Core/SGSpotifySupport.h` supported list; environment warnings |
| Build | `920402656` | Phase 7 reports, README target table |
| Executable UUID (9.2.4 reference) | `D7A6A3AE-1B3A-3F7C-9F90-29D39340D28E` | Phase 7 completion report; `harness/pixie` build tests |
| Pixie target profile | `d7a6a3ae1b3a3f7c9f9029d39340d28e` | `vendor/vitrine-pixie/NativeDownloads/tools/select_target.py` |
| Tweak deployment target | iOS 16.0 (`iphone:clang:latest:16.0`, arm64) | `tweak/Makefile` |
| Flag table source | 2,504 flags extracted from the 9.2.4 IPA | generated `tweak/Sources/Shared/Flags/SGFlagList.m` (gitignored) |
| Clean 9.2.4 IPA | **Not in the repository/`ipa/`**, but a clean reference is present at `~/Downloads/SpotifyIPAs/com.spotify.client_v9.2.4_und3fined.ipa` (SHA-256 `0cbca7e6…`, read only) | `outputs/phase9-build-pipeline-audit.md`; `verify-foundation.py --mode identify` |
| Foundation gate result for clean 9.2.4 | `clean-spotify`, `not-a-chroma-foundation`, v4 exit 3 (refused by policy); the missing prerequisite is an authorized, buildable Chroma 9.2.4 foundation | `outputs/phase9-build-pipeline-audit.md` |
| Test reference IPA | `outputs/Spotium-v4-test.ipa` (already compiled; predates Pixie 1.5/Phase 7 plist) | `outputs/test-results.md` §12 |

Support classification in `Core/SGSpotifySupport.h` uses exact matches (no range fallback):
`9.2.4` supported, `9.1.90` likely, every other value (including `9.2.8`) unsupported, empty/nil
unknown. `Core/SGSpotifyBuild.h` (`SGSpotifyUses92Architecture`) returns true for ≥ 9.2.0 and false
for missing/unparseable versions, selecting conservative 9.1 network shapes.

## What is version-specific

- **Network response shapes:** 9.2 account attributes, remote config and download capability paths
  are selected by `SGSpotifyUses92Architecture()` in `AdNetwork.x`/`PixieNetwork.m`; otherwise the
  9.1 shape is used. Large responses (>4 MiB) bypass rewrites; 304 replays return the pinned
  rewritten body.
- **Pixie profile:** the engine patch set is built for the 9.2.4 profile; `select_target.py` exits 3
  for 9.2.8 and the pipeline refuses. The 9.1.90 checked-in profile
  (`fbce22c17e1b3e0d9be866ff9291943e`) is legacy/reference only and not the supported v4 target.
- **Flags:** forcers and the All flags table use the 9.2.4 key set. A renamed flag simply has no
  effect; no crash.
- **Spotify UI classes/selectors:** hooks target recorded 9.2.4 class/method names. Missing ones
  are logged by `SGRequireClasses`; guarded calls return safe failures. Classes known absent or
  optional on 9.2.4 (`SPTNowPlayingPlaybackControllerImplementation`,
  `SPTCollectionPlatformImplementation`, `CollectionPlatformMigration`) use conditional Logos
  `%group` blocks so no hook is registered for a missing class (see Phase 10 table below).
- **iOS gates (not Spotify gates):** Redesigned look (iOS 18+; Liquid Glass is an optional
  iOS 26+ enhancement with system-material fallbacks on iOS 18), animated lock-screen artwork
  (iOS 26+), Live Activity (iOS 17+).

## Host surface (static evidence)

The full per-file list is available with `grep -rn '^%hook' tweak/Sources`. Main integration
points:

| Area | Host names (from source/headers/reference checks) | Resolution |
|---|---|---|
| Now-playing state | `_TtC23NowPlaying_PlatformImpl28StatefulPlayerImplementation` (`player:stateDidChange:`), `SPTEsperantoPlayer`, `SPTPlayerState` | Logos hooks; `PlayerState.x` |
| Transport | `SPTEsperantoPlayer` selectors for play/pause, next, previous, seek, shuffle, repeat; `SPTPlayerState.playbackSpeed` | Runtime selector lookup in `PlayerControl.m`; direct speed hook |
| Audio | C imports `AudioOutputUnitStart`, `AudioUnitSetProperty`; RemoteIO output unit from `AudioUnitDriver2` | `SGRebindImport` slots in the main executable |
| Settings | Spotify settings list and side-drawer controllers; `ContainerUI_RootUIInternalImpl.RootViewController` (runtime name) | Logos hooks + `SGPage` push/presentation |
| Flags | Spotify's flag/config provider method | `Shared/Flags/Flags.x` |
| Lyrics | color-lyrics request/response loader and spclient selectors; track-change observations | `LyricsHook.x`, `KaraokeSource.x`; protobuf reader |
| Pixie | 14 host classes and 8 selectors checked in the 9.1.90, 9.2.4 and 9.2.8 executables by `harness/pixie` (one class absent on 9.2.4/9.2.8 as expected) | Host classes present statically; engine symbols via image-scoped probe |
| Network | `NSURLSession` data task/delegate paths; ad/sponsor/upsell/telemetry/remote-config/account endpoints | `AdNetwork.x`, `AdBlock`, privacy filters |
| Lock screen | `MPNowPlayingInfoCenter` `nowPlayingInfo`/`setNowPlayingInfo:`; `MPMediaItemAnimatedArtwork` (iOS 26+) | Logos hooks + availability checks |
| Offline lyrics | Spotify's `Lyrics` Codable types; `lyrics_offline.sqlite3`; `SAPOfflineLyricsRequested`/`SAPOfflineLyricsRemoved` | Swift store in `Shared/Pixie/OfflineLyricsStore.swift`; database/statistics in `Shared/Pixie/OfflineLyricsDatabase.swift` |
| Pixie host rules | `SGPixieIsTrackURI`, `SGPixieIsArtistURI`, `SGPixieTrackStateForCode`, `SGPixieClampTimeout`, `SGPixieOnce` | Foundation-only `Shared/Pixie/PixieCore.{h,m}`, host-tested |

Pixie's nine engine exports: `SAPCreateDownloadsSettings`, `SAPDownloadTrackReporting`,
`SAPShowBanner`, `SAPShowArtistDownloads`, `SAPReadTrackOfflineState`,
`SAPOfflineBackupPatched`, `SAPOfflineLyricsPatched`, `SAPRewriteOfflineAccountAttributes`,
`SAPFetchOfflineLyricsMetadata`.

## Evidence types and limits

- **Binary string/class presence (static):** names such as classes, selectors, flag keys and
  exported symbols were found in the 9.2.4 executable (and, for comparison where recorded, 9.1.90
  and 9.2.8). Presence does not prove a selector's signature, a hook's behaviour, or that a code
  path executes.
- **Host/static tests (pass):** `harness/phase7` (13 tests), `harness/pixie` (20 tests),
  `harness/vitrine` (5 tests), `harness/phase10` (25 tests, including static 9.2.4 class/selector
  evidence and generated hook guards), `harness/regression` (7372 checks), layer check, branding
  audit, docs validation. See §17 of `outputs/test-results.md` and
  `outputs/phase10-test-results.md`. The unified verifier reports 24 PASS/5 FAIL on the preserved
  test IPA (`plist.overlay`, `entitlements.main`, three Pixie checks); `--no-pixie` makes the Pixie
  checks `NOT_APPLICABLE`.
- **Compiled/build:** the tweak `.deb` builds with Theos for arm64 (Phase 10 package 2,673,778 bytes,
  SHA-256 `73ec95436a7ed17ea702a32e05403077463fb8b9259838c7660f2fcd8b2066f0`; packaged dylib
  `77a0dd0e…`). The canonical IPA pipeline is blocked by the foundation gate (clean 9.2.4 is
  refused with exit 3 by policy; test IPA exit 4; compiled-only Chroma exit 5); the architecture
  preflight passes on the clean 9.2.4 reference. The Pixie 1.5 engine build, injection and
  `verify-pixie.py` passed on a temporary `/tmp` copy of the 9.2.4 test IPA in Phase 9 and Phase 10
  (9 exports, arm64, UUID match; Phase 10 temp output SHA-256 `db4bccd3…`) — not a canonical IPA
  and not device evidence.
- **Simulator-tested (earlier phases and iOS 18 compatibility work):** several harnesses
  (LRC/romanise, local files, Web Player, sleep timer, haptics, adblock, head gestures, speed/menu,
  audio-effects page, glass, lockart) per `outputs/test-results.md`. The iOS 18 compatibility
  harness (`harness/compat`) passed on iOS 17.5, 18.6 and 26.3.1 simulators, and `harness/tabbar`
  verify mode (including the player-close fallback check) passed on iOS 18.6 and 26.3.1. No iOS 27
  runtime was available; iOS 27 is covered only by the version classifier and the same capability
  checks. Simulator does not run Spotify 9.2.4.
- **Device verification:** **none** in Phases 5–10. No IPA was signed or installed. The checklists
  `outputs/spotium-v4-test-plan.md` and
  `docs/detailed/spotify-compatibility/spotify-924-device-validation.md` remain unexecuted.

## Known failure modes (expected handling)

| Failure | Expected handling |
|---|---|
| Class/selector renamed or removed in a future Spotify | `SGRequireClasses` logs; hooks inactive; guarded selector calls fail soft |
| Import slots not found / new audio graph | Audio effects and Music Haptics inactive; Speed/Pitch falls back to pitch-only in place or is unavailable; logged |
| Flag key gone | Forcers/overrides do nothing; flags page still lists the 9.2.4 table |
| Network response shape differs | Request passes through unchanged; no crash |
| `SpotifyAudioProbe.dylib` missing or not patched | Pixie wrappers return nil/false; download UI omitted; offline lyrics no-op |
| Offline-lyrics SQLite schema differs | Store fails safely without writing; live lyrics unaffected |
| Spotify 9.2.8 or other version | Pipeline refuses (foundation exit 3, Pixie target selection exit 3); Mod Settings and logs warn if loaded manually, but there is no global runtime kill switch and `SGSpotifyUses92Architecture()` is true for ≥ 9.2.0. No 9.2.8-specific paths are implemented |
| Gesture zones / `ArtistSkip.x` / `HeadGestures.x` on 9.2.4 | `SPTNowPlayingPlaybackControllerImplementation`, `SPTCollectionPlatformImplementation` and `CollectionPlatformMigration` are absent. Hooks for absent classes sit in Logos `%group` blocks initialised only when `NSClassFromString` finds the class; `SGRequireClasses` logs the missing class. Gesture zones are inert; `ArtistSkip.x` falls back to `SPTEsperantoPlayer.skipToNextTrack` when the player is captured (static evidence, unverified); `HeadGestures.x` hooks the present `CollectionPlatformImpl`/`ACUCollectionPlatform` classes and skips the absent ones |
| iOS 18 without Liquid Glass | Redesign runs with dark system-material/solid fallbacks; `SGLiquidGlassAvailable()` false; stored key kept |
| iOS below 18 with redesign stored | Native look runs; redesign switch disabled with needs-iOS-18 note; stored key kept |

These are intended fail-soft behaviours from source inspection; they have not been exercised on a
device.

### Phase 10 static compatibility evidence

Read-only `strings` checks of the clean 9.2.4 reference executable (SHA-256 `0cbca7e6…`) in Phase 10:

| Name | Kind | 9.2.4 evidence |
|---|---|---|
| `SPTNowPlayingPlaybackControllerImplementation` | Objective-C class | absent |
| `initWithPlayer:testManager:inStreamClient:` | selector | absent |
| `SPTCollectionPlatformImplementation` | Objective-C class | absent |
| `_TtC23Collection_PlatformImpl27CollectionPlatformMigration` | Swift class | absent |
| `skipToNextWhileDragging:` | selector | absent |
| `SPTEsperantoPlayer` | Objective-C class | present |
| `skipToNextTrack` | selector | present |
| `_TtC23Collection_PlatformImpl22CollectionPlatformImpl` | Swift class | present |
| `_TtC26AlignedCuration_CommonImpl21ACUCollectionPlatform` | Swift class | present |
| `stateProvider` | selector | present |
| `addURL:showUIConfirmation:completion:` | selector | present |

Presence proves only that a name occurs in the executable; it does not prove method signature, ABI
or hook behaviour. No replacement host class was guessed. `Gestures.x` is inert on 9.2.4;
`ArtistSkip.x` keeps the guarded controller hook plus the statically backed
`SPTEsperantoPlayer.skipToNextTrack` fallback (unverified); `HeadGestures.x` hooks the two present
collection classes and skips the absent two. Per-hook failure behavior is in
`outputs/phase10-runtime-readiness.md` §1; the full Phase 9 table for all other hooks remains in
`outputs/phase9-runtime-readiness.md` §2.

## Open questions for the device test pass

1. Does the settings row injection open `SGPage` correctly on 9.2.4's navigation stack and side
   drawer?
2. Do color-lyrics swap and donor-track fallback work with the 9.2.4 responses (and does the
   spclient timing request succeed)?
3. Does the network rewrite cover the real 9.2.4 ad/upsell/telemetry/remote-config shapes without
   breaking login or playback?
4. Does the audio import-slot rebinding work with 9.2.4's actual audio graph for effects, haptics,
   speed/pitch and sleep-timer fade?
5. Does `MPNowPlayingInfoCenter` rewriting keep the lock-screen card and animated artwork working?
6. Do Pixie's nine exports and image-scoped lookup work in a real signed IPA, and do all ten Pixie
   lifecycle stages behave?
7. Does the redesigned lyrics/player UI lay out correctly on device sizes and safe areas?
8. Which observed failures are 9.2.4 divergences versus general simulator gaps?

See `outputs/spotium-v4-test-plan.md` for the full unexecuted plan.

## Related documents

- [Architecture: Spotify compatibility](../architecture/spotify-compatibility.md)
- [Architecture: hooking and runtime resolution](../architecture/hooking-and-runtime-resolution.md)
- [Feature matrix](../verification/feature-matrix.md)
- [Verification status](../verification/verification-status.md)
- [Phase 7 completion report](../../../outputs/phase7-completion-report.md)
- [Phase 10 runtime readiness](../../../outputs/phase10-runtime-readiness.md)
- [Phase 10 pipeline verification](../../../outputs/phase10-pipeline-verification.md)
