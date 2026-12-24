# Phase 21 — Test results

Date: 2026-12-24. Host: macOS (darwin, x86_64 host), booted iOS 26.3 simulator `iPhone 16e`
(UDID `8DAE7A45-D729-4B0B-8798-F5EF893A55B2`), arm64 production/preview tweak builds for iOS.
No test in this table is Spotify-runtime or physical-device verification.

## Phase 21 targeted suites

| Suite / command | Result | Evidence |
|---|---|---|
| `sh harness/phase21/test.sh` (exit 0) | **PASS** | Generator check (`licence texts up to date`); layer check (`scripts/check-layers.sh tweak/Sources`) pass; static **181/181** checks; licence host test **242** `ok:` checks, 0 failures; lyrics simulator **46/46** checks; settings/licenses UI simulator **103/103** checks |
| `sh harness/phase14/test.sh` (rerun, exit 0) | **PASS** | 51 helper checks; 9/9 static/audit tests; channel boundary host binaries; simulator **40/40** cases passed after updating the intended AI card height expectation from 72pt to 76pt |
| `python3 scripts/phase20-roadmap-audit.py` (exit 0) | **PASS** | Roadmap audit **20/20** checks; preserved inventory/attribution; deterministic outputs unchanged |
| `python3 scripts/generate-feature-matrix.py --check` (exit 0) | **PASS** | `feature-matrix.md is up to date (85 IDs)` |
| `python3 scripts/validate-docs.py` (exit 0) | **PASS** | `documentation validation OK: 41 maintained Markdown files, 41 required files, 85 feature IDs, no broken links or unsupported claims` |
| `python3 scripts/branding-audit.py --quiet` (exit 0) | **PASS** | No unexpected legacy branding after the user-facing subtitle fix and narrow Phase 21 harness accounting rule |
| `sh harness/phase8/test.sh` (rerun after fixes, exit 0) | **PASS** | `Phase 8 checks: OK` (docs validation, matrix freshness, branding self-test/workspace, Python compile, intake/evidence/stats/edge/migration and clean-9.2.4 checks) |

### Phase 21 targeted test inventory

- `harness/phase21/test_static.py`: **181/181** checks. Covers licence catalogue/source wiring,
  generated-file marker, all ten new localisation keys in ten languages, dependent-row metadata,
  provider hook and layer boundary, nudge animation/haptic/VoiceOver, `hidesWhenUnavailable`
  classifications including the look/channel-visible rows, wrapping helpers and unlimited lines,
  chronological lyrics helpers/cache/page wiring, failed-walk guard, preview/production endpoint
  isolation, README notice, preview warning text, `SGPage` viewer conformance, Phase 21 accounting
  (85 unique IDs, 32/45 unchanged summary, no status promotions, five roadmap targets with no
  85-ID status claim) and frozen Phase 8 statuses.
- `harness/phase21/licenses_main.m`: **242** host checks, 0 failures. Verifies every embedded licence
  text matches its tracked source file byte-for-byte including SHA-256, catalogue document order and
  names, safe nil/empty/unknown lookup, ten-language strings for all new keys, and dependent-hint
  format substitution. (The six dead `urlString` checks were removed with that unused property.)
- `harness/phase21/lyrics_test.m`: **46/46** simulator checks. Stable chronological sorting,
  already-sorted identity/no-copy, untimed order preservation, nil/empty inputs, lead-line lookup on
  scrambled input returning the caller's original index, overlap/untimed/before-first cases,
  `SGLyricsPageLines` sorted starts/breaks/overlap/negative/empty cases, malformed non-line
  entries filtered before timing/sorting, synced starts/texts normalized during fetch with stable
  tied starts paired to texts, untimed/nil normalizer safety, failed walk not cached then recovery
  on next request, and completed empty walk cached.
- `harness/phase21/ui_main.m` + `build_ui.sh` + `run_ui.py`: **103/103** simulator checks. Disabled
  switch/slider/card rows remain in place dimmed and non-interactive; real UIKit hit-testing
  confirms disabled switches/sliders let the row receive taps while enabled sliders hit-test
  themselves; localized hints cover the slider control and the enabled subtitle is restored; tap
  nudges the controlling switch with `sg.dependent.nudge`; parent re-enable updates existing cells
  (including the combined hide-row case); hidden transient row stays absent while unavailable and
  appears when enabled; long card switch/slider/native/footer wrapping and measured heights; all
  six licence rows/pages/full texts/selectable/dark background/subtitles; App Language switch to
  Chinese renders localized licence strings.

