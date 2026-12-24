# Phase 23 — Development IPA and Testing Release Report

Date: 24 December 2026. **Status: PARTIAL — build, verification and simulated-update tests
completed; packaging, publishing and remote verification are blocked because
`SPOTIUM_TEST_ARCHIVE_PASSWORD` is not configured.** No encrypted archive was created and no
GitHub release or asset was created or changed.

This report records only checks that actually ran. A successful build and host verification do
not establish Spotify runtime or physical-device compatibility.

## 1. Baseline repository state

Recorded before starting the build task:

- **Branch / commit:** `main` at `3f4492c1d0b260b498b10ecaeec2190495c9f506`, tracking
  `upstream/main` (ahead 14). The working tree had 24 modified files and 2 untracked files from
  the preceding Phase 23 README/docs work. Those changes were preserved; no reset, clean,
  force-push or history rewrite was done.
- **Remotes:**
  - `pweevee` → `https://github.com/codeboy2012/PwEevee.git`
  - `spotium` → `https://github.com/codeboy2012/Spotium.git` (resolves to the active temporary
    testing repository `codeboy2012/spotium`)
  - `upstream` → `https://github.com/skopevoj/spoti.pw.git`
- **Active repository confirmed:** authenticated GitHub API checks returned
  `full_name: codeboy2012/spotium`; no write was made to `pweevee` or `upstream`.
- **Observed remote refs:** `spotium` `main` = `3f4492c1d0b260b498b10ecaeec2190495c9f506`;
  tag `v3.6.2-dev.1-preview` = `8e4419057c7b55a512a3bd43ce0a354a7cbeb06f`. No
  `v4.0.0-dev.1-testing` tag existed (`git ls-remote` returned no ref).
- **Observed GitHub release state:** one release only, `v3.6.2-dev.1-preview`, prerelease=true,
  draft=false, 0 assets, URL
  <https://github.com/codeboy2012/spotium/releases/tag/v3.6.2-dev.1-preview>. It was left
  untouched and is not a Spotium v4 release.
- **Inputs read:** Phase 20 update-channel validation, Phase 21 build/IPA report and
  verification JSON, Phase 22 repository status, versioning docs, `scripts/pipeline.sh`,
  `UpdateParser`, `UpdateChannel`, and the existing harnesses. Historical reports:
  [Phase 20](../phase20-update-channel-validation.md),
  [Phase 21](../phase21-build-and-ipa-report.md),
  [Phase 22](../phase22-repository-transformation/REPOSITORY-STATUS.md).
- **Version metadata:** `version.txt` = `3.6.2` (inherited baseline; no v4 version migration
  was made). `SG_DEV_BUILD=1` was used, matching the pipeline's default preview build number.
- **Clean Spotify input verified:** a clean decrypted Spotify 9.2.4 input
  (`com.spotify.client_v9.2.4_und3fined.ipa`), 165,540,314 bytes, SHA-256
  `0cbca7e6761c71cb98ce87fd0d0f427d043a2c462842f7c581358ed587cf9793`.
  `scripts/verify-foundation.py --mode v4` refuses this clean 9.2.4 reference by policy (exit 3),
  as expected.

## 2. Source and build

- **Source:** working tree at commit `3f4492c1d0b260b498b10ecaeec2190495c9f506` plus the
  preserved uncommitted documentation/tooling changes. No app behavior or update-endpoint source
  was modified for this phase.
- **Command (started in background; build log kept in a temporary local file):**

  ```sh
  env THEOS="<Theos install path>" SG_DEV_BUILD=1 \
    sh scripts/pipeline.sh "<clean-decrypted-9.2.4.ipa>" \
    --development-preview
  ```

- **Result:** completed successfully in about 3 minutes 6 seconds. Preflight `OVERALL: PASS
  (exit 0)`; the pipeline skipped only the blocked v4 source-foundation gate for the unstable
  preview artifact, selected Pixie target
  `discovered-spotify-9.2.4-d7a6a3ae1b3a3f7c9f9029d39340d28e`, built and injected the tweak,
  App Group shim, extensions/icons/Live Activity metadata and Pixie, signed/fakesigned, and ran
  its mandatory IPA verifier (`OVERALL: PASS (exit 0)`).
- **Freshness:** the previous Phase 21 IPA (`fb4de1087d96d46ceb22789845c12ed3925ddae941495315da1d41b19408a0c5`)
  was preserved as `outputs/Spotium-3.6.2-dev.1-unstable.phase21-superseded.ipa` before the
  rebuild. The new output has a different SHA-256 and current build timestamp; no old IPA was
  renamed and presented as the new build.

## 3. IPA metadata

