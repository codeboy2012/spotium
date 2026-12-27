# Testing

Tests fall into four levels: host/static test scripts, simulator harnesses, build/compile checks,
and device checklists. Only the first two plus the package build run without a device. **No Phase
5–14 feature has device verification.**

## Required checks for this phase

Run from the repository root:

```sh
sh harness/phase7/test.sh
sh harness/pixie/test.sh
sh harness/vitrine/test.sh
sh harness/phase8/test.sh
sh harness/phase9/test.sh
sh harness/phase10/test.sh
sh harness/phase11/test.sh
sh harness/phase12/test.sh
sh harness/phase13/test.sh
sh harness/integration/test.sh    # builds the real arm64 tweak dylib, then runs production target, wiring, compiled-dylib and parity-matrix checks
sh harness/phase14/test.sh        # helper + static/audit + 43 simulator cases (requires a booted simulator; PHASE14_SKIP_SIM=1 skips explicitly)
PHASE14_SKIP_SIM=1 sh harness/phase14/test.sh  # static/host portion only
sh harness/shader/test.sh        # shader host + static + simulator selftest + screenshots (SHADER_SKIP_SIM=1 for host/static only)
sh harness/sleep-timer/test.sh       # requires a booted iOS simulator
sh harness/compat/test.sh
sh scripts/check-layers.sh
python3 scripts/branding-audit.py --self-test
python3 scripts/branding-audit.py --quiet
python3 scripts/validate-docs.py
cd tweak && THEOS=$HOME/theos env -u MAKELEVEL gmake clean package
```

Optional static/regression checks:

```sh
sh harness/regression/test.sh
sh harness/branding/test.sh
sh harness/safari/test.sh
python3 scripts/generate-feature-matrix.py --check

# Redesign iOS 18 compatibility on booted simulators (not device evidence)
sh harness/compat/build_sim.sh
sh harness/compat/run_sim.sh <ios17-udid>
sh harness/compat/run_sim.sh <ios18-udid>
sh harness/compat/run_sim.sh <ios26-udid>
sh harness/compat/tabbar_sim.sh <ios18-udid>
sh harness/compat/tabbar_sim.sh <ios26-udid>
python3 scripts/verify-foundation.py outputs/Spotium-v4-test.ipa   # expected exit 4: blocked
python3 scripts/verify-ipa.py outputs/Spotium-v4-test.ipa --json  # expected exit 1: 25 PASS / 4 FAIL
python3 scripts/verify-preflight.py ~/Downloads/SpotifyIPAs/com.spotify.client_v9.2.4_und3fined.ipa --require-pixie --json  # expected exit 0: 27 PASS
python3 scripts/verify-source-foundation.py --json  # opt-in Phase 12 readiness; expected exit 3 BLOCKED (32/77; no candidate); not the pipeline gate
sh harness/pixie/test-build.sh          # optional: Pixie 1.5 temp build on /tmp copy (~minutes)
```

Record exact commands, exit status and key output in `outputs/test-results.md`. Do not edit or
delete a failing test to make a change look green.

## Test suites and harnesses

`harness/` contents at Phase 12 (~41 directories/scripts). The ones that matter for the current
architecture:

