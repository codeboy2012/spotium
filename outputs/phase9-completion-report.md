# Spotium v4 — Phase 9 completion report

Date: 22 December 2026. Working tree only; nothing committed, pushed, tagged or released. Primary
target **Spotify 9.2.4** (build 920402656); Pixie Download Manager 1.5 remains required and
default-on; 9.2.8 remains unsupported/fail-closed at the pipeline and target selector.

## 1. Baseline

- Branch `main`, HEAD `031be5df5f3bf26ee40dfbaf43b6d5c4eaed1716`; remotes `pweevee`, `spotium`,
  `upstream`; 0 staged files.
- Git status at start: 154 deleted, 79 modified, 105 untracked path entries. At end: 154 deleted,
  87 modified, 106 untracked path entries (no staged files, no history change).
- Preserved references (hashes unchanged): `outputs/Spotium-v4-test.ipa`
  `9a613853…` (155,270,196 bytes), root `LICENSE` `29885bbe…`, `version.txt` `bb8408e7…` (`3.6.2`),
  clean 9.2.4 reference `0cbca7e6…` (read only), 307 Chroma screenshots / 31 official clips / 750
  frames (validated unchanged).
- Baseline suites: `harness/phase7` 11 tests, `harness/pixie` 18, `harness/vitrine` 5, `harness/phase8`
  passing. Previously failing/limited: `harness/icons` (actually already passing), `harness/morph`,
  `harness/player`, `harness/update`, audio-effects architecture/CLI host test.
- Phase 8 evidence validator and matrix: OK; 85 feature IDs; no device verification exists.

## 2. What was fixed

| Fix | Source | Regression test |
|---|---|---|
| `harness/morph/build.sh` hard-coded `/Users/vojta/...` paths | repo-relative `SRC`/`OUT` | morph harness build in `harness/phase9/test.sh` |
| `harness/player` link failures (newer modules) | `harness/player/build.sh` + `harness/player/stubs.m` + README (harness-only stubs; NaturalLanguage linked) | player harness build in `harness/phase9/test.sh` |
| `harness/update` missing `Usage.m` symbols | `harness/update/build.sh` compiles real `Shared/About/Usage.m`, adds `main.m` and README | update harness build in `harness/phase9/test.sh` |
| `harness/icons` "stale fixture" record was outdated; actual fixture already matches 82 PNGs / 73 added / 9 skipped | none needed (verified) | `sh harness/icons/test.sh` (exit 0) |
| Audio-effects Mac CLI built only arm64 and could not run on this x86_64 host | `vendor/audio/Makefile` + `harness/audio-effects/build.sh` use host arch; `build-sim.sh` and page build updated | `harness/phase9` runs generated-WAV engine CLI: `all passed: 0 failed` |
| Preset snapshot/restore dropped the master switch (`SGKeyDSP`) | `tweak/Sources/Shared/AudioEffects/AudioEffectsPresets.m` snapshots/restores `SGKeyDSP` | `harness/phase7/audio_outputs_main.m` + `test_phase7.py::test_audio_effects_host` (13 tests total) |
| Per-output preset helpers had no host test / page build omitted them | `harness/phase7/audio_outputs_main.m`, `harness/phase7/stubs/Core/SGCore.h`, `harness/audio-effects-page/build.sh` | `harness/phase7/test.sh`, `harness/phase9/test.sh` |
| `harness/regression` had brittle raw-string checks | whitespace-normalized matches, labelled failures, all prior checks kept + new checks | `sh harness/regression/test.sh`: 7353 checks, 0 failures |
| Pixie host glue lacked centralized URI/state/timeout/once rules; duplicate callbacks, non-main-thread UI updates and malformed metadata were possible | new `tweak/Sources/Shared/Pixie/PixieCore.{h,m}`; hardened `PixieDownloads.{h,m}`, `PixieArtistMenu.x`, `OfflineLyrics.x` (main-queue state, metadata checks, duplicate/empty removal guards, saved-song source check/resumed refresh on re-enable); new `OfflineLyricsDatabase.swift` separates SQLite statistics (counts only `injected` rows) from `OfflineLyricsStore.swift` | `harness/pixie` host C tests (`test_host.m`, `test_probe.m`, `test_flagforce_stub.m`), Swift+SQLite test `offline_store_main.swift` (25 checks); `harness/pixie/test.sh` 20 tests |
| `verify-pixie.py` could fail on directory entries while checking exports; `pixie-report.py` output errors were uncaught | `scripts/verify-pixie.py`, `scripts/pixie-report.py` | `harness/pixie/test_pixie.py` (verify failure modes, report error path; 20 tests) |
| Listening stats parsing/merge/totals edge cases; stale overview/chart after period changes; page had an unused variable that broke `-Werror` build | `tweak/Sources/Shared/ListeningStats/SGPlayLog.m` (strict timestamps/ms, malformed skip, minute-bucket merge dedup, nil-safe helpers); `ListeningStatsPage.m` (`updateCounts:summary:`, `refreshOverview`, valid-play `periodMs`; removed unused `now`) | `harness/phase8/listening_stats_main.m` (25 checks), new `stats_edges_main.m` (3 TZ/first-weekday runs), new `prefs_migration_main.m` (13 checks) in `harness/phase8/test.sh` |
| `SGLyricsForgetTrack`/`SGLyricsNoteTrackNames` assumed string arguments | `tweak/Sources/Shared/LyricsSources/LyricsSources.m` checks types before `.length` | `harness/phase9/test.sh` "lyrics name-note guards"; `harness/phase8/test.sh` |
| `scripts/pipeline.sh` had a stray uncommented line at the top; could write over the input; no read-only preflight; `--check` stopped early on missing Pixie sources instead of showing the preflight table; unclear version errors; could publish on a changed input | `scripts/pipeline.sh`: removed stray line; early output resolution; refuse output == input/directory; `--check` preflight (one shared Pixie prerequisite list for build fail-fast and the preflight table); explicit `SPOTIFY_VERSION` errors; new `scripts/check-publishable.sh` called before publish (refuses missing/empty staged IPA or changed input SHA) | `harness/foundation/test.sh` (same-file/directory output guards, `--check` exit 3/2, garbage zip, non-dict plist, malformed icon fields, publish-check helper cases, real clean 9.2.4 check); `harness/pixie/test_pixie.py` pipeline preflight/wiring/cleanup tests; `harness/phase9` syntax checks for both scripts |
| `verify-foundation.py` crashed on non-dictionary Info.plist or malformed icon fields (`CFBundleIcons`, `CFBundlePrimaryIcon`, `CFBundleAlternateIcons`); clean-9.2.4 and not-readable messages were incomplete | `scripts/verify-foundation.py` (malformed plist fields → `not-spotify` exit 2; clear policy message naming required buildable Chroma 9.2.4 foundation; "No IPA was built.") | `harness/foundation/test.sh` (non-dict Info.plist; each malformed icon field) |

