# Phase 6 progress log — Pixie review, licensing decision, Vitrine ports

Date: 21 December 2026
Workspace: `~/Documents/Spotium`, branch `main`, HEAD
`031be5df5f3bf26ee40dfbaf43b6d5c4eaed1716` (Chroma upstream history), uncommitted Phase 5/6
worktree preserved. Remotes unchanged (`pweevee`, `spotium`, `upstream`). No commit, push, tag,
publish, deploy, signing change, reference IPA change, reset, clean, rebase or history rewrite.

## 1. Preservation and baseline

- Read `outputs/phase5-completion-report.md`, `docs/detailed/research-and-evidence/phase5-progress-log.md`,
  `docs/detailed/historical-development-reports/SPOTIUM-IMPLEMENTATION-RECORD.md`, Pixie architecture/compatibility docs, licensing review,
  foundation and branding gates.
- Confirmed pre-existing heavy worktree changes and untracked files remained intact throughout.
  Reference IPA SHA-256 hashes checked before and after work (unchanged).
- `scripts/verify-foundation.py` was not modified or bypassed; it still exits 4 on
  `outputs/Spotium-v4-test.ipa`.

## 2. Pixie 1.5 integration review and fixes

Reviewed `vendor/vitrine-pixie/`, `tweak/Sources/Shared/Pixie/`, `Native/Player/`,
`Shared/AdBlock/`, `Shared/Lyrics*`, `tweak/Makefile`, `scripts/{pipeline,verify-pixie,pixie-report}`,
`harness/pixie/` and vendor export notices.

Fixes implemented (details and regression coverage in
`docs/detailed/research-and-evidence/pixie/pixie-integration-review.md`):
1. Moved `PlayerDownload.x` from `Native/Player/` to `Shared/Pixie/` and removed the native-look
   gate so both looks show the player download row once.
2. Restricted engine symbol lookup to mapped `SpotifyAudioProbe.dylib` images via
   `SGPixieProbeSymbol` + typed wrappers in `PixieDownloads.{h,m}`; removed
   `dlsym(RTLD_DEFAULT, ...)` from `PixieSettings.m` and `OfflineLyrics.x`.
3. Decoupled AdNetwork Pixie capabilities; hooks install for ads **or** either Pixie capability;
   `unconditionalPixie` gated on `pixiePatchedURL(url)`.
4. Added 4 MiB rewrite buffer cap + bypass pass-through, cache clearing on failed rewrite, and
   pinned 304 replay body.
5. Added offline-lyrics generation counter to discard stale fetch/save callbacks after cancel.
6. Hardened `OfflineLyricsStore.swift` SQLite open/busy-timeout/prepare/bind/finalize error checks
   and zero-length BLOB binding.
7. Added nil completion guards, main-thread marshalling and timeout clamping.
8. Hardened verifier/report/pipeline: report schema/type validation, required profile capability
   flags, both GPL-3.0 text and M4A notices embedded and verified, input SHA-256 recorded,
   deterministic sorted report, Pixie source preflight, fail-closed unsupported target selection,
   staging + trap cleanup + atomic move, explicit `--no-pixie` diagnostic filename/warning.
9. Added Vitrine 9.2 architecture guard to Pixie's 9.2-only network rewrites.

Expanded `harness/pixie/test_pixie.py` from 8 to 17 tests and ran upstream Python tests via the
suite.

## 3. Experimental compatibility builds (temporary, no canonical release)

- Raw stock 9.1.90 and 9.2.8 fixtures initially failed the harness fixture precondition because
  they lack `spotifyglass.dylib`; temporary `/tmp` bases were made by inserting the current built
  tweak dylib. Reference IPAs untouched.
- Final test-builds passed: 9.2.4 profile (`out` SHA `3876f73d…`), 9.1.90 checked-in profile
  (`out` SHA `471e239a…`), 9.2.8 direct-harness diagnostic generic (`out` SHA `45b9d321…`).
- `scripts/pipeline.sh` refuses 9.2.8 (exit 3 from target selection → fail-closed); generic
  patching is diagnostic-only, not a pipeline fallback.
- Added static test confirming required host classes/selectors exist on all three versions and
  documenting that `SPTNowPlayingPlaybackControllerImplementation` is absent on 9.2.4/9.2.8.