| Field | Value |
|---|---|
| Filename | `outputs/Spotium-3.6.2-dev.1-unstable.ipa` |
| Size | 157,052,035 bytes |
| SHA-256 | `bfd5424163a29333d47d328ba12a7929819238ee12de19698e48e1b5a5b09e45` |
| File modification time | 24 December 2026 16:54:19 local time |
| Source commit | `3f4492c1d0b260b498b10ecaeec2190495c9f506` plus preserved working-tree docs/tooling |
| Spotify target | 9.2.4, build `920402656`, bundle `com.spotify.client`, arm64 |
| Build designation | `Spotium 3.6.2 — Development Preview (unstable)` |
| Preview plist keys | `SpotiumDevelopmentPreview = true`, `SpotiumDevelopmentPreviewBuild = 1` |
| Compatibility claim | Build-time IPA verification only; **not** Spotify runtime or device verified |

Spotify's own plist values remain `CFBundleShortVersionString = 9.2.4` and
`CFBundleVersion = 920402656`. This is an inherited 3.6.2-line unstable preview, not an official
Spotium v4 build.

## 4. Verification results

| Check | Result | Evidence |
|---|---|---|
| Pipeline preflight and mandatory pipeline checks | PASS | Build log; preflight and final verifier both `OVERALL: PASS (exit 0)` |
| `verify-ipa.py --require-pixie` | **29/29 PASS**, exit 0 | [ipa-verification.json](ipa-verification.json) |
| `verify-pixie.py` | PASS, exit 0 | Pixie `SpotifyAudioProbe.dylib` 2,234,512 bytes, arm64, 9 exports; linked to main executable via `LC_LOAD_DYLIB`; target UUID `D7A6A3AE-1B3A-3F7C-9F90-29D39340D28E` |
| Preview plist metadata | PASS | `SpotiumBuildDesignation`, `SpotiumDevelopmentPreview`, `SpotiumDevelopmentPreviewBuild` read from the IPA's `Info.plist` |
| Preview metadata/string scan | PASS | Dylib contains `Spotium development preview (unstable)`, `(unstable development preview)`, unstable warning text, `codeboy2012/spotium` preview endpoint, and testing-build update-disabled strings |
| `verify-source-foundation.py --ipa` | **BLOCKED**, exit 3 (expected) | [source-foundation.json](source-foundation.json): 10 PASS, 1 BLOCKED, 0 FAIL; candidate SHA-256 matches the new IPA |
| `verify-foundation.py <new IPA>` | Exit 4 (expected refusal) | Refuses the modified Spotium IPA as not an untouched Spotify/verified Chroma base; no stable build claimed |
| Phase 20 static checks | **106/106 PASS** | `harness/phase20/test_static.py` |
| Phase 20 production update policy | **53/53 PASS** | Compiled real production parser |
| Phase 20 development-preview policy | **119/119 PASS** | Compiled real preview parser |
| Phase 20 cache/state isolation | PASS | Preview and production `releases`/`checked`/`told` cache keys never collide |
| Phase 20 live update check (pre-publication) | **15/15 PASS** | 1 release (`v3.6.2-dev.1-preview`), 0 assets; preview parser discovers it and rejects `missing_ipa_asset`; production parser sees no stable release |
| Phase 19 regression suite | PASS | Static 98/98; parser 51/51 (twice); per-song 48/48; localization 10/10; reverb 20/20; banner 60/60; live 8/8 |
| Phase 23 simulated update tests | **48/48 PASS** | `harness/phase23/test_update_simulation.py`; see section 7 |
| Production endpoint read-only live query and compiled production parse | PASS | GET `PwEevee` releases (20 entries): compiled production parser exited 0, accepted 9 stable entries, rejected 11 prereleases; source production endpoint unchanged |
| Documentation validator | **PASS** | 212 Markdown files, 72 required files, 85 feature IDs, no broken links/stale layout/unsupported claims |

The source-foundation gate was bypassed only by the documented `--development-preview` path for
this unstable artifact. It was not weakened and still reports **BLOCKED: 32/77 complete, 45
unmet** for official v4 readiness. `chroma_1_2_feature_counts` in
[source-foundation.json](source-foundation.json): `blocked_authorization` 10,
`blocked_missing_source` 10, `implemented_in_vitrine_reusable` 1,
`implemented_incomplete_in_spotium` 19, `missing_reconstructable` 2, `unknown` 3. The committed
copy of [source-foundation.json](source-foundation.json) normalizes its generated `artifact`
root path to `.` so no local machine path is published; verification counts and the candidate
hash are unchanged.

## 5. Encrypted archive and packaging status

