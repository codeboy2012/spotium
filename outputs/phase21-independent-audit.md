# Phase 21 — Independent audit

Date: 2026-12-24. Exactly one independent `freebuff-auditor` review was run after Phase 21 source,
tests, reports and accounting were assembled. No re-audit was run. The auditor was read-only and
reviewed the actual diff, harnesses, test logs and `outputs/phase21-*`; it did not change files.

## Auditor scores

| Dimension | Score | Summary |
|---|---:|---|
| SPEC | 7/10 | Four targets and the regression test substantially delivered; two acceptance-level behavior gaps and stale licensing documentation found |
| DESIGN | 5/10 | Workable seams; implicit switch-role metadata, duplicated geometry and controller growth noted |
| CORRECTNESS | 6/10 | Existing harnesses passed, but disabled-slider hit-testing and the offline lyrics path were gaps |
| QUALITY | 5/10 | Generated licence texts justified; dead `urlString` state, tautological assertion and avoidable duplication noted |

## Must-fix findings and resolution

1. **Disabled dependent sliders swallowed taps and kept the wrong hint.**
   `SGModSliderCell` set `_slider.enabled = NO` but left `userInteractionEnabled = YES`; a disabled
   `UISlider` still hit-tests itself, so the table row never received a tap and no nudge ran. The
   slider also kept only `row.subtitle`, not the localized dependent hint. The UI harness had
   called the table delegate directly, hiding the defect.
   - **Fixed:** `SGModPage.m` now sets `_slider.userInteractionEnabled = !disabled`, passes the
     localized hint to `setDependentDisabled:hint:`, and assigns `_slider.accessibilityHint` to the
     hint while disabled or the row subtitle when enabled.
   - **Tests:** `ui_main.m` now uses real UIKit `hitTest:withEvent:` checks for disabled switch,
     slider and card-dependent rows, verifies the slider hint and enabled hit-testing, and still
     exercises the nudge/refresh paths. UI simulator: **103/103** checks. Static guards added.
2. **Offline lyrics save could store unsorted `starts`/`texts`.**
   `OfflineLyrics.x` wrote `result.texts`/`result.starts` directly, and a Musixmatch richsync or
   subtitles response is built in source order and could reach that path unsorted despite the
   karaoke/page hardening.
   - **Fixed:** added `SGLyricsNormalizeTextsAndStarts` in `LyricsSources.{h,m}`. It stably sorts
     aligned synced `starts`/`texts` pairs (and any karaoke lines) during the source merge and again
     before `OfflineLyrics.x` saves the result. Untimed results and nil/mismatched input are left
     safely untouched.
   - **Tests:** `lyrics_test.m` adds a fetch with starts `[3000, 1000, 1000]` and texts
     `[late, early A, early B]`, asserting sorted pairs `[1000,1000,3000]` and stable text order
     (`early A`, `early B`, `late`), plus untimed/nil normalizer checks. Lyrics simulator:
     **46/46** checks. Static guards verify both call sites.
3. **Licensing documentation contradicted the “complete” Licenses page.**
   `NOTICE.md` still said the in-app page only names Spotium's GPL-3.0/libbs2b/WDL notices and is
   not exhaustive.
   - **Fixed:** `NOTICE.md`, `docs/user/settings-reference.md` and
     `docs/research/third-party-components.md` now describe the actual scope: verbatim embedded
     texts for Spotium and every bundled third-party library with a tracked licence file (Pixie,
     libbs2b, WDL, stb_vorbis, Cloudflare Quick Tunnel upstream MIT + Apache-2.0). They clarify
     that the Spotium Cloudflare wrapper is MIT per `Cargo.toml`/`README.md` with no separate
     tracked wrapper licence file, and list deliberate exclusions (debug-only AutoFLEX,
     runtime-fetched AutoEq data, system/build tools).

## Minor findings and resolution

- **Non-line objects were not actually safe before timing lookups.**
  `SGKaraokeChronologicalLines` called `SGKaraokeLinesTiming(lines)` first, which sent `.timing`
  to every element. Fixed by filtering to `SGKaraokeLine` instances before timing and sorting, and
  guarding `SGKaraokeLinesTiming` itself. Simulator tests mixed a non-line object into timed input
  and verified chronological sort, timing lookup and original-index lead lookup skip it safely.
- **Tautological static assertion.** Replaced
  `"Settings/SGModPage.m" not in [] and ...` with a real scan for `Shared/` imports in
  `SGModPage.m`. Phase 21 static checks: **181/181**.
- **Dead `urlString` catalogue state.** Removed the unused property, initializer argument and
  catalogue URLs rather than keeping state only for a host assertion. The production scan also
  benefits: no temporary repository URL remains in the catalogue. Host licence checks: **242**
  `ok:` checks, 0 failures.
- **Duplicated card-switch geometry.** Extracted shared layout constants in `SGLook.m` used by both
  `SGLookSwitchCard -layoutSubviews` and `SGLookSwitchRowHeight`, removing independent copies of
  the `16/51/8/36/35/12` values.
- **Typo and audit wording.** Fixed “Spottium” in `phase21-remaining-blockers.md`; updated the
  integration audit to the now-true non-line-safety and offline-normalization behavior.

## Findings not refactored (accepted design notes)

- `SGModPage.m` remains a large controller; splitting it was not required for the selected fixes
  and would add regression risk without behavior change.
- The nearest-preceding enabled `isSwitch` fallback for undeclared dependents remains for
  compatibility with existing pages; explicit `controllingRow` is used for cross-section and
  custom card dependents. This is a design observation, not a reproducible defect.
- No runtime/device verification can resolve the remaining Spotify contract risks; those stay
  documented as blockers.

## Independently verified clean by the auditor

- The candidate at audit time (157,050,774 bytes, SHA-256
  `f4641cb6676bfef1b5f430fe875913a82ddc6db12ada4a77f5178b30f81e57ae`) matched the build report
  and `outputs/phase21-ipa-verification.json` (29/29 PASS); read-only extraction confirmed preview
  metadata, exact warning, preview endpoint and no production endpoint inside the preview library.
- 85-ID accounting: every pre-existing field in `outputs/phase8-chroma-disposition.json` and all 85
  statuses are unchanged; `phase21_status == phase20_status`, no promotions; 32/77 complete and
  45 unmet unchanged.
- Ten-language coverage for the ten new keys, README temporary notice, isolated update endpoints,
  no secrets/IPA/build artifacts in tracked/untracked candidate files, and justified Phase 14
  72pt→76pt expectation update.
- Full logs showed all existing suites passing at their reported levels before the audit fixes.

The must-fix and minor fixes above are post-audit changes; the final rebuilt IPA, production scan,
verifiers and full regression rerun are recorded in `outputs/phase21-test-results.md` and
`outputs/phase21-build-and-ipa-report.md`. No further independent audit was run, per the
one-audit requirement.
