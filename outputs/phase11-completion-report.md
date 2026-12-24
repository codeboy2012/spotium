# Spotium v4 — Phase 11 completion report: foundation blocker and GPL-3.0 alignment

Date: 22 December 2026. Working tree only. No commit, push, tag, release, publish, signing, install
or device operation was performed. Paths are relative to the repository root unless stated
otherwise. Host commands ran on macOS (Darwin 25.6.0, x86_64).

## 1. Executive summary

- **Root licence aligned.** The owner-approved root `LICENSE` is now the verified upstream PwEevee
  GNU GPL-3.0 text (674 lines, 35,149 bytes, SHA-256
  `3972dc9744f6499f0f9b2dbf76696f2ae7ad8af9b23dde66d6af86c9dfb36986`). It is byte-identical to
  `vendor/vitrine-pixie/LICENSE`. Maintained docs, the in-app licence label and the licensing
  review now agree; third-party licences, file headers and historical records are preserved.
- **Foundation blocker reproduced and traced.** Clean Spotify 9.2.4 is refused by the v4 gate by
  policy with exit 3: it has no Chroma foundation. Profile selection and the environment pass
  (preflight exit 0, 23 PASS). No authorized buildable Chroma 9.2.4 foundation exists in the
  workspace: Chroma 1.2.0 (9.2.4) and 1.3.0 (9.2.8) are compiled-only (exit 5), and the
  source-carrying 1.2.0 kit has 63 entries and 0 source files. The minimum prerequisite is an
  authorized Chroma 9.2.4 source/source-carrying foundation, or an explicit owner change to the v4
  gate contract (not made here).
- **Five verifier failures resolved by disposition.** `entitlements.main` was a genuine stale
  verifier rule (it required the 9.2.8 `localfiles` App Group, which clean 9.2.4 and Chroma 1.2.0
  do not have). It is fixed narrowly to require the two 9.2.4 groups and has regression coverage.
  The preserved test IPA now gives 25 PASS / 4 FAIL (exit 1); the remaining four failures
  (`plist.overlay` and the three Pixie checks) are expected from the pre-Pixie/old-overlay
  preserved artifact. No gate or Pixie rule was weakened. The test IPA was not modified.
- **Canonical IPA readiness: blocked.** No canonical IPA was built. Signing, installation and
  device verification were not performed and no device claim is made. New feature work should wait
  for the authorized foundation and signing path.

## 2. Baseline Git and workspace state

Recorded before any Phase 11 edits:

- Branch: `main`. HEAD: `031be5df5f3bf26ee40dfbaf43b6d5c4eaed1716`.
- Staged changes: 0. Remotes (unchanged): `pweevee` (`https://github.com/codeboy2012/PwEevee.git`),
  `spotium` (`https://github.com/codeboy2012/Spotium.git`), `upstream`
  (`https://github.com/skopevoj/spoti.pw.git`).
- `git status --porcelain=v1`: 372 entries = 154 ` D`, 105 ` M`, 113 `??` (collapsed untracked
  directories); 6,835 paths with `-uall` (105 modified, 154 deleted, 6,576 untracked).
- Preserved reference hashes before edits:
  - `outputs/Spotium-v4-test.ipa` — 155,270,196 bytes, SHA-256
    `9a613853649ecd685626bb0ed3ac96bc3f08102559c6a95d4e4f8878fe863c00`.
  - `~/Downloads/SpotifyIPAs/com.spotify.client_v9.2.4_und3fined.ipa` — 165,540,314 bytes,
    SHA-256 `0cbca7e6761c71cb98ce87fd0d0f427d043a2c462842f7c581358ed587cf9793`.
  - `version.txt` — SHA-256 `bb8408e7188bc6e00f87159c1898e6bfee03926fb2c65b5af3f372a7abfbc7fb`.
  - Tweak package `tweak/packages/com.spotipw_3.6.2_iphoneos-arm.deb` — SHA-256
    `73ec95436a7ed17ea702a32e05403077463fb8b9259838c7660f2fcd8b2066f0`; packaged
    `spotifyglass.dylib` — SHA-256
    `77a0dd0e0b331ad8e44b6c53b3e833154f1ec1324455f880cb202b92cacc66b5`.
  - Root `LICENSE` before alignment — SHA-256
    `29885bbe8c73cf6a8775f292f6021e74b6661741e0474e514cd3789c0fc92bf3` (PolyForm Strict 1.0.0).
