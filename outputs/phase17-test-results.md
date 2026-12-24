# Phase 17 test results

Date: 24 December 2026 (workspace local time 23 December 2026, 22:07–22:38).
Host: macOS x86_64, Xcode 26.3. Theos: `/Users/codeboy2012/theos`.

All tests below ran from `/Users/codeboy2012/Documents/Spotium`. No Spotify runtime
was available. Simulator results come from standalone harness apps or spawned test
binaries with stubs; they are not Spotify runtime or physical-device verification.

## Mandatory regression suite

| Command | Exit | Result |
| --- | ---: | --- |
| `sh harness/phase16/test.sh` | 0 | Workshop 118 checks, 0 failures; diagnostics 42 checks, 0 failures; static checks 773 passed; host checks passed. |
| `sh harness/phase15b/test.sh` | 0 | Diagnostics 24 checks, localization 23 checks, search 16 checks, transition 5 checks, all 0 failures; source checks 35/35 passed. |
| `sh harness/phase14/test.sh` | 0 | Pure helper checks 51, 0 failures; 9 Python static tests OK; simulator cases 37/37 passed, 0 failures (iPhone 16e, iOS 26.3). |
| `sh harness/lyrics/test-romanise.sh` | 0 | 24 sim checks (`ok:`), 0 failures; final line "Romanise tests: 0 failures". |
| `sh harness/shader/test.sh` | 0 | Host 66 checks, 0 failed; static 130 checks, 0 failed; simulator selftest 61 checks, 0 failed; 12/12 screenshot files, all pairwise diffs and checks passed (iPhone 15 Pro, iOS 17.5). |
| `sh harness/phase8/test.sh` | 0 | Phase 8 static source checks OK; "Phase 8 checks: OK" (includes docs, matrix and branding checks). |
| `sh harness/phase9/test.sh` | 0 | 12/12 items OK: pipeline syntax, Python compile, foundation gate, regression checks, morph/player/update/audio-effects builds, engine CLI, lyrics guards. |
| `sh scripts/check-layers.sh tweak/Sources` | 0 | Layer checks pass (no output on success). |
| `python3 scripts/branding-audit.py --quiet` | 0 | Clean; no findings. |
| `python3 scripts/validate-docs.py` | 0 | "documentation validation OK: 41 maintained Markdown files, 41 required files, 85 feature IDs, no broken links or unsupported claims". |
| `env -u MAKELEVEL THEOS=/Users/codeboy2012/theos gmake -C tweak clean package` | 0 | Rebuilt from the final source: arm64 `spotifyglass.dylib` and `tweak/packages/com.spotipw_3.6.2_iphoneos-arm.deb` (2,817,052 bytes; SHA-256 `2083af3097e106c84dad8056c608986f7e96e9595f426876a6050ee32a3d216b`). A `.deb` package, not a v4 IPA. |

## Phase 17 focused harness

Command: `sh harness/phase17/test.sh` — exit 0 (also run for the final state on the
booted iPhone 16e iOS 26.3 simulator).

| Stage | Result |
| --- | --- |
| Host guard tests (`harness/phase17/guard_main.m`) | 18 checks: 5 LiveContainer, 7 Live Activity extension, 6 shake cooldown; 0 failures. |
| Simulator: paste/imported lyrics against real `tweak/Sources/Shared/LyricsSources/LocalLyrics.m` (`paste_test.m`) | 42 checks passed; "Phase 17 paste tests: 0 failures". |
| Simulator: head gesture detector (`harness/head-gestures`) | "Head detector tests: 0 failures". |
| Safari content script (`harness/safari`) | 12 `ok` checks, 0 failures. Node is now required; the harness exits 1 when Node is absent instead of skipping. |
| Static wiring checks across the 20 Phase 17 records | 401 checks, 20 features, 0 failures; prints `PASS` for each feature. |

## Source and documentation checks after the disposition update

| Command | Exit | Result |
| --- | ---: | --- |
| `python3 scripts/generate-feature-matrix.py` | 0 | Wrote `docs/research/feature-matrix.md` (85 IDs) including Phase 17 fields. |
| `python3 scripts/validate-docs.py` | 0 | Documentation validation OK (41 files, 85 IDs). |
| `sh harness/phase8/test.sh` | 0 | Re-run after the final disposition and matrix update; OK. |
| `sh harness/phase17/test.sh` | 0 | Re-run after the final disposition update; 0 failures. |
| `sh scripts/check-layers.sh tweak/Sources` | 0 | Pass. |
| `python3 scripts/branding-audit.py --quiet` | 0 | Pass. |

## Source-foundation verifier

Before Phase 17 (`python3 scripts/verify-source-foundation.py --json`):

