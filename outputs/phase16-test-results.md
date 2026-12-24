# Phase 16 test results

Date: 23 December 2026. Simulator device: iPhone 16e, iOS 26.3, UDID
`AF90B292-A486-4A33-8A67-E54E18E1CBDC`. All simulator runs use standalone harness apps with
Spotify/audio/player stubs; they are **not** Spotify runtime or device evidence. Simulator suites
were run sequentially (never concurrently).

## Host and static checks

| Command | Exit | Result |
| --- | --- | --- |
| `sh harness/phase16/test.sh` | 0 | Workshop host 118/118; diagnostics lifecycle 42/42; static integration 773/773 |
| `sh harness/phase15b/test.sh` | 0 | Diagnostics 24, localization 23, search 16, transition 5, source wiring 35/35 |
| `sh harness/lyrics/test-romanise.sh` | 0 | Romanise tests: 0 failures |
| `sh harness/phase8/test.sh` | 0 | Documentation validation, matrix freshness, branding self-test/audit, script syntax, evidence intake/library, Listening stats host tests and static checks: OK |
| `sh harness/phase9/test.sh` | 0 | Phase 9 checks: OK |
| `sh scripts/check-layers.sh tweak/Sources` | 0 | Layer check passed |
| `python3 scripts/branding-audit.py --quiet` | 0 | No findings |
| `python3 scripts/validate-docs.py` | 0 | 41 maintained Markdown files, 41 required files, 85 feature IDs, no broken links or unsupported claims |
| `env -u MAKELEVEL THEOS=/Users/codeboy2012/theos gmake -C tweak clean package` | 0 | Built `./packages/com.spotipw_3.6.2_iphoneos-arm.deb` (only linker warning `-multiply_defined is obsolete`) |

Phase 16 test coverage added:

- Host Workshop (`harness/phase16/workshop_main.m`, 118 checks): content/envelope decode, closed-key
  manifest validation, bounds/types, safe asset paths/hash/size, symlinked intermediate asset
  directory rejection, compatibility comparisons, unknown content types, adapter registration
  (including custom extension adapter), catalog discovery, load issues, duplicate conflicts,
  persistent selections, adapter `builtIn` provenance, legacy shader manifest recognition,
  local shader selection/import/reload without false conflict or duplicate, shader fallback, lyrics
  adapter, tab-bar adapter, lock-screen adapter (unsupported field rejection and restart flag),
  audio preset adapter failure rollback, catalog-scoped preset validation with a custom shader
  catalogue, and preset tests for valid, invalid, incomplete, outdated, incompatible,
  unsupported-key and mid-apply rollback.
- Diagnostics lifecycle (`harness/phase16/diagnostics_lifecycle.m`, 42 checks): local storage, size
  limit, invalid report safety (boolean format, empty kind, non-object context, non-ISO-8601
  `createdAt`), explicit export, delete-one and delete-all including malformed/oversized files, and
  stale pending crash flag cleanup, with static no-upload checks.
- Static integration (`harness/phase16/test.sh`, 773 checks): entry point/wiring, 53 localized
  Workshop keys in ten languages, localized OK alert, six categories, live shader switch
  (`noRestart`) and restart tracker wiring, local content path/limits, no network/Workshop endpoint
  strings in Workshop source, no Chroma format hints, adapter provenance/dedupe/preset
  catalog-scoping, symlink path-component check, diagnostics no-upload and timestamp parsing, shader
  timer/unchanged-frame/artwork invalidation checks, lock-screen option mapping without CSS.
- Simulator Workshop cases (`harness/phase14/test_sim.py`, 8 cases): page opens as `SGModPage` with
  six categories and status section; lyrics apply + persistence; tab-bar apply + refresh +
  persistence; shader selection through Workshop + persistence; preset apply; Problem reports link;
  live shader switch with no false restart count/bar; lock-screen style enabling lyrics noting the
  existing restart tracker/bar.

## Simulator checks

| Command | Exit | Result |
| --- | --- | --- |
| `sh harness/phase14/test.sh` | 0 | Host helper 51, update-channel host builds, static/audit 9 tests, rebuild and 37/37 simulator cases |
| `sh harness/shader/test.sh` | 0 | Host 66/66, static 130/130, simulator selftest 61/61, render + settings screenshots 12/12 |

Shader simulator detail from the final clean sequential run:

- Selftest 61 checks, 0 failed: audio wanted/release, audio analysis/decay/reset, lyrics progress
  fallbacks, live Metal rendering, Prism, catalog switches across caustics/pulse/aurora/liquid,
  disabled/fallback hide, re-enable, fixed-time artwork-change cache invalidation, pause/resume,
  forced render-failure fallback, and unchanged-state behaviour.
- 12/12 screenshot files produced under `outputs/phase14-shader-screenshots/` (five raw shaders,
  five mock-player overlays, settings page, scrolled settings page); pairwise image diffs passed and
  `check_screenshots.py` reported all checks passed.
- Host 66 checks, 0 failed; static 130 checks, 0 failed.

Phase 14 simulator history: before the audit, a clean run reached 34/35 with only
`workshop_page_opens_as_mod_page` failing because the simulator `log show` window was too short to
include the initial page-open log, although the captured dump showed the correct Workshop page. The
harness log window was widened (`--last wait+10s`, still filtered to the launched PID). After the
audit fixes and two added simulator cases, the final full run passed **37/37** with 0 failures.

