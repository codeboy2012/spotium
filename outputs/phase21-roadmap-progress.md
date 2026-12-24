# Phase 21 — Roadmap progress and feature accounting

Date: 2026-12-24. Baseline: Phase 20 commit `e0933a363cc026401115f216bf9467ef66e54e37`.
Machine-readable records: `outputs/phase21-feature-status.json`,
`outputs/phase8-chroma-disposition.json` and `outputs/phase19-roadmap-inventory.json`.

## Selected roadmap entries

The five entries below were selected from the Phase 20 `priority_queue.new_candidates` list. All
five have `related_chroma_feature_id: null` in the roadmap inventory, so they are tracked here
rather than by inventing an 85-ID link. Inventory status fields are preserved as historical data;
Phase 21 status is recorded separately.

| Roadmap ID | Version | Class / priority | Phase 20 rank (score) | Original source reference | Phase 21 status | Related 85-ID evidence only | Verification level |
|---|---|---|---:|---|---|---|---|
| `SG-RM-0-50-0-X-029` | 0.50.0 | fix / high | 10 (45) | GitHub release `v0.50.0` (`https://github.com/skopevoj/spoti.pw/releases/tag/v0.50.0`) | `implemented_locally_verified_host_simulator` | `CH-LS-01`, `CH-LS-02` | Static + compiled simulator harness; no Spotify runtime/device |
| `SG-RM-0-50-0-F-004` | 0.50.0 | feature / medium | 23 (26) | GitHub release `v0.50.0` (`https://github.com/skopevoj/spoti.pw/releases/tag/v0.50.0`) | `implemented_locally_verified_host_simulator` | `CH-MI-03`, `CH-AC-17` | Static + simulator harness UI; no Spotify runtime/device |
| `SG-RM-0-22-0-F-005` | 0.22.0 | feature / medium | 22 (26) | Chroma/spoti.pw CHANGELOG (`https://raw.githubusercontent.com/skopevoj/spoti.pw/main/CHANGELOG.md`) | `implemented_locally_verified_host_simulator` | `CH-AC-17` | Host byte/SHA-256 checks + static + simulator UI; no Spotify runtime/device |
| `SG-RM-0-22-0-X-001` | 0.22.0 | fix / medium | 26 (25) | Chroma/spoti.pw CHANGELOG (`https://raw.githubusercontent.com/skopevoj/spoti.pw/main/CHANGELOG.md`) | `implemented_locally_verified_host_simulator` | `CH-MI-03`, `CH-AC-17` | Static + simulator harness UI; no Spotify runtime/device |
| `SG-RM-0-19-0-X-001` | 0.19.0 | fix / high | 5 (45) | Chroma/spoti.pw CHANGELOG (`https://raw.githubusercontent.com/skopevoj/spoti.pw/main/CHANGELOG.md`) | `existing_behavior_confirmed_by_regression_test` | `CH-LS-02` | Simulator harness regression test; no Spotify runtime/device |

### Acceptance and evidence per entry

| Roadmap ID | Acceptance evidence |
|---|---|
| `SG-RM-0-50-0-X-029` | `SGKaraokeChronologicalLines` stable start-time sort; `SGKaraokeLeadLine` returns original-array index for scrambled input; `SGLyricsPageLines` emits monotonic starts/end with breaks, overlaps and negative times; cache/hook sanitization; `harness/phase21/lyrics_test.m` 46/46 checks and static guards; post-audit fixes add `SGLyricsNormalizeTextsAndStarts` in the merge and offline cache save and filter malformed non-line entries safely. |
| `SG-RM-0-50-0-F-004` | Switch-dependent rows remain in the section, dimmed and disabled; tap nudges the controlling switch with `CAKeyframeAnimation`, light haptic and VoiceOver hint; parent enable/disable updates in place; hidesWhenUnavailable preserves status/action/choice/look/channel hiding; disabled switches/sliders let row hit-testing through (slider `userInteractionEnabled = NO`, localized hint on slider), verified by real UIKit hit-testing and **103/103** UI checks; static guards. |
| `SG-RM-0-22-0-F-005` | `SGLicenseCatalog` lists Spotium plus Pixie/Vitrine-Pixie, libbs2b, WDL EEL2, stb_vorbis and Cloudflare Quick Tunnel; `harness/phase21/licenses_main.m` (242 `ok:` checks, 0 failures) verifies exact embedded bytes and SHA-256 against tracked licence files, catalogue lookup, ten-language strings and formatting; `harness/phase21/ui_main.m` opens each page and checks full texts/selectability/subtitles, including Chinese App Language rendering. `NOTICE.md` and docs state the exact scope, Cloudflare wrapper MIT attribution and deliberate exclusions; unused catalogue `urlString` state was removed. |
| `SG-RM-0-22-0-X-001` | `SGLookSwitchRowHeight(subtitle, hasInfo, width)` measures wrapped card notes; slider subtitles, card notes, native subtitles and section/page notes use unlimited lines and measured heights; simulator checks long notes/rows at 148pt and short minimum-height rows; shared card-switch layout constants in `SGLook.m` keep layout and measured height aligned; static guards ensure no two-line cap remains. |
| `SG-RM-0-19-0-X-001` | Regression in `harness/phase21/lyrics_test.m`: a timed-out/503 walk returns nil but does not mark the track missing, the next request asks the source again and receives lines; a completed empty walk is cached and not asked again. Existing production guard was already present and was not changed. |