| Path | Kind | What it covers | Current status |
|---|---|---|---|
| `harness/phase7/test.sh` | Host/static Python | Environment warnings, lock-screen lyrics wiring, per-output preset tables and host checks, per-output lyrics delay, AI flags, Pixie host/lyrics rules, page wiring, preference ownership | 13/13 tests passing (Phase 10) |
| `harness/pixie/test.sh` | Host/static + temporary build checks | Pipeline default-on/escape hatch, preflight, target profiles and 9.2.8 refusal, probe scoping, PixieCore host rules, duplicate-callback/timeout/URI checks, offline-lyrics Swift+SQLite behaviour, `verify-pixie.py`/  `pixie-report.py` failure modes | 20/20 tests passing (Phase 10) |
| `harness/pixie/test-build.sh` | Temporary engine build | Selects 9.2.4 target profile, builds Pixie 1.5 on a `/tmp` copy of the test IPA, runs `verify-pixie.py`, deletes the copy | Passed in Phase 9 and Phase 10; stays separate from `test.sh` (takes minutes) |
| `harness/vitrine/test.sh` | Host/static Python | GPL attribution/licence preservation, host wiring of ported Vitrine modules | 5/5 tests passing (Phase 10) |
| `harness/regression/test.sh` | Static script | Repo-wide guard checks (licence files, reference integrity, banned patterns) | 7372 checks, 0 failures (Phase 10) |
| `harness/branding/test.sh` | Static/Python | Branding audit fixtures | Passing (Phase 9) |
| `harness/safari/test.sh` | Node 24 | Safari extension “Open in Spotify” | Passing (Phase 9) |
| `harness/foundation/test.sh` | Host | `verify-foundation.py` gate behavior, `--check`, output/path guards, non-dict plist, garbage zip, unreadable archive members | 0 failures (Phase 12) |
| `harness/phase9/test.sh` | Combined host/build | Pipeline syntax, Python compile, foundation, regression, morph/player/update builds, audio host/sim/page builds, generated-WAV DSP engine run, lyrics name guards | 12 checks OK (Phase 12) |
| `harness/compat/test.sh` | Host/static + build | Source wiring for the iOS 18 redesign compatibility layer and Apple-silicon Mac (Designed for iPad) gates, Foundation capability detection (fake `UIGlassEffect`/scroll-edge classes and Mac process flags), material selection, version floor and settings migration (including `spotifyglass.redesign.untested` cleanup) | 43 host checks, 0 failed; static checks OK; simulator binary built (27 December 2026) |
| `harness/phase10/test.sh` | Host/static/CLI | `sg_verify_common.py` status/Mach-O/ar helpers, synthetic IPA verifier success/failure modes (corrupt/encrypted entries), preflight host/SDK/Xcode-Theos fallback/build prerequisites/Pixie profile checks, pipeline wiring/order and final-verifier publish blocking, guarded Logos groups, 9.2.4 static class/selector evidence, Listening Stats timestamp and offline-lyrics observer fixes, 9.2.4 App Groups regression | 27/27 tests passing (27 December 2026; adds negative `plist.mac_compat` cases and includes no-main load/Pixie `NOT_VERIFIABLE` expectations) |
| `harness/phase11/test.sh` | Host/static | Root GPL-3.0 license consistency; PwEevee authorized-successor declaration, scope limits and provenance checks; contradictory-claim checks; clean 9.2.4 foundation classification; 9.2.4 main entitlements without the 9.2.8 localfiles group pass the unified verifier | 9/9 tests passing (Phase 12) |
| `harness/phase12/test.sh` | Host/static + synthetic CLI fixtures | Explicit opt-in source-foundation readiness contract (`scripts/verify-source-foundation.py`), provenance/target/feature/candidate checks, valid source fixture acceptance, wrong version/build, missing components/Pixie, bad load commands, corrupted/encrypted archives without tracebacks, failed-build artifact preservation, retained v4 gate statuses, preflight provenance checks and no-main verifier regression | 12/12 tests passing (Phase 12) |
| `harness/phase13/test.sh` | Host/static + Foundation helper compile | 22 Phase 13 targets present in the disposition with source/tests; look primitives, search, restart bar, runtime wiring for accent/glass/checkmarks/lyrics/stats/lock screen/Home/Search/Library/tab bar/mini player/Add a Tab/updates/backup/AI/sleep/vibrations; 78 pure-helper checks; banned-legacy-name scan of shipped source | 78 helper checks, 7/7 tests passing (Phase 13) |
| `harness/integration/test.sh`, `harness/integration/test_production_integration.py` | Build + static/compiled checks | Builds the real arm64 Theos tweak dylib with pinned production flags (leaving `tweak/packages/` untouched) and checks production source/target membership, Logos `.x` hook placement, harness-fixture isolation, reachability of every harness page from production settings, a real consumer for every `SGKey*` (allowlisting only the dead legacy key), opt-in row/default agreement, helper extraction/wiring and executable hook-test presence, compiled dylib symbols/strings/object freshness, and parity-matrix schema/honesty/evidence paths (Spotify runtime and device counts must remain 0; gate 32/77) | 2155/2155 checks, 0 failures (24 December 2026 integration pass after audit fixes); requires a prior or internal Theos build for compiled checks |
| `harness/phase14/test.sh`, `harness/phase14/build.sh` | Host/static + simulator harness | Phase 14 audit/evidence validation; shipped look-page harness on iPhone 16e iOS 26.3 simulator; 43 interaction cases (controls, stored values, restart count/bar, live rows, Add a Tab, actions, persistence across relaunch, pronunciation Alphabet picker, five settings-search fixture cases, tab-bar Fade and live mini-player Artist/cover cases, plus `hooktest` running 27 executable checks over the production fade/artist helpers with real UIKit views), including mock mini-player/tab-bar dock and update-channel host builds; `harness/sleep-timer/test.sh` on the same simulator | 51 helper checks, 9/9 static tests, 43/43 simulator cases (24 December 2026 rerun after audit fixes), sleep timer 0 failures (Phase 15B rerun); earlier pass was 19/21 |
| `harness/phase15b/test.sh` | Host + static wiring | Diagnostics 24 checks, localization 23 checks, settings search 16 checks, page transition 5 checks, 35 source-wiring checks | All pass (Phase 15B); no Spotify runtime |
| `harness/shader/test.sh` | Host/static + simulator harness | Clean-room Metal shader workstream: manifest validation/catalog/audio host checks, 130 static source checks, iOS 26.3 simulator selftest with five live Metal pipelines, audio/lyrics adapters and disable/render-failure fallback, plus raw shader, mock-player and Shaders settings page captures with screenshot validation | Host 66 checks, 130 static checks, simulator 60 checks, screenshots 12/12 passing (23 December 2026); Spotify runtime and device unverified |
| `harness/compat/build_sim.sh`, `run_sim.sh` | Simulator runtime | Compiles real `Core/` + `Redesigned/Kit/` sources for the simulator and checks: redesign floor, legacy UI selection, Mac process-flag classifier, Liquid Glass capability, tinted glass, soft scroll edge, material look, tab bar fallback (including the explicit Reduce Transparency branch), button fallback, shared pane factory (also in native mode) and `SGRGlassInside` layout. Simulator only; not Spotify 9.2.4 | Passing 27 December 2026 on iPad Pro 11-inch (M4) iOS 18.6 and iPhone 16 Pro iOS 18.6 (62 redesign + 21 native checks) and iPad Pro 11-inch (M5) iOS 27.3 and iPhone 18 Pro iOS 27.3 (64 + 21 checks), 0 failures; earlier pass included iOS 17.5/18.6/26.3.1 |
| `harness/compat/tabbar_sim.sh` | Simulator UI | Runs `harness/tabbar` verify mode with real `TabBar.x`/`NowPlayingBar.x`/`BarTransition.x` on mocks: system tab bar mirror, iOS 18 material fallback (no platter), iOS 26 Liquid Glass platter, mini-player card frame/list inset/no overlap, and the player-close stand-in getting a live fallback material when its source pane has a nil effect | Passing on iOS 18.6 and 26.3.1 |
| `harness/phase8/test.sh` | Host/static | Docs/matrix/branding/Python/evidence checks, listening stats (25 + edge-case runs in 3 TZ/first-weekday settings), preference migration (13), static and clean-9.2.4 reference checks | Passing (Phase 12) |
| `harness/reconstruction/test.sh` | Static | Reconstruction metadata checks | See `outputs/test-results.md` |
| `harness/icons/test.sh` | Fixture test | Icon generation counts | Passing: discovered=82 added=73 skipped=9 verified=73 |
| `harness/morph/` | Build/simulator | Morph transition math/UI | Builds (repo-relative paths fixed in Phase 9) |
| `harness/player/` | Compile/build | Player harness | Builds (harness-only `stubs.m` added in Phase 9) |
| `harness/update/` | Compile/build | Update harness | Builds (compiles real `Usage.m`; Phase 9) |
| `harness/audio-effects/build.sh` | Mac CLI | DSP filter/CLI checks | Builds for host arch and runs on a generated WAV: `all passed: 0 failed` (Phase 9) |
| `harness/audio-effects/build-sim.sh`, `harness/audio-effects-page` | Simulator | Audio-effects page/hook | Build records in `outputs/test-results.md`; not launched |
| `harness/lyrics/test-lrc.sh`, `test-romanise.sh` | Simulator script | LRC parsing and romanisation | Recorded in `outputs/test-results.md` |
| `harness/web-player` | Simulator/static | HTTP server routes, key gating, page runtime | Recorded passing in `outputs/test-results.md` |
| `harness/local-files` | Simulator | Local library scan/URIs/import format | Recorded passing in `outputs/test-results.md` |
| `harness/sleep-timer` | Simulator | Sleep timer state/modes | Recorded passing in `outputs/test-results.md` |
| `harness/adblock`, `harness/head-gestures` | Simulator/static | Network filter helpers and head-gesture detector | Recorded in `outputs/test-results.md` |
| `harness/speed`, `harness/pitch`, `harness/menu`, `harness/glass`, `harness/haptics`, `harness/haptics-page`, `harness/lockart`, `harness/album`, `harness/artist`, `harness/library`, `harness/playlist`, `harness/tabbar` | Build/simulator | Earlier-phase UI/feature harnesses; `harness/tabbar` also has `verify` mode for iOS 18/26 navigation and mini-player checks | Recorded in `outputs/test-results.md`; many build checks only |

