# Spotium v4 — Phase 10 test results

Date: 22 December 2026. Working tree only; nothing committed, pushed, tagged or released.
Host: Darwin 25.6.0 `x86_64` Mac, Xcode iPhoneOS 26.2 SDK, target `arm64`, Theos at `~/.theos`,
`gmake`/`ldid`/`dpkg-deb`/`cyan` present. All commands ran from the repository root unless noted.
No command installed, signed, replaced or removed anything on a device.

## 1. Final results

| Suite / command | Exit | Result |
|---|---:|---|
| `sh harness/phase7/test.sh` | 0 | `Ran 13 tests ... OK` (includes audio host checks) |
| `sh harness/pixie/test.sh` | 0 | `Ran 20 tests ... OK`; includes PixieCore/host glue, Swift+SQLite offline store and verifier failure-mode tests |
| `sh harness/pixie/test-build.sh` | 0 | Temporary `/tmp` copy only: 9.2.4 profile discovered (`d7a6a3ae1b3a3f7c9f9029d39340d28e`), Pixie 1.5 engine built, `SpotifyAudioProbe.dylib` 2,234,512 bytes arm64 with 9 exports, linked to Spotify UUID `D7A6A3AE-1B3A-3F7C-9F90-29D39340D28E`; output hash `db4bccd374917ee3c91838b0a603f537a2d54085d39a38ef4c23d6b814ebfdfa`; temp copy deleted by trap. Not a canonical build. |
| `sh harness/vitrine/test.sh` | 0 | `Ran 5 tests ... OK` |
| `sh harness/phase8/test.sh` | 0 | Docs validator OK; matrix fresh; branding self-test + workspace audit pass; Python compile OK; Chroma intake self-test pass; evidence validation OK (307 screenshots, 31 clips, 403 records, 85 feature IDs); listening stats helpers 25 checks all passed; edge-case harness 293 `ok` lines across 3 TZ/first-weekday runs, 0 failures; preference migration 13 checks all passed; static and clean-9.2.4 checks OK |
| `sh harness/phase9/test.sh` | 0 | 12 checks OK: pipeline syntax, Python compile, foundation gate, regression checks, morph/player/update builds, audio host/sim/page builds, DSP CLI on generated WAV (`all passed: 0 failed`), lyrics argument guards |
| `sh harness/regression/test.sh` | 0 | `Regression checks: 7372 checks, 0 failures` |
| `sh harness/foundation/test.sh` | 0 | `Foundation checks: 0 failures` (includes `--check` exit 3/2, output guards, malformed plist/zip and clean 9.2.4 reference) |
| `sh harness/icons/test.sh` | 0 | discovered=82 added=73 skipped=9 verified=73; synthetic fixture verified=2; `Icon script tests: 0 failures` |
| `sh harness/branding/test.sh` | 0 | 11 self-test cases; `Branding tests: 0 failures` |
| `sh harness/safari/test.sh` | 0 | `Safari content tests: 0 failures` |
| `python3 scripts/validate-docs.py` | 0 | `documentation validation OK: 40 maintained Markdown files, 40 required files, 85 feature IDs, no broken links or unsupported claims` (final run after Phase 10 docs edits) |
| `python3 scripts/generate-feature-matrix.py --check` | 0 | `feature-matrix.md is up to date (85 IDs)` |
| `sh harness/phase10/test.sh` | 0 | `Ran 25 tests ... OK` (28.4 s, re-run after audit fixes); unified IPA verifier, Mach-O/ar helpers, preflight (SDK/profile/dependency prerequisites), pipeline wiring and final-verifier publish blocking, 9.2.4 static compatibility and regression fixes |
| `sh harness/compat/test.sh` | 0 | `compat host: 38 checks, 0 failed`; static checks OK; simulator test binary built (not launched in Phase 10) |
| `sh scripts/check-layers.sh` | 0 | Pass |
| `cd tweak && THEOS=$HOME/theos env -u MAKELEVEL gmake clean package` | 0 | Built `tweak/packages/com.spotipw_3.6.2_iphoneos-arm.deb` (2,673,778 bytes, SHA-256 `73ec9543…`); packaged dylib SHA-256 `77a0dd0e…`; only warning `ld: warning: -multiply_defined is obsolete` |

