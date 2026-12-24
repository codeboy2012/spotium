# Chroma 1.3.0 Reconstruction — Build and Test Report

**Date:** 21 December 2026
**Workspace:** `/Users/codeboy2012/Documents/Spotium`
**Task:** Rebuild Spotium v4 as a complete functional successor to Chroma 1.3.0 using the supplied kit, preserving Chroma and integrating compatible PwEevee additions.
**Overall result:** **BLOCKED at the foundation gate — no Spotium v4 IPA was built.** Static inventory and verification work completed; all build/runtime gates remain unmet.

## 1. Build outcome

No build was attempted. `scripts/pipeline.sh` retains its fail-closed foundation gate, and the reconstruction gate exits 5 without a candidate:

```
Reconstruction gate: BLOCKED — no Chroma 1.3.0 foundation for Spotium v4.
  [missing-chroma-1.3.0-kit] No Chroma 1.3.0 kit for Spotify 9.2.8 exists in out/;
      found kits: out/spoti.pw-1.2.0-kit.zip (version 1.2.0, Spotify 9.2.4)
  [supplied-kit-wrong-version] Supplied kit(s) are not Chroma 1.3.0 for Spotify 9.2.8:
      out/spoti.pw-1.2.0-kit.zip=1.2.0/9.2.4
  [manifest-kit-not-1.3.0] Kit manifest records version 1.2.0 for Spotify 9.2.4
      (needed 1.3.0 / 9.2.8).
  [kit-icon-payload-integrity-unverifiable] 42/42 icon payloads do not match kit.json
      declared SHA-256; protection profile 1 has no decoder in the kit.
  [missing-chroma-1.3.0-source] No source files in tweak/Sources contain 15/15
      C13-only class markers (SGHubPageController, SGHubMaker, SGRShaderStore, ...).
  [unverified-chroma-features] 23 Chroma features lack preserved/replaced/justified-removed status.
  [unverified-pweevee-additions] 14 expected PwEevee additions lack preserved/replaced status.
  [compiled-only-kit-and-ipas] The available Chroma kit and IPAs contain compiled
      binaries/resources only; no source, build files, linker inputs, or patcher/decoder are supplied.
  [pwEevee-9.2.8-incompatibility] Current PwEevee/Spotium additions were built and tested
      against Spotify 9.2.4 and collide with Chroma 1.3.0 classes, extensions, and feature ownership.
  [licensing-not-established] No licence or permission grant permits copying, re-branding,
      or redistributing the compiled Chroma binaries/resources; the workspace LICENSE is PolyForm Strict 1.0.0.
  [device-signing-unavailable] Real-device signing/install is unavailable.
No IPA was built.
```

Exit code: **5** (`python3 scripts/verify-reconstruction.py`).

The supplied `out/spoti.pw-1.2.0-kit.zip` was not used as a Chroma 1.3.0 substitute, was not passed to `cyan --overwrite`, and no component from it was injected into any IPA. The existing `outputs/Spotium-v4-test.ipa` and all reference artifacts were left untouched.

## 2. Checks run

All checks below were executed on the final state of this pass.

| Check | Command | Result | Exit |
|---|---|---|---:|
| Reference integrity | `shasum -a 256` on kit, C12 IPA, C13 IPA, Spotium test IPA, PwEevee variant | All five hashes match recorded values (table in §3) | 0 |
| Layer boundaries | `sh scripts/check-layers.sh` | Passed (`layer_exit=0`) | 0 |
| Foundation harness | `sh harness/foundation/test.sh` | `Foundation checks: 0 failures` | 0 |
| Regression harness | `sh harness/regression/test.sh` | `Regression checks: 0 failures` | 0 |
| Reconstruction harness | `sh harness/reconstruction/test.sh` | `Reconstruction harness checks: 44, 0 failures` | 0 |
| Branding audit | `sh harness/branding/test.sh` | `Branding audit self-test: 11 cases passed.` / `Branding tests: 0 failures` | 0 |
| Reconstruction readiness gate | `python3 scripts/verify-reconstruction.py` | `BLOCKED` with 11 reported blockers; no IPA | 5 (expected) |
| Python syntax | `python3 -m py_compile scripts/chroma-inventory.py scripts/verify-reconstruction.py scripts/verify-foundation.py scripts/branding-audit.py` | Passed | 0 |
| Manifest JSON parsing | Parsed the four `outputs/*.json` manifests with Python | All valid; 23 features and 14 additions all `unverified`; 8 blockers recorded | 0 |