`outputs/test-results.md` is the authoritative log of exact commands and pass/fail results across
phases (Phase 8 is §13–§15; Phase 9 summary is §16 and `outputs/phase9-test-results.md`; Phase 10
summary is §17 and `outputs/phase10-test-results.md`; Phase 11 summary is §18 and
`outputs/phase11-completion-report.md`; Phase 12 summary is §19 and
`outputs/phase12-completion-report.md`).

## Writing tests

- Keep shared/model logic in Foundation-only files so host tests can compile the production source
  directly. Existing host harnesses compile files from `tweak/Sources` (for example
  `harness/phase7/test.sh` and `harness/vitrine/test.sh`) and grep static wiring where runtime is
  unavailable.
- For a new host-checkable rule, add it to the relevant `harness/*/test.sh` (or a focused new
  harness) and print one clear `PASS`/`FAIL` line per test. Exit non-zero on failure.
- Static grep tests are a floor, not proof: label them “static check” in reports.
- Do not write a test that only passes because it mocks the code under test. Use the production
  file where practical.
- A new Chroma status needs evidence; change `outputs/phase8-chroma-disposition.json` (statuses
  must match the Phase 7 baseline in `outputs/phase7-chroma-disposition.json`), regenerate the
  matrix with `python3 scripts/generate-feature-matrix.py`, run
  `python3 scripts/validate-chroma-evidence.py`, and keep the status honest.

