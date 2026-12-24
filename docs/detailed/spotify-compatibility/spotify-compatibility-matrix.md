# Spotify compatibility matrix — Spotium v4 / Pixie 1.5 / Vitrine Phase 5

Date: 21 December 2026. Evidence is static-only unless a row says `[tested-local]`. No device,
signature, installation or runtime test was performed. Executable UUIDs are recorded where a target
profile or discovery supplied them; pattern/profile presence is not proof of runtime behaviour.

## 1. Pixie target selection and engine support

| Spotify version | Known builds / artifacts (read-only references) | Executable UUID / profile evidence | `select_target.py` result | Pixie 1.5 engine capability | Confidence / evidence |
|---|---|---|---|---|---|
| 9.1.90 | Stock 9.1.90-clean (IPA-014, build 919002269, 153,481,523 B, SHA-256 `409601a58953818eea17edb92963d10256ae6fcf00c69954105e5becc08ec296`); Taurus-derived 9.1.90 (IPA-005/010/012) | Checked-in profile `targets/spotify-9.1.90.json`, UUID `fbce22c17e1b3e0d9be866ff9291943e`, `pixie_version: "1.5"`; verified from executable in Phase 6 | Exit 0, selects checked-in profile `[tested-local]` | Full profile build: 92 companion TUs, audio export, Offline Backup, offline lyrics, native trace, restriction guard, key-request argument; upstream Vitrine's tested baseline. Phase 6 temporary build passed (see §4) | High static for build; **no Spotium device/runtime test** |
| 9.2.2 | `EeveePrebuilt-Unpatched_bab99bf-9.2.2.ipa` (IPA-015) has Pixie **1.4** (`pixie_build 9.2.2-v1.4-eevee-7.5.0-tg-build001`); not a Pixie 1.5 target test | `targets/patterns-9.2.2.json` present; no checked-in 9.2.2 profile | Not run in this session | Patterns exist for discovery; build runs only if discovery finds one unique profile or `--generic` is used | Static source only; no 9.2.2 runtime evidence |
| 9.2.4 | `outputs/Spotium-v4-test.ipa` (IPA-008, 155,270,196 B, SHA-256 `9a613853649ecd685626bb0ed3ac96bc3f08102559c6a95d4e4f8878fe863c00`, build 920402656); stock 9.2.4 IPA-016; `PwEevee-3.6.2.ipa` (IPA-009) carries trimmed Pixie **1.2** with PwEevee bridge | Runtime-discovered profile UUID `d7a6a3ae1b3a3f7c9f9029d39340d28e` (no checked-in 9.2.4 profile); discovery reports unavailable diagnostics: queue flags, audio source graph, test-only provider lookup; executable UUID confirmed `D7A6A3AE-1B3A-3F7C-9F90-29D39340D28E` | Exit 0 in 10.0 s, wrote profile (`spotify_version 9.2.4`, `pixie_version 1.5`, UUID `d7a6a3ae…`) `[tested-local]` | Profile build: export, Offline Backup, offline lyrics, native trace, restriction guard, key-request mode on; diagnostics limited to discovered profile capabilities. Phase 6 temporary build passed (see §4) | High static for build selection; host hooks static-only; **no Spotium device/runtime test** |
| 9.2.6 | No local artifact inspected | `targets/patterns-9.2.6.json` present; no checked-in profile | Not run | Discovery possible from patterns; generic fallback otherwise | Static source only |
| 9.2.8 | Chroma 1.3.0 IPAs IPA-001..004 (Spotify 9.2.8, build 920802985); stock 9.2.8 IPA-017 (169,137,134 B, SHA-256 `7d624cbd31176e53d5cea3253f56d41c04aaa5279d35d5fafdb59124533fb87b`); no Chroma 1.3.0 source tree | No checked-in 9.2.8 profile; discovery finds no unique profile; executable UUID `2A0F170D-0BCB-3011-9AA4-C7830F500060` | Exit 3 in 29.5 s on stock 9.2.8 IPA-017. **Pipeline fails closed** (refuses the target); generic code-shape patching is available only through the direct builder/harness diagnostic path `[tested-local]` | Diagnostic generic code-shape patches only: offline access/backup defaults, key-request argument, restriction guard, offline lyrics if shapes match; **export and native trace off**; upstream documents an Offline Backup page hang on this version. Direct harness build passed in Phase 6 (see §4); not full compatibility | Static/tested-local for target selection and diagnostic build; host hook classes not runtime-verified on 9.2.8 |
| 9.2.10 | No local artifact inspected | None checked in; Vitrine audit says supported by Vitrine via generic code-shape | Not run | Generic code-shape build per Vitrine audit; no runtime evidence here | Upstream-documented only |
| 9.1.78 / 9.1.88 | No local artifact inspected | None checked in | Not run | Vitrine audit says formal support dropped while code paths remain | Upstream-documented only |

