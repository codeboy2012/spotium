# Phase 18 — Test Results

Date: 24 December 2026
Final source-foundation result: **31/77** required Chroma 1.2 features complete, 46
unmet, **exit 3 BLOCKED**.

## 1. Baseline and final verifiers

| Command | Baseline (Phase 17) | Final (Phase 18) |
| --- | --- | --- |
| `python3 scripts/verify-source-foundation.py --json` | exit 3 BLOCKED; 29/77; 48 unmet (20 incomplete, 10 missing source, 10 authorization, 4 reconstructable, 3 unknown, 1 Vitrine); 9 PASS / 2 BLOCKED / 0 FAIL; candidate IPA BLOCKED | exit 3 BLOCKED; **31/77**; **46 unmet** (18 incomplete, 10 missing source, 10 authorization, 4 reconstructable, 3 unknown, 1 Vitrine); 9 PASS / 2 BLOCKED / 0 FAIL; candidate IPA BLOCKED |
| `python3 scripts/verify-foundation.py outputs/Spotium-v4-test.ipa --mode v4 --json` | exit 4 FAIL | exit 4 FAIL — already-built Spotium output, not a Chroma foundation (`verified: false`, `spotifyglass.dylib` SHA-256 `9bebbd46cd37e911893f3bb956c2cb00f55325ae7f9d19b5530fcd58230ae0a2`) |
| `python3 scripts/verify-ipa.py outputs/Spotium-v4-test.ipa --json` | exit 1 FAIL; 25 PASS / 4 FAIL | exit 1 FAIL; 25 PASS / 4 FAIL |

The old IPA was not rebuilt or treated as evidence for Phase 18 source changes.

## 2. Final Theos build

Command:

```
env -u MAKELEVEL THEOS=/Users/codeboy2012/theos gmake -C tweak clean package
```

- Exit status: **0**.
- Artifact: `tweak/packages/com.spotipw_3.6.2_iphoneos-arm.deb`
- Size: **2,816,510 bytes**.
- SHA-256: `3b00990a8961de5e52a8222cf6fd7294fd1d33a8df5b51afa5da4713fd9a6471`.
- Built `spotifyglass.dylib`: 0 matches of legacy literal `SpotifyGlassLiveActivity.appex`;
  contains the `spotifyglass.flags.localFilesSeeded` key.
- Build output warning: `ld: warning: -multiply_defined is obsolete` (only warning).
- Kind: Theos tweak package for source build checks, not an IPA and not a v4 candidate.

## 3. Focused Phase 18 tests

Command: `PHASE18_SIM_UDID=8DAE7A45-D729-4B0B-8798-F5EF893A55B2 sh harness/phase18/test.sh` —
**exit 0**, with iPhone 16e iOS 26.3 as the only booted simulator (iPhone 15 Pro iOS
17.5 was shut down first).

- Static wiring checks: **92 checks, 2 features, 0 failures**.
- Flag table simulator check (`flag_table_test`): **3 checks, 0 failures** (one single-scan
  match for `ios-feature-localfiles.documents_enabled`, `SGFlagBool`, default 0).
- Seeding behavior simulator check (real `SGLocalFilesSeed.m`): **8 checks, 0 failures**
  (first-run seeding on, turn-off persistence across a second call, existing off
  override kept, reset-to-stock skip, re-seed after clearing stock).
- Local Files simulator harness (real `LocalFiles.m`): **105 `ok:` checks, 0 failures**
  (`Local Files tests: 0 failures`); script printed `ok: Local Files harness passed`.

New Phase 14 simulator cases (also part of the full Phase 14 run below):

- `library_filter_chips_default_on_toggle` — **PASS** (cleared-defaults launch shows
  Filter chips on; one toggle stores `...filterChips = 0` without a restart).
- `library_filter_chips_relaunch_keeps_off` — **PASS** (`keep` relaunch still reports
  `...filterChips = 0`; no restart bar).
- `labs_local_files_flag_toggle` — **PASS** (Labs row changes
  `spotifyglass.flag.ios-feature-localfiles.documents_enabled` from absent to 1).

## 4. Required regression and harness suites

