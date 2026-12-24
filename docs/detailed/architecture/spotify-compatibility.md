# Spotify compatibility

**Primary and only supported target: Spotify 9.2.4.** This page records the build/profile, the
support policy, the host classes and runtime symbols the tweak touches, and which claims are static
versus runtime-verified. No runtime claim here has been verified on a device.

## Supported versions

`tweak/Sources/Core/SGSpotifySupport.h` is authoritative:

```objc
// SGSpotiumSupportedSpotifyVersions() -> @[@"9.2.4"]
// SGSpotiumLikelySpotifyVersions()    -> @[@"9.1.90"]
```

| Spotify version | Classification | Pipeline / build | Notes |
|---|---|---|---|
| **9.2.4** (build `920402656`) | supported | v4 gate requires an authorized, buildable Chroma 9.2.4 foundation; a clean 9.2.4 base is classified `clean-spotify` and refused by policy (exit 3). Pixie target profile `d7a6a3ae1b3a3f7c9f9029d39340d28e`; AdNetwork uses 9.2 URL shapes | Primary target. All Phase 5–10 work targets it. |
| 9.1.90 | likely (older validated build) | Pixie checked-in profile `fbce22c17e1b3e0d9be866ff9291943e`; network paths take the conservative 9.1 shape when `SGSpotifyUses92Architecture()` is false | Kept for reference/fallback only; not expanded in Phase 8. Environment warnings may not apply; hooks may differ. |
| 9.2.8 | **unsupported, fail-closed at the pipeline/target selector** | `select_target.py` exits 3; foundation gate refuses (exit 3 for clean, 5 for compiled Chroma); environment warning reports unsupported if loaded manually | Chroma 1.3 features needing 9.2.8 remain incompatible/blocked. No adapter was written and there is no global runtime kill switch. |
| any other version | unsupported | Pipeline refuses (foundation gate checks the profile) | Mod Settings shows the unsupported-version warning after launch. |
| unreadable/missing version | unknown | — | Treated conservatively; no 9.2-only request shapes. |

The exact build check lives in `scripts/verify-foundation.py` and the profile/database files
referenced by `scripts/pipeline.sh`. A clean 9.2.4 reference exists under
`~/Downloads/SpotifyIPAs/` (SHA-256 `0cbca7e6…`) and is refused by v4 policy (exit 3);
`outputs/Spotium-v4-test.ipa` is a compiled test build and yields exit 4; compiled-only Chroma
1.2.0/1.3.0 yield exit 5. The missing prerequisite is an authorized, buildable Chroma 9.2.4
foundation. See `outputs/phase10-pipeline-verification.md` and `outputs/phase9-build-pipeline-audit.md`.

## Compatibility gates in code

| Gate | Location | Effect |
|---|---|---|
| `SGSpotiumSpotifySupportForVersion` | `Core/SGSpotifySupport.h` | Environment warning/log classification only |
| `SGSpotifyUses92Architecture` | `Core/SGSpotifyBuild.h` | Chooses 9.2 URL shapes in `PixieNetwork.m`/`AdNetwork.x` when version ≥ 9.2.0; missing version → conservative 9.1 path |
| `SGRedesignAvailable` | `Core/SGUIMode.m` | Redesign available on iOS 18+ (OS, not Spotify) |
| Liquid Glass capability | `Core/SGCapabilities.h` | Runtime class/selector checks for `UIGlassEffect`, tinted glass and `UIScrollEdgeEffectStyle`; iOS 26+ uses Liquid Glass, iOS 18 uses system-material/solid fallbacks |
| `SGAnimatedArtworkAvailable` | `Core/SGLockScreenArtwork` helpers | Animated lock-screen artwork only on iOS 26+ |
| `@available(iOS 17.0, *)` | Live Activity | Widget/App Intents unavailable below iOS 17 |
| `SGPixieOfflineBackupPatched` / `SGPixieOfflineLyricsPatched` | `Shared/Pixie/PixieDownloads.m` | Enables host features that depend on Pixie's binary patches |
| `SGRequireClasses` / selector checks | per hook file / `PlayerControl.m` | Fail-soft when 9.2.4 differs from the recorded names |

## Host classes and selectors (9.2.4)