Notes:
- **Chroma 1.3.0 compatibility is not Pixie compatibility.** Chroma is compiled-only; its 9.2.8
  payload provides no source and is never injected into Spotium. Pixie's 9.2.4 profile was
  discovered independently from the executable UUID/code shape.
- **PwEevee 1.2 ≠ Pixie 1.5.** `PwEevee-3.6.2.ipa` carries trimmed Pixie 1.2 on 9.2.4 (no export
  stack); `EeveePrebuilt-…-9.2.2.ipa` carries Pixie 1.4 with export; `9tmvx3.ipa` is Taurus 0.60.6
  with a Pixie-derived `SAPTaurusBridge`, not the Spotium/PwEevee Pixie build. See
  `docs/detailed/licensing-and-provenance/ipa-and-artifact-inventory.md` and `outputs/phase5-ipa-inventory.json`.
- **9.2.8 host compatibility is a static expectation, not a tested claim.** Spotium's host code
  hooks the same class names as Vitrine (itself tracking 9.2.8/9.2.10), and those symbols are
  present in the 9.2.8 executable (Phase 6 static check), but pipeline builds of 9.2.8 fail closed
  and no 9.2.8 Spotium runtime was produced. The Phase 6 direct-harness generic build is
  diagnostic-only.

## 2. Host hook target evidence (Spotium tweak ↔ Spotify)

| Host integration | Class / selector / endpoint | Evidence | Confidence |
|---|---|---|---|
| Remote-download flags | `ios-feature-remotedownloads-ui.enable_remote_downloads`; `…offline2.enable_manager`; `…offline2.enable_all_devices`; optional `ios-feature-settings.enable_offline_listening_toggle` when `SAPOfflineBackupPatched()` | Engine flag keys read from source; `SGRegisterFlagForcer` exists in Spotium `Core/SGFlagForce.{h,m}` and is already used by several Spotium features; All-flags overrides still win (`beatsOverride: NO`) | Verified static; not runtime |
| Settings page | `SAPCreateDownloadsSettings()` exported by `src/UI/PixieManagerSettings.m` (`visibility("default")`); `SAPDownloadsSettings` controller | Engine source + export attribute checked; verifier requires the export in the embedded dylib; ModSettings row compiled in Spotium | Static + verifier; UI not viewed on device |
| Player download row | `_TtC24ContextMenu_InternalImpl25ContextMenuViewController`; `SGPlayerMenuIsPlayers` | Same class already hooked by Spotium `SpeedPitchMenu.x`; shared helper exported; compiled in tweak | Static only; runtime sheet structure not observed |
| Artist download row | `spt_pageURI` (returns NSURL/NSString); same context-menu class; exact `spotify:artist:` 22-char id | `spt_pageURI` pattern copied from Vitrine's verified artist identity sources; Spotium build compiled | Static only; no device run |
| Account-attributes rewrite | Path `nebula/v1/configuration/attributes`; response hook on `SPTDataLoaderService` / `_TtC26Connectivity_HttpClientKit20HttpClientURLSession`; `SAPRewriteOfflineAccountAttributes` | Spotium `AdNetwork.x` already hooking the two delegates; engine export found in source; path check independent of build number | Static only |
| Remote config | Path `remote-config-resolver/v3/configuration`; force `core-offline.offline_playable_cache` when `SAPOfflineBackupPatched()` | Adapted protobuf rewrite (`SGPixieForceOfflineBackup`); field layout from Vitrine `SGForceRemoteBool`; Spotium `Protobuf.m` API present | Static only; protobuf round-trip unit test not run on device |
| Request validators / 304 replay | `NSURLSession dataTaskWithRequest:` and `__NSURLSessionLocal` (when it overrides the method); strips `If-None-Match`/`If-Modified-Since` only for Spotify/spclient + patched paths | Runs even with ad blocking off when `SGPixieCanRewriteAttributes()`; guarded hook installed only if attribute rewriter exists | Static only |
| Offline lyrics store | Spotify Codable types `18Lyrics_OfflineImpl27LyricsOfflineDatabaseEntityV`, `…SyncTypeO`, `14Lyrics_DataKit12CodableColorV`; `lyrics_offline.sqlite3` | Swift store adapted from Pixie/Vitrine; runtime `_typeByName` lookup fails safely if types are absent; compiled into tweak | Static only; not runtime |
| Offline lyrics bridge | `SGPixieLyricsBridge` ObjC class; notifications `SAPOfflineLyricsRequested`, `SAPOfflineLyricsRemoved`; `EeveeOfflineLyricsSettingsChanged` | Engine source expects these names; Spotium implements the class/methods and observers; compiled | Static only |

