# Spotium v4 — Phase 10 completion report

Date: 22 December 2026. Working tree only; no commits, tags, releases, pushes, resets, cleans or
stashes were created. Primary target remains **Spotify 9.2.4** (build 920402656); Pixie Download
Manager 1.5 is still required and default-on; 9.2.8 remains unsupported/fail-closed. **No canonical
IPA exists and no device verification occurred.**

## 1. Baseline and end state

- Start/end branch `main`, HEAD `031be5df5f3bf26ee40dfbaf43b6d5c4eaed1716`; remotes `pweevee`,
  `spotium`, `upstream` (unchanged); 0 staged files.
- Git working-tree status (plain porcelain entries): **154 deleted, 105 modified, 113 untracked
  path entries** (6,572 untracked files with `-uall`; tracked diff: 154 deletes, 105 modifies).
  There are no staged renames; rename-aware inventory found 140 deleted tracked paths matching
  untracked `.skills/` paths, with the remaining 14 deletions being removed `.claude`/harness/root
  paths. All untracked and modified work was preserved.
- Preserved references (unchanged): `outputs/Spotium-v4-test.ipa` (155,270,196 bytes, SHA-256
  `9a613853649ecd685626bb0ed3ac96bc3f08102559c6a95d4e4f8878fe863c00`), clean 9.2.4 reference
  `~/Downloads/SpotifyIPAs/com.spotify.client_v9.2.4_und3fined.ipa` (SHA-256
  `0cbca7e6761c71cb98ce87fd0d0f427d043a2c462842f7c581358ed587cf9793`), root `LICENSE`
  (`29885bbe…`), `version.txt` `3.6.2` (`bb8408e7…`).

## 2. What was implemented

| Item | Files | Purpose |
|---|---|---|
| Shared verification helpers | `scripts/sg_verify_common.py` | Status model (`PASS`/`FAIL`/`BLOCKED`/`NOT_APPLICABLE`/`NOT_VERIFIABLE`, exit 0/1/3/4), severity, JSON/text report; thin/fat Mach-O parser including load dylibs, `LC_ID_DYLIB`, embedded entitlements in code-signature superblobs; static `ar` parser including BSD `#1/N` extended names |
| Unified post-build verifier | `scripts/verify-ipa.py` | Archive readability/CRC/uniqueness/paths/structure, host plist identity/version/build/overlay, main arch and load commands, tweak/AppGroups dylibs, stock and Spotium extensions/resources/App Intents metadata, widget load command, embedded entitlements/App Groups, Pixie engine/injection/notices; `--no-pixie` marks Pixie checks `NOT_APPLICABLE`; JSON/report output |
| Pre-build architecture validation | `scripts/verify-preflight.py` | Host/system/tools including required `swiftc`, one concrete iPhoneOS 26+ SDK path (Xcode or newest Theos) used for a real arm64 clang compile-link probe, project inputs, audio/tunnel static-library architectures or build prerequisites, Pixie prerequisites and validated `select_target.py` profile; actionable early diagnostics |
| Pipeline integration | `scripts/pipeline.sh` | Runs preflight in `--check` and build path; runs `verify-ipa.py` before `check-publishable.sh` and atomic publish; preserves foundation gate, diagnostic `--no-pixie`/`PIXIE=0`, staging cleanup and no-partial-output behavior |
| Hook fail-soft guards | `tweak/Sources/Shared/Gestures/Gestures.x`, `Shared/ArtistBlock/ArtistSkip.x`, `Shared/HeadGestures/HeadGestures.x` | Hooks for classes known absent/optional on 9.2.4 sit in Logos `%group` blocks initialised only when `NSClassFromString(...)` finds the class, so Logos does not call the hooking API with a nil class |
| Offline lyrics observer fix | `tweak/Sources/Shared/Pixie/OfflineLyrics.x` | Install observers at load even when no lyrics source is on; guards check `SGLyricsEnabled()` in request/refresh handlers while removal still cleans saved lyrics when sources are off |
| Strict timestamp parsing | `tweak/Sources/Shared/ListeningStats/SGPlayLog.m` | Rejects leading whitespace/sign and a decimal point without fractional digits in export timestamps |
| Phase 10 test suite | `harness/phase10/test_phase10.py`, `harness/phase10/test.sh` | 25 tests with synthetic IPA/Mach-O/ar fixtures, a final-verifier publish-blocking fixture and real reference checks |
| Existing test updates | `harness/phase8/stats_edges_main.m`, `harness/pixie/test_pixie.py` | New timestamp checks; pipeline fixture/wiring assertions for preflight and final verifier |