### Focused test counts are not over-counting

The counts above distinguish levels: host byte-exact license verification (242 checks include real
byte/SHA-256 comparisons and catalogue/localisation assertions, not repeated trivial checks),
compiled simulator behavior for lyrics and UIKit rows, and static wiring/accounting guards. No
feature is called verified in Spotify or on a device because these suites pass.

## Full regression batch

Each suite was run from a temporary local batch script (not committed) with separate logs. The
initial batch exposed three Phase 21 integration/test issues (see below); every affected suite was
rerun. After the independent-audit fixes, the entire 24-entry batch was run again and every entry
exited 0 (including Phase 21, Phase 14, Phase 8, live update checks and all validators).

| Suite | Command | Exit | Summary |
|---|---|---:|---|
| Phase 21 | `sh harness/phase21/test.sh` | 0 | Static 181/181; licence host 242 checks, 0 failures; lyrics sim 46/46; UI sim 103/103 |
| Phase 19 | `env PHASE19_OFFLINE=0 sh harness/phase19/test.sh` | 0 | Static 98/98; update parser 51/51 production + 51/51 preview; per-song 48/48; localization 10/10; reverb 20/20; banner layout 60/60 default + 60/60 Accessibility XXXL; live GitHub check 8/8 |
| Phase 20 | `sh harness/phase20/test.sh` | 0 | Static 106/106; update policy 53/53 production + 119/119 preview; cache isolation PASS; per-song 48/48; reverb 20/20; live GitHub check 15/15 |
| Phase 7 | `sh harness/phase7/test.sh` | 0 | 13/13 tests OK |
| Phase 13 | `sh harness/phase13/test.sh` | 0 | 78 helper checks, 0 failures; 7/7 tests OK |
| Phase 14 | `sh harness/phase14/test.sh` | 0 | 51 helper checks; 9/9 static/audit tests; channel host binaries pass; simulator 40/40 (after expected-height update) |
| Phase 15B | `sh harness/phase15b/test.sh` | 0 | Diagnostics 24 (0 failures); localization 23; search 16; transition 5; source 35/35 |
| Phase 16 | `sh harness/phase16/test.sh` | 0 | Workshop 118 checks, 0 failures; diagnostics 42; static 773 checks passed |
| Phase 17 | `sh harness/phase17/test.sh` | 0 | Static 401 checks, 20 features, 0 failures; pasted/imported lyrics, head detector, Safari content and guard tests pass |
| Phase 18 | `sh harness/phase18/test.sh` | 0 | Static 92 checks, 2 features, 0 failures; flag table 3; seed 8; Local Files harness 105 checks, 0 failures |
| Local Files | `sh harness/local-files/test.sh` | 0 | Local Files tests 0 failures (105 `ok:` checks) |
| Regression | `sh harness/regression/test.sh` | 0 | **8,858 checks, 0 failures** |
| Compat | `sh harness/compat/test.sh` | 0 | Static checks OK; compat host **38 checks, 0 failed**; simulator test build OK |
| Pixie | `sh harness/pixie/test.sh` | 0 | **20/20** tests OK (Swift SQLite offline store, host glue, verifier failure modes) |
| Lyrics LRC | `sh harness/lyrics/test-lrc.sh` | 0 | LRC tests 0 failures (43 `ok:` checks; simulator) |
| Lyrics romanise | `sh harness/lyrics/test-romanise.sh` | 0 | Romanise tests 0 failures (24 `ok:` checks) |
| Shader | `sh harness/shader/test.sh` | 0 | 66 host checks 0 failed; 130 static checks 0 failed; simulator selftest 61 checks 0 failed; 12/12 screenshot files, pairwise diffs pass |
| Web Player | `sh harness/web-player/test.sh` | 0 | Page embedding/structure/JS syntax OK; **313 checks, 0 failures**; tunnel sim start/stop OK |
| Phase 8 | `sh harness/phase8/test.sh` | 0 | `Phase 8 checks: OK` after branding/accounting fixes |
| Docs validation | `python3 scripts/validate-docs.py` | 0 | 41 maintained files, 41 required files, 85 IDs, no broken links/unsupported claims |
| Feature matrix | `python3 scripts/generate-feature-matrix.py --check` | 0 | 85 IDs up to date |
| Branding audit | `python3 scripts/branding-audit.py --quiet` | 0 | Pass after fixes |
| Roadmap audit | `python3 scripts/phase20-roadmap-audit.py` | 0 | 20/20 checks |

