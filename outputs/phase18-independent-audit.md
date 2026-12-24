# Phase 18 — Independent Audit

Date: 24 December 2026
Auditor: independent reviewer agent (`freebuff-auditor`), run after the initial
implementation, final Theos rebuild, tests and deliverables. The auditor made no
changes; findings were fixed by the implementer and affected tests were rerun.

## 1. Auditor assessment

| Dimension | Score | Top gaps named by the auditor |
| --- | ---: | --- |
| SPEC | 7/10 | Several factual errors in deliverables; CH-MP-12 promoted with no new implementation and only one Medium-confidence screenshot; 18 of 20 targets remain incomplete (defensible, only two moved). |
| DESIGN | 7/10 | Phase 18 facts hand-copied across six documents/JSONs with no generator, which already caused drift; `harness/phase18/test.sh` embeds 85 brittle source substring checks; setting ownership itself is clean. |
| CORRECTNESS | 6/10 | Real Spotify surface unexercised (capped here); Library header chip behavior only statically checked; flag seeding and flag effect never behaviorally tested; several stated test results overstated what ran. |
| QUALITY | 7/10 | Production change minimal and appropriate; Phase 18 static checks repetitive, `flag_table_main.m` scanned the table twice with an arbitrary `<2000` sanity check, six deliverables duplicate counts/prose. |

**No Critical or High code defects were found.** The production change was small and
clean, the build and verifiers were honest, and the worktree was preserved.

## 2. Findings

### Medium

**M1 — Implementation report misdescribed CH-ODS-221 and cited a nonexistent symbol.**
The report said CH-ODS-221 was a live Library header with the Filter chips row on by
default. In fact both CH-ODS-220 and CH-ODS-221 are Library **settings preview**
screenshots; neither shows the live Library header, and the switch state does not prove
a default. The report also named `SGLibraryHeader`, which does not exist; the page uses
`SGLookPreviewCard` / `SGLookHeroPreview`.

**M2 — Test claims overstated what the new cases check; Phase 9 checks mislisted.**
The Filter chips case ran one launch and asserted stored value `0`; it did not test
restoring on or cross-launch persistence. The test-results document also listed an
"accessibility" check for `harness/phase9/test.sh` that does not run.

**M3 — CH-MP-12 completion evidence and behavioral proof were thin.**
The disposition relied on a Medium-confidence screenshot of the Labs row shown **off**
plus pre-existing code. `LocalFiles.m` / `LocalFilesPages.m` do not read
`ios-feature-localfiles.documents_enabled`; Your Files import uses
`UIDocumentPickerViewController` directly. The tests verified the flag-table entry, the
Labs toggle override and existing Local Files functions, but not one-time seeding,
stock-reset respect or turn-off persistence. The screenshot-off vs seeded-on difference
was not called out.

### Low

**L1 — Phase 18 simulator device attribution was unproven.** `harness/phase18/test.sh`
targeted generic `booted`, and the run happened after a second simulator (iPhone 15 Pro
iOS 17.5) had been booted for the shader test, so claiming iPhone 16e was not proven.

**L2 — New test code was weaker/bulkier than necessary.** Static checks were mostly
substring counts; `flag_table_main.m` scanned the table twice with an arbitrary size
threshold; the seed logic was not behaviorally tested.

### Open item

**O1 — Placeholder audit file.** `outputs/phase18-independent-audit.md` was a placeholder
pending this audit; it is replaced by this report and the implementation report §10 was
updated.

## 3. Verified correct by the auditor (pre-fix state)

- **Git preservation:** branch `main`, HEAD still
  `031be5df5f3bf26ee40dfbaf43b6d5c4eaed1716`, remotes unchanged, no new commit; status
  differed from baseline only by added Phase 18 files.
- **Build artifact:** deb existed with the then-stated hash/size; no source newer than
  the deb; dylib had 0 legacy appex literal matches; old
  `outputs/Spotium-v4-test.ipa` unchanged
  (`9a613853649ecd685626bb0ed3ac96bc3f08102559c6a95d4e4f8878fe863c00`); no new IPA.
- **Verifiers:** source-foundation exit 3 BLOCKED, 31/77, 46 unmet, 9 PASS / 2 BLOCKED,
  candidate IPA BLOCKED; v4 foundation exit 4; IPA verifier exit 1 with 25 PASS / 4 FAIL.
- **Disposition integrity:** only `CH-MI-10` and `CH-MP-12` changed `phase7_status`; no
  `phase8*` field changed; 85-ID counts sum correctly to 77 required + 8 non-required.
- **Docs/tooling:** `validate-docs.py`, matrix `--check`, branding and layers passed;
  docs consistently said 31/77, 46 unmet, 18 incomplete.
- **Evidence:** `/Users/codeboy2012/Desktop/Chroma ODS` exists with 307 PNG, 31 MP4 and
  13 WebP files; index has 403 records; CH-ODS-220/221/268 hashes match actual files;
  CH-DA-06 has 21 records, CH-MI-16/17/18 have 0, CH-MP-07 has 2 audio-effects-page
  records; evidence labelled non-runtime proof.