## iOS 18 redesign compatibility testing

The compatibility layer has three distinct evidence levels:

1. **Static checks** (`harness/compat/test_compat.py`): source wiring, centralized capability
   helpers, absence of scattered iOS 26 gates in redesign screens, legacy migration, tab bar,
   search-card, karaoke/tour button and player-transition fallback wiring. These prove source
   text only.
2. **Host tests** (`harness/compat/capabilities_host.m`): Foundation-only `SGCapabilities.h`
   checks with fake classes and isolated defaults-migration tests for `SGUIMode.m`. No UIKit.
3. **Simulator tests** (`harness/compat/run_sim.sh`, `harness/compat/tabbar_sim.sh`): real
   `Core/SGGlass.m`, `Redesigned/Kit/SGRGlass.m`, `TabBar.x`, `NowPlayingBar.x` and
   `BarTransition.x` on iOS 17.5, 18.6 and 26.3.1 simulator runtimes. These prove runtime
   capability checks, UIKit object construction, layout and the player-close fallback panes
   against mocked Spotify classes, but do not run Spotify 9.2.4 and are not device verification.
   Native mode checks look selection and the shared fallback panes the native look uses; the
   native Spotify screens themselves remain static/regression-covered and device-unverified.
   Real sheet/menu consumers (for example `MeaningSheet`/`PlaylistMenu`) are static-only; the
   shared pane factory and button configurations they rely on have simulator checks.
   The explicit Reduce Transparency branch is tested through
   `SGRTabBarFallbackAppearanceForReduceTransparency`, not by changing a device accessibility
   setting. iOS 27.3 is covered by the same capability harness on iPhone 18 Pro and iPad Pro
   11-inch (M5) simulators (27 December 2026); it remains simulator-only.