## 3. Spotify 9.2.4 vs 9.2.8 evidence boundary

- **9.2.4** is Spotium's current baseline and the target of `outputs/Spotium-v4-test.ipa`. Static
  build of the tweak (including every Pixie host file) succeeds against the iPhoneOS 26.2 SDK and
  the existing Spotium sources. The Pixie engine build test on a `/tmp` copy of that IPA is recorded
  in `outputs/phase5-completion-report.md` (no canonical artifact changed).
- **9.2.8** is Chroma 1.3.0's target. No Spotium 9.2.8 build, signing or runtime test exists.
  Pixie 1.5 falls back to code-shape patches on 9.2.8 and disables export/profile diagnostics.
  Upstream Vitrine documents a 9.2.8 Offline Backup page hang; this remains a blocker to claiming
  full 9.2.8 parity.
- Any future claim about another Spotify build requires: executable UUID, profile/pattern match,
  available classes/selectors for every hook, a build report, verifier output and real runtime
  evidence. None of those are implied by Chroma binary parity or by static pattern presence.

## 4. Phase 6 verification — three required targets (21 December 2026)

All three builds below used temporary copies in `/tmp` and were deleted afterwards. Reference IPAs
were not modified. These are **build/static validations only**; no device, install, signing or
runtime test was performed.

| Target | Executable/build identity | Profile selection | Patch applicability / verifier result | Unsupported / unverified |
|---|---|---|---|---|
| **Spotify 9.1.90** | Stock reference `9.1.90-clean.ipa`: build `919002269`, UUID `FBCE22C1-7E1B-3E0D-9BE8-66FF9291943E`; profile `targets/spotify-9.1.90.json` | `select_target.py` exit 0; checked-in profile | Temporary base (`/tmp/spotium-base-9190.ipa` = stock IPA + current tweak dylib) built via `harness/pixie/test-build.sh`: exit 0; `out.ipa` SHA-256 `471e239a53d2829681e2bb975595ecb4ebcae1006d43ff56b3318f6a80aea190`; `SpotifyAudioProbe.dylib` 2,234,496 B arm64, 9 exports; `generic=false`; `native_limits`, `key_request_mode`, `offline_backup`, `offline_lyrics` applied; `native_observation`/`audio_export` present; verified with both licence files | No Spotium runtime test; ArtistSkip controller hook target present in main executable but runtime not tested; 9.1.90 host hook ABI unverified |
| **Spotify 9.2.4** | `outputs/Spotium-v4-test.ipa`: build `920402656`, UUID `D7A6A3AE-1B3A-3F7C-9F90-29D39340D28E` (profile discovered from executable) | `select_target.py` exit 0; discovered profile UUID `d7a6a3ae…` | Temporary copy built via `harness/pixie/test-build.sh`: exit 0; `out.ipa` SHA-256 `3876f73d0823ae68eb63c6a01604bb05efceed4142db5d88bf6adfb7e27d6c1b`; dylib 2,234,512 B arm64, 9 exports; `generic=false`; `native_limits`, `key_request_mode`, `offline_backup`, `offline_lyrics` applied; export/native trace present; verified with both licence files | No runtime test; `SPTNowPlayingPlaybackControllerImplementation` is **absent** from the main executable (ArtistSkip controller hook inactive; relies on `SPTEsperantoPlayer skipToNextTrack`, unverified) |
| **Spotify 9.2.8** | Stock reference `com.spotify.client_v9.2.8_und3fined.ipa`: build `920802985`, UUID `2A0F170D-0BCB-3011-9AA4-C7830F500060` | `select_target.py` exit 3; **pipeline refuses** this target (fail-closed). Direct harness generic build is diagnostic-only | Temporary base (`/tmp/spotium-base-928.ipa` = stock IPA + current tweak dylib) built via direct `harness/pixie/test-build.sh` generic path: exit 0; `out.ipa` SHA-256 `45b9d32171c235ae8ef81a59e637cdedbafdb014901c9243c0915b18715eb233`; dylib 2,234,592 B arm64, 9 exports; `generic=true`; `companion_dependency.added=true`; `native_limits=true`, `key_request_mode=true`, `offline_backup=true`, `offline_lyrics=true`; `native_observation=false`, `audio_export=false`; verified with both licence files | **Not full compatibility.** No profile, export/audio export and native trace off, upstream Offline Backup page hang, no runtime test; `SPTNowPlayingPlaybackControllerImplementation` absent (ArtistSkip fallback unverified) |