- Evidence and records read: `outputs/phase10-completion-report.md`,
  `outputs/phase10-runtime-readiness.md`, `outputs/phase10-pipeline-verification.md`,
  `outputs/test-results.md`, `docs/research/verification-status.md`,
  `docs/research/feature-matrix.md`, `docs/architecture/packaging-and-installation.md`,
  `docs/architecture/pixie.md`, `docs/development/building.md`, `docs/development/testing.md`,
  `scripts/pipeline.sh`, `scripts/verify-foundation.py`, `scripts/verify-ipa.py`,
  `scripts/preflight.py`, `scripts/verify-preflight.py`, `scripts/sg_verify_common.py`,
  `harness/phase10/test_phase10.py`, `harness/pixie/test_pixie.py`,
  `vendor/vitrine-pixie/NativeDownloads/targets/patterns-9.2.4.json` and
  `/tmp/spotium-plan.json`.
- Repository-alignment records: there is no standalone file called a repository-alignment audit.
  The alignment records inspected were `outputs/phase8-repository-audit.md`,
  `outputs/git-upstream-transition.md`, `outputs/licensing-redistribution-review.md` and
  `outputs/phase6-licensing-decision.md`. The existing classifications (tracked Spotium source and
  docs, preserved compiled Chroma references, extracted read-only IPA forensics, third-party
  components and historical records) were carried forward.
- All existing changes were treated as intentional. History, remotes, ignored artifacts, extracted
  Payload trees and local reference IPAs were preserved.

## 3. Approved root licence alignment and evidence

### 3.1 Upstream verification

- Upstream: `https://github.com/codeboy2012/PwEevee.git`, `HEAD`
  `1c58f499b4e4566588814f6627eceb1c4fc06c34`; `LICENSE` fetched from
  `https://raw.githubusercontent.com/codeboy2012/PwEevee/HEAD/LICENSE`.
- Identity: **GNU GENERAL PUBLIC LICENSE, Version 3, 29 June 2007** — the unmodified GNU GPL-3.0
  text. 674 lines, 35,149 bytes, SHA-256
  `3972dc9744f6499f0f9b2dbf76696f2ae7ad8af9b23dde66d6af86c9dfb36986`.
- Byte-identical copies: local `refs/remotes/pweevee/main:LICENSE` (tip
  `84116d8009efad31614cca56208215539abf582c`), `vendor/vitrine-pixie/LICENSE`, and
  `~/Documents/PwEevee-main/LICENSE`. No extra copyright or modification notice was prepended to
  the verbatim licence text; attribution remains in `README.md`, source headers and third-party
  notices.

### 3.2 Changes and scope

- `LICENSE`: replaced the PolyForm Strict 1.0.0 text with the verified GPL-3.0 text. This is the
  only licence-text change.
- `tweak/Sources/App/About/Licenses.m`: the in-app "Spotium" row now says
  `GNU General Public License v3.0` instead of `PolyForm Strict License 1.0.0`.
- `vendor/vitrine-pixie/SPOTIUM-INTEGRATION.md`: root-licence bullet updated to the Phase 11
  GPL-3.0 alignment. The Pixie GPL-3.0 provenance statement is unchanged.
- Maintained docs updated so the root project is consistently GPL-3.0 while remaining provenance
  questions stay visible: `README.md`, `COMMERCIAL-USE.md`, `CHANGELOG.md`, `docs/README.md`,
  `docs/research/third-party-components.md`, `docs/research/vitrine-integration.md`,
  `docs/research/verification-status.md`, `docs/architecture/pixie.md`,
  `docs/architecture/packaging-and-installation.md`, `docs/development/building.md`,
  `docs/development/release-process.md`, `docs/development/repository-structure.md`,
  `docs/development/adding-a-feature.md`, `docs/development/testing.md`,
  `docs/user/known-issues.md`, `docs/user/pixie-download-manager.md` and
  `docs/user/getting-started.md`.
- `outputs/licensing-redistribution-review.md` §7 records the change, rationale, scope, evidence
  and remaining provenance questions. `outputs/phase6-licensing-decision.md`,
  `LOCKED-FEATURE-IMPORT-PLAN.md` and `SPOTIUM-IMPLEMENTATION-RECORD.md` received Phase 11 notes
  identifying their PolyForm statements as historical.
- **Not changed:** `vendor/vitrine-pixie/LICENSE` and every other third-party licence file;
  individual source-file copyright/licence headers and attribution comments; compiled Chroma
  reference artifacts; preserved test IPA; Git history, remotes and branches.
- **Historical records retained as written:** `outputs/phase5-completion-report.md`,
  `outputs/phase8-repository-audit.md`, `outputs/phase9-build-pipeline-audit.md`,
  `outputs/phase10-completion-report.md`, `docs/research/phase5-progress-log.md`,
  `docs/research/phase6-progress-log.md`,
  `docs/research/pixie/pixie-implementation-and-provenance.md`,
  `docs/research/pixie/ipa-and-artifact-inventory.md`,
  `docs/research/pixie/pixie-integration-architecture.md`,
  `docs/research/vitrine/vitrine-porting-status.md` and
  `docs/research/vitrine/vitrine-source-audit.md` (plus the bodies of the three noted records
  above). Their earlier licence statements describe the state when they were written.