All simulator runs used iPhone 16e (iOS 26.3, UDID
`8DAE7A45-D729-4B0B-8798-F5EF893A55B2`) unless stated. Phase 14 and Phase 18 were rerun
after the audit fixes with `PHASE14_SIM_UDID` / `PHASE18_SIM_UDID` pointing at that
device and the iPhone 15 Pro iOS 17.5 simulator shut down.

| Command | Result | Detail |
| --- | --- | --- |
| `PHASE14_SIM_UDID=8DAE7A45-D729-4B0B-8798-F5EF893A55B2 sh harness/phase14/test.sh` | **exit 0** | 51 helper checks, 0 failures; 9/9 static tests OK; 4 update-channel host checks/builds; **40/40 simulator cases passed, 0 failures** (includes three new Phase 18 cases and eight Phase 16 Workshop cases). |
| `sh harness/phase17/test.sh` | **exit 0** | Host guard tests: 0 failures; paste checks passed: 42, Phase 17 paste tests: 0 failures; head detector tests: 0 failures; Safari content script checks: 0 failures; **401 static checks, 20 features, 0 failures**. |
| `sh harness/phase16/test.sh` | **exit 0** | Workshop: 118 checks, 0 failures; diagnostics: 42 checks, 0 failures; static integration checks: **773 checks passed**. |
| `sh harness/phase15b/test.sh` | **exit 0** | Diagnostics 24 (0 failures); localization 23 (0 failures; all 74 keys, 86 call sites); search 16 (0 failures); transition 5 (0 failures); **source checks 35/35 passed**. |
| `sh harness/lyrics/test-romanise.sh` | **exit 0** | 24 `ok:` checks, `Romanise tests: 0 failures`. |
| `sh harness/sleep-timer/test.sh` | **exit 0** | 30 `ok:` checks, `Sleep timer tests: 0 failures`. |
| `sh harness/local-files/test.sh` | **exit 0** | 105 `ok:` checks, `Local Files tests: 0 failures`. |
| `SHADER_SIM_UDID=0006477E-CAD5-4950-95E2-B86A80BD783C sh harness/shader/test.sh` | **exit 0** | iPhone 15 Pro (iOS 17.5, UDID `0006477E-CAD5-4950-95E2-B86A80BD783C`): host **66 checks, 0 failed**; static **130 checks, 0 failed**; simulator selftest **61 checks, 0 failed**; screenshots **12/12 files**, all checks passed. |
| `sh harness/phase9/test.sh` | **exit 0** | `Phase 9 checks: OK`: pipeline syntax, Python compile, foundation gate, regression checks, morph/player/update harness builds, audio effects host/simulator/page builds, audio effects engine CLI and lyrics name-note guards. After the seeding move, `harness/regression/test.sh` initially failed because it asserted the old `Flags.x` flag literal; it was updated to assert that `Flags.x` calls `SGSeedLocalFilesFlagOnce` and that `SGLocalFilesSeed.m` sets the flag, then Phase 9 passed. |

## 5. Validation and static checks

| Command | Result | Detail |
| --- | --- | --- |
| `sh scripts/check-layers.sh tweak/Sources` | **exit 0** | Layer boundary check passed. |
| `python3 scripts/branding-audit.py --quiet` | **exit 0** | No branding findings. |
| `python3 scripts/generate-feature-matrix.py --check` | **exit 0** | `feature-matrix.md is up to date (85 IDs)`. |
| `python3 scripts/validate-docs.py` | **exit 0** (final rerun after all deliverables) | Documentation validation passed. |
| `sh harness/phase8/test.sh` | **exit 0** (final rerun after audit fixes) | Phase 8 checks passed, including documentation validation. |

An earlier run before `outputs/phase18-test-results.md` existed failed documentation
validation with one missing-path finding; the file was then created and the checks were
rerun.

## 6. Not run / not available

- **Spotify 9.2.4 runtime test:** not available; 0 features verified in Spotify runtime.
- **Physical-device test:** not available; 0 features verified on a physical device.
- **Signed IPA / release build:** not created; foundation gate is BLOCKED and the
  existing test IPA fails both verifiers.
- **Chroma 1.3.0 / Spotify 9.2.8 share-extension test:** out of scope for the 9.2.4
  target.