### 4.1 Required executable symbols (static)

The new regression test `test_pixie_host_classes_in_reference_binaries` reads each reference
executable (read-only) and confirms the presence of all of the following in **9.1.90, 9.2.4 and
9.2.8**:

- Classes: `_TtC21Settings_PlatformImpl26SettingsListViewController`,
  `_TtC23SideDrawer_ListPageImpl18ListViewController`,
  `_TtC24ContextMenu_InternalImpl25ContextMenuViewController`, `SPTDataLoaderService`,
  `_TtC26Connectivity_HttpClientKit20HttpClientURLSession`, `SPTCoreURLSessionDataDelegate`,
  `SPTPlayerState`, `SPTPlayerTrack`,
  `_TtC23NowPlaying_PlatformImpl28StatefulPlayerImplementation`,
  `_TtC32Lyrics_FullscreenElementPageImpl14FullscreenView`,
  `_TtC22Lyrics_NPVContainerKit19LyricsContainerView`,
  `_TtC19NowPlaying_ViewImpl24NowPlayingViewController`,
  `_TtC21NowPlaying_ScrollImpl23NPVScrollViewController`, `SPTEsperantoPlayer`.
- Selectors: `URLSession:dataTask:didReceiveResponse:completionHandler:`,
  `URLSession:dataTask:didReceiveData:`, `URLSession:task:didCompleteWithError:`,
  `dataTaskWithRequest:`, `viewDidLayoutSubviews`, `spt_pageURI`, `fontWithName:size:`,
  `fontWithDescriptor:size:`.
- `SPTNowPlayingPlaybackControllerImplementation` is present in 9.1.90 but **absent** in 9.2.4 and
  9.2.8 main executables; `skipToNextTrack` is present in all three.

Symbol presence is necessary but not sufficient: runtime method signatures, Swift vtable layouts,
ivars and hook ordering were not verified on a device.

### 4.2 Fail-closed and report determinism verified

- Pipeline with a 9.2.8-style unsupported target exits non-zero with "no Pixie target profile …
  refusing this unsupported target (generic patching is diagnostic only)"; it does not invoke
  `--generic`, leaves no staging directory, and leaves an existing `$OUT` untouched.
- Missing vendored Pixie source fails preflight before the foundation gate with a clear message.
- `pixie-report.py` output is sorted deterministic JSON and includes `input_sha256`; verifier rejects
  invalid report schemas/types, missing required patch flags on profile builds, and missing/short
  licence files.
- Input IPAs for the temporary build tests: SHA-256 logged in the report for each run; base copies
  were ephemeral test fixtures, not reference or release artifacts.

## 5. Phase 7 host compatibility additions (21 December 2026)

Static/host-test evidence only; no device runtime was performed. The primary target remains Spotify 9.2.4.