### 3.3 Remaining unresolved provenance questions

1. Which tracked files are still Chroma-derived outside the owner's rights, if any. The earlier
   history's root licence was PolyForm Strict and the compiled Chroma artifacts are under that
   lineage.
2. The exact Pixie 1.5 source delta relative to the v1.4 snapshot in
   `vendor/vitrine-pixie/SOURCE.md` (`patches/vitrine-pixie.patch` and `source-manifest.json` are
   absent).
3. The optional AutoFLEX inspector (`vendor/com.hopeless.autoflex_0.0.1_iphoneos-arm.deb`) has no
   licence file.
4. No complete corresponding-source/notice bundle exists yet; legal review is needed before
   distribution.

**Result:** root `LICENSE` and maintained licensing documentation agree on GPL-3.0. The root/engine
licence conflict recorded in Phase 6 is resolved at the licence level. Distribution is still not
authorized until the provenance questions, source/notice bundle and an accepted buildable
foundation are addressed.

## 4. Foundation blocker reproduction

Reference artifact: `~/Downloads/SpotifyIPAs/com.spotify.client_v9.2.4_und3fined.ipa` (SHA-256
`0cbca7e6761c71cb98ce87fd0d0f427d043a2c462842f7c581358ed587cf9793`). It was opened read-only and
not modified.

### 4.1 Exact command and result

```
python3 scripts/verify-foundation.py "$HOME/Downloads/SpotifyIPAs/com.spotify.client_v9.2.4_und3fined.ipa" --mode v4 --json
```

Exit status: **3**.

Complete structured stdout:

```json
{
  "alternate_icon_count": 0,
  "app_icon_markers": 0,
  "appex": [
    "IntentsExtension.appex",
    "NotificationContentExtension.appex",
    "NotificationServiceExtension.appex",
    "WidgetExtension.appex"
  ],
  "bundle_id": "com.spotify.client",
  "dylibs": {},
  "integration": "not-a-chroma-foundation",
  "kind": "clean-spotify",
  "path": "/Users/codeboy2012/Downloads/SpotifyIPAs/com.spotify.client_v9.2.4_und3fined.ipa",
  "primary_icon": "AppIcon",
  "primary_icon_look": null,
  "spotify_build": "920402656",
  "spotify_version": "9.2.4",
  "verified": false
}
```

Complete stderr:

```
Foundation check FAILED: /Users/codeboy2012/Downloads/SpotifyIPAs/com.spotify.client_v9.2.4_und3fined.ipa is clean Spotify 9.2.4 (920402656) with no Chroma foundation.
Spotium v4 requires a verified Chroma foundation; a stock Spotify IPA with the current Spotium tweak is not acceptable.
The base itself is clean and readable; the v4 gate refuses it by policy. To pass, supply an authorized, buildable Chroma foundation for Spotify 9.2.4 (source or a source-carrying kit), not a compiled-only IPA or kit.
No IPA was built. See outputs/chroma-foundation-audit.md and outputs/phase9-build-pipeline-audit.md.
```

### 4.2 Failed validation predicates, expected vs observed

| Predicate / source | Expected for a v4 foundation | Observed on clean 9.2.4 | Outcome |
|---|---|---|---|
| `verify-foundation.py` `CHROMA_SPECS` L62 + `matches_chroma()` L209–225 | Verified Chroma 1.2.0 foundation: `spotifyglass.dylib` SHA-256 `73dfc87e3660b0194096456c0666ded34db9271ff6cd07b37756e117b1974d9c`; AutoMix helper hashes `b49bcab6…` / `46fc3b59…`; AppGroups hash `b6ae7437…`; `SGPrimaryIcon`; `DiscoChroma`; 41 alternate icons; stock 4 extensions plus LiveActivity | `dylibs: {}` (no `spotifyglass.dylib` or helpers); primary icon `AppIcon`, look `null`; 0 markers; 0 alternate icons; 4 stock extensions | FAIL |
| Extension set check (`matches_chroma()` L209–225) | Chroma 1.2.0 extension set | Clean stock set only | FAIL |
| Clean classification L246–249 | Kind `clean-spotify`, integration `not-a-chroma-foundation` | Matches exactly | Classified clean |
| v4 policy refusal L267–283 and exit map L363–367 | Exit 3 with "authorized, buildable Chroma foundation for Spotify 9.2.4" | Matches exactly | BLOCKED (exit 3) |
| `scripts/pipeline.sh <clean> --no-flex --check` | Fail closed before build | Exit 3: `foundation: BLOCKED (status 3)`, `preflight: OVERALL: PASS (exit 0)`, combined `preflight: BLOCKED (status 3)`, no IPA written | BLOCKED as designed |
| Profile selection (`select_target.py`; `patterns-9.2.4.json`) | A target profile for 9.2.4 | Manifest has reference UUID `d7a6a3ae1b3a3f7c9f9029d39340d28e`, version `9.2.4`, build `920402656`, 10 signatures, `diagnostic_only: true`; preflight discovers profile `discovered-spotify-9.2.4-d7a6a3ae1b3a3f7c9f9029d39340d28e` | PASS (not a blocker) |
| Environment/toolchain (`verify-preflight.py`) | Ready host/SDK/tools/libraries | Exit 0, **23 PASS**; SDK iPhoneOS 26.2; clang probe PASS; audio static library 5 arm64 members; tunnel static library 562 arm64 members | PASS (not a blocker) |