## 3. What was fixed

- Gestures/ArtistSkip/HeadGestures no longer register hooks for absent classes unguarded; absent
  classes remain inert with `SGRequireClasses` logging. This prevents a nil-class hook registration
  on 9.2.4 for `SPTNowPlayingPlaybackControllerImplementation`, `SPTCollectionPlatformImplementation`
  and `CollectionPlatformMigration`.
- Offline lyrics observers now install when a lyrics source is enabled after launch; previously
  the constructor returned early while sources were off.
- Listening Stats `timeIn` now rejects malformed timestamps that `sscanf("%d")` accepted
  (` 2026-...`, `+2026-...`) and trailing-dot fractions (`...10:00:00.Z`).
- Verifier entitlement semantics distinguish missing/unsigned entitlements (`NOT_VERIFIABLE`) from
  malformed signatures/plists (`FAIL`), and reject an unexpected code-signature superblob magic.
- Independent audit follow-ups: `swiftc` and the Live Activity/Safari extensions are required
  end-to-end (preflight FAIL when `swiftc` is absent; pipeline stops if a required tool disappears);
  SDK selection uses one concrete path (Xcode 26+ preferred, else newest 26+ Theos SDK) for the
  clang probe; corrupt/encrypted archive entries including `Info.plist` produce structured FAIL
  reports; Pixie profiles must be non-empty and match target version/build; missing static
  libraries require verified build prerequisites (`xcrun clang`/`libtool`; `cargo` + Rust
  `aarch64-apple-ios`) before `NOT_APPLICABLE`.

## 4. What was investigated / audited

- **9.2.4 compatibility:** `Gestures.x`, `ArtistSkip.x`, `HeadGestures.x` classes/selectors against
  the clean 9.2.4 executable; no replacement class/selector guessed. Full table is in
  `outputs/phase10-runtime-readiness.md` §1.
- **Pixie 1.5 deep audit:** host glue callbacks/threading, URI checks, timeout clamp, malformed
  metadata, SQLite store/database separation and migrations, network rewrite/304/cache limits,
  build/verify scripts; one observer-install defect fixed. Existing 20-test suite plus temporary
  engine build/verify run passed.
- **Audio effects:** preset snapshot/restore master switch, built-in/user/per-output presets,
  import-slot rebinding/deletion, DSP master switch, sleep fade, speed/pitch and haptic fallbacks
  reviewed; existing host/engine checks passed; no new defect found.
- **Listening Stats:** timestamp parser fixed; timezone/DST boundaries, duplicate merge, repeat-one
  and termination-loss limitations, corrupted history handling, calendar periods and chart refresh
  reviewed; existing deterministic tests expanded.
- **Git integrity:** full rename-aware inventory and commit plan refreshed (see §14).

## 5. New tests and results

- `sh harness/phase10/test.sh`: **25 tests passed** (exit 0, 28.4 s after audit follow-up fixes).
  Groups: status/Mach-O/ar helper tests (3), IPA verifier tests (6), preflight tests (8), pipeline/
  9.2.4 compatibility tests (6), regression fix tests (2). The added tests cover corrupt/encrypted
  Info.plist handling, required `swiftc`, Xcode-older→Theos SDK fallback, empty/mismatched Pixie
  profiles, missing library build prerequisites and final-verifier publish blocking.
- `harness/phase8/stats_edges_main.m`: added malformed timestamp cases (including leading
  whitespace/sign and `.Z`) and one-digit fractional second/basic prefix cases; phase 8 edge harness
  reports 293 `ok` lines across 3 TZ/first-weekday runs, 0 failures.
- `harness/pixie/test_pixie.py`: updated pipeline fixtures/wiring for `verify-preflight.py` and
  `verify-ipa.py`; 20/20 tests pass.

## 6. Existing regression results

All suites passed in Phase 10:

| Suite | Result |
|---|---|
| `sh harness/phase7/test.sh` | 13 tests OK |
| `sh harness/pixie/test.sh` | 20 tests OK |
| `sh harness/pixie/test-build.sh` | Temporary `/tmp` Pixie 1.5 build/verify passed; temp output deleted |
| `sh harness/vitrine/test.sh` | 5 tests OK |
| `sh harness/phase8/test.sh` | Docs/matrix/branding/evidence/static checks OK; stats helpers 25 checks, edge harness 293 ok, preference migration 13 checks |
| `sh harness/phase9/test.sh` | 12 checks OK (builds, DSP engine CLI, guards) |
| `sh harness/regression/test.sh` | 7372 checks, 0 failures |
| `sh harness/foundation/test.sh` | 0 failures |
| `sh harness/icons/test.sh` | 82 discovered, 73 added, 9 skipped, 73 verified; 0 failures |
| `sh harness/branding/test.sh` | 11 self-test cases; 0 failures |
| `sh harness/safari/test.sh` | 0 failures |
| `python3 scripts/validate-docs.py` | OK (40 maintained Markdown files, 40 required files, 85 feature IDs) |
| `python3 scripts/generate-feature-matrix.py --check` | Up to date (85 IDs) |
| `sh harness/compat/test.sh` | 38 host checks, 0 failed; static checks OK; simulator binary built |
| `sh scripts/check-layers.sh` | Pass |
| Tweak package build | Exit 0; only pre-existing linker warning |

Exact commands, exits and counts are in `outputs/phase10-test-results.md` and added as §17 in
`outputs/test-results.md`.

## 7. Build artifacts and SHA-256 hashes

| Artifact | Size | SHA-256 | Notes |
|---|---:|---|---|
| `tweak/packages/com.spotipw_3.6.2_iphoneos-arm.deb` | 2,673,778 bytes | `73ec95436a7ed17ea702a32e05403077463fb8b9259838c7660f2fcd8b2066f0` | Rebuilt in Phase 10 after source fixes; arm64 tweak only |
| Packaged dylib `.theos/_/Library/MobileSubstrate/DynamicLibraries/spotifyglass.dylib` | 8,776,384 bytes | `77a0dd0e0b331ad8e44b6c53b3e833154f1ec1324455f880cb202b92cacc66b5` | Staged/stripped/signed package copy |
| Temporary Pixie output from `harness/pixie/test-build.sh` | — | `db4bccd374917ee3c91838b0a603f537a2d54085d39a38ef4c23d6b814ebfdfa` | Temp `/tmp` copy, deleted by trap; not a repository or canonical artifact |
| `outputs/Spotium-v4-test.ipa` | 155,270,196 bytes | `9a613853649ecd685626bb0ed3ac96bc3f08102559c6a95d4e4f8878fe863c00` | Preserved unchanged; verifier exit 1 with 24 PASS/5 FAIL |
| Clean 9.2.4 reference IPA | — | `0cbca7e6761c71cb98ce87fd0d0f427d043a2c462842f7c581358ed587cf9793` | External reference; read-only, unchanged |

No canonical IPA was produced. The tweak build emitted only `ld: warning: -multiply_defined is
obsolete`; no new warnings were seen in the Phase 10 test logs.

## 8. Pipeline behavior

- `scripts/pipeline.sh <clean 9.2.4> --check`: exit 3; foundation gate still blocks
  (`foundation: BLOCKED (status 3)`), while `verify-preflight.py` reports `OVERALL: PASS (exit 0)`
  and the combined `preflight` status remains 3. No IPA is written.
- Real build path: foundation gate → preflight (architecture/SDK/toolchain/dependencies/Pixie) →
  build stages → Pixie verify → `verify-ipa.py` → `check-publishable.sh` → atomic `mv` publish.
- `--no-pixie`/`PIXIE=0` remains diagnostic-only; verifier reports Pixie checks `NOT_APPLICABLE`
  and the default output name carries `-nopixie-DIAGNOSTIC`.
- `verify-ipa.py` on the preserved test IPA: exit 1, 24 PASS/5 FAIL (`plist.overlay`,
  `entitlements.main`, `pixie.engine`, `pixie.injection`, `pixie.notices`); with `--no-pixie`,
  only the two non-Pixie failures remain.

## 9. 9.2.4 compatibility findings

