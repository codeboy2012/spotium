# Phase 20 — Independent audit

Date: 2026-12-24. One independent `freebuff_auditor` review was run after the Phase 20
implementation, docs and tests were written (single audit; no re-audit). The auditor reviewed the
working tree and diffs, re-ran harnesses/verifiers and exercised adversarial parser inputs. This
file records the findings and their dispositions.

## Audit summary

- **Critical findings:** none.
- **High findings:** none.
- **Medium findings:** 3 — all fixed.
- **Low findings:** 7 clusters — all fixed or addressed.
- **Unresolved findings:** none. Spotify-runtime and physical-device verification remain absent
  and are not claimed; the official source-foundation gate remains BLOCKED at 32/77.

The auditor independently re-ran/reviewed at audit time: Phase 20 offline suite (static 103/103,
policy 40/40 production + 98/98 preview, cache isolation PASS, per-song 48/48, reverb 20/20);
production-linked parser scan (production URL/key correct; preview strings absent); IPA hash/size
and embedded preview strings; `verify-ipa.py --require-pixie` 29/29 PASS; `verify-pixie.py` PASS;
`verify-source-foundation.py --ipa --json` exit 3 BLOCKED (32/77 complete); branding audit,
feature-matrix check and documentation validation status.

## Medium findings (all fixed)

| # | Finding | Fix and evidence | Status |
|---:|---|---|---|
| M1 | Malformed draft/prerelease JSON types (`[]`, `{}`, string, `null`) and malformed cached `isDevelopmentPreview` values could raise `NSInvalidArgumentException` via unchecked `boolValue`. | `UpdateParser.m` now uses a shared type-safe `booleanNumber` helper (`CFBoolean` required): production releases with non-boolean/missing `draft`/`prerelease` fail closed with diagnostic `malformed_release`; cached entries with a present non-boolean `isDevelopmentPreview` are rejected without crashing. New fixtures cover all four malformed types for both production flags and for cache entries in both builds. Phase 19 fixture `v3.8.0` was corrected to include valid boolean flags (HTTP URL rejection behavior unchanged). | **Fixed** |
| M2 | Preview tag parser accepted non-canonical tags (`V3.6.2-dev.2-preview`, missing `v`, leading zeros) that the preview cache validator then rejected, so an accepted update disappeared on cache read. | `parsePreviewTag`/`parsePreviewVersion` now require canonical lowercase `vX.Y.Z-dev.N-preview`/`X.Y.Z-dev.N`: lowercase `v` only, three canonical decimal core components, no leading zeros, bounded digits (core ≤9 digits, dev ≤18 digits, dev > 0). Added rejection fixtures for uppercase/missing-v/leading-zero tags and versions, plus a cache-policy round-trip check on accepted preview entries. | **Fixed** |
| M3 | `outputs/phase20-feature-status.json` `phase20_summary.breakdown.blocked_authorization` was 14 (all-85 count) while totals were required-77 (sum 49 vs unmet 45). | Corrected to **10** for the required-77 breakdown; all-85 `blocked_authorization: 14` remains separately in `all_85_disposition_counts`. Static checks now assert the breakdown sums to 45, matches the 77 `exists_in_chroma_1_2` feature rows (32 complete, 19 incomplete, 10 missing source, 10 authorization, 2 reconstructable, 1 Vitrine, 3 unknown), and that all-85 counts remain separate. | **Fixed** |

## Low findings and dispositions