### 4.3 Other foundation candidates checked

- `out/chroma-1.2.0.ipa`: verified Chroma 1.2.0 on Spotify 9.2.4 (920402656),
  `spotifyglass.dylib` 15,251,296 bytes, SHA-256
  `73dfc87e3660b0194096456c0666ded34db9271ff6cd07b37756e117b1974d9c`. `--mode v4` exits **5**:
  compiled-only, no source tree or Chroma 1.3 kit available; injecting Spotium would collide with
  Chroma's compiled dylib.
- `out/spoti.pw-1.2.0-kit.zip`: 118,084,424 bytes, SHA-256
  `b40cc2d6f1c08e2e8e74e65c714f29960c9fe5630f890c47ba4cb477d28932fe`; 63 files, **0 source
  files** (no `.m/.mm/.h/.x/.swift/.c/.c/.cpp/.py` sources); compiled-only.
- `out/chroma-1.3.0.ipa`: Chroma 1.3.0 on Spotify **9.2.8** (920802985), `spotifyglass.dylib`
  19,059,088 bytes, SHA-256
  `597068a7cbf3268eb876d011884947c972cd0c61cc4b425631f10c54e6d63198`. `--mode v4` exits **5**:
  compiled-only and the wrong supported version.
- `outputs/Spotium-v4-test.ipa`: `--mode v4` exits **4** — an already-built Spotium output
  (`spotifyglass.dylib` SHA-256 `9bebbd46cd37e911893f3bb956c2cb00f55325ae7f9d19b5530fcd58230ae0a2`),
  not a Chroma foundation.
- PwEevee source (upstream/local): separate architecture and licence lineage (GPL-3.0), not a
  Chroma foundation. It was not transplanted, substituted or rebuilt as a foundation.

## 5. Failure-by-failure classification

| Finding | Classification | Evidence / conclusion |
|---|---|---|
| Clean Spotify 9.2.4 refused at the v4 gate | **Invalid or unsuitable reference artifact** (for the v4 foundation role) | Clean base is valid as a 9.2.4 base but has no Chroma foundation; gate correctly refuses it. The code supports no Chroma-specific extension set and no Chroma dylib/helpers/icons. Not a validator, profile or environment defect. |
| Chroma 1.2.0 (9.2.4) blocked at exit 5 | **Missing authorized source or build inputs** | Correct version but compiled-only; kit has 63 entries and 0 source files. No authorized source tree or source-carrying kit exists in the workspace. No foundation reconstruction is possible from the available inputs. |
| Chroma 1.3.0 (9.2.8) blocked at exit 5 | **Invalid or unsuitable reference artifact** + **missing authorized source or build inputs** | Wrong supported Spotify version (9.2.8) and compiled-only. Substituting another version is forbidden. |
| Preserved test IPA rejected as a foundation (exit 4) | **Invalid or unsuitable reference artifact** | Already-built Spotium output, not a Chroma foundation. |
| Profile selection | **Not a blocker** (no defect found) | `patterns-9.2.4.json` is diagnostic-only but `select_target.py` discovers the 9.2.4 profile; preflight passes. No checked-in full `spotify-9.2.4.json` is required for this path. |
| Environment / toolchain / build prerequisites | **Not a blocker** (no defect found) | `verify-preflight.py` exits 0 with 23 PASS; iPhoneOS 26.2 SDK, clang probe, audio and tunnel libraries present. |
| Chroma 1.3 UI source markers (`SGHubPageController`, `SGSingController`, `SGRecap`, `SGRShaderStore`) | **Missing authorized source or build inputs** (not an implementation defect in this phase) | 0 matches under `tweak/Sources`; no Chroma source tree exists. Phase 5–10 independently implemented features remain the source path. |
| Whether an owner would authorize a different v4 base contract or supply a source-carrying foundation | **Unresolved, insufficient evidence** | Requires an owner decision/input; this phase neither changed the gate nor fabricated provenance. |