## 3. What functionality was improved

- **Pixie 1.5 reliability:** validated Spotify URIs before engine calls, single-fire callback gate,
  timeout clamping, main-thread marshalling,   state-code mapping, guarded artist/track menu rows,
  consistent offline-lyrics database statistics, saved-song source check/resumed refresh on re-enable,
  safer verifier/report tools.
  `--no-pixie` / `PIXIE=0` remains a diagnostic-only escape hatch. The engine build, injection and
  `verify-pixie.py` now work end-to-end on a temporary copy of the 9.2.4 test IPA (9 exports, arm64,
  UUID `D7A6A3AE-1B3A-3F7C-9F90-29D39340D28E`, target profile `d7a6a3ae1b3a3f7c9f9029d39340d28e`).
- **Listening stats:** stricter import parsing, no malformed rows counted, minute-bucket de-dup,
  corrected refresh of overview rows and 24-hour chart, valid-play filtering for periods, broader
  deterministic host coverage across time zones and calendar first-weekday settings.
- **Audio effects:** master switch now part of snapshot/restore; per-output presets covered by real
  host tests; DSP engine CLI runs on the host and passes; build system no longer forces arm64 on an
  x86_64 host.
- **Test infrastructure:** `harness/phase9/test.sh` combines pipeline syntax, Python compile,
  foundation/regression checks, morph/player/update builds, audio host/sim/page builds and the DSP
  engine CLI. `harness/foundation` and `harness/regression` are stronger and clearer; the five
  reported harness failures are resolved or conclusively explained.
- **Build pipeline:** read-only `--check` preflight, output/publish guards, deterministic
  foundation/version errors, Pixie preflight and cleanup verified by tests.

## 4. Tests now passing

| Check | Result |
|---|---|
| `sh harness/phase7/test.sh` | 13 tests OK |
| `sh harness/pixie/test.sh` | 20 tests OK |
| `sh harness/pixie/test-build.sh` | exit 0 on temporary copy (engine build + verify) |
| `sh harness/vitrine/test.sh` | 5 tests OK |
| `sh harness/phase8/test.sh` | exit 0: docs/matrix/branding/py_compile/intake/evidence checks, stats 25 + edge runs + prefs 13 checks, static and clean-9.2.4 checks |
| `sh harness/phase9/test.sh` | exit 0: 12 checks OK (pipeline syntax, compile, foundation, regression, morph/player/update builds, audio host/sim/page builds, DSP CLI, lyrics guard) |
| `sh harness/foundation/test.sh` | 0 failures |
| `sh harness/regression/test.sh` | 7353 checks, 0 failures |
| `sh harness/branding/test.sh`; `sh harness/safari/test.sh` | 0 failures / 0 failures |
| `sh harness/icons/test.sh` | discovered=82 added=73 skipped=9 verified=73 |
| `sh scripts/check-layers.sh`; `python3 scripts/validate-docs.py`; `python3 scripts/generate-feature-matrix.py --check`; `python3 scripts/validate-chroma-evidence.py`; branding audit | all exit 0 |
| Tweak package build (`gmake clean package`, `THEOS=$HOME/theos`) | exit 0; only warning `ld: warning: -multiply_defined is obsolete` |