| # | Finding | Disposition |
|---:|---|---|
| L1 | Premature PASS claims for `validate-docs.py` / `sh harness/phase8/test.sh` in test results before the audit report existed. | Re-ran both after writing this report and all fixes; `outputs/phase20-test-results.md` now records only observed results (see Verification after fixes). **Fixed** |
| L2 | Doc inaccuracies: runtime report probe filename; user audio doc called the room setting a slider; README said 4 update-channel host builds; feature-matrix CH-MP-06 row lacked Phase 20 reverbPreset wording and header omitted Phase 19/20 fields. | Corrected to `SpotifyAudioProbe.dylib`, “Reverb room choice row”, 5 update-channel host builds, and regenerated the matrix after adding Phase 20 `CH-MP-06` summary/limitations/tests/sources fields to the disposition and updating the generator header to include Phase 19/20 fields. **Fixed** |
| L3 | Duplicate/dead policy ownership: `SGUpdateChannelPolicy` was unused by product code while `SGUpdatePolicyForBuild` computed policy independently. | Removed the dead `SGUpdateChannelPolicy` declaration/definition; `UpdateParser.m`'s `SGUpdatePolicyForBuild` is the single policy owner. Static check and compiled production/preview checks now verify `SGUpdatePolicyForBuild` agrees with `SGUpdateChannelIsDevelopmentPreview` and is compile-gated. **Fixed** |
| L4 | Live-check script had unused vars/hardcoded expected asset; positive check did not require non-draft marked prerelease. | Removed unused variables; expected asset is computed from the discovered tag with a canonical regex; live checks now require a non-draft `prerelease=true` release and validate notice/marker on active prereleases. Live check remains **15/15**. **Fixed** |
| L5 | Roadmap duplicate audit check was tautological (`total_entries == multi-group members + singleton count`). | Replaced with an independent preservation check directly against the Phase 19 inventory tuples `(roadmap_id, chroma_version, description, classification, source_url)`, independent recomputation of normalized duplicate groups, and exact assertions (9 groups / 28 entries / 4 near pairs). Audit remains **20/20**. **Fixed** |
| L6 | Reports contained personal home-directory absolute paths and temporary `/tmp` log paths. | Replaced with `<clean-9.2.4.ipa>`, `<clean 9.2.4 IPA>`, and non-committed temporary-log wording in Phase 20 reports and docs. **Fixed** |
| L7 | Production string-scan claim was not reproducible from retained `.theos` artifacts (which were left as the preview build). | Final clean production rebuild (`clean package SG_DEVELOPMENT_PREVIEW=0`, exit 0) now leaves `tweak/.theos/obj/spotifyglass.dylib` (arm64, 9,347,888 bytes, SHA-256 `ebfa4d81bbd78e630abe40041b99a623df2e450aa625b39b6fedb10e226f159c`) in place. Production endpoint string present (1 match); all seven preview-only strings absent. Scan output is captured in the local non-committed log and summarized in the build and update-validation reports. **Fixed** |

## Verification after fixes

- Phase 20 suite (`sh harness/phase20/test.sh`, exit 0): static **106/106**, production policy
  **53/53**, preview policy **119/119**, cache/state isolation **PASS**, per-song **48/48**,
  simulator reverb **20/20**, live preview GitHub **15/15**.
- Phase 19 suite (`env PHASE19_OFFLINE=0 sh harness/phase19/test.sh`, exit 0): static **98/98**,
  parser **51/51** production + **51/51** preview, per-song **48/48**, localization **10/10**,
  reverb **20/20**, banner **60/60** default + **60/60** Accessibility XXXL, live **8/8**.
- Roadmap audit (`python3 scripts/phase20-roadmap-audit.py`, exit 0): **20/20** checks.
- Feature matrix regenerated and **up to date (85 IDs)**; `CH-MP-06` row now includes the Phase 20
  reverb-room work.
- Development IPA rebuilt after the parser fixes:
  `outputs/Spotium-3.6.2-dev.1-unstable.ipa`, **157,023,786 bytes**, SHA-256
  `b22933bd73fe861951928643f7f851ec5ab33b4835d4b748bce3a0466fab16b5`.
  `verify-ipa.py --require-pixie` **29/29 PASS**; `verify-pixie.py` **PASS** (probe 2,234,512
  bytes, 9 exports, UUID `D7A6A3AE-1B3A-3F7C-9F90-29D39340D28E`); source-foundation verifier
  **BLOCKED exit 3** (10 PASS / 1 BLOCKED / 0 FAIL; 32/77 complete); `verify-foundation.py` refuses
  the dev output (exit 4) and clean input (exit 3). Embedded preview metadata/strings verified.
- Production tweak clean build and string scan as recorded in L7.
- Documentation validation (`python3 scripts/validate-docs.py`), Phase 8 validation
  (`sh harness/phase8/test.sh`), branding audit (`python3 scripts/branding-audit.py --quiet`) and
  the affected Phase 14/Shader reruns are recorded with observed exit statuses in
  `outputs/phase20-test-results.md`.

## Overall assessment

The auditor scored SPEC 7/10, DESIGN 6/10, CORRECTNESS 5/10, QUALITY 6/10 at audit time, with the
single most valuable next pass being the parser fail-closed/canonicalization fixes and feature-status
accounting. Those Medium fixes and all Low fixes were applied before publication. No Critical or
High finding existed at any point, and no unresolved audit finding remains. Passing harnesses and
verifiers still do not verify Spotify 9.2.4 runtime behavior or physical-device behavior; official
Spotium v4 release readiness remains **BLOCKED**.