- **Tests:** all logs predated the deb and showed the claimed suites passing; harness
  clears `spotifyglass.*` defaults unless `keep`.

## 4. Fixes applied after the audit

- **M1:** corrected CH-ODS-220/221 descriptions in the implementation report,
  disposition, feature-status JSON, evidence index, feature matrix, chroma-parity and
  settings-reference: both are Library settings **previews** showing the switch on; they
  do not show the live header and do not prove Chroma's default; default-on is Spotium's
  choice. Replaced `SGLibraryHeader` with `SGLookPreviewCard` / `SGLookHeroPreview`.
- **M2:** added a `keep` relaunch case (`library_filter_chips_relaunch_keeps_off`) and
  corrected wording to "default on, toggle stores 0, relaunch stays 0" (no restore-on
  claim). Removed the nonexistent accessibility claim and listed the actual Phase 9
  checks.
- **M3:** extracted the real seeding function from `Flags.x` into new
  `tweak/Sources/Shared/Flags/SGLocalFilesSeed.{h,m}` and added
  `harness/phase18/seed_main.m`, which tests the real source on the simulator:
  8 checks covering first-run seeding, turn-off persistence across a second call, an
  existing off override kept, reset-to-stock skip, and re-seeding after clearing stock.
  Documented that Your Files import uses `UIDocumentPickerViewController` directly and
  does not read the flag, and that CH-ODS-268 shows the row off while Spotium seeds on at
  first launch as an integration choice. The Theos Makefile compiles the new file
  automatically; `harness/regression/test.sh` was updated to follow the moved seeding
  check (it initially caught the move and failed Phase 9 until updated).
- **L1:** shut down iPhone 15 Pro iOS 17.5; reran Phase 18 with
  `PHASE18_SIM_UDID=8DAE7A45-D729-4B0B-8798-F5EF893A55B2` and Phase 14 with
  `PHASE14_SIM_UDID` on iPhone 16e iOS 26.3 as the only booted simulator.
  `harness/phase18/test.sh` now honors `PHASE18_SIM_UDID` and spawns on that UDID.
- **L2:** `flag_table_main.m` now scans the table once with no arbitrary size threshold;
  seeding is tested behaviorally against the real source (8 checks).
- **O1:** this file replaces the placeholder; implementation report §10 records the
  findings and fixes.

## 5. Final state after fixes and rebuild

- Theos rebuild: exit **0**;
  `tweak/packages/com.spotipw_3.6.2_iphoneos-arm.deb`, **2,816,510 bytes**, SHA-256
  `3b00990a8961de5e52a8222cf6fd7294fd1d33a8df5b51afa5da4713fd9a6471`; built dylib has 0
  matches of the legacy `SpotifyGlassLiveActivity.appex` literal and contains the
  `spotifyglass.flags.localFilesSeeded` key.
- Phase 18 suite: exit **0** — 92 static checks (2 features, 0 failures), flag table
  **3 checks, 0 failures**, seeding behavior **8 checks, 0 failures**, Local Files **105
  checks, 0 failures**.
- Phase 14 suite: exit **0** — 51 helper checks, 9/9 static tests, **40/40 simulator
  cases**, 0 failures on iPhone 16e iOS 26.3, including the three new Library/Labs cases.
- Phase 17 exit **0** (401 static checks, 20 features, 0 failures); Phase 16 exit **0**
  (118 Workshop, 42 diagnostics, 773 static); Phase 15B exit **0** (24 diagnostics, 23
  localization, 16 search, 5 transition, 35/35 source); Phase 8 exit **0**; Phase 9 exit
  **0**; docs validation OK (41 maintained files, 41 required files, 85 feature IDs);
  feature matrix up to date; branding and layer checks exit **0**.
- Final source-foundation verifier: exit **3 BLOCKED**, **31/77** required Chroma 1.2
  features complete, 46 unmet, candidate IPA BLOCKED. Old `outputs/Spotium-v4-test.ipa`
  still exits 4 from `verify-foundation.py --mode v4` and exit 1 (25 PASS / 4 FAIL) from
  `verify-ipa.py`. No new IPA was built, and nothing was verified in Spotify 9.2.4
  runtime or on a physical device.
- Git: branch `main`, HEAD unchanged at
  `031be5df5f3bf26ee40dfbaf43b6d5c4eaed1716`, no commits, no reset/clean/stash/checkout/
  revert, pre-existing dirty files preserved; untracked additions are limited to Phase 18
  files already absent from the baseline.

## 6. Residual limitations (accepted for source-level status)

CH-MI-10 and CH-MP-12 remain `implemented_unverified_in_spotium`: integrated in source
and simulator/static tested, but not exercised inside Spotify 9.2.4 or on a physical
device. The live Library header chip wiring is statically checked only; the Labs flag's
effect on Spotify's own local-files document handling is unverified at runtime; Your
Files import is independent of the flag. These limitations are recorded in the
disposition, feature-status JSON, evidence index, implementation report and blockers.