**BLOCKED — no archive was created.** `SPOTIUM_TEST_ARCHIVE_PASSWORD` is not set in the
environment. Per the task rules, packaging and publishing stopped at this stage; no password
was invented, hardcoded, printed or written anywhere. No plaintext IPA was published or placed in
a public release directory.

- **Archive filename planned:** `Spotium-v4-Development-Preview-Testing.zip` (not created).
- **Archive metadata:** none (no file exists).
- **Encryption verification of artifact:** not run (blocked).
- **Prepared helper:** `harness/phase23/package_encrypted_archive.py` reads the password only
  from `SPOTIUM_TEST_ARCHIVE_PASSWORD`, enforces the exact archive filename, writes WinZip
  AES-256 (AE-2, method 99, key strength 3) through `pyzipper`, and verifies the temporary
  `.partial` archive (passwordless/wrong-password failure, correct-password extraction, exact
  entry SHA-256 and size) before atomically renaming it to the final ZIP; any failure removes
  the temporary archive and leaves no final file. Missing-env run exited 2 with no archive
  created.
- **Helper self-test only:** on a temporary dummy file with an ephemeral throwaway password
  (deleted immediately; never used for this IPA), the helper produced and verified AES-256
  AE-2 method 99/key strength 3, passwordless failure, wrong-password failure, correct-password
  extraction and SHA-256 match. This proves helper mechanics only, **not** encryption of the real
  IPA.

Required to continue: configure `SPOTIUM_TEST_ARCHIVE_PASSWORD` securely in the environment
(outside source, docs, commands and chat), with `pyzipper` available (for example installed under
a temporary `PYTHONPATH`), then run the packaging helper on the verified IPA above.

## 6. Release publication and remote verification status

**BLOCKED — nothing was published.**

| Field | Status |
|---|---|
| Repository | `codeboy2012/spotium` only (unchanged) |
| Proposed testing tag | `v4.0.0-dev.1-testing` — checked absent; not created |
| Proposed title | `Spotium v4 — Encrypted Development Testing Build` — not created |
| GitHub prerelease | Not created; release count remains 1 (`v3.6.2-dev.1-preview`, 0 assets) |
| Published asset | None; exactly one encrypted ZIP was required, zero assets uploaded |
| Plaintext IPA asset | None uploaded |
| Stable release | None created |
| Remote download verification | Not performed (no published archive) |
| Existing release preservation | `v3.6.2-dev.1-preview` unchanged |

## 7. Simulated update and update statistics tests

A local, clearly labelled synthetic fixture was added at
`harness/phase23/fixtures/simulated-updates.json`, with a probe around the real compiled parser
(`harness/phase23/update_probe.m`) and test driver (`harness/phase23/test_update_simulation.py`).
It was not published, uploaded, or added to GitHub release data.

- Fixture notice: `SIMULATED TEST DATA — NOT A REAL SPOTIUM RELEASE`; every record carries that
  marker and the development-preview marker.
- Cases: valid synthetic `v4.0.0-dev.99-preview`, newer `v4.0.0-dev.100-preview`, older
  `v3.5.0-dev.1-preview`, duplicate `v4.0.0-dev.99-preview`, missing-asset
  `v4.0.0-dev.101-preview`, invalid-digest `v4.0.0-dev.102-preview`, and testing-shaped
  `v4.0.0-dev.103-testing` with a ZIP asset.
- Tests: **48/48 PASS**. Machine-readable results:
  [update-statistics-simulation.json](update-statistics-simulation.json).

| Simulated statistic | Value |
|---|---|
| Release records | 7 |
| Unique tags | 6 |
| Duplicate accepted entries removed | 1 |
| Simulated records | 7 |
| Accepted unique preview-shaped entries | 3 |
| Offered unique simulated updates | 2 (`4.0.0-dev.100`, `4.0.0-dev.99`) |
| Older entry not offered | 1 (`3.5.0-dev.1`) |
| Missing-asset diagnostic | 1 (`missing_ipa_asset`) |
| Invalid-metadata diagnostics | 1 `invalid_asset_digest` + 1 `invalid_version_metadata` |
| Production accepted test entries | 0 |

These counts are **simulated test statistics only** and are not genuine Spotium release or
update counts.

- **Update discovery:** preview parser accepted valid synthetic preview-shaped entries and
  discovered their expected IPA asset names.
- **Version comparison / availability:** newer entries were marked newer/offered; the older
  `3.5.0-dev.1` entry was not offered.
- **Release ordering:** `4.0.0-dev.100` → `4.0.0-dev.99` → `3.5.0-dev.1`.
- **Prerelease identification and UI label:** parsed as development preview; label
  `4.0.0-dev.100 (unstable development preview)`.