## Gates

| Command | Exit | Result |
| --- | --- | --- |
| `python3 scripts/verify-source-foundation.py --json` | 3 | **BLOCKED**: PASS 9, BLOCKED 2, FAIL 0; `features.chroma_1_2` 10/77 complete (67 unmet: blocked_authorization 10, blocked_missing_source 10, implemented_in_vitrine_reusable 1, implemented_incomplete_in_spotium 36, missing_reconstructable 5, unknown 5); `candidate.ipa` blocked (no candidate arm64 IPA with Pixie 1.5) |
| `python3 scripts/verify-ipa.py outputs/Spotium-v4-test.ipa --json` | 1 | **FAIL**: existing artifact rejected (MusicHapticsSupported overlay missing; Pixie/injection/notices missing) |
| `python3 scripts/verify-foundation.py outputs/Spotium-v4-test.ipa --mode v4 --json` | 4 | **FAIL**: `verified=false`; already-built Spotium output, not a Chroma foundation; no IPA was built |

No threshold, frozen disposition, verifier or documentation gate was weakened.

## Independent audit and fixes

One audit was run with `freebuff_auditor` (SPEC 6/10, DESIGN 6/10, CORRECTNESS 5/10, QUALITY 6/10;
no Critical findings). Valid findings were fixed; affected checks were rerun. The audit was not
repeated.

| Finding | Severity | Fix | Verification |
| --- | --- | --- | --- |
| H1 adapter entries forced built-in; local shader reload conflict | High | Preserve adapter `builtIn`; local source entry replaces matching non-built-in adapter entry on reload | Host 118/118; local shader reload/provenance checks |
| H2 unchanged-frame cache ignored artwork changes | High | `setArtworkImage:` invalidates `_hasSubmittedFrame` | Shader selftest 61/61 (`metal_artwork_change_renders_at_fixed_time`) |
| H3 pending deliverables/false statement | High | Completed final Git/test/audit records and feature status | Docs validation exit 0; this record |
| M1 symlinked intermediate asset directory | Medium | Walk every asset path component for symlinks | Host `link-dir-asset` invalid check |
| M2 shader switch false restart marker | Medium | `enabled.noRestart = YES` | Static check; simulator `workshop_toggle_shader_applies_live` |
| M3 `requiresRestart` not surfaced | Medium | Call `SGLookNoteRestartNeededFor(SGKeyLockScreenLyrics)` | Static check; simulator `workshop_lock_style_marks_restart` |
| M4 preset validation used shared shader catalogue | Medium | Catalog-scoped validate/apply with owning shader catalogue | Host local-preset-with-custom-shader test |
| L1 hard-coded OK alert title | Low | Localized `workshop.ok` (53 keys, ten languages) | Localization 23 checks; static check |
| L2 `createdAt` shape not validated | Low | ISO-8601 parsing with/without fractional seconds; rejects `"yesterday"` | Host diagnostics 42/42; static check |
| L3 `workshop/README.md` integrity contradiction | Low | Qualified as Phase 15 research state | Docs validation |
| L4 unmeasured CADisplayLink claim | Low | Comment/docs state timer policy and no device measurement | Source/docs read |
| L5 synchronous catalog reload hashing | Low | Documented known limit, not changed | `outputs/phase16-remaining-blockers.md` |

Not changed (maintainability quality notes, not correctness blockers): category-switch duplication,
duplicated audio-preset validation, double JSON parse in catalog, and no UI surface for
`exportDataForContent:`. No Critical/High/Medium finding was left unresolved.

## Final check table

| Check | Exit | Final result |
| --- | --- | --- |
| `harness/phase16/test.sh` | 0 | 118 Workshop / 42 diagnostics / 773 static |
| `harness/phase15b/test.sh` | 0 | all sections passed (35/35 source) |
| `harness/lyrics/test-romanise.sh` | 0 | 0 failures |
| `harness/phase14/test.sh` | 0 | 51 helper, 9 static/audit, 4 channel builds, 37/37 simulator |
| `harness/shader/test.sh` | 0 | 66 host, 130 static, 61 selftest, 12/12 screenshots |
| `harness/phase8/test.sh` | 0 | OK |
| `harness/phase9/test.sh` | 0 | OK |
| `scripts/check-layers.sh tweak/Sources` | 0 | OK |
| `scripts/branding-audit.py --quiet` | 0 | OK |
| `scripts/validate-docs.py` | 0 | OK |
| Tweak `gmake clean package` | 0 | `.deb` built |
| `verify-source-foundation.py --json` | 3 | BLOCKED (9 PASS, 2 BLOCKED; 10/77) |
| `verify-ipa.py outputs/Spotium-v4-test.ipa --json` | 1 | FAIL |
| `verify-foundation.py outputs/Spotium-v4-test.ipa --mode v4 --json` | 4 | FAIL |

## Evidence boundaries

- Host-tested: harness/phase16, phase15b, lyrics, phase8/9 host helpers, layers/branding/docs and
  gate scripts.
- Static/source-verified: the checks listed above; no runtime proof.
- Simulator-tested: Phase14LookHarness and ShaderHarness on iPhone 16e iOS 26.3 with stubs; shader
  selftest/render/screenshots. This is not Spotify runtime evidence.
- Spotify-runtime-tested: none.
- Physical-device-tested: none.