- Exit 3, overall BLOCKED, PASS 9, BLOCKED 2, FAIL 0.
- `features.chroma_1_2`: 10/77 complete; 67 remain: blocked_authorization=10,
  blocked_missing_source=10, implemented_in_vitrine_reusable=1,
  implemented_incomplete_in_spotium=36, missing_reconstructable=5, unknown=5.
- `candidate.ipa`: BLOCKED (no candidate IPA).

After Phase 17 (same command, re-run for the final state):

- Exit 3, overall BLOCKED, PASS 9, BLOCKED 2, FAIL 0.
- `features.chroma_1_2`: **29/77** complete; 48 remain:
  blocked_authorization=10, blocked_missing_source=10,
  implemented_in_vitrine_reusable=1, implemented_incomplete_in_spotium=20,
  missing_reconstructable=4, unknown=3.
- Passing checks: `provenance.root_license`, `provenance.pixie_license`,
  `provenance.notice`, `provenance.notice_files`,
  `provenance.no_conflicting_header`, `provenance.no_chroma_binary`,
  `source.components`, `source.pixie_integration`, `target.spotify_924`.
- Blocked checks: `features.chroma_1_2`, `candidate.ipa`.

## Foundation, IPA and candidate checks

| Command / artifact | Exit | Result |
| --- | ---: | --- |
| `python3 scripts/verify-foundation.py outputs/Spotium-v4-test.ipa --mode v4 --json` | 4 | FAIL: already-built Spotium output, not a Chroma foundation. |
| `python3 scripts/verify-ipa.py outputs/Spotium-v4-test.ipa --json` | 1 | FAIL: PASS 25, FAIL 4 (`plist.overlay` MusicHapticsSupported missing; `pixie.engine`; `pixie.injection`; `pixie.notices`). |
| Candidate IPA | — | None built. `outputs/Spotium-v4-test.ipa` is an older non-candidate artifact and fails both verifiers. |

No candidate IPA exists, so the launch prerequisite "all existing prerequisites pass"
was not met and no IPA build was attempted.

## Simulator notes and fixes during the run

1. **Shader harness needs iOS 17.0 or newer.** The first run was on the booted
   iPhone 14 Pro (iOS 16.4) simulator. The harness built for an iOS 17.0 target failed
   to launch there and reported "ERROR: simulator selftest produced no result". On
   the booted iPhone 15 Pro (iOS 17.5) simulator, the full shader suite passed:
   66 host checks, 130 static checks, 61 simulator selftest checks, 12/12 screenshots.
   No shader source was changed.
2. **Phase 14 look pages expect the iOS 26 redesign.** On the iOS 17.5 simulator,
   five checks failed because the Redesigned UI look is gated to iOS 18+ (the accent
   and appearance search rows are not active in native mode). This is an OS-version
   condition, not a Phase 17 source regression.
3. **Phase 14 static evidence lookup fixed.** Adding the required
   `outputs/phase17-source-evidence-index.json` file made the old
   `glob("*-evidence-index.json")` in `harness/phase14/test_phase14.py` select the
   new file instead of `outputs/chroma-evidence-index.json`, which caused a
   `KeyError: 'evidence_records'`. The lookup now names
   `outputs/chroma-evidence-index.json` directly. The test assertions were not
   changed. The 9 static tests then passed.
4. **Phase 14 simulator device.** On the iPhone 17 Pro (iOS 26.3) simulator, 36/37
   cases passed; `back_button_returns_to_root` failed because the test's fixed tap
   point (28,54) lands on the table view instead of the back button on that device
   size. Re-running on the same simulator type used by Phase 15B (iPhone 16e,
   iOS 26.3, UDID `8DAE7A45-D729-4B0B-8798-F5EF893A55B2`) gave 37/37 cases passed,
   0 failures. No application source was changed for this.

## Post-audit rebuild and correction

- The first package build (22:03) was made before the last edits to `SGEnvironment.m`
  and `EnvironmentWarning.m`. The package was rebuilt at 22:48 from the final source
  (exit 0, only the pre-existing `-multiply_defined is obsolete` linker warning).
  Extracting the new `.deb` and reading the dylib strings shows 0 matches for the
  old `SpotifyGlassLiveActivity.appex` literal and the final warning strings ("Live
  Activities are off for Spotify", "This copy has no Live Activity") are present.
- The `CH-MP-04` evidence was corrected: the AutoEq index parser and GraphicEQ URL
  builder are present and checked by source inspection/static wiring only; no
  dedicated host test exercises them in Phase 17.
- The Phase 17 harness now fails when Node is missing instead of silently skipping
  the Safari tests.

## Not run / not verified

- Full Spotify 9.2.4 runtime test: not available in this environment.
- Physical-device test: not run; no device evidence exists.
- Candidate IPA build, signing or installation: not done (prohibited until the
  foundation passes; no candidate exists).