Spotium hooks or queries reverse-engineered Spotify classes. The list below is the main surface,
grouped by area. Most hooks are declared in `tweak/Sources/Headers/`; a complete per-file list is
obtainable with `grep -rn '^%hook' tweak/Sources`. Headers are minimal declarations, not SDKs.

| Area | Classes / selectors (non-exhaustive) | Resolution |
|---|---|---|
| Settings entry | `Settings` list controllers, side-drawer/settings rows, `SPTDataLoader` request builder for settings page push; `ContainerUI_RootUIInternalImpl.RootViewController` (runtime name) | Logos hooks; `SGShowPage` pushes/presents `SGPage` |
| Flags | Spotify's flag/config provider method returning flag values | Hooks in `Shared/Flags/Flags.x`; key names come from the 9.2.4 binary flag list (2,504 flags) |
| Player state | `_TtC23NowPlaying_PlatformImpl28StatefulPlayerImplementation` (`player:stateDidChange:`), `SPTEsperantoPlayer` (observer callbacks), `SPTPlayerState` | Logos hooks; public state object from Spotify |
| Player control | `SPTEsperantoPlayer` transport selectors (`playPause…`, `skipToNext…`, `seekTo…`, shuffle/repeat), `SPTPlayerState.playbackSpeed` | Runtime selector lookup + `objc_msgSend`; speed hook direct |
| Audio output | `AudioOutputUnitStart`, `AudioUnitSetProperty` C imports in the main executable; `AudioUnitDriver2` units | `SGRebindImport` (import slots), render notify |
| Player/lyrics UI | Now-playing bar, full-screen player, context-menu (footer/row) controllers, karaoke view controller, color-lyrics fetch, playlist/card/scrollsita endpoints | Logos hooks on native classes; Swift-mangled/renamed UI classes resolved carefully; see `Headers/` |
| Lyrics | color-lyrics data loader/response, spclient request selectors, track change observers | `LyricsHook.x`, `KaraokeSource.x` |
| Lyrics sources | Musixmatch/Spotify endpoints via `NSURLSession`, `Protobuf` decoding of Spotify's color-lyrics body | Direct HTTP + protobuf reader |
| Pixie | `SpotifyAudioProbe.dylib` exports (9): `SAPCreateDownloadsSettings`, `SAPDownloadTrackReporting`, `SAPShowBanner`, `SAPShowArtistDownloads`, `SAPReadTrackOfflineState`, `SAPOfflineBackupPatched`, `SAPOfflineLyricsPatched`, `SAPRewriteOfflineAccountAttributes`, `SAPFetchOfflineLyricsMetadata` | Image-scoped `dlsym` with `dladdr` check |
| Offline lyrics SQLite | Spotify's `Lyrics` Codable entity classes, `lyrics_offline.sqlite3`, `SAPOfflineLyricsRequested`/`SAPOfflineLyricsRemoved` notifications | Swift bridge compiled into the tweak (`OfflineLyricsStore.swift`; SQLite/statistics in `OfflineLyricsDatabase.swift`) |
| Network | `NSURLSession` data tasks / delegates, remote-config/account-attribute endpoints, telemetry endpoints, ad/sponsor endpoints | `AdNetwork.x` hooks + URL/shape matching |
| Lock screen | `MPNowPlayingInfoCenter` `nowPlayingInfo`/`setNowPlayingInfo:`, `MPMediaItemAnimatedArtwork` (iOS 26+) | Logos hooks + availability checks |
| Live Activity | ActivityKit, App Intents, shared defaults group | Swift bridge + `extension/LiveActivity` |
| Haptics/gestures | UIKit gesture recognizers and player/artwork views, Core Haptics (`CHHapticEngine`) | Native/Redesigned hooks; Core Motion for head gestures |

Runtime-resolved strings and class names that differ between builds are checked at startup
(`SGRequireClasses`) and at call time. A missing class disables only its hooks; a missing selector
returns a safe failure.

## Runtime-resolved C symbols

- `AudioOutputUnitStart`, `AudioUnitSetProperty` — import rebinding from the main executable, not
  `dlsym`. Failure disables the corresponding audio mechanism.