The independent audit is recorded in `outputs/phase21-independent-audit.md` (one review; no
re-audit).

## Failures found and fixes

1. **Phase 14 expected height changed intentionally.** The first batch run failed one simulator
   assertion (`AI badge (72pt)`); the real card switch now measures 76pt because its two-line note
   wraps to full height (Phase 21 X-001). Updated `harness/phase14/test_sim.py` to expect 76pt with
   the reason recorded; rerun passed 40/40. No assertion was removed and no behavior was weakened.
2. **Look/channel rows became dead disabled rows.** During targeted review, two `.visible` blocks in
   `App/LookPages.m` (`automatic` accent colour and `autoCheck` updates) depend on look/channel
   state rather than a switch. With the new disabled-row default they would have stayed on screen
   disabled with no parent. Both now set `hidesWhenUnavailable = YES`; added static guard and
   simulator fixture coverage.
3. **Licence viewer navigation-stack conformance.** The new viewer subclassed `UIViewController`;
   pushed pages on Spotify's stack must conform to `SPTPageController` through `SGPage`. Changed it
   to subclass `SGPage` and added a static guard.
4. **Existing cells stale after combined row/disabled refresh.** The new UI fixture initially
   failed 4/93 checks after enabling a parent switch both revealed a hiding status row and enabled
   existing dependent rows: UIKit batch insertion did not reconfigure existing cells. `SGModPage`
   now reloads the table for that combined change (and scrolls new rows into view); rerun passed
   103/103.
5. **Branding audit findings.** `SGLocalization.m` used the legacy name “EeveeSpotify” in the new
   user-facing licence subtitle; replaced with neutral “bundled audio export stack” copy in all ten
   languages. Added the narrow historical-reference allow rule for the Phase 21 accounting harness
   (like earlier phase harnesses), not a weakening of the audit.

6. **Independent audit must-fixes (post-audit fixes, rerun below).** Disabled dependent sliders
   left `userInteractionEnabled = YES` and swallowed row taps (and kept only the subtitle hint);
   fixed with `_slider.userInteractionEnabled = !disabled` and the localized hint on the slider,
   plus real hit-testing UI checks. Synced `starts`/`texts` could still reach `OfflineLyrics.x`
   unsorted; fixed with `SGLyricsNormalizeTextsAndStarts` during merge and before the offline save,
   with stable paired-array tests. `NOTICE.md` still called Licenses non-exhaustive; updated with
   the accurate scope, Cloudflare wrapper MIT clarification and deliberate exclusions. Also fixed
   non-line timing selector safety, a tautological static check, unused `urlString` catalogue state,
   duplicated card-switch geometry constants, audit-doc wording and a typo.
7. **Production scan caught temporary preview repository URL.** The first post-feature production
   scan found `SGLicenseCatalog`'s unused Spotium project URL (`codeboy2012/spotium/blob/main/LICENSE`)
   in the production dylib. Removed the URL/catalogue `urlString` state entirely; the final
   production scan reports all seven preview markers as 0 with the production endpoint present.

No verifier, threshold, security check or required assertion was weakened. The Phase 20 roadmap
audit script regenerated deterministic files with no unintended content change.

## Build and verifier results

Final development-preview artifact: **157,052,035 bytes**, SHA-256
`fb4de1087d96d46ceb22789845c12ed3925ddae941495315da1d41b19408a0c5`. `verify-ipa.py --require-pixie`:
**PASS 29/29**; `verify-pixie.py`: **PASS**; `verify-source-foundation.py`: **exit 3 BLOCKED**, 10
PASS / 1 BLOCKED / 0 FAIL, **32/77** complete and **45** unmet unchanged; candidate IPA PASS.
`verify-foundation.py` refuses the modified dev IPA (exit 4) and the clean base (exit 3). Final
production clean build: 9,448,272 bytes, all seven preview markers 0, production endpoint 1. See
`outputs/phase21-build-and-ipa-report.md` and `outputs/phase21-ipa-verification.json` for details
and the live prerelease read-only check. No Spotify 9.2.4 runtime test and no physical-device test
were run.