## 4. Licensing investigation

Re-verified root/upstream/fork licence history, CLA, README, COMMERCIAL-USE, Vitrine/Pixie
licences and host-file notices. Key finding: local `main` and merge base descend from the
PolyForm Strict switch (`f44abdf`), while `pweevee/main` added GPL-3.0 after a tree replacement
with no documented Chroma-owner permission; current worktree mixes both. GPL-3.0 Pixie/Vitrine
files and PolyForm Strict root cannot be distributed coherently. Wrote
`outputs/phase6-licensing-decision.md` and appended a Phase 6 addendum to
`outputs/licensing-redistribution-review.md`. No licence or notice modified; distribution blocked;
source-only work continued.

## 5. Vitrine porting

Compared reusable modules against the audit and Spotium source. Ported only two well-bounded
GPL-3.0 modules with attribution:
- **Fonts** (CH-AC-05): `tweak/Sources/Shared/Fonts/{Fonts.h,Fonts.x,FontImport.m,FontsCore.h,FontsCore.m}`
  from Vitrine `25deb9a…`; branded storage folder, local checkmark accessory, `SGFontSingleFamily`
  host helper, single row wiring via `SGAppFontRows()` in both Appearance branches, `CoreText` in
  Makefile.
- **Spotify build helper** (CH-EI-11 partial): `tweak/Sources/Core/SGSpotifyBuild.h` from Vitrine
  `25deb9a…`, applied to Pixie's 9.2-only network predicates.
- Added `harness/vitrine/{test.sh,test_vitrine_ports.py}` (5 tests). Recorded held modules and
  reasons in `docs/detailed/research-and-evidence/vitrine/vitrine-porting-status.md`; did not copy whole directories or
  introduce duplicate settings/hooks.

## 6. Chroma disposition

- Created `scripts/phase6-chroma-disposition.py`; generated
  `outputs/phase6-chroma-disposition.json` and `outputs/phase6-unified-feature-matrix.md` while
  preserving Phase 5 files. Only `CH-AC-05` (now `implemented_unverified_in_spotium`) and
  `CH-EI-11` (now `implemented_incomplete_in_spotium`, partial) changed status. Fixed a typo in
  the CH-EI-11 evidence and regenerated. No Chroma binary was used as source.

## 7. Documentation outputs

- New: `docs/detailed/research-and-evidence/pixie/pixie-integration-review.md`,
  `docs/detailed/research-and-evidence/vitrine/vitrine-porting-status.md`, `outputs/phase6-licensing-decision.md`,
  `outputs/phase6-component-inventory.md`, `outputs/phase6-completion-report.md`,
  `docs/detailed/research-and-evidence/phase6-progress-log.md`.
- Updated: `docs/detailed/research-and-evidence/pixie/pixie-integration-architecture.md` (paths, fail-closed pipeline,
  buffer/cache/cancellation/notice updates), `docs/detailed/spotify-compatibility/spotify-compatibility-matrix.md`
  (Phase 6 §4 verification for 9.1.90/9.2.4/9.2.8, symbols, unsupported features),
  `outputs/licensing-redistribution-review.md`, `outputs/test-results.md` (§11),
  `docs/detailed/historical-development-reports/SPOTIUM-IMPLEMENTATION-RECORD.md` (Phase 6 section), `scripts/branding-audit.py` (narrow
  historical allow-rules for Phase 6 disposition script/data and progress log).

## 8. Final checks and cleanup

- Ran `sh harness/pixie/test.sh` (17 tests, 47.206 s, exit 0), `sh harness/vitrine/test.sh`
  (5 tests, 1.435 s, exit 0), tweak `gmake package` (exit 0; package 2,648,988 B SHA-256
  `b3360a72…`), `sh scripts/check-layers.sh` (exit 0), branding self-test (11 pass) and workspace
  audit (exit 0 after allow-rules), syntax checks (`bash -n`, `py_compile`, exit 0), disposition
  regeneration (exit 0), foundation gate (exit 4, expected), reference IPA hash checks (unchanged).
- Removed temporary `/tmp` build bases and logs at the end of the session.
- No canonical IPA built or signed, no device install/test, no git staging/commit/push/tag.
