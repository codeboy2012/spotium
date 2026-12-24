# Phase 9 — test results

Date: 22 December 2026. Host: macOS 26.7.3, x86_64; Theos at `$HOME/theos`; iPhoneOS 26.2 SDK.
All results below are from commands actually run in this phase. No device, signed IPA or
simulator launch was used. Exit statuses and outputs are from the final tree after Phase 9 edits.

## 1. Baseline before Phase 9

Recorded at the start of the phase on branch `main`, HEAD
`031be5df5f3bf26ee40dfbaf43b6d5c4eaed1716`, remotes `pweevee`, `spotium`, `upstream`; 0 staged,
154 deleted, 79 modified and 105 untracked path entries. `harness/phase7` had 11 tests, `harness/pixie` 18, `harness/vitrine` 5, and `harness/phase8` passed. The recorded failing/limited harnesses were `harness/icons`, `harness/morph`, `harness/player`, `harness/update` and the audio-effects Mac CLI/architecture test; `harness/pixie/test-build.sh` was previously listed as not run (engine build verification).

Reference hashes at baseline and after this phase (unchanged):

- `outputs/Spotium-v4-test.ipa` — 155,270,196 bytes, SHA-256 `9a613853649ecd685626bb0ed3ac96bc3f08102559c6a95d4e4f8878fe863c00`
- Root `LICENSE` — `29885bbe8c73cf6a8775f292f6021e74b6661741e0474e514cd3789c0fc92bf3`
- `version.txt` — `bb8408e7188bc6e00f87159c1898e6bfee03926fb2c65b5af3f372a7abfbc7fb` (`3.6.2`)
- Clean 9.2.4 reference `~/Downloads/SpotifyIPAs/com.spotify.client_v9.2.4_und3fined.ipa` — 165,540,314 bytes, SHA-256 `0cbca7e6761c71cb98ce87fd0d0f427d043a2c462842f7c581358ed587cf9793` (read only)

## 2. Previously failing harnesses

| Harness | Root cause found | Fix | Result |
|---|---|---|---|
| `harness/icons/test.sh` | Already passing; the Phase 8 "stale fixture" note was outdated. The fixture now matches 82 PNGs / 73 added / 9 skipped | No change | **exit 0** — `discovered=82 added=73 skipped=9 verified=73` (re-verified; was already green) |
| `harness/morph/build.sh` | Hard-coded `/Users/vojta/...` source and output paths | Repo-relative `SRC`/`OUT` in `harness/morph/build.sh` | **exit 0** — simulator harness builds |
| `harness/player/build.sh` | Harness did not link newer modules (NaturalLanguage, translation, meanings, romanise, imported LRC, delay, landscape, `SGTopController`, etc.) | `harness/player/build.sh` links NaturalLanguage; new `harness/player/stubs.m` supplies harness-only stubs; README notes staleness | **exit 0** — harness app builds |
| `harness/update/build.sh` | Missing `SGUsageNoteAsked`/`SGUsageOwed`; harness did not compile production `Usage.m` | `harness/update/build.sh` compiles real `Shared/About/Usage.m` plus `main.m` with `SGLyricsOrder()` stub; README added | **exit 0** — harness builds |
| Audio-effects architecture test | Mac CLI forced arm64; host is x86_64. Preset snapshot/restore omitted the `SGKeyDSP` master switch; per-output objects were not wired/tested | `vendor/audio/Makefile` and harnesses use host arch; `AudioEffectsPresets.m` snapshots/restores `SGKeyDSP`; `harness/phase7/audio_outputs_main.m` + `stubs/Core/SGCore.h` and tests in `test_phase7.py` | **exit 0** — Mac CLI runs on generated 48 kHz stereo WAV: `all passed: 0 failed`; 13/13 Phase 7 tests pass |
| `harness/regression/test.sh` | Brittle exact source-string matches; no labelled diagnostics | Rewritten with whitespace-normalized matches, labelled failures, 100% of prior checks kept plus new ones | **exit 0** — `Regression checks: 7353 checks, 0 failures` |

All subsequent API/selector/architecture assumptions were checked in source and in the reference
binaries; none of the fixes removed or weakened an assertion. See `harness/phase9/test.sh`, which
rebuilds the morph/player/update and audio harnesses and runs the audio engine CLI on every run.

