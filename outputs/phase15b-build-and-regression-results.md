# Phase 15B build and regression results

## Environment

- Date: 2026-12-23 (local workspace); macOS x86_64 host, Xcode 26.3 (17C529).
- Simulator: iPhone 16e, iOS 26.3, UDID `8DAE7A45-D729-4B0B-8798-F5EF893A55B2` (booted for the
  simulator tests). Harness apps build for x86_64 iOS 17.0 simulator and run on the booted device.
- Theos: `/Users/codeboy2012/theos`; command:
  `env -u MAKELEVEL THEOS=/Users/codeboy2012/theos gmake -C tweak clean package`.
- All tests ran from `/Users/codeboy2012/Documents/Spotium` with no network or Spotify runtime.

## Final results

| Command | Exit | Result | Scope |
| --- | ---: | --- | --- |
| `sh harness/phase15b/test.sh` | 0 | diagnostics 24 PASS; localization 23 PASS; search 16 PASS; transition 5 PASS; source wiring 35/35 | host |
| `sh harness/lyrics/test-romanise.sh` | 0 | 24 ok checks, 0 failures (includes 10 new Alphabet/Hangul/cache-prefix checks) | iOS simulator |
| `sh harness/lyrics/test-lrc.sh` | 0 | 43 ok checks, 0 failures | host |
| `sh harness/phase13/test.sh` | 0 | 78 helper checks; 7 Python tests OK | host |
| `sh harness/phase14/test.sh` | 0 | 51 helper checks; 9 static tests OK; 29/29 simulator cases passed, 0 failures | host + simulator |
| `PHASE14_SKIP_SIM=1 sh harness/phase14/test.sh` | 0 | 51 helper checks; 9 static tests OK | host |
| `sh harness/shader/test.sh` | 0 | 66 host checks, 130 static checks, 60 simulator checks; 12/12 screenshot files; all 10 pairwise difference checks passed | host + static + simulator |
| `SHADER_SKIP_SIM=1 sh harness/shader/test.sh` | 0 | 66 host checks, 130 static checks, 0 failed | host + static |
| `sh harness/phase8/test.sh` | 0 | docs OK (41 files, 85 IDs), feature matrix fresh, branding audit self-test 11 and clean workspace, evidence intake validation, Listening stats/prefs host tests | host |
| `sh harness/phase9/test.sh` | 0 | 12/12 items OK: pipeline syntax/compile, foundation, regression, morph/player/update/audio-effects builds, engine CLI, lyrics guards | host + simulator build |
| `sh harness/phase7/test.sh` | 0 | OK | host |
| `sh harness/phase10/test.sh` | 0 | OK | host |
| `sh harness/phase11/test.sh` | 0 | OK | host |
| `sh harness/phase12/test.sh` | 0 | OK | host |
| `sh harness/regression/test.sh` | 0 | 8077 checks, 0 failures | source tree |
| `sh harness/branding/test.sh` | 0 | 0 failures | host/assets |
| `sh harness/compat/test.sh` | 0 | compat static checks OK | host/static |
| `sh harness/compat/run_sim.sh 8DAE7A45-D729-4B0B-8798-F5EF893A55B2` | 0 | 41 and 17 checks, 0 failed, 0 skipped (capabilities + mode details) | iOS simulator |
| `sh harness/foundation/test.sh` | 0 | 0 failures | host fixtures |
| `sh harness/icons/test.sh` | 0 | 0 failures | host |
| `sh harness/safari/test.sh` | 0 | 0 failures | Node.js host |
| `sh harness/pixie/test.sh` | 0 | 20 tests OK | host (58 s) |
| `sh harness/vitrine/test.sh` | 0 | 5 tests OK | host |
| `sh harness/reconstruction/test.sh` | 0 | 44 checks, 0 failures | host |
| `sh harness/adblock/test.sh` | 0 | 0 failures | iOS simulator |
| `sh harness/head-gestures/test.sh` | 0 | 0 failures | iOS simulator |
| `sh harness/local-files/test.sh` | 0 | 0 failures | iOS simulator |
| `sh harness/sleep-timer/test.sh` | 0 | 0 failures | iOS simulator |
| `sh harness/web-player/test.sh` | 0 | 313 checks, 0 failures | iOS simulator |
| `sh scripts/check-layers.sh tweak/Sources` | 0 | layer checks pass | source tree |
| `env -u MAKELEVEL THEOS=/Users/codeboy2012/theos gmake -C tweak clean package` | 0 | arm64 `spotifyglass.dylib` and `tweak/packages/com.spotipw_3.6.2_iphoneos-arm.deb` built (2,772,604 bytes) | compile and package only |
| `python3 scripts/verify-source-foundation.py --json` | 3 | overall BLOCKED: 9 checks PASS; `features.chroma_1_2` BLOCKED 10/77; `candidate.ipa` BLOCKED (no candidate IPA) | source-foundation gate |
| `python3 scripts/verify-ipa.py outputs/Spotium-v4-test.ipa --json` | 1 | FAIL: existing old test IPA, not a candidate; overlay/Pixie engine/injection/notices fail | IPA verifier on old artifact |
| `python3 scripts/verify-foundation.py outputs/Spotium-v4-test.ipa --mode v4 --json` | 4 | FAIL: already-built Spotium output, not a Chroma foundation | v4 foundation gate on old artifact |