Still unverified on a device: the redesign on a physical iOS 18 iPhone, Spotify 9.2.4 on iOS 18,
Reduce Transparency toggled at runtime, iPad and landscape layouts inside the Spotify app, and real
Spotify tab/player views.

## Apple-silicon Mac compatibility testing (Designed for iPad)

Added 27 December 2026. None of the checks below is a Mac runtime launch.

1. **Static, host and package checks.** `sh harness/compat/test.sh` passes: static checks cover the
   overlay plist keys (`UIDeviceFamily` 1 and 2, `UIRequiresFullScreen=false`, all four iPad
   orientations, `UIApplicationSupportsIndirectInputEvents=true`, `LSMinimumSystemVersion=13.0`),
   the `SGDesignedForIPadOnMac` classifier, Mac-only phone-landscape gating (iPad keeps its landscape
   window and rows), removal of the fixed iPhone field fallback, Live Activity bridge/row/warning
   guards, the extension weak-link flag and Mac-safe empty-bundle entry point, lock-screen
   lyrics/widget/animated-artwork and Game Mode guards, Workshop lock-screen style gating,
   haptics/head-gesture guards and popover anchors; `capabilities_host` passes 43 checks, 0 failed.
   `scripts/verify-ipa.py` now fails closed with a `plist.mac_compat` check; `harness/phase10/test.sh`
   covers the rejecting cases (`UIRequiresFullScreen`, missing indirect input, iPhone-only family,
   missing iPad orientations, macOS minimum below 11.0 or missing) with 27 tests OK. The rebuilt
   preview IPA (`outputs/Spotium-4.0.0-dev.159-unstable.ipa`, 157,072,305 bytes, SHA-256
   `3ebc4fa8b65c11e69f2ffafb6fdc1b4dab573a8a7d8282854a997dc8b1d407b6`) passes the pipeline's final
   verification (`OVERALL: PASS`, exit 0). Its packaged Live Activity extension shows
   `/System/Library/Frameworks/ActivityKit.framework/ActivityKit (weak)` in `otool -L`; the output
   directory contains the `.ipa` only (no `.dmg` or `.pkg`).
2. **Simulator checks.** `sh harness/compat/run_sim.sh <udid>` passed on 27 December 2026 on iPad Pro
   11-inch (M4) iOS 18.6 (62 redesign + 21 native checks), iPad Pro 11-inch (M5) iOS 27.3 (64 + 21),
   iPhone 16 Pro iOS 18.6 (62 + 21) and iPhone 18 Pro iOS 27.3 (64 + 21), all with 0 failures. This
   runs the real Core/UIKit capability harness, not Spotify or the IPA. `xcrun simctl install` of the
   device IPA on the iOS 18.6 iPad simulator exited 0 and copied the bundle, but
   `xcrun simctl launch` exited 1 (denied by `SBMainWorkspace`), and direct spawn failed (code 153).
   The main executable's `LC_BUILD_VERSION` is platform 2 (iOS device), not a simulator build, so the
   IPA cannot run in the simulator. The test copy was uninstalled afterwards.