**Root cause of the canonical build blocker:** a clean Spotify 9.2.4 base is explicitly not an
acceptable v4 foundation, and no authorized, buildable Chroma 9.2.4 source/source-carrying
foundation is present. This is a missing prerequisite, not an implementation defect in the current
pipeline or validator.

## 6. Legitimate build-path investigation

No reproducible, authorized, buildable Spotify 9.2.4 Chroma foundation exists among the available
workspace artifacts:

- The clean 9.2.4 reference has no Chroma content.
- Chroma 1.2.0 exists only as a compiled IPA and a 63-entry compiled kit with 0 source files.
- Chroma 1.3.0 is both compiled-only and for Spotify 9.2.8.
- The test IPA is an already-built Spotium output, not an input foundation.
- PwEevee is open source under GPL-3.0 but is a separate architecture; treating it as Chroma would
  silently substitute components/provenance and is out of scope.

**Minimum legitimate prerequisite:** an owner-authorized, reproducible buildable Chroma 9.2.4
foundation — source or a source-carrying kit with provenance, source files, build instructions and
the matching Chroma 1.2.0 foundation outputs required by the existing gate. Alternatively, the
owner could explicitly revise the v4 gate contract/supported base in a separate approved decision;
this phase did not do that.

**Independent validation still possible without the foundation:** preflight/profile selection,
tweak host/static compiles and tests, clean-base inspection and entitlement checks, unified
verifier fixtures/regressions, foundation fail-closed checks, Pixie host/static tests, and licence
consistency checks. These are not a canonical IPA build and are not device verification.

## 7. Five verifier failure investigations and dispositions

Baseline from Phase 10: 24 PASS / 5 FAIL on the preserved `outputs/Spotium-v4-test.ipa`. The IPA
was opened read-only and its SHA-256 stayed
`9a613853649ecd685626bb0ed3ac96bc3f08102559c6a95d4e4f8878fe863c00`.

| Check | Observed | Independent evidence | Disposition |
|---|---|---|---|
| `plist.overlay` | `FAIL — MusicHapticsSupported missing`; all 7 other overlay keys match | `plist/liquid-glass.plist` mtime 21 Dec 18:09:02 is later than the preserved test IPA (20 Dec 23:24:36); `EnvironmentWarning.m` checks `MusicHapticsSupported` and `docs/user/known-issues.md` recorded this stale-artifact mismatch | **Expected failure from an older preserved test artifact.** Verifier unchanged. A rebuild with current overlay is required after the foundation prerequisite is met. |
| `entitlements.main` | Phase 10 `FAIL — missing group.com.spotify.client.localfiles`; now **PASS** | Clean 9.2.4 and Chroma 1.2.0 main entitlements carry only `group.com.spotify.client.notification` + `group.com.spotify.client.widget`; `localfiles` and `LocalFilesShareExtension.appex` appear only in Chroma 1.3.0 / Spotify 9.2.8 | **Genuine verifier defect (stale 9.2.8 assumption).** Narrow fix in `scripts/verify-ipa.py`: `APP_GROUPS_REQUIRED` now requires only notification + widget. Missing widget still fails; regression covered in Phase 10 and Phase 11 tests. |
| `pixie.engine` | `FAIL — missing Payload/Spotify.app/Frameworks/SpotifyAudioProbe.dylib (Pixie is required in normal builds)` | Test IPA `Frameworks` contains only `SpotifyGlassAppGroups.dylib` and `spotifyglass.dylib`; no probe | **Expected failure from a pre-Pixie 1.5 artifact.** Pixie remains mandatory; verifier unchanged. |
| `pixie.injection` | `FAIL — main executable lacks LC_LOAD_DYLIB @rpath/SpotifyAudioProbe.dylib on arm64` | Test IPA main loads only `@rpath/spotifyglass.dylib` and `@rpath/SpotifyGlassAppGroups.dylib` | **Expected failure from a pre-Pixie 1.5 artifact.** Verifier unchanged. |
| `pixie.notices` | `FAIL — missing M4A-NOTICES.md, GPL-3.0.txt` | No `PixieExportLicenses/` in the preserved test IPA | **Expected failure from a pre-Pixie 1.5 artifact.** Verifier unchanged. |

Post-fix evidence on the preserved test IPA:

- `python3 scripts/verify-ipa.py outputs/Spotium-v4-test.ipa --json` → exit 1, overall FAIL,
  **25 PASS / 4 FAIL**: `plist.overlay`, `pixie.engine`, `pixie.injection`, `pixie.notices`.
- `--no-pixie --json` → exit 1, **25 PASS / 1 FAIL / 3 NOT_APPLICABLE** (`plist.overlay` fails; the
  three Pixie checks are N/A). `--no-pixie` is diagnostic only, not a production solution.
- Clean 9.2.4 `verify-ipa.py` → exit 1 with 16 PASS / 13 FAIL: the clean base lacks Spotium
  tweak/extensions/Pixie, while version, architectures and the corrected `entitlements.main` rule
  pass. This independently confirms the two-group entitlement rule.

## 8. Implementation changes

| Path | Change | Reason |
|---|---|---|
| `LICENSE` | Replaced PolyForm Strict with verified upstream PwEevee GPL-3.0 text | Owner-approved alignment; SHA-256 `3972dc97…` |
| `scripts/verify-ipa.py` | `APP_GROUPS_REQUIRED` narrowed to `group.com.spotify.client.notification` and `group.com.spotify.client.widget` with explanatory comment | Correct stale 9.2.8 entitlement assumption using independent 9.2.4/9.2.8 evidence |
| `harness/phase10/test_phase10.py` | Preserved-IPA expectation now 25 PASS / 4 FAIL with `entitlements.main` PASS; missing-widget test checks `widget`; added 9.2.4 two-group regression (26 tests total) | Lock in corrected validator behavior without weakening required groups |
| `harness/phase11/test_phase11.py`, `harness/phase11/test.sh` | New 6-test suite: root GPL-3.0 hash/equality/no PolyForm; maintained docs and app-page agreement; third-party notices preserved; 9.2.4 pattern manifest; clean 9.2.4 identification and v4 exit 3; 9.2.4 two-group `entitlements.main` pass and missing-widget fail | License consistency and Phase 11 regression coverage |
| `tweak/Sources/App/About/Licenses.m` | In-app Spotium licence label `GNU General Public License v3.0` | Root licence UI consistency; clang `-fsyntax-only` passes |
| `harness/pixie/test_pixie.py` | Integration-doc assertion updated to Phase 11 GPL-3.0 alignment | Keep Pixie source-test expectation consistent with docs; engine unchanged |
| `scripts/branding-audit.py` | Narrow allow rule for `Chroma` references in `harness/phase10/` and `harness/phase11/` tests | Test fixtures need the preserved foundation-gate names; does not allow product branding |
| `vendor/vitrine-pixie/SPOTIUM-INTEGRATION.md` | Root-licence bullet updated | Keep integration provenance doc current |
| Maintained docs (README, CHANGELOG, COMMERCIAL-USE, `docs/**` listed in §3.2) | Root GPL-3.0 statements, Phase 11 status/report links, updated test counts and foundation facts | Documentation must agree with the root licence and verified state |
| `outputs/licensing-redistribution-review.md` | Added §7 addendum (change, rationale, scope, evidence, remaining provenance) | Licensing report requirement |
| `outputs/phase6-licensing-decision.md`, `LOCKED-FEATURE-IMPORT-PLAN.md`, `SPOTIUM-IMPLEMENTATION-RECORD.md` | Phase 11 notes marking earlier PolyForm statements as historical | Preserve history while avoiding current-state ambiguity |
| `docs/research/verification-status.md` | Phase 11 current results and links; licence status | Current verification page |
| `outputs/test-results.md` | Appended §18 Phase 11 results | Phase 11 test record |
| `outputs/phase11-completion-report.md` | This report | Phase 11 report requirement |

**Not changed:** `scripts/verify-foundation.py`, `scripts/pipeline.sh`, `scripts/verify-preflight.py`,
`scripts/preflight.py`, `scripts/sg_verify_common.py`, `scripts/verify-pixie.py`, supported Spotify
version 9.2.4, Pixie mandatory integration, preserved IPAs, other third-party licence files, file
headers, Git history/remotes/tags, feature-matrix generator/statuses. `tweak` package/dylib ignored
artifacts were not rebuilt; the preserved test IPA/dylib therefore still shows the old in-app label
until a canonical rebuild. No feature matrix status changed because no new implementation evidence
exists.

## 9. Tests executed and results

Final commands run in this phase:

| Check | Exact command | Exit | Result |
|---|---|---:|---|
| Phase 10 suite | `sh harness/phase10/test.sh` | 0 | 26 tests OK |
| Phase 11 suite | `sh harness/phase11/test.sh` | 0 | 6 tests OK |
| Phase 9 suite | `sh harness/phase9/test.sh` | 0 | 12 checks OK |
| Phase 8 suite | `sh harness/phase8/test.sh` | 0 | Passed: docs validation, matrix freshness, branding, intake self-test, evidence validation, stats (25), edge cases (293 ok lines), migration (13), static and clean-9.2.4 reference checks |
| Foundation checks | `sh harness/foundation/test.sh` | 0 | Foundation checks: 0 failures |
| Pixie suite | `sh harness/pixie/test.sh` | 0 | 20 tests OK |
| Vitrine suite | `sh harness/vitrine/test.sh` | 0 | 5 tests OK |
| Phase 7 suite | `sh harness/phase7/test.sh` | 0 | 13 tests OK |
| Compatibility | `sh harness/compat/test.sh` | 0 | 38 host checks, 0 failed; static checks OK; simulator test binary built |
| Regression | `sh harness/regression/test.sh` | 0 | 7372 checks, 0 failures |
| Branding | `sh harness/branding/test.sh` | 0 | Audit self-test 11 cases passed; 0 failures |
| Safari | `sh harness/safari/test.sh` | 0 | 0 failures |
| Docs validation | `python3 scripts/validate-docs.py` | 0 | OK: 40 maintained Markdown files, 40 required files, 85 feature IDs, no broken links or unsupported claims |
| Feature matrix | `python3 scripts/generate-feature-matrix.py --check` | 0 | `feature-matrix.md is up to date (85 IDs)` |
| Layer rules | `sh scripts/check-layers.sh` | 0 | Pass |
| Branding audit | `python3 scripts/branding-audit.py --self-test`; `python3 scripts/branding-audit.py --quiet` | 0; 0 | 11 cases passed; audit pass (0 unexpected findings) |
| Syntax | `python3 -m py_compile scripts/... harness/...`; `bash -n scripts/pipeline.sh` | 0 | Pass |
| Licences.m syntax | `clang -fsyntax-only -fobjc-arc -I tweak/Sources -DSG_VERSION='"3.6.2"' -isysroot <iPhoneOS 26.2 SDK> tweak/Sources/App/About/Licenses.m` | 0 | Pass |
| Preflight | `python3 scripts/verify-preflight.py <clean 9.2.4> --require-pixie --json` | 0 | 23 PASS; profile `discovered-spotify-9.2.4-d7a6a3ae1b3a3f7c9f9029d39340d28e`; SDK 26.2; clang probe PASS; audio 5 members; tunnel 562 members |
| Clean foundation identify | `python3 scripts/verify-foundation.py <clean 9.2.4> --mode identify` | 0 | `clean-spotify`, version 9.2.4 build 920402656, dylibs `{}`, integration `not-a-chroma-foundation` |
| Clean foundation v4 gate | `python3 scripts/verify-foundation.py <clean 9.2.4> --mode v4 --json` | 3 (expected) | Policy refusal; no IPA built |
| Chroma foundation gates | `python3 scripts/verify-foundation.py out/chroma-1.2.0.ipa --mode v4`; same for `out/chroma-1.3.0.ipa` | 5; 5 (expected) | 1.2.0 compiled-only; 1.3.0 compiled-only and Spotify 9.2.8 |
| Test IPA foundation gate | `python3 scripts/verify-foundation.py outputs/Spotium-v4-test.ipa --mode v4` | 4 (expected) | Already-built Spotium output rejected |
| Clean pipeline check | `sh scripts/pipeline.sh <clean 9.2.4> --no-flex --check` | 3 (expected) | `foundation: BLOCKED (status 3)`, preflight `OVERALL: PASS (exit 0)`, combined preflight 3, no IPA written |
| Unified verifier (test IPA) | `python3 scripts/verify-ipa.py outputs/Spotium-v4-test.ipa --json` | 1 (expected) | 25 PASS / 4 FAIL; hash unchanged |
| Unified verifier (`--no-pixie`) | `python3 scripts/verify-ipa.py outputs/Spotium-v4-test.ipa --no-pixie --json` | 1 (expected) | 25 PASS / 1 FAIL / 3 NOT_APPLICABLE |
| Unified verifier (clean 9.2.4) | `python3 scripts/verify-ipa.py <clean 9.2.4> --json` | 1 (expected) | 16 PASS / 13 FAIL; base lacks Spotium/Pixie; entitlements.main PASS |
| Device tests, signing, install, canonical pipeline build | — | — | **Not run:** foundation prerequisite missing; no signing/device authorization; no canonical IPA produced |
| `harness/pixie/test-build.sh`, `harness/icons/test.sh`, simulator harnesses | — | — | Not rerun (unchanged inputs; Phase 10 evidence retained) |