## 3. Final command results

| Check | Exact command | Exit | Observed result |
|---|---|---:|---|
| Phase 7 suite | `sh harness/phase7/test.sh` | 0 | `Ran 13 tests in 4.114s` — OK (includes new audio host build/run and per-output preset/snapshot checks) |
| Pixie suite | `sh harness/pixie/test.sh` | 0 | `Ran 20 tests` — OK (final run after the audit fixes); includes host C glue tests (base/probe/flagforce modes), offline-lyrics Swift+SQLite database test, pipeline preflight (fail-fast and `--check` table with missing Pixie sources)/fail-closed/escape-hatch checks, `verify-pixie.py` failure modes, host-symbol restriction and publish-check wiring |
| Pixie engine temp build test | `sh harness/pixie/test-build.sh` | 0 | Temporary copy of `outputs/Spotium-v4-test.ipa`: target `d7a6a3ae1b3a3f7c9f9029d39340d28e`; output SHA-256 `a8907352590d3df008756dc36ca1a8834ac4856cd21fdc3de66bf2889b135803`; probe 2,234,512 bytes, arm64, 9 exports; `LC_LOAD_DYLIB`, UUID `D7A6A3AE-1B3A-3F7C-9F90-29D39340D28E`; `Pixie verified … on Spotify 9.2.4 (920402656)`; temp dir removed |
| Vitrine port suite | `sh harness/vitrine/test.sh` | 0 | `Ran 5 tests in 2.380s` — OK |
| Phase 8 suite | `sh harness/phase8/test.sh` | 0 | Docs validation OK (40 maintained, 40 required, 85 IDs); matrix freshness OK; branding audit + self-test OK; `py_compile` OK; Chroma intake self-test OK; evidence validation OK (307 screenshots, 31 clips, 403 records, 85 IDs); Listening stats host test 25 checks `all passed`; edge-case host test `all passed` in 3 runs (`TZ=America/New_York firstWeekday=1` 92 checks, `firstWeekday=2` 92 checks, `TZ=Asia/Tokyo firstWeekday=1` 85 checks); preference migration 13 checks `all passed`; static checks OK; clean-9.2.4 reference checks (6 AI flags, key command class, audio rebind symbol) present |
| Phase 9 combined suite | `sh harness/phase9/test.sh` | 0 | 12 checks OK: pipeline syntax (`pipeline.sh` and `check-publishable.sh`); Python compile; foundation gate; regression checks; morph/player/update harness builds; audio-effects host build; simulator build; page build; audio engine CLI; lyrics name-note guards |
| Foundation gate tests | `sh harness/foundation/test.sh` | 0 | `Foundation checks: 0 failures` — includes non-dict Info.plist, malformed `CFBundleIcons`/`CFBundlePrimaryIcon`/`CFBundleAlternateIcons`, garbage zip, `--check` exit 3 and exit 2, output==input and directory-output guards, publish-check helper (changed input, empty/missing staged, valid), real clean 9.2.4 optional check |
| Regression checks | `sh harness/regression/test.sh` | 0 | `Regression checks: 7353 checks, 0 failures` |
| Branding checks | `sh harness/branding/test.sh` | 0 | self-test 11 cases passed; `Branding tests: 0 failures` |
| Safari content tests | `sh harness/safari/test.sh` | 0 | `Safari content tests: 0 failures` |
| Icons harness | `sh harness/icons/test.sh` | 0 | `discovered=82 added=73 skipped=9 verified=73` |
| Audio engine CLI (run by Phase 9) | generated 12 s stereo 48 kHz WAV → `harness/audio-effects/build/audio-effects <wav> <outdir>` | 0 | `all passed: 0 failed` |
| Tweak compile + package | `cd tweak && THEOS=$HOME/theos env -u MAKELEVEL gmake clean package` | 0 | 251 `Compiling Sources` lines (99 `.x`, 147 `.m` including generated `SGFlagList.m`, 5 `.swift`); only warning `ld: warning: -multiply_defined is obsolete`; package and dylib hashes below |
| Layer rules | `sh scripts/check-layers.sh` | 0 | Pass |
| Documentation validation | `python3 scripts/validate-docs.py` | 0 | `documentation validation OK: 40 maintained Markdown files, 40 required files, 85 feature IDs, no broken links or unsupported claims` (final doc count may include updated files; same maintained set) |
| Feature matrix freshness | `python3 scripts/generate-feature-matrix.py --check` | 0 | `feature-matrix.md is up to date (85 IDs)` |
| Branding audit | `python3 scripts/branding-audit.py --self-test`; `python3 scripts/branding-audit.py --quiet` | 0 | 11 cases passed; workspace audit pass |
| Chroma evidence validation | `python3 scripts/validate-chroma-evidence.py` | 0 | `Chroma evidence validation: OK (307 screenshots, 31 clips, 403 evidence records, 85 feature IDs)` |
| Clean 9.2.4 foundation check | `python3 scripts/verify-foundation.py "$HOME/Downloads/SpotifyIPAs/com.spotify.client_v9.2.4_und3fined.ipa"` | 3 (expected) | `clean-spotify`, 9.2.4 (920402656), no Chroma foundation; message names required buildable Chroma foundation; no IPA built |
| Pipeline with clean 9.2.4 | `sh scripts/pipeline.sh "$HOME/Downloads/SpotifyIPAs/com.spotify.client_v9.2.4_und3fined.ipa" --no-flex -o /tmp/spotium-phase9/p9-should-not-build.ipa` | 3 (expected) | Stops at foundation; output file not created |
| Pipeline preflight | `sh scripts/pipeline.sh "$HOME/Downloads/SpotifyIPAs/com.spotify.client_v9.2.4_und3fined.ipa" --check` | 3 (expected) | `foundation: BLOCKED (status 3)`; tools/SDK/Pixie sources OK; no IPA built |
| Existing test IPA gate | `python3 scripts/verify-foundation.py outputs/Spotium-v4-test.ipa` | 4 (expected) | Already-built Spotium output; rejected; unchanged |
| Canonical pipeline, signing/install, device tests | — | — | **Not run:** foundation gate blocks; no certificate/profile; device checklists unexecuted |

