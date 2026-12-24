# Phase 19 — Independent Audit

Date: 2026-12-24. One independent audit was run after implementation and the initial development
IPA build. It inspected functional correctness, architecture, threading/lifecycle, memory,
persistence, compatibility, localization, accessibility, security/privacy, licensing/provenance,
IPA packaging, warning visibility, GitHub configuration, update checks and docs accuracy.

**Critical:** none.

## Findings and disposition

| Severity | Finding | Fix applied | Retest |
|---|---|---|---|
| High | Preview and production update checks shared cache keys; a preview response could overwrite production update state. | Added scoped `SGUpdateCacheKey` (`spotifyglass.update.preview.*`); production keys unchanged. Parser tests compile both production and preview builds (48/48 each). | Passed |
| High | Per-song reverb restore called the master-enabling setter (`SGDSPSetReverbAmount`), turning reverb on for tracks saved with reverb off. | Added `SGDSPSetReverbRestore(on, amount)` in `AudioEffects.{h,m}`; `PerSongAudio.x` uses it and no longer calls the master-enabling setter. | Simulator test 11/11 checks passed |
| Medium | Banner layout used a fixed height that overlapped at large text sizes and did not adopt Dynamic Type. | Rewrote `DevelopmentBanner.m`: top inset + measured title/warning heights + gap, title wrapping, `UIFontMetrics` and `adjustsFontForContentSizeCategory`, minimum height. | Simulator layout 60/60 at default and Accessibility XXXL (320/280/375 pt widths, 3 languages) |
| Medium | Per-song pruning selected the oldest entry by URI sort order instead of insertion order. | Added persisted monotonic sequence counter; pruning selects lowest sequence; updates refresh recency. | Per-song tests 32/32 including non-sequential URIs and refresh |
| Medium | Live update testing covered only an empty repository. | Added a clearly labelled temporary development prerelease and live checks for `/releases` filtering, `/releases/latest`, missing asset behavior and real `UpdateParser` output on live JSON (see [GitHub repository report](phase19-github-repository-report.md)). | Live 8/8 checks passed; parser `valid=1 stable=0` on prerelease-only JSON |
| Medium | 10 requested roadmap versions lack public release records; CH-MP-06 label in the Phase 8 disposition was stale after completion. | Documented source gaps without fabrication in the roadmap inventory; corrected CH-MP-06 label to implemented; updated feature status. | Inventory and docs checks passed |
| Low | Dead exports (`SGUpdateURL`, `About.h` export), duplicated endpoint constant, stale update-page subtitle. | Removed unused helpers/exports; endpoint constants centralized in `UpdateChannel.h`; neutralized UpdatePage subtitle; removed unused banner exports. | Build and static tests passed |
| Low | Initial development IPA became stale relative to post-audit source fixes. | Rebuilt final IPA from current source and replaced `outputs/phase19-ipa-verification.json`. Earlier hash is superseded and not reported as final. | 29/29 IPA verifier checks passed |

## Verification after fixes

- Phase 19 suite: static 98/98, update parser 48/48 production + 48/48 preview, per-song 32/32,
  localization 10/10, reverb restore 11/11, banner layout 60/60 default + 60/60 accessibility,
  live GitHub 8/8 after the temporary prerelease (1 prerelease/0 stable/0 assets; see GitHub report).
- Final development IPA rebuilt and verified: `verify-ipa.py --require-pixie` 29/29 PASS,
  `verify-pixie.py` PASS; source-foundation exit 3 BLOCKED (10 PASS / 1 BLOCKED / 0 FAIL,
  candidate IPA PASS); foundation verifier still refuses the modified output (exit 4).
- No Critical, High or Medium finding remains unaddressed. Known limitations are runtime/device
  absence and the official blocked gate; see [remaining blockers](phase19-remaining-blockers.md).
- No second independent audit was run (Phase 19 permits one).