- Pixie's nine `SAP*` symbols — resolved only from the loaded `SpotifyAudioProbe.dylib` image.
- Core Audio constants/property IDs and Core Haptics APIs come from Apple frameworks.

## Version-specific behaviour

- **9.2.4:** target for all hook names, 9.2 URL shapes, flag list (2,504 keys from this build),
  feature flags and Pixie profile. Any 9.2.4-specific mismatch is found only on a device.
- **9.1.90:** treated as likely/older; `SGSpotifyUses92Architecture()` false selects conservative
  network handling; no claim that UI hooks match; tests do not exercise it on a device.
- **9.2.8:** unsupported. `select_target.py` and the pipeline fail closed; Mod Settings warns.
  Chroma 1.3.0 features that require 9.2.8 are marked incompatible/blocked in
  [the feature matrix](../verification/feature-matrix.md).
- **iOS vs Spotify:** the redesign floor (iOS 18+), Liquid Glass capability (iOS 26+),
  animated-artwork (iOS 26+) and Live Activity (iOS 17+) requirements are iOS-version gates, not
  Spotify-version gates.

## Known failure modes

| Mode | Symptom | Handling |
|---|---|---|
| Spotify class renamed/removed | Hooks never fire; feature silent | `SGRequireClasses` log; no crash |
| Private selector signature differs | Guarded call refuses (returns NO/nil) | Call-time checks; feature may look missing |
| Flag key renamed | Forcer/override has no effect | Flags still list 9.2.4 keys; no crash |
| Import slot not found or new symbol path | Audio effects/Music Haptics off; speed/pitch falls back to pitch-only or off | Logged; settings still render |
| `SpotifyAudioProbe.dylib` absent/unpatched | Pixie UI absent; offline lyrics no-op | Symbol probe returns nil; `SGPixieLoaded()` false |
| Network response shape differs | Request passes through | Size/shape checks, 304 pinning; no crash |
| Unsupported Spotify version | Pipeline refuses before build; after manual load, warning row only (no global runtime kill switch) | `SGSpotiumSpotifySupportForVersion` warning; no 9.2.8-specific code path |

## Evidence levels

- **Static only:** every class/selector/flag name in this page, binary string presence, flag list
  generation, response shapes, and all host tests. A class or selector found in the binary proves
  presence, not behaviour or ABI.
- **Host/static/build checks passing:** layer check, tweak package build (Phase 10 package SHA-256
  `73ec9543…`), `harness/phase7` (13 tests), `harness/pixie` (20 tests, plus a temporary 9.2.4
  engine build/verify run), `harness/vitrine` (5 tests), `harness/phase8`, `harness/phase9` (12
  checks), `harness/phase10` (25 tests), `harness/regression` (7372 checks), branding audit and docs
  validation. Preflight passes on the clean 9.2.4 reference; the unified verifier reports 24 PASS/5
  FAIL on the preserved test IPA. See `outputs/phase10-test-results.md`.
- **Simulator-tested (recorded earlier phases and iOS 18 compatibility work):** specific harnesses
  (local files, web player, sleep timer, haptics, adblock, head gestures, lyrics LRC/romanise,
  audio-effects page, speed, menu, glass, lockart). The iOS 18 compatibility harness
  (`harness/compat`) passed on iOS 17.5, 18.6 and 26.3.1 simulators, and `harness/tabbar` verify
  mode (including the player-close stand-in fallback check) passed on iOS 18.6 and 26.3.1. No
  iOS 27 runtime was available; iOS 27 relies on the version classifier and the same capability
  checks as iOS 26. Simulator is not Spotify 9.2.4 on a device.
- **Runtime-verified on a device:** **none** in Phases 5–10. The pending checklists are
  `outputs/spotium-v4-test-plan.md` and
  `docs/detailed/spotify-compatibility/spotify-924-device-validation.md`.

## Related documents

- [Hooking and runtime resolution](hooking-and-runtime-resolution.md)
- [Spotify 9.2.4 compatibility (research)](../spotify-compatibility/spotify-9.2.4-compatibility.md)
- [Verification status](../verification/verification-status.md)
- [Feature matrix](../verification/feature-matrix.md)
- [Pixie](pixie.md)