Post-audit fixes: the independent audit found and this pass fixed gate bypasses (empty/omitted status entries, weak stock-extension checks, non-strict `SGPrimaryIconLook`, unreviewed extra Framework dylibs, token removals of core features), corrected report/manifest counts, and removed duplicated `summary.components` data from the inventory JSON (the generator now also accepts CLI input overrides). The final harness run above reflects those fixes.

Earlier in the pass, `sh harness/branding/test.sh` **failed (exit 1)** after the new audit artifacts were added: 202 unexpected legacy-branding occurrences in `scripts/chroma-inventory.py`, `scripts/verify-reconstruction.py`, `scripts/verify-foundation.py`, `scripts/pipeline.sh`, `harness/foundation/test.sh`, `harness/reconstruction/{test.sh,gate_test.py}`, `.github/workflows/build-ipa.yml`, and in audit output filenames. The audit reported no unexpected *user-facing* legacy branding and 0 obsolete-branding text occurrences. This was fixed with narrow, reason-bearing allow-rules in `scripts/branding-audit.py` that classify audit/harness code and `outputs/chroma-*` report filenames as historical/not shipped. The self-test still passes 11 cases and the full branding audit now reports **0 failures** (0 unexpected/uncertain findings; 0 user-facing legacy text). The same script change was the only pre-existing source file edited for the audit.

## 3. Reference artifact integrity

| Artifact | Size (bytes) | SHA-256 | Status |
|---|---:|---|---|
| `out/spoti.pw-1.2.0-kit.zip` | 118,084,424 | `b40cc2d6f1c08e2e8e74e65c714f29960c9fe5630f890c47ba4cb477d28932fe` | Unchanged |
| `out/chroma-1.2.0.ipa` | 168,720,658 | `7648319ad2c2f260bc945c1782e7149d6675e5e86fa02aa076e35151902ff9f3` | Unchanged |
| `out/chroma-1.3.0.ipa` | 174,006,779 | `23b7fa30cbe5bcec8f48e358db4e099f0604d0d04309cf384bb4cb1bbea2ed29` | Unchanged |
| `outputs/Spotium-v4-test.ipa` | 155,270,196 | `9a613853649ecd685626bb0ed3ac96bc3f08102559c6a95d4e4f8878fe863c00` | Unchanged; not a v4 successor |
| `~/Desktop/PwEevee UI's/chroma-1.3.0-pweevee.ipa` | 169,101,738 | `8c69b6bb57ccbe8acfd1e1ed12c539309500c2bb0d50e9c2c37d84757f4be396` | Unchanged |

Mtimes remained `Dec 19 17:16` for `out/chroma-1.3.0.ipa` and `Dec 20 23:24` for `outputs/Spotium-v4-test.ipa`. The inventory JSON was regenerated (`outputs/chroma-1.3.0-component-inventory.json`, 278 components, no duplicated `summary.components`); reference IPAs/kit were only read.

## 4. What the reconstruction harness verifies

`harness/reconstruction/test.sh` runs `harness/reconstruction/gate_test.py` using tiny synthetic Mach-O fixtures built with `clang`/`codesign` in temporary directories (no real IPA needed). Result after the post-audit gate hardening: **44 checks, 0 failures**.

Covered positive path:

- A synthetic candidate with all 23 canonical preserved/replaced Chroma features, all 14 canonical PwEevee additions, preserved Chroma components, a verified replacement, a justified non-core intentional removal, and all required extensions passes.
- The 23-feature and 14-addition acceptance lists are canonical constants inside `scripts/verify-reconstruction.py`; deleting entries from the mutable status JSON fails the gate. Required Chroma features and all expected PwEevee additions cannot be intentionally removed; optional non-canonical entries require a substantive justification (at least 10 non-whitespace characters).
- Gate distinguishes `preserved`, `replaced_verified`, `intentionally_removed` (substantive justification required, non-core only), and missing/unverified.
- Replacement records require original path/hash, reason, replacement path/hash, compatibility evidence, and tests.
- Extension registration checks bundle ID, executable presence/name, and extension point for all five stock extensions plus both Chroma extensions (`SpotifyGlassLinks.appex`, `SpotifyGlassLiveActivity.appex`); main `SGPrimaryIconLook` must equal `DiscoChroma`; load commands, entitlements, Chroma/PwEevee feature markers, host/Live Activity App Intents actions, and stock-removal preservation are enforced.
- Candidate scope is checked: unreviewed extra Framework files/dylibs (outside the three stock frameworks, four Chroma dylibs, and declared replacements) and unreviewed extra appex directories fail the gate.