- `SPTNowPlayingPlaybackControllerImplementation`, `SPTCollectionPlatformImplementation` and
  `CollectionPlatformMigration` are absent; `initWithPlayer:testManager:inStreamClient:` and
  `skipToNextWhileDragging:` are absent.
- `SPTEsperantoPlayer`, `CollectionPlatformImpl`, `ACUCollectionPlatform`, `stateProvider`,
  `skipToNextTrack` and `addURL:showUIConfirmation:completion:` are present statically.
- Gestures.x is inert on 9.2.4; ArtistSkip.x uses the guarded controller hook plus a statically
  present `SPTEsperantoPlayer.skipToNextTrack` fallback (unverified); HeadGestures.x hooks the two
  present collection classes and skips the two absent classes. No runtime answer is invented; see
  `outputs/phase10-runtime-readiness.md`.

## 10. Pixie status

Pixie 1.5 remains required and default-on. Host/static suite (20 tests) passes, temporary engine
build/verify passes on a `/tmp` copy with the 9.2.4 profile and 9 exports, and the observer-install
bug found in Phase 10 was fixed with a regression test. No canonical IPA includes Pixie and no
device runtime verification exists.

## 11. Audio and Listening Stats status

- Audio effects: no new defect found in Phase 10; preset/master snapshot and per-output host checks
  and the generated-WAV engine check pass. Real audio output, device routing, interruption and
  audible quality remain unverified.
- Listening Stats: strict timestamp parsing fixed and tested; all host/edge/migration tests pass.
  Repeat-one replays and unexpected-kill play loss remain documented limitations (not fixed), and
  device behavior remains unverified.

## 12. Documentation changes

Created `outputs/phase10-completion-report.md`, `outputs/phase10-test-results.md`,
`outputs/phase10-pipeline-verification.md`, `outputs/phase10-runtime-readiness.md`; updated README,
CHANGELOG unreleased entry, `docs/README.md`, building/testing docs, packaging/hook/compatibility
docs, verification status, known issues, `docs/architecture/lyrics.md` and `outputs/test-results.md`
only for actual Phase 10 changes. Feature-matrix statuses are unchanged (85 IDs) and the docs
validator passes.

## 13. Device testing limitations

No device was used. The absolute preservation rules were followed: no uninstall/replace/re-sign/
reset of Spotium, PwEevee, Spotify or any app; no pairing/trust/device/Apple Account change; no
installation or signing without explicit authorization. `outputs/spotium-v4-test-plan.md` and
`docs/research/pixie/spotify-924-device-validation.md` remain unexecuted. Device verification
cannot be claimed for any feature.

## 14. Git status and outstanding commit plan

- No commits or pushes were made; HEAD, branch and remotes are unchanged; index is empty.
- Full inventory (rename-aware) is saved locally at `/tmp/spotium-plan.json` (25 commit groups
  `01`–`25` plus the `X-EXCLUDED` entry for extracted IPA `Payload` trees; 26 group entries). The plan includes the 5 new Phase 10 source/test files,
  updated scripts/docs/reports, and the new Phase 10 reports in the documentation/research groups;
  the 140 move-like `.agents/skills` → `.skills` paths are grouped with repository instruction
  updates, and extracted proprietary `outputs/ipa-forensics/*/Payload/` trees remain explicitly
  excluded pending approval. Ignored signing material (`.signing.env`, `Developer/*.p12`) and
  generated build outputs (`out/`, `tweak/packages`, `tweak/.theos`, `vendor/*/build/`) are not
  part of any commit group. The plan is prepared only; it is not applied.
- No accidental duplication or conflicting untracked source was found in the Phase 10 additions;
  the move-like `.skills` paths correspond to deleted `.agents/skills` paths rather than duplicates.

## 15. Recommended next phase

1. Obtain/authorize a buildable Chroma 9.2.4 foundation, then run the canonical pipeline and let
   `verify-preflight.py`, `verify-ipa.py` and signed-build entitlement checks (no longer
   `NOT_VERIFIABLE` once signed) exercise the success path.
2. Resolve the PolyForm/GPL licensing conflict before any distribution.
3. When explicitly authorized, execute the recorded device checklists without touching existing
   app trust or uninstalling anything; collect evidence for the absent playback-controller/
   collection classes and for audio/Pixie/stats lifecycle behavior.
4. Keep 9.2.8 unsupported and fail-closed; do not guess replacement host classes for 9.2.4.