- **Asset discovery and metadata:** expected asset name, actual asset name, size 123,456,790,
  `sha256:` digest and temporary-repository download URL were parsed.
- **Duplicate handling:** duplicate accepted entry is reported once in simulated statistics.
- **Missing asset / invalid metadata:** rejected with `missing_ipa_asset`,
  `invalid_asset_digest`, and `invalid_version_metadata` for the `-testing`/ZIP case.
- **Testing-channel classification:** all 7 fixture records identified as
  `simulated_test_update`, none as a genuine testing release.

### Update-channel isolation matrix

| Scenario | Expected | Result |
|---|---|---|
| Testing client checks testing release | Finds genuine testing prerelease | **Not run / pending** — no genuine testing prerelease exists because publishing is blocked; a synthetic `-testing`+ZIP record is rejected by the preview parser, and testing-channel builds disable update checks |
| Testing client checks synthetic fixture | Identifies it as simulated | **PASS** — classifier marks all 7 records simulated; parsed notes retain the synthetic marker |
| Production client checks testing prerelease | Rejects it | **PASS for synthetic equivalent** — production parser rejects the `-testing` prerelease record; live published release check pending |
| Production client checks simulated update | Rejects it | **PASS** — production parser accepted 0 fixture entries |
| Testing client encounters missing IPA | Reports missing asset | **PASS** — `missing_ipa_asset` |
| Testing client encounters invalid metadata | Rejects invalid entry | **PASS** — `invalid_asset_digest` and `invalid_version_metadata` |
| Production endpoint is queried | Existing production behavior unchanged | **PASS** — read-only `PwEevee` query parsed by compiled production parser (9 stable accepted, 11 prereleases rejected); production endpoint string unchanged and Phase 20 production policy 53/53 PASS |

No production parsing or stable-release requirement was weakened.

## 8. Documentation and tooling changes

- [Release process](../../docs/detailed/development/release-process.md): added the
  testing-only encrypted prerelease and synthetic-fixture distinction, archive process, and
  non-goals.
- [Agent release workflow](../../agents/workflows/releases.md): documented the narrow
  owner-authorized testing-archive exception, password handling and update isolation.
- `docs/release-notes.md` and `CHANGELOG.md`: added concise testing-only/synthetic fixture
  distinction without inventing release history or claiming a v4 preview. `README.md` was not
  changed in this pass; it already exceeded its word-budget headroom after the added line, so
  the distinction lives in the linked release-process, release-notes, changelog and agent docs.
- `.gitignore` and `scripts/validate-docs.py`: whitelisted and validated this report directory.
- Phase 23 tooling: `harness/phase23/fixtures/simulated-updates.json`,
  `harness/phase23/update_probe.m`, `harness/phase23/test_update_simulation.py`,
  `harness/phase23/package_encrypted_archive.py`.
- Pre-existing uncommitted Phase 23 README/docs changes were preserved and not overwritten.

Docs validator was rerun after the report and documentation edits. Commit and push status is
recorded in Git history; the packaging/release stage remains incomplete, and no release asset,
archive, tag or GitHub release was committed or published.

## 9. Remaining blockers and unverified items

1. **Packaging/publishing blocker:** `SPOTIUM_TEST_ARCHIVE_PASSWORD` is missing, so AES-256
   packaging, local encryption verification of the real IPA, testing prerelease creation, upload
   and remote download verification are incomplete.
2. **Live testing-release scenarios:** testing client against a real testing prerelease,
   production client against a real published testing prerelease, and remote archive checks
   remain pending until publication.
3. **Source-foundation blocker:** official v4 remains BLOCKED at 32/77 complete, 45 unmet;
   clean 9.2.4 input is refused by `verify-foundation.py --mode v4` (exit 3); no buildable
   authorized Chroma 9.2.4 foundation exists.
4. **Version identity:** `version.txt` remains `3.6.2`; no v4 version migration or official
   preview was made. The new IPA is an inherited 3.6.2-line development preview used for
   testing only.
5. **Runtime/device verification:** no Spotify 9.2.4 runtime test and no physical-device
   installation or verification were performed. Host, static and simulator checks do not
   establish runtime behavior.
6. **Provenance/licensing:** existing provenance questions and distribution restrictions remain
   outside this testing-only archive exception.

To resume: configure `SPOTIUM_TEST_ARCHIVE_PASSWORD` securely in the workspace environment, make
`pyzipper` importable, then package the verified IPA, publish the single encrypted ZIP to a new
clearly marked testing prerelease on `codeboy2012/spotium`, verify the remote download and
update status documents while preserving this report's factual history.