### Independent audit follow-up

One `freebuff-auditor` review found three must-fix gaps and minor items; all were fixed before the
final rebuild and rerun (no re-audit): disabled-slider hit-testing/localized hint, offline cache
starts/texts normalization, the stale `NOTICE.md` licensing contradiction, malformed non-line
filtering, dead `urlString` state, shared card-switch geometry constants and a tautological static
check. Final targeted counts: static **181/181**, licence host **242** `ok:` checks / 0 failures,
lyrics **46/46**, UI **103/103**. See `outputs/phase21-independent-audit.md`.

## Queue movement

The Phase 20 audit catalogued **425** roadmap entries across 30 requested versions:
- 77 `Not implemented`: 46 independent candidates + 31 excluded/deferred.
- Phase 21 implemented four candidates locally (host/static/simulator only) and confirmed existing
  behavior with a regression test for a fifth (`SG-RM-0-19-0-X-001`).
- **41** Phase 20 independent candidates have no Phase 21 implementation. The 31 excluded/deferred
  entries remain excluded/deferred for the reasons recorded in
  `outputs/phase20-roadmap-priorities.md` (generic release bullets, build/release/target meta,
  branding/donation, release chore, needs definition, already implemented/internal review).

No roadmap inventory entry was deleted, merged, rewritten or given invented Chroma linkage. The
original inventory statuses in `outputs/phase19-roadmap-inventory.json` remain unchanged.

## 85-ID feature inventory accounting

- Total 85-ID entries: **85** (all present in `outputs/phase21-feature-status.json` with unique
  IDs).
- Status changes in Phase 21: **0**. Every entry keeps its Phase 20 status; `changed_in_phase21`
  and `phase21_status_changed` are false for all 85.
- Separate Phase 21 evidence fields (summary, evidence, limitations, source paths, tests,
  verification level) were added to the four related features:
  - `CH-MI-03` — grouped/searchable settings framework: dependent rows, nudges, wrapping.
  - `CH-AC-17` — small appearance/interface options: Licenses page, look-page wrapping and the
    look/channel hide fix.
  - `CH-LS-01` — word-by-word lyrics/karaoke: chronological sort, page monotonicity, lead lookup
    and failed-walk regression.
  - `CH-LS-02` — lyrics sources/source picker: failed-walk cache protection and source/page
    ordering.
- Why statuses stay unchanged: the selected roadmap entries are unmapped to the 85-ID list, the
  changes are only part of broader features, and verification is host/static/simulator (no
  Spotify-runtime or physical-device evidence). `phase8_status`, `phase7_status`, Phase 8
  provenance/frozen fields and all earlier phase fields are preserved.

Phase 20 all-85 disposition counts remain: `implemented_unverified_in_spotium` 33,
`implemented_incomplete_in_spotium` 19, `blocked_authorization` 14, `blocked_missing_source` 10,
`incompatible_with_current_target` 3, `missing_reconstructable` 2, `implemented_in_vitrine_reusable`
1, `unknown` 3. Sum: 85.

## 77-ID source-foundation accounting

| Field | Phase 20 | Phase 21 |
|---|---:|---:|
| Requirements total | 77 | **77** |
| Complete (`implemented_unverified_in_spotium`) | 32 | **32** |
| Unmet | 45 | **45** |
| `implemented_incomplete_in_spotium` | 19 | 19 |
| `blocked_missing_source` | 10 | 10 |
| `blocked_authorization` | 10 | 10 |
| `missing_reconstructable` | 2 | 2 |
| `unknown` | 3 | 3 |
| `implemented_in_vitrine_reusable` | 1 | 1 |
| Resolved this phase | 0 | **0** |
| Spotify-runtime verified | 0 | **0** |
| Physical-device verified | 0 | **0** |

The source-foundation gate and thresholds were not modified. Its genuine outcome on the rebuilt
development preview is recorded in `outputs/phase21-build-and-ipa-report.md` (expected BLOCKED,
exit 3, 10 PASS / 1 BLOCKED / 0 FAIL, 32/77 complete, 45 unmet).

## Verification boundary

All Phase 21 progress evidence is host, static and iOS Simulator level (plus build/package
verification). None of it proves hook ABI compatibility, real Spotify 9.2.4 rendering, real lyrics
source payloads, audio output or physical-device behavior. No status is promoted to complete or
verified from these results.