Actual negative fixtures exercised by `gate_test.py` (all returned exit 6 and the expected failure text): missing helper dylib, missing expected Chroma resource, misregistered Links extension point, missing Links extension Info.plist, wrong/missing `SGPrimaryIconLook`, wrong Spotify version, missing entitlements, missing main-binary load command, unverified Chroma feature, missing feature marker, omitted PwEevee addition via status change and via dropped entry, empty required feature/addition status lists, dropped required Chroma feature, intentional removal of protected Chroma feature (`chroma-plus-account-cloud`), token justification for optional feature removal, incomplete replacement record, replacement hash mismatch, modified Chroma component without replacement record, removal without justification, removal of protected core helper, restored stock-removed Watch file, wrong stock extension bundle ID (`LocalFilesShareExtension.appex`), unreviewed extra `Frameworks/ExtraUnreviewed.dylib`, and missing `SGRecognizeSongIntent` App Intent action.

Readiness gate behavior:

- No candidate: exit **5**, reports missing/wrong kit, icon integrity, source markers, feature/addition statuses, compiled-only inputs, PwEevee 9.2.8 incompatibility, licensing, and signing blockers.
- Invalid candidate: exit **6** with detailed failures (all negative fixtures above); unreadable/invalid inputs or schema errors return exit **2**.
- Valid candidate: exit 0 only when every canonical feature, addition, and component is preserved or replaced with evidence, or a non-core component/optional feature is intentionally removed with substantive justification.

## 5. Component and feature accounting

- Kit manifest: 54 files, 126,811,399 bytes (41 icon blobs, 1 icon package, 2 host App Intents metadata, 2 Live Activity metadata, 1 Live Activity executable, 1 Live Activity plist template, 1 Live Activity signature resource, 3 helper dylibs, 1 `kit.json`, 1 main dylib). 52 required in a final IPA; 2 not required (`kit.json`, stale `CodeResources`). **11/11 non-icon integrity entries match; 0/42 icon declarations match.**
- C13 vs clean 9.2.8: **225 added** (4 dylibs, 15 extension files, 164 alternate-icon frames, 42 previews), **5 changed stock files**, **48 removed stock files** (46 Watch + 2 META-INF), 1,033 total files.
- Kit vs C13: 5 matching members (3 helpers + 2 version.json contents); 9 matching C12 members.
- Chroma features tracked: **23**, all `unverified`.
- PwEevee additions tracked: **14**, all `unverified`.
- Replacement/removal manifest: 0 replacements, 0 removals performed; 7 planned changes clearly marked `performed: false` with missing replacement hashes/evidence/tests.

## 6. Not performed / unverified

- No Chroma 1.3.0 baseline build, no Spotium source merge, no `cyan` injection, no signing, no IPA packaging.
- No IPA structure comparison, binary diff, dependency/entitlement check on a candidate, extension validation on a candidate, or resource comparison on a candidate (no candidate exists; only synthetic gate fixtures were tested).
- No device or simulator install, launch, UI, audio, DSP, lyrics, network/tunnel, Plus/account, extension, notification, or Live Activity runtime testing. Signing credentials/profile are absent or expired. **No feature is claimed to work.**
- No Chroma endpoint/server was contacted; no model or icon decoder was available or fabricated.
- Existing pre-existing worktree modifications (292 entries in `git status --short` after this pass) were not reset, cleaned, committed, or pushed. Task files were added only under `scripts/`, `harness/reconstruction/`, and `outputs/`; `scripts/branding-audit.py` received the narrow allow-rules described above.

## 7. Deliverables index

| Deliverable | Path | State |
|---|---|---|
| Complete kit manifest | `outputs/chroma-kit-manifest.csv`, `.json` | Complete (54 files) |
| Chroma 1.3.0 component preservation report | `outputs/chroma-1.3.0-component-preservation-report.md` (+ `outputs/chroma-1.3.0-component-inventory.json`) | Complete; verdict blocked |
| Chroma/PwEevee compatibility matrix | `outputs/chroma-pweevee-compatibility-matrix.md` | Complete (static) |
| File-level replacement/modification manifest | `outputs/replacement-modification-manifest.json` | Complete; zero replacements/removals performed |
| Licensing and redistribution review | `outputs/licensing-redistribution-review.md` | Complete; not cleared for redistribution |
| Automated completeness harness | `scripts/verify-reconstruction.py`, `harness/reconstruction/test.sh`, `harness/reconstruction/gate_test.py`, `outputs/reconstruction-status.json` | Implemented; 44/44 fixture checks pass; readiness gate exits 5 |
| Reconstructed Spotium IPA | — | **Not produced** (mandatory gates not passed) |
| Build and test report | `outputs/chroma-reconstruction-build-test-report.md` (this file) | Complete |