## 4. Artifacts produced in Phase 9

| Artifact | Size | SHA-256 | Notes |
|---|---:|---|---|
| `tweak/packages/com.spotipw_3.6.2_iphoneos-arm.deb` | 2,673,410 bytes | `a482ca8a75c48be1cca6cf4d4888508c0c5473e50bb40ca5efd759ad12ea9245` | Rebuilt after the `ListeningStatsPage.m` unused-variable fix; exit 0 |
| Packaged dylib inside `.theos/_/Library/MobileSubstrate/DynamicLibraries/spotifyglass.dylib` | — | `f13c54d4b0937a19f0b32b4b0965fd765e138375e6c9f98322044a89994e011a` | Staged/stripped/signed copy from the same build |
| Temporary Pixie output `/tmp` IPA | — | `a8907352590d3df008756dc36ca1a8834ac4856cd21fdc3de66bf2889b135803` | Produced by `harness/pixie/test-build.sh` on a temp copy; deleted by the script's trap |
| `outputs/phase9-completion-report.md`, `outputs/phase9-test-results.md`, `outputs/phase9-build-pipeline-audit.md`, `outputs/phase9-runtime-readiness.md` | — | — | This phase's reports |

No canonical IPA was produced. `outputs/Spotium-v4-test.ipa` and all reference IPAs/screenshots/videos
were left unchanged (Chroma evidence validator passed; reference hashes above unchanged).

Build warnings observed: `ld: warning: -multiply_defined is obsolete` (existing tweak link
warning) and compiler warnings inside simulator harness builds (existing; harness-only). No new
warnings in the tweak package compile were seen in the final log; the build uses `-Werror` and
failed earlier on the unused `now` variable, which was removed before the successful build.

## 5. Not verified

- Any device runtime/UI/audio behaviour (including the new stats refresh, per-output presets,
  Pixie lifecycle, and all Phase 5–8 hooks).
- Canonical IPA pipeline stages after the foundation gate (cyan injection, extensions, widget
  patching, final packaging) in this phase; the Pixie build/verify path was exercised only on a
  temporary copy of the existing test IPA.
- Signing, installation, GitHub Actions workflow.
- 9.2.8 support (intentionally unsupported; pipeline/target selection fail closed).