The first `harness/phase8/test.sh` run stopped at documentation validation with 15 broken-link
findings because this report path was already linked from the maintained docs and had not existed
yet. After this report was created, the full Phase 8 suite passed. The first Phase 10 test run also
flagged the old expectation that `entitlements.main` should fail; it was updated to the corrected
9.2.4 rule and the suite then passed 26/26. No test was skipped or weakened to hide a failure.

## 10. Remaining blockers, required inputs and canonical IPA readiness

**Still preventing canonical IPA production:**

1. No authorized, reproducible, buildable Chroma 9.2.4 foundation. Needed: Chroma 1.2.0 source or
   source-carrying kit for Spotify 9.2.4 (with provenance, source files, build inputs and outputs
   accepted by the existing gate), or an explicit owner-approved revision of the v4 gate contract.
2. Once a foundation is available, a canonical rebuild is still required so a new IPA contains the
   current overlay (`MusicHapticsSupported=true`), Pixie 1.5 (`SpotifyAudioProbe.dylib`, load
   command, export notices) and current source (including the GPL-3.0 in-app label). The preserved
   test IPA is an older, incomplete artifact and must not be treated as production.
3. Signing credentials/device access and explicit authorization for signing, installation and
   device verification; none was used or tested.
4. Distribution clearance: resolve the §3.3 provenance questions, complete a corresponding
   source/notice bundle and obtain legal review. Root GPL-3.0 alignment resolves only the
   root/engine licence conflict.

**Canonical IPA readiness: NOT READY.** There is no new canonical IPA, no signed build and no
device evidence. `--no-flex`, `--no-pixie` and diagnostic checks are not production solutions.

**Should new feature work wait?** Yes. The foundation, canonical rebuild, signing and distribution
inputs are unresolved; further feature work cannot be validated end-to-end and would add audit
scope before the packaging path exists.

## 11. Git and workspace preservation status

- Branch remains `main`; HEAD remains `031be5df5f3bf26ee40dfbaf43b6d5c4eaed1716`; remotes unchanged;
  staged changes 0; no commits, tags, resets, cleans, stashes, rebases, squashes, history rewrites,
  remote changes, network-side repository modifications or pushes were performed.
- Preserved artifacts unchanged (SHA-256 verified after all edits):
  - `outputs/Spotium-v4-test.ipa` — `9a613853649ecd685626bb0ed3ac96bc3f08102559c6a95d4e4f8878fe863c00`
  - clean 9.2.4 reference — `0cbca7e6761c71cb98ce87fd0d0f427d043a2c462842f7c581358ed587cf9793`
  - `version.txt` — `bb8408e7188bc6e00f87159c1898e6bfee03926fb2c65b5af3f372a7abfbc7fb`
  - `out/chroma-1.2.0.ipa`, `out/chroma-1.3.0.ipa`, `out/spoti.pw-1.2.0-kit.zip` — read-only,
    unchanged
  - ignored tweak package/dylib — package `73ec9543…`, dylib `77a0dd0e…` (not rebuilt)
  - root `LICENSE` intentionally changed: `29885bbe…` → `3972dc97…`.
- Working-tree status after this report: 374 plain porcelain entries = 154 ` D`, 106 ` M`, 114 `??`
  (baseline 372 = 154 / 105 / 113), and 6,839 paths with `-uall` (baseline 6,835). The four added
  paths are modified `LICENSE`, untracked `harness/phase11/test.sh`,
  `harness/phase11/test_phase11.py` and `outputs/phase11-completion-report.md`. Other tracked files
  were modified in place inside existing entries/groups.
- `/tmp/spotium-plan.json` was refreshed as a local commit plan only (not applied): 26 groups
  (25 commit groups + `X-EXCLUDED`), 6,839 paths covered = 2,023 included + 4,816 excluded. The
  4,816 extracted `outputs/ipa-forensics/*/Payload/` exclusions and all existing coverage are
  preserved; `LICENSE` was added to the contribution-policy group, the two Phase 11 harness files
  to the test group, and this report to the research/reports group.

## 12. Recommended next phase

**Phase 12 — Authorized Chroma 9.2.4 foundation intake and canonical IPA rebuild validation.**
Obtain and record an owner-authorized, buildable Chroma 9.2.4 foundation (source or source-carrying
kit with provenance and build instructions). If that cannot be supplied, record an explicit owner
decision on the v4 gate contract or keep the project at source/host verification. If supplied:
verify preflight, run the canonical `scripts/pipeline.sh` build, verify foundation and unified IPA
outputs (including Pixie 1.5, overlay and entitlements), then separately request signing/install
and execute the existing device checklists with recorded evidence. In parallel, complete the
provenance/source/notice bundle and distribution review. Do not start new feature phases before
this path is resolved.