## Gate detail

`scripts/verify-source-foundation.py` reports `BLOCKED` (exit 3). Passing checks cover the root
GPL-3.0 license, Pixie GPL-3.0 license, NOTICE successor wording, nine notice/license files, no
PolyForm header, no compiled reference binary under source inputs, 26 files + 13 directories for
source components, 16 files + 2 directories for Pixie, and the Spotify 9.2.4 (build 920402656)
target profile. The two blocked checks are:

- `features.chroma_1_2`: 10/77 records have the required `implemented_unverified_in_spotium`
  status; 67 remain: `blocked_authorization=10`, `blocked_missing_source=10`,
  `implemented_in_vitrine_reusable=1`, `implemented_incomplete_in_spotium=36`,
  `missing_reconstructable=5`, `unknown=5`.
- `candidate.ipa`: no candidate IPA was supplied. No IPA was built, signed or created as a
  foundation candidate in this phase.

The existing `outputs/Spotium-v4-test.ipa` (December 20, old test output) is not a foundation
candidate. Both IPA gates reject it as shown above.

## Simulator detail

Phase 14 rendered and drove the real look-page sources with Spotify/network stubs. All 29 cases
pass, including the new `pronunciation_alphabet_hangul` case (open Pronunciations, open the
Alphabet choice row, select Hangul, observe `spotifyglass.lyrics.alphabet = 1` and no restart
state) and five settings-search fixture cases: Appearance row lookup, page-row target, root-switch
target (opens the owning root page), nested Pronunciation-page result (opens the subpage) and a
no-match state. The search fixture uses the real `SGSettingsSearchPage`, `SGModPage` sections and
`SGSearchIndex`. This is simulator evidence, not Spotify runtime evidence.

Shader simulator detail: `selftest: 60 checks, 0 failed, passed=True`; rendered Prism, Caustics,
Pulse, Aurora, Liquid and the settings page. Screenshot validation: 12/12 files; all 10 pairwise
mean-difference checks passed (the numeric differences depend on the run and are not fixed
values; the harness only checks distinctness). Captures are in `outputs/phase14-shader-screenshots/`.

## Failures seen and fixed during this pass

These failures were observed and resolved before the final results above:

- `App/About/ProblemReports.m`: invalid `fileExistsAtPath` call syntax; fixed.
- `PageTransition.x`: static initializer was not a compile-time constant; fixed, then a compat
  static check failed because the required glass-capability-and-selector expression was split
  across lines; restored the exact conjunction and reran compat.
- `scripts/check-layers.sh`: `Shared/AdBlock/AdBlockSettings.m` imported `App/About/About.h`;
  replaced with a low declaration in `Shared/Diagnostics/SGProblemReportStore.h`.
- `harness/phase8/test.sh`: branding audit rejected `spotipw.pendingCrashReport`; renamed to
  `spotifyglass.pendingCrashReport`.
- `harness/phase9/test.sh`: player harness link failed on new lyrics and shader symbols; added
  stubs to `harness/player/stubs.m` and fixed the undeclared `SGInt` use.
- New Phase 14 settings-search simulator cases exposed an out-of-range score lookup in
  `SGSearchEntriesMatchingIndices` when matches were non-contiguous; scores are now keyed by entry
  index and `harness/phase15b/search_main.m` has a regression check for it.
- Initial simulator runs failed with "No devices are booted"; booted iPhone 16e iOS 26.3 and reran.
- Earlier the first pass had `glass_edge_pill_restart` fail in Phase 14; in the final runs all
  29 cases pass, so that earlier failure was not observed again.
- `harness/phase15b/test.sh` source-wiring literals were updated for the localized search and
  Alphabet labels (`SGLocalized(@"search.all")`, `looks.alphabet`, `looks.alphabet_subtitle`).
- `harness/phase14/main.m` needed the `Shared/Lyrics/Lyrics.h` import for the Alphabet fixture key.

## Repository state

- Branch: `main`; HEAD: `031be5df5f3bf26ee40dfbaf43b6d5c4eaed1716`; remotes: `pweevee`, `spotium`, `upstream`.
- Worktree has 416 dirty entries before this pass's new files are counted: 142 untracked, 120
  modified, 154 deleted. The 154 deletions and earlier worktree changes were preserved.
- No commit, push, reset, clean, signing, install, deploy, release or GitHub Actions change was
  made. All deliverables are untracked working-tree files.

## Scope limits

- No Spotify 9.2.4 runtime test, no device test, no signing, no install, no deploy, no release, no
  commit or push.
- No candidate IPA was fabricated. Both gates remain fail-closed.
- Simulator and host tests use stubs for Spotify, network and audio/lyrics/shader inputs.