Exact commands, exit codes and logs are in `outputs/phase9-test-results.md`.

## 5. Build artifacts

| Artifact | Size | SHA-256 |
|---|---:|---|
| `tweak/packages/com.spotipw_3.6.2_iphoneos-arm.deb` | 2,673,410 bytes | `a482ca8a75c48be1cca6cf4d4888508c0c5473e50bb40ca5efd759ad12ea9245` |
| Packaged dylib `.theos/_/Library/MobileSubstrate/DynamicLibraries/spotifyglass.dylib` | — | `f13c54d4b0937a19f0b32b4b0965fd765e138375e6c9f98322044a89994e011a` |
| Temporary Pixie output (deleted after test) | — | `a8907352590d3df008756dc36ca1a8834ac4856cd21fdc3de66bf2889b135803` |

**No canonical IPA was produced.** `outputs/Spotium-v4-test.ipa` is unchanged.

## 6. Did the 9.2.4 foundation gate change?

**No.** The gate policy is unchanged and was not bypassed. What changed is the accuracy of the
record and messages:

- A clean Spotify 9.2.4 IPA **does** exist at
  `~/Downloads/SpotifyIPAs/com.spotify.client_v9.2.4_und3fined.ipa` (SHA-256 `0cbca7e6…`, 9.2.4
  build 920402656); it is correctly classified `clean-spotify` with `not-a-chroma-foundation` and
  refused with exit 3. The Phase 8 claim that no clean 9.2.4 IPA existed was inaccurate; the real
  missing prerequisite is an **authorized, buildable Chroma foundation for Spotify 9.2.4** (source
  or a source-carrying kit). Compiled-only Chroma 1.2.0 (9.2.4) exits 5, Chroma 1.3.0 (9.2.8)
  exits 5; the existing Spotium test IPA exits 4.
- `verify-foundation.py` now names that requirement in the clean-9.2.4 message and handles a
  non-dictionary Info.plist safely; the pipeline has a read-only `--check` mode and publish-time
  guards. Evidence needed to pass the gate is detailed in
  `outputs/phase9-build-pipeline-audit.md`.

## 7. What still requires device testing

No feature has device verification. Prioritized list: audio import-slot rebind (effects, Music
Haptics, speed/pitch, sleep fade, per-output presets); Pixie 1.5 lifecycle in a signed IPA;
network response rewrites and 304 pinning; settings/UI injection in both looks; Listening Stats
page/chart and Button taps haptics; lyrics sources/timing/translation/meanings/romanisation/delay,
lock-screen lyrics and imported LRC; Phase 8 stats page, per-output presets and per-output lyrics
delay; Live Activity, keyboard commands, animated artwork; gesture zones (`Gestures.x`) and
`ArtistSkip.x`, whose 9.2.4 host class is absent and must be found from runtime evidence; canonical
pipeline extensions/signing/install. The unexecuted checklists remain
`outputs/spotium-v4-test-plan.md` and `docs/research/pixie/spotify-924-device-validation.md`.

## 8. Exact next highest-value tasks

1. Obtain an authorized, buildable Chroma 9.2.4 foundation (source or source-carrying kit) with
   provenance/license authorization, or get an explicit owner decision changing the v4 gate
   contract; add deterministic tests when it exists.
2. Produce a signing certificate/profile with App Group entitlement; build and install a signed
   IPA and run both device checklists, starting with audio import-slot rebinding and Pixie.
3. Add a unified post-build IPA verifier plus pre-build architecture check to `scripts/pipeline.sh`
   (details in `outputs/phase9-build-pipeline-audit.md` §7).
4. Find the real 9.2.4 host class for `Gestures.x` / `ArtistSkip.x` from device runtime evidence;
   clean up absent `HeadGestures.x` hooks once the Like path is confirmed.
5. Address the remaining stats correctness edge cases (repeat-one, last-play loss on termination)
   and decide whether a runtime 9.2.8 guard is needed beyond the pipeline refusal/warning.

## 9. Documentation and matrix updated

- New: `outputs/phase9-completion-report.md`, `outputs/phase9-test-results.md`,
  `outputs/phase9-build-pipeline-audit.md`, `outputs/phase9-runtime-readiness.md` (includes the
  updated technical-debt and priority table in §10).
- Updated existing docs: `docs/user/known-issues.md`, `docs/development/testing.md`,
  `docs/development/building.md`, `docs/research/verification-status.md`,
  `docs/research/spotify-9.2.4-compatibility.md`, `docs/architecture/packaging-and-installation.md`,
  `docs/architecture/pixie.md`, `docs/architecture/audio-effects.md`,
  `docs/research/pixie/pixie-integration-architecture.md`, `docs/README.md`, `CHANGELOG.md`,
  `SPOTIUM-IMPLEMENTATION-RECORD.md`, `outputs/test-results.md` (§16), and
  `outputs/blocked-and-unverified.md` (Phase 9 note).
- **Feature matrix:** regenerated/checked with no change. No status change is justified because
  the status changes require device evidence; this phase added host/static/build evidence only,
  and the matrix remains the authoritative 85-ID record with zero verified features.