| Host integration (Phase 7) | Class / selector / flag / key | Evidence | Confidence |
|---|---|---|---|
| AI content markers (CH-DA-07) | Six flags: `ios-creator-impl.is_ai_persona_badge_enabled`, `ios-creator-impl.is_ai_attribution_enabled`, `ios-feature-search.ai_persona_badge_enabled`, `ios-listuxplatformconsumers-defaultrowslotplugins.ai_persona_badge_enabled`, `ios-creator-impl.is_likely_ai_persona_badge_enabled`, `ios-feature-search.likely_ai_persona_badge_enabled`; keys `spotifyglass.ai.artistBadge`, `spotifyglass.ai.likelyBadge` | All six flag strings are present in the 9.2.4 executable (static extraction); non-overriding `SGRegisterFlagForcer` wired to `Shared/Flags/Flags.x` provider; host test verifies the mapping; package compiled | Static only; badge rendering not tested on device |
| Hardware keyboard shortcuts (CH-EI-09) | `ContainerUI_RootUIInternalImpl.RootViewController`; `keyCommands`; `canPerformAction:withSender:` | Class string and `keyCommands` selector present in the 9.2.4, 9.1.90 and 9.2.8 executables (`harness/phase7` static check); resolved with `objc_getClass` + `%init`; typing guard checks `UITextInput`; uses Spotium `PlayerControl` commands; package compiled | Static only; hardware keyboard runtime unverified |
| Environment warnings / support list (CH-EI-11) | Exact-match version list in `Core/SGSpotifySupport.h`: 9.2.4 supported, 9.1.90 likely, all others (incl. 9.2.8) unsupported; Info.plist `NSSupportsLiveActivities`, `MusicHapticsSupported`, `UIDesignRequiresCompatibility`; EeveeSpotify image/class | Host test for version classification; static wiring test; `plist/liquid-glass.plist` now sets `MusicHapticsSupported=true`. The existing 9.2.4 test IPA predates the plist key and still lacks it (warning will report it until rebuilt) | Static only; warning UI not viewed on device; 9.2.8 stays fail-closed |
| Lock-screen lyrics (CH-LS-06) | Existing `Shared/LockScreenLyrics/LockScreenLyrics.x` hooking `MPNowPlayingInfoCenter`; `spotifyglass.lockScreenLyrics`; `SGKaraokeDelayMs` | Phase 7 static regression test confirms files, row in `LyricsSettings.m`, inclusion in `App/Pages.m` for both looks; package compiled | Existing static implementation; locked-screen rendering unverified |
| Per-output presets and lyrics delay (CH-MP-06 partial) | `AVAudioSessionRouteChangeNotification` observer already in `AutoEq.m`; `SGDSPOutputChanged(uid, name)` before AutoEq correction; keys `spotifyglass.audioOutputPresets`, `spotifyglass.lyricsDelayPerOutput`, `spotifyglass.lyrics.output`; `SGAutoEqOutputUID()` | Host tests for preset table/delay helpers; static wiring/ordering tests; package compiled; per-song speed/pitch/reverb not implemented | Static/host only; route-change behaviour unverified on device |
| Listening stats (CH-DA-04) | `SGPlayerStateObserver`, `SPTPlayerState.track/metadata`, `spotifyglass.stats.record` | Production `SGPlayLog.m` compiled/run on macOS host; observer/metadata source follows existing `PlayerState` API; package compiled | Static/host only; recording/import/export/share unverified on device |
| Pixie entry hardening | `SAPCreateDownloadsSettings` (only in `PixieDownloads.m`), `SAPFetchOfflineLyricsMetadata` | `harness/pixie` 18 tests pass: single symbol path, main-thread settings factory guard, metadata validation/lock/main dispatch, 30 s timeout clamp | Static only; device checklist `docs/detailed/spotify-compatibility/spotify-924-device-validation.md` unexecuted |
| Info.plist key addition | `MusicHapticsSupported=true` in `plist/liquid-glass.plist` | Matches `scripts/verify-reconstruction.py` expectation and the Chroma 1.3.0/C12 baseline plist; source-only change, no IPA built in Phase 7 | Static; applies on the next pipeline rebuild |