## 2. Pipeline / verification commands

| Command | Exit | Observed result |
|---|---:|---|
| `python3 scripts/verify-preflight.py "$HOME/Downloads/SpotifyIPAs/com.spotify.client_v9.2.4_und3fined.ipa" --require-pixie --json` | 0 | Overall PASS (23 checks: 23 PASS, 0 FAIL, 0 N/A, 0 NOT_VERIFIABLE), re-run after audit fixes: host/tools including required `swiftc`, Xcode iPhoneOS 26.2 SDK + real arm64 clang compile-link probe, project inputs, both static libraries, Pixie sources and validated 9.2.4 target profile PASS |
| `sh scripts/pipeline.sh "$HOME/Downloads/SpotifyIPAs/com.spotify.client_v9.2.4_und3fined.ipa" --no-flex --check` | 3 (expected) | `foundation: BLOCKED (status 3)`; architecture preflight `OVERALL: PASS (exit 0)`; `preflight: BLOCKED (status 3)` because the foundation gate status is preserved; no output IPA written |
| `python3 scripts/verify-ipa.py outputs/Spotium-v4-test.ipa --json` | 1 (expected) | 24 PASS / 5 FAIL: `plist.overlay` missing `MusicHapticsSupported`; `entitlements.main` lacks `group.com.spotify.client.localfiles`; `pixie.engine`, `pixie.injection`, `pixie.notices` absent. Archive integrity, paths, version 9.2.4, arm64 main, tweak/AppGroups dylibs, stock and Spotium extensions and widget entitlements PASS. File hash unchanged. |
| `python3 scripts/verify-ipa.py outputs/Spotium-v4-test.ipa --no-pixie --json` | 1 (expected) | Pixie checks become `NOT_APPLICABLE`; `plist.overlay` and `entitlements.main` remain FAIL |
| `python3 scripts/verify-ipa.py "$HOME/Downloads/SpotifyIPAs/com.spotify.client_v9.2.4_und3fined.ipa" --json` | 1 (expected) | Clean Spotify 9.2.4 base fails as a v4 output: version/main architecture PASS; tweak, Spotium extensions and Pixie checks FAIL |
| `unzip -tq outputs/Spotium-v4-test.ipa` | 0 | `No errors detected in compressed data` |

Synthetic fixture tests inside `harness/phase10/test_phase10.py` cover: valid complete IPA (all 29
checks PASS), missing components/load commands/resources/metadata, unsigned vs absent vs corrupt
entitlements, missing/wrong App Groups, 9.1.90 `NOT_VERIFIABLE`, 9.2.8 unsupported `FAIL`, wrong
bundle ID/architecture, empty/garbage/missing archives, CRC failure, duplicate entries and unsafe
paths. They also cover preflight target statuses, wrong-architecture/garbage static archives,
missing dependencies, Pixie profile PASS/BLOCKED/FAIL, and Logos generated-hook guard checks.

## 3. New Phase 10 tests

`harness/phase10/test_phase10.py` (25 tests, all passing; latest run 28.4 s):

- `VerifyCommonTests` (3): status severity/counts/exit codes; thin, fat, entitlements, empty
  entitlement slot and corrupt Mach-O parsing; BSD `#1/N` static archive parsing and real project
  static libraries.
- `IPAVerifierTests` (6): valid fixture and report output; `--no-pixie` diagnostic semantics;
  missing components; entitlement statuses; version/bundle/architecture; archive errors
  (including CRC-damaged and encrypted `Info.plist` returning structured FAIL reports without a
  traceback), duplicates and unsafe paths.
