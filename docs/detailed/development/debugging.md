# Debugging

Spotium runs inside Spotify's process. Debugging needs Spotify's logs, Spotium's own logs, and
sometimes runtime inspection of private view trees. This page covers the tools already in the
tree; device runtime debugging has not been exercised in Phases 5–8.

## Logs

- All Spotium logs use `os_log` with the `[spotifyglass]` prefix (`Core/SGLog.h`: `SGLog`,
  `SGLogLong`, `MGLog` for some components). Filter the device log by `spotifyglass` (Console.app
  on a connected Mac, `idevicesyslog`, or Xcode's Devices window).
- At launch, `SGLogEnvironmentState()` writes one line with the running Spotify version, its
  support classification (`SGSpotiumSpotifySupportForVersion`), whether EeveeSpotify is injected,
  and Live Activities plist state. Look for it first.
- `SGUIMode` logs `ui: redesigned` or `ui: native` at launch, with ` (the redesign needs iOS 18)`
  when iOS is below 18; useful when a look-specific feature is missing.
- `SGRequireClasses` logs `class <name> not found, its hooks are inactive` for each missing class.
  This is the fastest signal that Spotify's classes differ from the recorded 9.2.4 names.
- Audio effects: `SGDSPStatus()` gives a one-line engine status; `SGDSPError(key)` and
  `SGDSPErrorRevision(key)` expose why a file/script effect failed. The settings page shows these.
- Pixie: `SGPixieLoaded()` indicates whether the image-scoped probe found the engine and its
  downloader. `log stream`/Console filtered by Pixie-related tags plus the `[spotifyglass]` lines
  from `Shared/Pixie/*` show reload/offline-lyrics decisions.

## Runtime inspection built into the tweak

- **Mod Settings → Mod Info (About):** version, environment/state rows, update/signing checks,
  settings backup/export and reset. Use it to confirm which build is installed and whether a clean
  environment warning is present.
- **All flags:** shows the generated 9.2.4 flag list, current values and overrides
  (`spotifyglass.flag.<key>`). Labs holds flag pages; a forced flag can be compared against
  Spotify's reported value.
- **View-tree walker (`Core/SGViewTree.*`, `Diagnostics/`):** debug/development builds can dump
  Spotify's view hierarchy and controller names for building settings rows; `Diagnostics.x` and
  the FLEX integration are compiled only when the debug/FLEX condition is enabled (not part of
  normal release behavior). `agents/references/tweaks.md` explains how view-tree walkers are used for recording
  private selectors.
- **Environment warnings:** the Mod Settings root shows warnings (unsupported Spotify version,
  injected EeveeSpotify, missing `NSSupportsLiveActivities`, missing `MusicHapticsSupported`, and
  on iOS 26+ when Liquid Glass is available, redesign stored with
  `UIDesignRequiresCompatibility=true`). They are logged at launch too and never shown as a
  launch alert. The compatibility-mode warning is intentionally absent on iOS 18, where the
  redesign uses system-material fallbacks rather than Liquid Glass.
- **Tweak package contents:** `dpkg-deb -c tweak/packages/*.deb` verifies the dylib/plist are
  present; `nm -gU`/`otool -L` on `spotifyglass.dylib` verify linked frameworks, imported symbols and
  absence of the removed `SpotifyAudioProbe` link dependency.

## Common problems

| Symptom | Check |
|---|---|
| Mod Settings row missing | Spotify settings hook class changed → filter logs for `class … not found`; check `SGRegisterPages`/settings push path |
| Redesign switch missing/greyed | iOS version below 18 (expected), stored key off, or Settings list row hidden |
| A whole look's features are missing | The other look is active. Check `SGUIMode` log; Redesigned UI is default-on on iOS 18+ and toggled in Appearance |
| Redesign glass looks flat or blurred on iOS 18 | Expected fallback: iOS 18 has no `UIGlassEffect`; `SGLiquidGlassAvailable()` is false, panes use dark system materials, the tab bar uses a material appearance and buttons are filled capsules |
| `UIDesignRequiresCompatibility` warning missing on iOS 18 | Expected: the warning is shown only when Liquid Glass is available (iOS 26+) |
| Audio effects show “off/waiting” | Master switch, RemoteIO start hook, route/sample rate. Check `SGDSPStatus` and logs for missing import rebinds |
| Speed missing but pitch works | `AudioUnitSetProperty` path was not seen; pitch-only fallback is active. Speed requires the time/pitch chain |
| Haptics not firing | Music Haptics requires supported hardware/iOS and enabled switch; check the audio render-notify hook and strength/Follows |
| Lyrics not appearing | No source enabled (Spotium leaves Spotify's lyrics alone), source failed, or 9.2.4 color-lyrics shape differs. Check source logs and whether the track's card has lyrics |
| Lock-screen lyrics replaced by nothing | Lock-screen lyrics off, delay too large, or `MPNowPlayingInfoCenter` hook shape differs |
| Pixie rows absent | Diagnostic no-Pixie build, engine failed to load/verify, or symbol missing; check `SGPixieLoaded()` and the pipeline log |
| Pixie settings shows “Not loaded in this build” | Expected when `SpotifyAudioProbe.dylib` is absent or failed to load |
| Web Player status “Could not start the server on port 8787” | Another listener uses port 8787, or no Wi-Fi address. Stop the other app, join Wi-Fi |
| Web Player public link never becomes active | Tunnel engine failed, `https://<name>.trycloudflare.com/state` did not answer 200 with the key, or iOS suspended the tunnel in the background |
| Install/sign failure | Profile does not match patched bundle ID/entitlements/App Groups; check `zsign` output, certificate validity and `ideviceinstaller` device pairing |
| IPA build exits 3/4/5 | Foundation gate rejected the input (clean 9.2.4 required). This is expected in the current workspace |
| Unsupported-version warning on launch | Spotify version is not 9.2.4 (for example 9.2.8). Install 9.2.4; do not add a 9.2.8 bypass |

## Simulator harnesses

Many harnesses under `harness/` build a small UIKit harness app or a command-line binary on the
macOS/simulator SDK to inspect layouts and logic without Spotify. See [Testing](testing.md) for
which harnesses build and which are known to fail. A simulator pass does not prove Spotify
integration.

## Crash triage

1. Get the crash log from Xcode → Devices → View Device Logs or the device's Analytics data.
2. Check the faulting thread's backtrace for `spotifyglass` frames. Objective-C messages to a
   changed class/selector usually show `doesNotRecognizeSelector`; bad memory writes often point at
   a hook or render callback.
3. If the crash is at launch before the environment log, suspect a constructor, a missing
   framework symbol, or the injected dylib/engine linkage. Remove the tweak or test the package in
   isolation; do not bypass the foundation gate.
4. For audio render-thread crashes, check the RemoteIO format assumptions (`AudioEffects.x`,
   `MusicHaptics.x`, `SpeedPitch.x`) and whether the buffer layout matched the cached format.
5. Record the crash log path, Spotify version, iOS version and package hash with the report.
6. If a crash is caused by a changed Spotify 9.2.4 class shape, the safe fix may be to fail soft
   earlier (`SGRequireClasses`, selector checks) rather than guess a new signature.

## Unverified areas

No runtime trace, view-tree capture, network capture or audio measurement was taken on a device
during Phases 5–8. Everything above describes intended diagnostics, not observed device results.

## Related documents

- [Testing](testing.md)
- [Hooking and runtime resolution](../architecture/hooking-and-runtime-resolution.md)
- [Spotify compatibility](../architecture/spotify-compatibility.md)
- [Known issues](../../troubleshooting.md)