3. **Apple-silicon Mac runtime.** Host: arm64 macOS 27.3.1 (build 26C91), Xcode 27.3, 0 valid
   code-signing identities. The undocumented outer-wrapper launch was tried with the unmodified
   `Spotify.app` inside `Wrapper/Spotify.app` plus the `WrappedBundle` symlink and `open -n`: `open`
   exited 1 with `_LSOpenURLsWithCompletionHandler() failed with error -10673.` and no process
   started. A sideloaded ad-hoc/unsigned IPA has no supported install path into the Designed-for-iPad
   runtime here; a development-signed/provisioned build or signed distribution is required. Mac
   runtime behaviour is therefore **unverified** and Intel/Hackintosh systems are not claimed; see
   the platform status table in [Compatibility](../../compatibility.md#apple-silicon-mac-compatibility-designed-for-ipad).

## Device testing

Device verification requires a signed build installed on a real iPhone. Nothing was installed or
run on a device in Phases 5–14 because the pipeline is blocked at the foundation gate and the build
is unsigned. When a device run is possible:

1. Record device model, iOS version, Spotify version (must be 9.2.4), tweak package hash and IPA
   hash.
2. Follow `outputs/spotium-v4-test-plan.md` and
   `docs/detailed/spotify-compatibility/spotify-924-device-validation.md`.
3. Capture logs with the `[spotifyglass]` subsystem filter (see [Debugging](debugging.md)).
4. Update `docs/detailed/verification/verification-status.md` and the affected feature rows only with the
   actual result; keep failed/partial results visible.
5. Do not mark anything verified from a simulator run or a binary string check.

### Phase 14 device verification checklist (unexecuted)

Phase 14 rendered and interacted with the settings pages only in the standalone iOS 26.3 simulator
harness (`harness/phase14`) and verified the sleep-timer backend in `harness/sleep-timer`. These
steps must be run on a signed device build before any of the 22 targets can be called verified on a physical device.
Record device model, iOS version, Spotify 9.2.4 build, package/IPA hashes, steps, expected vs
actual result, log excerpt (`[spotifyglass]`) and a screenshot for each item.

| Area | Device check |
|---|---|
| CH-MI-03 / CH-AC-02 / CH-AC-04 / CH-AC-17 | From Mod Settings open each look page; confirm pure black, inset cards, uppercase headers, readable 390/430 pt layouts, accessible labels. Change a restart-required row: bar says "1 change needs a restart" and Restart relaunches Spotify; changing two distinct rows says "2 changes need a restart"; duplicate changes to one row stay at 1; cancelling/reverting is recorded honestly. Confirm restart clears pending state. |
| CH-AC-02 | Pick presets/custom/Spotify green; toggle Automatic accent; play tracks with different covers and confirm the accent follows the artwork after restart. |
| CH-AC-04 | On iOS 26 check Blur/Solid/Off top edge and touch reaction on real glass surfaces; on an iOS 18 device confirm fallback materials and the footer note. |
| CH-AC-05 | Choose built-in/family fonts, import a font file, restart and confirm app-wide font + fallback log for a removed family. |
| CH-AC-13 / CH-LS-01 / CH-LS-03 / CH-LS-04 / CH-LS-05 | Play a track with synced, translated, romanised/furigana and Genius-annotated lyrics. Verify style cards, timing mode, Delay slider 0..1000 ms per output, translation/largest-line ordering, pronunciation/furigana, meanings source gating and live notification updates. Confirm unavailable translation network failures are safe. |
| CH-LS-06 | With lyrics playing, check lock screen, Dynamic Island/Control Center and CarPlay: artist line swaps to lyrics, Split long lines and Gap 0–10 s behave as set; disable and confirm artist returns. |
| CH-DA-04 | Play tracks across artists and periods; confirm logging, Week/Month/Year/All totals, chart/streaks, export/import/clear; check digits/VoiceOver. |
| CH-DA-07 | Enable AI badge / Include likely AI, restart when required; check artist/search flags on real artist pages in the target region and both preview states. |
| CH-EI-06 / CH-EI-07 | With network, run Check for updates, verify status/error/rate-limit states, auto-check persistence; export to Files, change settings, import, reset all and confirm defaults/restart/exclusions. |
| CH-MI-06 / CH-MI-07 | Toggle Icons only/Apple-style icons/Fade under the tab bar and confirm the tab bar refreshes without restart and the gradient sits under real scrolling content; change mini-player square cover/controls/Artist under the title and confirm the card updates without restart and follows track changes; add a tab via Name/Link/icon, verify route opens and persists after relaunch; try invalid/unroutable link rejection. |
| CH-MI-08 / CH-MI-09 / CH-MI-10 | Toggle Home, Search and Library rows and confirm each matching section relayouts live without restart; check downloaded content/offline. |
| CH-MP-13 | Run 15/30/60-minute timers, End of track, End of album and Cancel; confirm countdown row, fade choice, volume fade, pause and audio-output behaviour with screen locked. |
| CH-MP-14 | On haptic-capable hardware test Button taps, strength 10–200%, Music Haptics, music strength and Follows (Everything/Beat/Bass); confirm no In the background switch and no background vibration claim. |

## CI workflows

`.github/workflows/validate.yml` runs read-only static validation on pushes and pull requests
(documentation validator, GitHub config validator, layer checks, generator checks and selected
host tests) with no secrets. `.github/workflows/build-ipa.yml` is manual only, read-only, runs the
fail-closed foundation gate on a maintainer-supplied clean Spotify 9.2.4 input and is not a
release; clean input exits 3 by design. `.github/workflows/cla.yml` records CLA acceptance. See
the workflow files for exact triggers. Documentation validation and the host harnesses are the
recommended PR checks even when no IPA build is possible.

## Related documents

- [Building](building.md)
- [Debugging](debugging.md)
- [Verification status](../verification/verification-status.md)
- [Test results](../../../outputs/test-results.md)


## Full Chroma reconstruction pass (23 December 2026)

A later Phase 14 pass rebuilt the Chroma settings look after the earlier simulator renders were
rejected as unlike Chroma. `harness/phase14` now adds a mock mini-player and five-item tab bar
(`NowPlaying_BarPageImpl`) so `SGBarsHeight()` and restart-bar placement are exercised.
`sh harness/phase14/test.sh` passes on the booted iPhone 16e iOS 26.3 simulator with 51 helper
checks, **9/9 static tests** and **29/29 simulator cases** (default-accent red, back-button-return,
pronunciation Alphabet and five settings-search fixture cases added); `PHASE14_SKIP_SIM=1` runs the same host/static checks without the
simulator. New captures (21 distinct pages plus the restart state) are in
`outputs/phase14-simulator-evidence/` with `manifest.json`; the comparison is
`outputs/phase14-chroma-visual-comparison.md`. Update-channel host checks cover four builds:
production (PwEevee endpoint, no testing base), testing (checks disabled, no endpoint/base),
testing+resources (raw testing base only), and unknown (fails closed: checks disabled, no endpoint or testing base). The device
checklist above remains **unexecuted**; the full Spotium app still cannot be built or launched
because the foundation gate is blocked. The full 85-ID audit and continuation plan are
`outputs/phase14-full-feature-audit.json` and `outputs/phase14-feature-implementation-plan.md`.

### Shader workstream tests (23 December 2026)

`sh harness/shader/test.sh` runs the clean-room Metal shader checks listed in the table above. It
builds a combined simulator app from the real shader and settings-page sources with Spotify lyric
stubs, checks 66 host cases, 130 static cases, 60 simulator selftest checks (including all five
shader pipelines, selection switching, pause/resume and disable/render-failure fallback), and validates the
12 captures in `outputs/phase14-shader-screenshots/` (5 raw shaders, 5 with a clearly labelled mock
player overlay, 2 Shaders settings states). The captures use a mock player, not Spotify's player.
The shader architecture, audit, compatibility matrix, test results and visual comparison are in
`outputs/phase14-shader-architecture.md`, `outputs/phase14-shader-audit.md`,
`outputs/phase14-shader-compatibility.json`, `outputs/phase14-shader-test-results.md` and
`outputs/phase14-shader-visual-comparison.md`. Real Spotify runtime and physical-device testing
remain unverified.

### Phase 15B host and simulator follow-up (23 December 2026)

`sh harness/phase15b/test.sh` exits 0: diagnostics 24 checks, localization 23 checks (Automatic
plus ten languages, all 74 keys used by Spotium-owned pages translated), settings search 16 checks
(including non-contiguous match ranking) and page transition 5 checks, plus 35 source-wiring
checks. `sh harness/phase14/test.sh` runs 29/29 simulator cases: the five new fixture cases drive
the real `SGSettingsSearchPage` through search, Appearance-row lookup, page-row and root-switch
targets, a nested Pronunciation-page result and a no-match state. `sh harness/lyrics/test-romanise.sh`
runs 24 checks, adding Latin/Hangul Alphabet, preference and cache-prefix cases. The gates remain
fail-closed: `scripts/verify-source-foundation.py --json` exit 3 (10/77 features, no candidate
IPA), the old `outputs/Spotium-v4-test.ipa` exits 4 and 1 from the two IPA checks. Details are in
`outputs/phase15b-build-and-regression-results.md`.