- `PreflightTests` (8): target parsing; dependency archives and `--no-pixie` versus required Pixie;
  missing library build-prerequisite failure; Pixie profile PASS/BLOCKED/FAIL including empty and
  version-mismatched profiles; host tool readiness (required `swiftc`); missing-`swiftc` failure
  and Xcode-older→Theos-26.4 SDK fallback with the clang probe using `-isysroot` of the selected
  Theos SDK; synthetic CLI run; real clean-9.2.4 preflight and pipeline `--check`.
- `PipelineAndCompatibilityTests` (6): pipeline order/syntax; behavioral fixture where the final
  verifier exits 1 proves publish is blocked (existing final IPA untouched, `check-publishable.sh`
  not run, staging removed); generated Logos hooks for absent classes guarded; static 9.2.4
  class/selector evidence; preserved test IPA verification results; clean reference rejection.
- `RegressionFixTests` (2): strict Listening Stats timestamp cases; OfflineLyrics observer
  install/guard behavior.

The existing `harness/phase8/stats_edges_main.m` gained 4 labelled checks (fractional one-digit
second accepted, two basic-row prefix cases rejected, plus trailing-dot/space/sign cases added to
the malformed extended list). `harness/pixie/test_pixie.py` pipeline fixtures/wiring assertions were
extended for the two new verifier scripts; the suite remains at 20 tests.

## 4. Issues found and fixed during this phase

- Initial Phase 10 test fixture failure: synthetic Links extension lacked host version/build keys;
  the verifier's real-IPA contract requires them, so the fixture was corrected (not the verifier).
- Mach-O malformed-data test used a truncated header that was still structurally valid; the test
  now uses genuinely invalid inputs.
- Logos generated two top-level hooks on one C line; the guard test now checks each generated hook
  count/class rather than line count.
- Pipeline order test checked a message string instead of the foundation script call order; fixed.

Audit follow-up fixes:

- `swiftc` is required end-to-end: preflight reports FAIL when missing, and the pipeline stops
  instead of building without the Live Activity/Safari extensions; App Intents metadata is merged
  only after the extension builds.
- SDK resolution selects one concrete SDK path (prefer Xcode 26+, else newest 26+ Theos SDK) and
  runs the clang probe with `-isysroot` of that path; an older Xcode SDK no longer blocks a valid
  Theos SDK.
- Archive read failures (`BadZipFile`, encrypted-entry `RuntimeError`, `OSError`) are captured as
  structured FAIL checks in `verify-ipa.py`, including `testzip()` and Info.plist reads.
- Pixie profiles must be non-empty, contain `id`/`spotify_version`/`spotify_build`/`uuid`/
  `pixie_version`/`native`/`groups`, and match the target version/build; empty profiles FAIL.
- Missing audio/tunnel static libraries are `NOT_APPLICABLE` only when their build prerequisites
  are present; otherwise preflight reports FAIL (for example missing `cargo` or the Rust iOS
  target).
- Unused helper/import cleanup; names/metadata checks simplified.

No existing test expectation was weakened or skipped to get a pass.

## 5. Not run / limitations

- Canonical `scripts/pipeline.sh` build, extension builds after the foundation check, IPA packaging
  and `scripts/check-publishable.sh` success path: blocked at the foundation gate (clean 9.2.4 exits
  3; compiled-only Chroma exits 5; `outputs/Spotium-v4-test.ipa` exits 4).
- Signing, installation, device testing, GitHub Actions workflow: not run.
- Simulator harnesses were not launched in Phase 10 (only `harness/compat` build).
- Preserved references (unchanged): `outputs/Spotium-v4-test.ipa` 155,270,196 bytes, SHA-256
  `9a613853649ecd685626bb0ed3ac96bc3f08102559c6a95d4e4f8878fe863c00`; clean 9.2.4 reference SHA-256
  `0cbca7e6761c71cb98ce87fd0d0f427d043a2c462842f7c581358ed587cf9793`; root `LICENSE` SHA-256
  `29885bbe8c73cf6a8775f292f6021e74b6661741e0474e514cd3789c0fc92bf3`; `version.txt` SHA-256
  `bb8408e7188bc6e00f87159c1898e6bfee03926fb2c65b5af3f372a7abfbc7fb` (`3.6.2`).
