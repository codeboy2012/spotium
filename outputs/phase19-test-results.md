# Phase 19 — Test Results

Date: 2026-12-24. Final source revision after audit fixes and final development IPA rebuild.
All checks listed below were run on this host (x86_64 macOS, Xcode 26.3, iPhone 16e iOS 26.3
simulator UDID `8DAE7A45-D729-4B0B-8798-F5EF893A55B2`).

## Results by harness

| Harness / check | Kind | Result on final source |
|---|---|---|
| `harness/phase19/test.sh` — static | static | **98/98** passed |
| `harness/phase19/test.sh` — update parser | host | **48/48** production + **48/48** preview-build checks |
| `harness/phase19/test.sh` — per-song memory | host | **32/32** passed |
| `harness/phase19/test.sh` — localization | host | **10/10** passed (all 10 languages) |
| `harness/phase19/test.sh` — reverb restore (audit fix) | simulator | **11/11** passed |
| `harness/phase19/test.sh` — banner layout | simulator | **60/60** default + **60/60** Accessibility XXXL passed (3 widths, 3 languages; Dynamic Type scaling confirmed) |
| `harness/phase19/test.sh` — live GitHub update check | live API + real C parser | **8/8** passed after temporary prerelease creation (1 stable 0 / 1 prerelease / 0 assets; parser `valid=1 stable=0`; `/releases/latest` 404) |
| `harness/phase7/test.sh` | host + static | **13/13** tests OK (updated for per-song row and endpoint owner) |
| `harness/phase8/test.sh` | docs/evidence | **PASS** (0 documentation findings; see below) |
| `harness/phase9/test.sh` | host/static | **OK** |
| `harness/phase10/test.sh` | host/static | **26/26** tests OK |
| `harness/phase11/test.sh` | host/static | **9/9** tests OK |
| `harness/phase12/test.sh` | host/static | **12/12** tests OK |
| `harness/phase13/test.sh` | host/static | **78** pure-helper checks, **7/7** unittest tests OK |
| `harness/phase14/test.sh` | host/static/simulator | **51** pure-helper checks, **9/9** static tests, **40/40** simulator cases (0 failures) |
| `harness/phase15b/test.sh` | host/static | **24** diagnostics, **23** localization, **16** search, **5** transition, **35/35** source checks |
| `harness/phase16/test.sh` | host/static | **773** static checks, **118** workshop checks, **42** diagnostics (0 failures) |
| `harness/phase17/test.sh` | host/static/simulator | **401** static checks / **20** features, **42** paste checks, head detector 0 failures, Safari content 0 failures, guard tests 0 failures |
| `harness/phase18/test.sh` | host/static/simulator | **92** static checks / **2** features, **3** flag-table checks, **8** seed checks, Local Files harness passed |
| `harness/regression/test.sh` | host/static | **8,782** checks, **0** failures |
| `harness/lyrics/test-lrc.sh` | simulator | **43** `ok` checks, **0** failures |
| `harness/lyrics/test-romanise.sh` | host | **24** `ok` checks, **0** failures |
| `harness/shader/test.sh` | host/static/simulator | **66** host, **130** static, **61** selftest checks, screenshots all passed (0 failures) |
| `harness/local-files/test.sh` | simulator | **105** checks, **0** failures |
| `harness/sleep-timer/test.sh` | simulator | **30** checks, **0** failures |
| `harness/adblock/test.sh` | host/static | **48** checks, **0** failures |
| `harness/branding/test.sh` | static | audit self-test **11** cases; **0** failures |
| `harness/icons/test.sh` | host/static | **0** failures |
| `harness/pixie/test.sh` | host/static | **20/20** tests OK |
| `harness/vitrine/test.sh` | host/static | **5/5** tests OK |
| `harness/reconstruction/test.sh` | static/host | **44** checks, **0** failures |
| `harness/foundation/test.sh` | static/host | **0** failures |
| `harness/safari/test.sh` | static | **0** failures |
| `harness/head-gestures/test.sh` | simulator | **0** failures |
| `harness/web-player/test.sh` | host/static | embedding OK, page structure OK, JS syntax OK, **313** checks 0 failures, tunnel start/stop OK |
| `harness/compat/test.sh` | host/static + build | **38** host checks, static checks OK, compatibility simulator target build OK |
| `scripts/generate-feature-matrix.py --check` | static | **up to date (85 IDs)** |
| `scripts/validate-docs.py` | static | **PASS** (0 findings after all Phase 19 reports were written) |
| `scripts/branding-audit.py` / branding checks | static | **PASS** (0 failures; no legacy branding in user-facing strings) |

## Build and verification

| Check | Result |
|---|---|
| `scripts/pipeline.sh <clean-9.2.4.ipa> --development-preview` | **PASS** exit 0; Theos tweak build, Pixie build/verification, final IPA verification |
| `scripts/verify-ipa.py outputs/Spotium-3.6.2-dev.1-unstable.ipa --require-pixie --report outputs/phase19-ipa-verification.json` | **PASS** exit 0, **29/29** checks |
| `verify-pixie.py` (pipeline) | **PASS** (Pixie 1.5, Spotify 9.2.4, arm64; LC_LOAD_DYLIB present) |
| `verify-source-foundation.py --ipa <dev IPA> --json` | **BLOCKED** exit 3 — **10 PASS / 1 BLOCKED / 0 FAIL**; `candidate.ipa` PASS; `features.chroma_1_2` BLOCKED 32/77 |
| `verify-foundation.py <dev IPA>` | **Refused** exit 4 (modified output; official gate unchanged) |
| `verify-foundation.py <clean 9.2.4 IPA>` (baseline) | **BLOCKED** exit 3 (preserved original result) |

## Fixes made during Phase 19 validation

- Phase 19 static expectation for per-song reverb was updated to require the new
  `SGDSPSetReverbRestore` call and forbid the master-enabling setter.
- Phase 14 expected `SG_UPDATE_CHANNEL_PRODUCTION_URL` in `Update.m`; after endpoint ownership was
  consolidated it checks `UpdateChannel.m` (and still requires `Update.m` not to contain the
  temporary repository URL). This is an ownership update, not a weakened assertion.
- Phase 7 expected 4 rows in Audio effects section 0; the per-song row was added, so it now asserts
  the 5-row count and per-song row wiring.
- Initial validation failures (missing Phase 19 reports; unauth GitHub rate limit) were resolved
  by writing the reports and using read-only authenticated API calls in the live test.

## Runtime and device coverage

**None.** No Spotify 9.2.4 runtime test and no physical-device install or test was performed.
Simulator, host and static results are not device or Spotify-runtime verification. The
development IPA is packaging/static/simulator-checked only, ad-hoc signed for testing, and not an
official release. Independent audit: one audit run, no Critical finding; High/Medium findings
fixed and retested (see [audit report](phase19-independent-audit.md)).
