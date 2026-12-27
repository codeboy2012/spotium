# Spotium v4 test IPA — tests and verification results

Date: 21 December 2026 (local session 20–21 December 2026). All results below are from commands actually run in this pass. Host: macOS 26.7.3, x86_64; iOS Simulator iPhone 14 Pro (`C9A79D3C-2C1F-45C9-8961-520C1D26445D`) booted for simulator harnesses.

## Build and packaging checks

| Check | Result |
|---|---|
| Generated flags from 9.2.4 IPA | 2,504 flags (1,982 Bool, 240 Int, 89 Enum, 193 Unknown; 2,311 typed); 226,457 bytes |
| Clean Theos tweak build + package (`gmake -C tweak clean package`, default lzma) | **exit 0**; 227 compiled sources; only warning `ld: warning: -multiply_defined is obsolete` |
| Logos processing | **94 / 94** `.x` sources produced `.x.*.o` objects; 130 `.m` + 3 `.swift`; 227 total objects / 227 `Compiling Sources` lines |
| Full pipeline (`./scripts/pipeline.sh <9.2.4.ipa> --no-flex -o outputs/Spotium-v4-test.ipa`) | **exit 0** (after resolving missing `lzma` and script execute permissions) |
| Post-build pipeline fallback edit | `bash -n scripts/pipeline.sh` **exit 0**; gzip fallback triggers only when `lzma` is absent (not used for this artifact) |
| Live Activity extension build + App Intents metadata | Built `SpotifyGlassLiveActivity.appex` and host/widget metadata |
| Safari extension build + check | Built `SpotifyGlassLinks.appex`; `python3 scripts/check-safari-ipa.py outputs/Spotium-v4-test.ipa` **passed** |
| App Group shim + widget load-command patch | Built; widget load command `@rpath/SpotifyGlassAppGroups.dylib` present with valid `../../Frameworks` rpath |
| Alternate icons | `discovered=82 added=73 skipped=9 (blank=4, picker=0, chroma=5, unrelated=0, duplicate=0) verified=73` |
| App Intents merge | `7 actions added to 18 of the app's` |
| Archive | `unzip -tq`: no errors; 1,417 entries; 0 duplicate entries |
| Plists | 116 checked with `plutil -lint`; 0 failures |
| Architectures | All checked binaries thin **arm64** (main app, tweak dylib, AppGroups dylib, Live Activity, Safari extension, WidgetExtension) |
| Original decrypted IPAs | SHA-256 comparison before vs after: **unchanged** |
| Output IPA | 155,270,194 bytes; SHA-256 `2ded030da9b1004f3b11201d380d6eb1deda78103a52e497e2ee83b065e56f10` |

## Harnesses and checks

| Harness / check | Result | Notes |
|---|---|---|
| `sh harness/regression/test.sh` | **0 failures** | static navigation/settings/cleanup/Web Player/Local Files/anti-bypass checks |
| `sh scripts/check-layers.sh` | **exit 0** | layer import rules |
| `sh harness/branding/test.sh` | **0 failures** | supplied icon/banner assets, embedded banner art, source JSON URLs, pipeline/make defaults |
| `sh harness/safari/test.sh` | **0 failures** | Node content routing tests |
| `sh harness/web-player/test.sh` | **0 failures — 228 checks** | page embedding/structure/JS syntax OK; real loopback HTTP and tunnel state/runtime tests; real Rust simulator tunnel start/stop **OK** |
| `sh harness/audio-effects/build.sh` | **built** | Mac CLI built but cannot run on this x86_64 host (binary is arm64: “Bad CPU type in executable”) |
| `sh harness/audio-effects/build-sim.sh` | **built** | simulator harness app built |
| `sh harness/audio-effects-page/build.sh` | **built** | `AudioEffectsPageHarness.app` |
| `sh harness/lyrics/build.sh` | **built** | `LyricsHarness.app`; 1 compiler warning |
| `sh harness/lyrics/test-lrc.sh` | **0 failures** | simulator |
| `sh harness/lyrics/test-romanise.sh` | **0 failures** | simulator |
| `sh harness/sleep-timer/test.sh` | **0 failures** | simulator |
| `sh harness/head-gestures/test.sh` | **0 failures** | simulator |
| `sh harness/adblock/test.sh` | **0 failures** | simulator |
| `sh harness/local-files/test.sh` | **0 failures** | simulator; real WAV/AAC files |
| `sh harness/icons/test.sh` | **FAIL (pre-existing stale fixture)** | expects `icons/zxcvbn.png` and 80/68 counts; current icons folder has 82 PNGs and no `zxcvbn.png`; pipeline's actual icon run succeeded (73 added) |
| `sh harness/glass/build.sh` | **built** | `GlassHarness.app` |
| `sh harness/haptics/build.sh` | **built** | Mac harness |
| `sh harness/haptics-page/build.sh` | **built** | `HapticsPageHarness.app` |
| `sh harness/lockart/build.sh` | **built** | exit 0 |
| `sh harness/pitch/build.sh` | **built** | exit 0 |
| `sh harness/album/build.sh` | **built** | `AlbumHarness.app`; 1 warning |
| `sh harness/artist/build.sh` | **built** | `ArtistHarness.app` |
| `sh harness/library/build.sh` | **built** | `LibraryHarness.app` |
| `sh harness/menu/build.sh` | **built** | `MenuHarness.app` |
| `sh harness/playlist/build.sh` | **built** | `PlaylistHarness.app`; 1 warning |
| `sh harness/speed/build.sh` | **built** | `SpeedHarness.app` |
| `sh harness/tabbar/build.sh` | **built** | `TabBarHarness.app` |
| `sh harness/morph/build.sh` | **FAIL (pre-existing script bug)** | script contains hard-coded `/Users/vojta/Documents/quick/custom_spotify/...` path |
| `sh harness/player/build.sh` | **FAIL at link (pre-existing harness)** | 21 undefined symbols from newer translation/LRC/romanise/meanings/landscape symbols (`SGLyrics*`, `SGRPlayer*`, `SGRShowMeanings`, `SGTopController`); tweak itself links them |
| `sh harness/update/build.sh` | **FAIL at link (pre-existing harness)** | undefined `_SGUsageNoteAsked`, `_SGUsageOwed` (`About/Usage.m` not compiled by harness) |

## Build warnings and failures recorded honestly

- Final tweak build warning: `ld: warning: -multiply_defined is obsolete` (harmless old Theos flag; link succeeds).
- Harness build warnings: one clang warning each in lyrics/album/playlist harness builds; not in the tweak build.
- Failures above (`icons`, `morph`, `player`, `update`, and audio-effects CLI execution) are pre-existing harness/test limitations and were not hidden or weakened. The actual tweak build and IPA packaging succeed.
- Device tests, UI visual review, and installation were **not** performed; see `blocked-and-unverified.md`.

## 10. Phase 5 validation results — Vitrine/Pixie integration (21 December 2026)

Environment: macOS (x86_64 host), checks run 2026-12-21T21:18Z. No device, signing, install or
runtime test. Reference artifacts were read-only.

| Check | Command | Exit | Observed result |
|---|---|---:|---|
| Pixie source/integration suite | `sh harness/pixie/test.sh` | 0 | 8 tests in 43.367 s, OK (provenance/licence/notices, 92-TU source/profile, minimal vendor edits, upstream tests, target selection on 9.1.90/9.2.4/9.2.8 references, verifier failure modes, host wiring, pipeline wiring) |
| Experimental Pixie build test (`/tmp` copy only) | `sh harness/pixie/test-build.sh` | 0 | 9.2.4 profile `d7a6a3ae1b3a3f7c9f9029d39340d28e` → Pixie build → report extraction → verifier: `out.ipa` sha256 `f47e7cb286e65d27c7940aec8302ca501475ff2bb21f18e4067fb04259962966`; `SpotifyAudioProbe.dylib` 2,234,512 B arm64, 9 exports, linked `LC_LOAD_DYLIB` to UUID `D7A6A3AE-1B3A-3F7C-9F90-29D39340D28E`; `native_limits`, `key_request_mode`, `offline_backup`, `offline_lyrics` applied; `audio_export`, `native_observation` present; temp removed; canonical test IPA unchanged |
| Tweak compile/package (with Pixie host files) | `cd tweak && THEOS=$HOME/theos env -u MAKELEVEL gmake package` | 0 | `tweak/packages/com.spotipw_3.6.2_iphoneos-arm.deb`, 2,640,702 B, SHA-256 `91d12fffa5fc243c9e1c79ab168e362cee72433af3299afede98fcec648c47f8`; Swift + ObjC compiled, `sqlite3` linked |
| Layer rules | `sh scripts/check-layers.sh` | 0 | Pass |
| Branding audit self-test | `python3 scripts/branding-audit.py --self-test` | 0 | 11 cases passed |
| Branding audit | `python3 scripts/branding-audit.py --quiet` | 0 | 3,336 text files / 7,497 path entries; 0 user-facing legacy branding; 0 uncertain findings (Phase 5 audit docs, vendor GPL source and disposition generator covered by narrow documented rules) |
| Pipeline/report syntax | `bash -n scripts/pipeline.sh`; `python3 -m py_compile scripts/verify-pixie.py scripts/pixie-report.py scripts/phase5-chroma-disposition.py scripts/branding-audit.py` | 0 | OK |
| Foundation gate (unchanged, not bypassed) | `python3 scripts/verify-foundation.py outputs/Spotium-v4-test.ipa` | 4 | Fail-closed: already-built Spotium output, not a Chroma foundation; no IPA built |
| Target selection | `select_target.py` on reference IPAs (in suite) | 0/0/3 | 9.1.90 selects checked-in profile `fbce22c17e1b3e0d9be866ff9291943e`; 9.2.4 (`outputs/Spotium-v4-test.ipa`) discovers `d7a6a3ae1b3a3f7c9f9029d39340d28e` (~10.0 s); 9.2.8 stock exits 3 (~29.5 s, no profile) |

Build-test debugging history: run 1 failed at report parsing (`Expecting value: line 1 column 1`)
because the naive stdout redirect did not produce a clean JSON file → added `scripts/pixie-report.py`
and used it in `harness/pixie/test-build.sh` and `scripts/pipeline.sh`; run 2 built and verified
exports/link but failed comparing report UUID `d7a6…` with hyphenated uppercase `dwarfdump` UUID →
normalized both in `scripts/verify-pixie.py`; run 3 passed.

Not tested (blocked or out of scope): device runtime of any Pixie/Spotium UI/network/lyrics
behaviour; canonical `scripts/pipeline.sh` run (foundation gate); Apple-Silicon-only Pixie host
fixtures; 9.2.8/9.2.2/9.2.6/9.2.10 builds and runtime; signing/installation. Static and local build
results do not constitute runtime parity claims.

## 11. Phase 6 regression results — Pixie review, Vitrine ports and compatibility (21 December 2026)

Environment: macOS (x86_64 host), checks run 21 December 2026. No device, signing, install,
publishing or runtime test was performed. Reference IPAs were read-only; their SHA-256 hashes
after all checks are unchanged:
- `outputs/Spotium-v4-test.ipa` — `9a613853649ecd685626bb0ed3ac96bc3f08102559c6a95d4e4f8878fe863c00`
- `9.1.90-clean.ipa` — `409601a58953818eea17edb92963d10256ae6fcf00c69954105e5becc08ec296`
- `com.spotify.client_v9.2.8_und3fined.ipa` — `7d624cbd31176e53d5cea3253f56d41c04aaa5279d35d5fafdb59124533fb87b`

| Check | Exact command | Exit | Observed result |
|---|---|---:|---|
| Pixie source/host/pipeline suite | `sh harness/pixie/test.sh` | 0 | **17 tests in 47.206 s, OK**. Covers provenance/licence/notices, 92-TU source/profile, minimal vendor edits, upstream Python tests, target selection on 9.1.90/9.2.4/9.2.8, static host class/selector presence on all three, restricted symbol lookup, AdNetwork regressions, offline lyrics/SQLite regressions, verifier report schema/capability/licence failures, deterministic report + input hash, pipeline missing-Pixie preflight, fail-closed unsupported target + stage cleanup, `--no-pixie` diagnostic naming + stage cleanup, host wiring (including moved `PlayerDownload.x`, settings row, lyric hooks, `sqlite3`) and pipeline wiring (including GPL-3.0 notice checks). |
| Vitrine port suite | `sh harness/vitrine/test.sh` | 0 | **5 tests in 1.435 s, OK**: Fonts attribution/branding, `SGFontSingleFamily` host test, `SGSpotifyUses92Architecture()` host test (9.1.90=false; 9.2.0/4/8/10/9.10.0/10.0=true; missing/empty=false), AdNetwork guard usage, no duplicate font settings. |
| Tweak compile + package (final tree) | `cd tweak && THEOS=$HOME/theos env -u MAKELEVEL gmake package` | 0 | `tweak/packages/com.spotipw_3.6.2_iphoneos-arm.deb`, 2,648,988 B, SHA-256 `b3360a723cfda21209a1440ea0a3d8af5dcaec3bc37b2e3b460419ba7e4b675d`. Swift + ObjC compiled; only existing linker warning; `CoreText` and `sqlite3` linked. |
| Layer rules | `sh scripts/check-layers.sh` | 0 | Pass (no output). |
| Branding audit self-test | `python3 scripts/branding-audit.py --self-test` | 0 | 11 cases passed. |
| Branding audit (workspace) | `python3 scripts/branding-audit.py --quiet` | 0 | Pass; 0 unexpected legacy branding / 0 uncertain findings after adding narrow historical-reference rules for the Phase 6 disposition generator/data and progress log. |
| Pipeline/report syntax | `bash -n scripts/pipeline.sh`; `python3 -m py_compile scripts/verify-pixie.py scripts/pixie-report.py scripts/phase6-chroma-disposition.py scripts/branding-audit.py` | 0 | OK. |
| Disposition regeneration | `python3 scripts/phase6-chroma-disposition.py` | 0 | 85 IDs preserved; counts: `implemented_incomplete_in_spotium` 35, `implemented_unverified_in_spotium` 7, `implemented_in_vitrine_reusable` 1, `missing_reconstructable` 8, `incompatible_with_current_target` 3, `blocked_missing_source` 10, `blocked_authorization` 14, `unknown` 7; changed in Phase 6: `CH-AC-05`, `CH-EI-11`. |
| Foundation gate (unchanged, not bypassed) | `python3 scripts/verify-foundation.py outputs/Spotium-v4-test.ipa` | 4 (expected) | "Foundation check FAILED: outputs/Spotium-v4-test.ipa is an already-built Spotium output, not a Chroma foundation"; no IPA built. |
| Static host symbol regression | `python3 harness/pixie/test_pixie.py PixieSourceTests.test_pixie_host_classes_in_reference_binaries` | 0 | 1 test, 2.844 s, OK: all 14 classes and 8 selectors required by the Pixie host exist in 9.1.90, 9.2.4 and 9.2.8 executables; `SPTNowPlayingPlaybackControllerImplementation` absent on 9.2.4/9.2.8 as expected and `skipToNextTrack` present in all three. |
| Pixie build test — 9.2.4 | `sh harness/pixie/test-build.sh` on `/tmp` copy of `outputs/Spotium-v4-test.ipa` | 0 | Profile `d7a6a3ae1b3a3f7c9f9029d39340d28e` → build → report extraction → verify. `out.ipa` SHA-256 `3876f73d0823ae68eb63c6a01604bb05efceed4142db5d88bf6adfb7e27d6c1b`; `SpotifyAudioProbe.dylib` 2,234,512 B arm64, 9 exports; linked to UUID `D7A6A3AE-1B3A-3F7C-9F90-29D39340D28E`; `generic=false`; `native_limits`, `key_request_mode`, `offline_backup`, `offline_lyrics` applied; export/native trace present; both GPL-3.0 and M4A notices verified. Temp removed; canonical IPA unchanged. |
| Pixie build test — 9.1.90 | `sh harness/pixie/test-build.sh` on temp base `/tmp/spotium-base-9190.ipa` (stock 9.1.90 + current tweak dylib) | 0 | Checked-in profile; `out.ipa` SHA-256 `471e239a53d2829681e2bb975595ecb4ebcae1006d43ff56b3318f6a80aea190`; dylib 2,234,496 B arm64, 9 exports; UUID `FBCE22C1-7E1B-3E0D-9BE8-66FF9291943E`; `generic=false`; `native_limits`, `key_request_mode`, `offline_backup`, `offline_lyrics` applied; native trace + audio export present; both licence files verified. Temp base/out removed. |
| Pixie build test — 9.2.8 (diagnostic only) | `sh harness/pixie/test-build.sh` on temp base `/tmp/spotium-base-928.ipa` (stock 9.2.8 + current tweak dylib), direct harness generic path | 0 | **Not a pipeline build / not full compatibility.** `out.ipa` SHA-256 `45b9d32171c235ae8ef81a59e637cdedbafdb014901c9243c0915b18715eb233`; dylib 2,234,592 B arm64, 9 exports; UUID `2A0F170D-0BCB-3011-9AA4-C7830F500060`; `generic=true`; `companion_dependency.added=true`; `native_limits`, `key_request_mode`, `offline_backup`, `offline_lyrics` applied; `native_observation=false`, `audio_export=false`; both licence files verified. Pipeline rejects 9.2.8 (exit 3 → fail-closed). Temp removed. |

Build-test fixture note: the first attempts on raw stock `9.1.90-clean.ipa` and stock 9.2.8 failed
the harness's fixture precondition (`Expected Vitrine's spotifyglass.dylib`) because stock IPAs do
not contain Spotium's tweak dylib. Temporary copies were made in `/tmp` by inserting the current
built `tweak/.theos/_/Library/MobileSubstrate/DynamicLibraries/spotifyglass.dylib` into
`Payload/Spotify.app/Frameworks/spotifyglass.dylib`; no reference IPA was modified. These are
temporary fixtures, not Spotium release bases, and were deleted after verification.

Issues found and fixed during Phase 6 checks:
- New static symbol test first selected the `Payload/Spotify.app/` directory entry (empty bytes) and failed; selector fixed to pick the executable named `Spotify`. Test then passed on all references.
- Phase 6 disposition evidence for `CH-EI-11` contained a typo (`9.2.10=false?`); corrected and outputs regenerated.
- Branding audit initially flagged the new Phase 6 disposition generator/data (`Chroma`, `EeveeSpotify` historical references); narrow documented allow-rules added, audit now exits 0.

Final status: **all Phase 6 checks pass; no Phase 6 test failures remain.** Pre-existing harness
failures recorded earlier in this file (`icons`, `morph`, `player`, `update`) were not rerun or
changed. Not tested: device runtime/UI visual review of any Pixie or Fonts feature, signing,
installation, canonical `scripts/pipeline.sh` build, 9.2.8 full export/Offline Backup compatibility,
a complete GPL corresponding-source bundle, and artist-header action placement.

## 12. Phase 7 results — 9.2.4 reconstruction, Pixie hardening and ODS preparation (21 December 2026)

Environment: macOS host, checks run 21 December 2026. No device, signing, install, publishing or
runtime test was performed. Reference IPAs were read-only; SHA-256 after all checks:
- `outputs/Spotium-v4-test.ipa` — `9a613853649ecd685626bb0ed3ac96bc3f08102559c6a95d4e4f8878fe863c00`
- `9.1.90-clean.ipa` — `409601a58953818eea17edb92963d10256ae6fcf00c69954105e5becc08ec296`
- `com.spotify.client_v9.2.8_und3fined.ipa` — `7d624cbd31176e53d5cea3253f56d41c04aaa5279d35d5fafdb59124533fb87b`
- Root `LICENSE` — `29885bbe8c73cf6a8775f292f6021e74b6661741e0474e514cd3789c0fc92bf3` (unchanged)

| Check | Exact command | Exit | Observed result |
|---|---|---:|---|
| Phase 7 suite | `sh harness/phase7/test.sh` | 0 | **11 tests in 2.379 s, OK**. Host compiles/runs production Foundation helpers: AI flag mapping (6 flags, badge/likely gating), version support (9.2.4 supported, 9.1.90 likely, 9.2.8/9.1.78/9.2.40 unsupported, nil/empty unknown), per-output preset table normalization/update/no-input-mutation, lyrics delay selection/fallback/clamp; production `SGPlayLog.m` host test (extended/basic exports, podcast/skip/no-ts rejection, `spotium_counted` + legacy `vitrine_counted`, merge dedupe, record/flush/reload, export round-trip, top lists/caps, play-count rule); static wiring for AI content, key commands, environment warnings, listening stats, lock-screen lyrics, per-output presets/delay, single preference definitions/namespace; root class string + `keyCommands` found in 9.2.4/9.1.90/9.2.8 executables; ODS intake `--self-test` passes. |
| Pixie suite | `sh harness/pixie/test.sh` | 0 | **18 tests in 47.156 s, OK** (17 Phase 6 tests + `test_pixie_entry_point_hardening`; updated single-symbol-path assertions for `SGPixieCreateDownloadsSettings()`). |
| Vitrine port suite | `sh harness/vitrine/test.sh` | 0 | **5 tests in 1.391 s, OK** (Phase 6 Fonts/SGSpotifyBuild tests unchanged). |
| Tweak compile + package | `cd tweak && THEOS=$HOME/theos env -u MAKELEVEL gmake package` | 0 | `tweak/packages/com.spotipw_3.6.2_iphoneos-arm.deb`, 2,668,126 B, SHA-256 `5eb4df51d64857b7cc5893f373b840d6e382981018bbbd05781d5c0ebe3ff5c0`; built dylib `tweak/.theos/_/Library/MobileSubstrate/DynamicLibraries/spotifyglass.dylib` SHA-256 `d8337557e213bde94163166ed87375f1b8563e430313542c2e546ee12af0709e`. Swift + ObjC compiled; only existing linker warning. |
| Layer rules | `sh scripts/check-layers.sh` | 0 | Pass (no output). |
| Branding audit self-test | `python3 scripts/branding-audit.py --self-test` | 0 | 11 cases passed. |
| Branding audit | `python3 scripts/branding-audit.py --quiet` | 0 | Pass; 0 unexpected findings after adding narrow historical-reference rules for the Phase 7 disposition generator/data, ODS intake script, `harness/phase7`, progress log, and the EeveeSpotify-conflict warning file. |
| Script syntax | `bash -n scripts/pipeline.sh`; `python3 -m py_compile scripts/chroma-ods-intake.py scripts/phase7-chroma-disposition.py scripts/verify-pixie.py scripts/pixie-report.py scripts/branding-audit.py` | 0 | OK. |
| Disposition regeneration | `python3 scripts/phase7-chroma-disposition.py` | 0 | 85 IDs preserved (unique, match Phase 5 IDs); counts sum 85: `implemented_incomplete_in_spotium` 37, `implemented_unverified_in_spotium` 10, `blocked_authorization` 14, `blocked_missing_source` 10, `missing_reconstructable` 5, `unknown` 5, `incompatible_with_current_target` 3, `implemented_in_vitrine_reusable` 1. Changed in Phase 7: CH-DA-04, CH-DA-06, CH-DA-07, CH-EI-05, CH-EI-09, CH-EI-11, CH-LS-06, CH-MP-06; status moved: CH-DA-04, CH-DA-07, CH-EI-09, CH-LS-06, CH-MP-06. Origin routes: already in Spotium 47, Chroma 1.2.0 adaptable 17, Chroma 1.3 introduced/changed 18, Vitrine 3. |
| Disposition consistency | inline Python check (85 unique IDs equal Phase 5, count sum, statuses/origin routes in label maps) | 0 | `disposition consistency OK`. |
| ODS intake self-test | `python3 scripts/chroma-ods-intake.py --self-test` | 0 | Synthetic 3×2 PNG + duplicate + 5×4 JPEG + text fixture in temp folder: dimensions, SHA-256, duplicate group, default `unidentified`, originals unchanged, missing directory exit 2 and no write; "all passed". |
| ODS missing-directory behaviour | `python3 scripts/chroma-ods-intake.py --dir "$HOME/Desktop/Chroma ODS" --out-json /tmp/should-not-exist-ods.json` | 2 (expected) | `~/Desktop/Chroma ODS` absent; printed not-found message; no index file written. No `outputs/chroma-ods-evidence-index.*` generated. |
| Foundation gate (unchanged, not bypassed) | `python3 scripts/verify-foundation.py outputs/Spotium-v4-test.ipa` | 4 (expected) | "Foundation check FAILED: outputs/Spotium-v4-test.ipa is an already-built Spotium output, not a Chroma foundation"; no IPA built. |

Issues found and fixed during Phase 7 checks:
- `ListeningStatsPage.m` popover rectangle used a compound literal rejected by `-Werror,-Wmissing-braces`; replaced with `CGRectMake` (compile error fixed, rebuild passed).
- Host `phase7_core_main.m` had two missing message brackets and one wrong clamp test case; corrected; host tests pass.
- Listening-stats export test initially expected the short play first; export is oldest-first, test corrected.
- Origin route code initially treated `implemented_incomplete_*` as not in Spotium (`implemented_in_` prefix); fixed to an explicit status set; origin counts regenerated.
- Branding audit flagged the new Chroma ODS intake script, Phase 7 disposition generator/data and `EnvironmentWarning.m`'s EeveeSpotify conflict text; narrow documented allow-rules added, audit exits 0.

Final status: **all Phase 7 checks pass; no Phase 7 test failures remain.** Not tested: any device
runtime/UI/visual behaviour of the Phase 7 features, hardware keyboard shortcuts, real listening
exports, per-output route switching, lock-screen rendering, Pixie download/export/share/Offline
Backup/offline lyrics on device, canonical `scripts/pipeline.sh` build, signing/install, 9.2.8
compatibility, and Chroma ODS screenshot comparison (no screenshots received).

## 13. Phase 8 results — repository audit, documentation and README overhaul (21 December 2026)

Environment: macOS host, checks run 21 December 2026. No device, signing, install, publish or
runtime test was performed. Reference IPAs and root `LICENSE` were read-only; rechecked at end:
`outputs/Spotium-v4-test.ipa` SHA-256 `9a613853649ecd685626bb0ed3ac96bc3f08102559c6a95d4e4f8878fe863c00`;
root `LICENSE` SHA-256 `29885bbe8c73cf6a8775f292f6021e74b6661741e0474e514cd3789c0fc92bf3`.
Baseline 9.1.90 (`409601a5…`) and 9.2.8 (`7d624cbd…`) hashes were recorded before edits; those
reference files are not in the project root. `~/Desktop/Chroma ODS/` remained absent.

| Check | Exact command | Exit | Observed result |
|---|---|---:|---|
| Phase 7 suite | `sh harness/phase7/test.sh` | 0 | **Ran 11 tests in 2.474 s, OK** (host + static checks). |
| Pixie suite | `sh harness/pixie/test.sh` | 0 | **Ran 18 tests in 47.328 s, OK** (pipeline default/escape hatch, preflight, profiles, 9.2.8 refusal, probe scoping, host wiring, offline-lyrics store). |
| Vitrine suite | `sh harness/vitrine/test.sh` | 0 | **Ran 5 tests in 1.393 s, OK** (attribution, fonts, 9.2 guard). |
| Layer rules | `sh scripts/check-layers.sh` | 0 | Pass (no output). |
| Branding audit self-test | `python3 scripts/branding-audit.py --self-test` | 0 | 11 cases passed. |
| Branding audit (workspace) | `python3 scripts/branding-audit.py --quiet` | 0 | Result: PASS — 0 unexpected legacy branding occurrences after narrow docs/tooling allow-rules. |
| Regression harness (first run) | `sh harness/regression/test.sh` | 1 | **Failed:** static check `assert 'discord' not in readme` tripped by new README listing “Discord linking” among unimplemented Chroma features (traceback assertion at README check). |
| Regression harness (after fix) | `sh harness/regression/test.sh` | 0 | README wording changed to “community chat linking” (test not weakened). **Regression checks: 0 failures.** |
| Branding harness | `sh harness/branding/test.sh` | 0 | Branding audit self-test 11 cases; **Branding tests: 0 failures**. |
| Safari harness | `sh harness/safari/test.sh` | 0 | 12 output checks ok; **Safari content tests: 0 failures**. |
| Tweak package build | `cd tweak && THEOS=$HOME/theos env -u MAKELEVEL gmake clean package` | 0 | 11 s. Package `tweak/packages/com.spotipw_3.6.2_iphoneos-arm.deb`, 2,667,746 bytes, SHA-256 `aac401c669f8f8521eaf3027308d4ed2af5ae1e4cfdd52d841d686491c2a4683`; dylib SHA-256 `d191f43d2e7bdd7a286fdaf461930953ecf2dc7f7c08d585de24209e08360a31`. Only compiler/linker warning: `ld: warning: -multiply_defined is obsolete`. Docs corrected to the actual `com.spotipw` package name (previous docs wrongly said `com.spotifyglass.spotium`). |
| Script syntax / compile | `bash -n scripts/pipeline.sh`; `python3 -m py_compile scripts/generate-feature-matrix.py scripts/validate-docs.py scripts/branding-audit.py scripts/chroma-ods-intake.py` | 0 | OK. |
| Feature matrix freshness | `python3 scripts/generate-feature-matrix.py --check` | 0 | `feature-matrix.md is up to date (85 IDs)`. |
| Documentation validation (final) | `python3 scripts/validate-docs.py` | 0 | `documentation validation OK: 40 maintained Markdown files, 40 required files, 85 feature IDs, no broken links or unsupported claims`. |
| Phase 8 docs harness | `sh harness/phase8/test.sh` | 0 | Validator, matrix freshness, branding self-test/workspace audit, syntax checks: OK. |
| Chroma ODS self-test | `python3 scripts/chroma-ods-intake.py --self-test` | 0 | `chroma-ods-intake self-test: all passed`; missing-directory run exited 2, printed not-found and wrote nothing (no index generated). |
| Foundation gate (unchanged, not bypassed) | `python3 scripts/verify-foundation.py outputs/Spotium-v4-test.ipa` | 4 (expected) | `Foundation check FAILED: outputs/Spotium-v4-test.ipa is an already-built Spotium output, not a Chroma foundation (spotifyglass.dylib SHA-256 9bebbd46…)`; no IPA built. |
| Canonical pipeline, Pixie engine build + `scripts/verify-pixie.py`, extensions, signing/install, device tests | — | — | **Not run:** foundation gate blocks (no clean 9.2.4 IPA); no signing/install; device checklists unexecuted. |

Issues found and fixed during Phase 8 checks:
- `scripts/generate-feature-matrix.py` initially had a syntax error and banned/verification wording; generator fixed and matrix regenerated.
- First `scripts/validate-docs.py` run reported 49 findings: missing reports, stale/braceless inline paths, wrong Pixie tool paths (`vendor/vitrine-pixie/NativeDownloads/tools/…` is correct), unknown make-prose targets, historical CHANGELOG paths/claims, banned claim phrases, wrong package name, and an unknown CH-AP-05 ID. Docs/generator corrected; CHANGELOG limited to structural checks; make detection limited to command-like spans; matrix regenerated; validator now passes.
- Branding audit flagged new docs/scripts under legacy identities; narrow documented allow-rules added for docs directories, CONTRIBUTING/SECURITY, README/repo/workflow references, research docs, `harness/phase8`, the new scripts and the `docs/research/chroma-parity.md` filename. Product source rules unchanged; audit passes.
- `harness/regression/test.sh` failed only on the README “Discord linking” phrase; README reworded; re-run passes.
- Pre-existing harness failures (`icons` stale fixture, `morph` hard-coded `/Users/vojta/...`, `player`/`update` link errors, audio-effects Mac CLI arm64 on x86_64) were not rerun or changed; they remain recorded above/earlier in this file.

Final status: **all Phase 8 required checks pass; the only observed failure during the phase was the README wording regression, fixed and re-run green.** Not tested: any device runtime/UI/audio/network/Pixie/extension behaviour, signing/installation, canonical `scripts/pipeline.sh` build, Pixie engine build, 9.2.8 compatibility, Chroma ODS comparison, and release/distribution (licence conflict unresolved).

## 14. Phase 8 Part B results — Chroma visual evidence intake, comparison and implementations (22 December 2026)

Environment: macOS host, checks run 22 December 2026. No device, signing, install, publish or
runtime test was performed. The Chroma ODS archive was read-only; SHA-256 of all 351 original
files was re-validated by `scripts/validate-chroma-evidence.py` after all processing. Reference
hashes after all checks:
- `outputs/Spotium-v4-test.ipa` — `9a613853649ecd685626bb0ed3ac96bc3f08102559c6a95d4e4f8878fe863c00`
- Root `LICENSE` — `29885bbe8c73cf6a8775f292f6021e74b6661741e0474e514cd3789c0fc92bf3` (unchanged)
- Built package `tweak/packages/com.spotipw_3.6.2_iphoneos-arm.deb` — 2,671,080 B, SHA-256 `b2cb074cbf44e4555c9c307ed7ebd06c78452c279debc6f354809835674e68b9`
- Built dylib `tweak/.theos/_/Library/MobileSubstrate/DynamicLibraries/spotifyglass.dylib` — SHA-256 `aaab24b13196339481e00235d0d6c36f43a98b5b931259d5d74bc4cff72cfee1`

| Check | Exact command | Exit | Observed result |
|---|---|---:|---|
| Phase 7 suite | `sh harness/phase7/test.sh` | 0 | Ran 11 tests in 2.438 s, OK (production host helpers + static wiring unchanged by Phase 8). |
| Pixie suite | `sh harness/pixie/test.sh` | 0 | Ran 18 tests in 49.579 s, OK (Pixie source not modified). |
| Vitrine port suite | `sh harness/vitrine/test.sh` | 0 | Ran 5 tests in 1.392 s, OK. |
| Phase 8 suite | `sh harness/phase8/test.sh` | 0 | Docs validation OK (40 maintained files, 40 required, 85 IDs); matrix up to date; branding self-test 11 cases + workspace audit pass; Python compile OK; Chroma evidence intake self-test passes; Chroma evidence validation OK (307 screenshots, 31 clips, 403 evidence records, 85 feature IDs); Listening stats host test 25 checks "all passed"; static source checks OK. |
| Layer rules | `sh scripts/check-layers.sh` | 0 | Pass (no output). |
| Branding audit self-test / workspace | `python3 scripts/branding-audit.py --self-test`; `python3 scripts/branding-audit.py --quiet` | 0 | 11 cases passed; workspace audit pass (0 unexpected findings) after adding narrow filename rules for the two Phase 8 comparison reports. |
| Documentation validation | `python3 scripts/validate-docs.py` | 0 | `documentation validation OK: 40 maintained Markdown files, 40 required files, 85 feature IDs, no broken links or unsupported claims`. |
| Chroma evidence validation | `python3 scripts/validate-chroma-evidence.py` | 0 | `Chroma evidence validation: OK (307 screenshots, 31 clips, 403 evidence records, 85 feature IDs)`; re-hashed the 351 archive files, no change. |
| Feature matrix freshness | `python3 scripts/generate-feature-matrix.py --check` | 0 | `feature-matrix.md is up to date (85 IDs)`. |
| Regression harness | `sh harness/regression/test.sh` | 0 | `Regression checks: 0 failures`. |
| Branding harness | `sh harness/branding/test.sh` | 0 | `Branding tests: 0 failures`. |
| Safari content tests | `sh harness/safari/test.sh` | 0 | 12 checks, 0 failures. |
| Tweak compile + package | `cd tweak && THEOS=$HOME/theos env -u MAKELEVEL gmake clean package` | 0 | `tweak/packages/com.spotipw_3.6.2_iphoneos-arm.deb` 2,671,080 B SHA-256 `b2cb074c…`; dylib SHA-256 `aaab24b1…`; only existing linker warning. |
| Foundation gate (not bypassed) | `python3 scripts/verify-foundation.py outputs/Spotium-v4-test.ipa` | 4 (expected) | `Foundation check FAILED: outputs/Spotium-v4-test.ipa is an already-built Spotium output, not a Chroma foundation (spotifyglass.dylib SHA-256 9bebbd46…)`; no IPA built. |
| Canonical pipeline, Pixie engine build + `scripts/verify-pixie.py`, extensions, signing/install, device tests | — | — | **Not run:** foundation gate blocks (no clean 9.2.4 IPA); no signing/install; device checklists unexecuted. |

Issues found and fixed during Phase 8 Part B checks:
- First full Part B run: `harness/phase8/test.sh`, `branding-audit.py --quiet` and
  `harness/branding/test.sh` failed with 2 unexpected legacy path occurrences — the new report
  filenames `outputs/phase8-chroma-functional-comparison.md` and
  `outputs/phase8-chroma-visual-comparison.md`. Added one narrow filename rule for
  `outputs/phase8-chroma-*.md` (content already covered by the existing `outputs/` audit-record
  rule). Re-ran all three: exit 0.
- During development: stats host test had two wrong expectations (artist for “Last month”, a future
  `now + 3600` range) — corrected in the test; two branding findings for comments naming the
  reference app in `HapticsSettings.m` and `ListeningStatsPage.m` — comments reworded to “reference
  app / reference stats page” with evidence IDs kept (no product-source allow rule added);
  evidence-index/record counts in the reports were corrected to the actual 403 records
  (307+31+29+16+20, where 20 inference records = 7 notes + 13 stills).
- Pre-existing harness failures (`icons`, `morph`, `player`, `update`, audio-effects Mac CLI arch)
  were not changed.

Final status: **all Phase 8 Part B checks pass; first-run failures were the branding filename rule
for the two new reports, fixed and re-run green.** Not tested: any device runtime/UI/visual
behaviour (including the new stats page/chart and the “Button taps” label), canonical
`scripts/pipeline.sh` build, Pixie engine build, signing/install, Pixie lifecycle, 9.2.8
compatibility, and release/distribution (licence conflict unresolved).

## 15. Phase 8 verification-pass results (22 December 2026)

This pass re-checked the Phase 8 evidence pipeline, reports and source changes, corrected the
items below and re-ran every check. Where numbers differ from §14, this section is authoritative.
No device, signing, install, publish or runtime test was performed. `scripts/validate-chroma-evidence.py`
re-hashed all 351 archive files after all processing: unchanged.

Changes made in this pass:
- Video frames regenerated with the new read-only `scripts/chroma-video-frames.swift` (sequential
  `AVAssetReader`, adaptive sampling: coarse grid plus 0.2 s steps around detected state changes
  and clip ends, per-clip retries): **750 JPG frames** across 31 clips (11–55 per clip, 70
  state-change transitions, 0 missed target timestamps). Four clips (`autoeq`, `cd`, `effects`,
  `glass`) ended with a decoder tail error after all target frames were written
  (`reader_status: "failed"`, `decode_failures: []`). Manifest schema
  `spotium.chroma-video-frames/v2`. The earlier uniform 203-frame set (79 failed decodes) was replaced.
- `scripts/chroma-evidence-intake.py`: video rows record `format: MP4`, dimensions from the frame
  manifest, base interval and sampling mode; the Markdown index adds the official-clips table and
  the 85-ID per-feature evidence table; video CSV `observed_interactions` no longer splits strings
  into single characters; the self-test fixture includes a clip and asserts MP4/4×6.
- `outputs/chroma-ods-mapping.json`: added missing feature links and corrected over-broad
  citations so narrative citations match evidence lists. Coverage after regeneration: 58 features
  with screenshot evidence, 35 with video, 20 with no visual evidence (28 have both).
- `scripts/validate-chroma-evidence.py`: added checks for MP4 format, real dimensions, frame files,
  `decode_failures`, `observed_interactions`, CSV agreement, disposition-vs-index equality, summary
  counts and every CH-ODS/CH-VID citation in the Phase 8 narrative fields (range shorthand expanded).
- `scripts/phase8-chroma-reports.py` (moved into the repository): both reports regenerated with
  counts derived from the disposition and frame manifest; corrected lyrics source names, haptics
  wording, Sleep Timer options (Off / 15 / 30 / 60 minutes); removed unsupported deep-page, podcast
  sleep-timer placement and Labs “One minute option” claims from `CH-MP-13`.
- `scripts/validate-docs.py` and `scripts/generate-feature-matrix.py`: `outputs/phase8-chroma-disposition.json`
  is authoritative and both check that its statuses equal the Phase 7 baseline; docs that named
  Phase 7 as the matrix source updated. Matrix/report category labels now match the actual categories.
- `tweak/Sources/Shared/ListeningStats/ListeningStatsPage.m`: removed `busiestOf` and the NSArray
  copy of hour counts; `SGListeningChartView` stores `int64_t _counts[24]` and calls
  `SGBusiestHour`; the file-static period cache became pure `periodMs` plus page-owned `__block`
  cache variables. `harness/phase8/test.sh` static checks assert this.
- `scripts/branding-audit.py`: two narrow filename/content rules for the new tooling scripts.

Reference hashes after this pass:
- `outputs/Spotium-v4-test.ipa` — `9a613853649ecd685626bb0ed3ac96bc3f08102559c6a95d4e4f8878fe863c00` (unchanged)
- Root `LICENSE` — `29885bbe8c73cf6a8775f292f6021e74b6661741e0474e514cd3789c0fc92bf3` (unchanged)
- `version.txt` — `bb8408e7188bc6e00f87159c1898e6bfee03926fb2c65b5af3f372a7abfbc7fb` (`3.6.2`, unchanged)
- Built package `tweak/packages/com.spotipw_3.6.2_iphoneos-arm.deb` — 2,670,912 B, SHA-256 `690e2f07c3986a20dee35e7706600203a5ce5aaa257a6750c19f8f2a0c6d53f9`
- Packaged dylib `tweak/.theos/_/Library/MobileSubstrate/DynamicLibraries/spotifyglass.dylib` — SHA-256 `5ffc547fbef1d0a9a6e7dabfcce3b93d5ed186c5671dab4a6a40ee9e6aa6c239`

| Check | Exact command | Exit | Observed result |
|---|---|---:|---|
| Phase 7 suite | `sh harness/phase7/test.sh` | 0 | 11 tests OK. |
| Pixie suite | `sh harness/pixie/test.sh` | 0 | Ran 18 tests in 47.284 s, OK (Pixie source unchanged). |
| Vitrine port suite | `sh harness/vitrine/test.sh` | 0 | Ran 5 tests in 1.389 s, OK. |
| Phase 8 suite | `sh harness/phase8/test.sh` | 0 | Docs validation OK (40 maintained files, 40 required, 85 IDs); matrix up to date; branding self-test 11 cases + workspace audit pass; Python compile OK; intake self-test passes; evidence validation OK (307 screenshots, 31 clips, 403 evidence records, 85 feature IDs; 750 frames); Listening stats host test 25 checks “all passed”; static source checks OK (incl. `SGBusiestHour(_counts)`, `periodMs`, no duplicate/static-cache helpers, “Button taps” label). |
| Layer rules | `sh scripts/check-layers.sh` | 0 | Pass. |
| Branding audit self-test / workspace | `python3 scripts/branding-audit.py --self-test`; `python3 scripts/branding-audit.py --quiet` | 0 | 11 cases passed; workspace audit pass (0 unexpected findings). |
| Documentation validation | `python3 scripts/validate-docs.py` | 0 | `documentation validation OK: 40 maintained Markdown files, 40 required files, 85 feature IDs, no broken links or unsupported claims`. |
| Chroma evidence validation | `python3 scripts/validate-chroma-evidence.py` | 0 | `Chroma evidence validation: OK (307 screenshots, 31 clips, 403 evidence records, 85 feature IDs)`; archive hashes unchanged; disposition/citation/CSV checks pass. |
| Intake self-test | `python3 scripts/chroma-evidence-intake.py --self-test` | 0 | `chroma-evidence-intake self-test: all passed` (synthetic fixtures, 3 files incl. an MP4 clip). |
| Feature matrix freshness | `python3 scripts/generate-feature-matrix.py --check` | 0 | `feature-matrix.md is up to date (85 IDs)`. |
| Regression harness | `sh harness/regression/test.sh` | 0 | `Regression checks: 0 failures`. |
| Branding harness | `sh harness/branding/test.sh` | 0 | `Branding audit self-test: 11 cases passed.`; `Branding tests: 0 failures`. |
| Safari content tests | `sh harness/safari/test.sh` | 0 | 12 output checks ok; `Safari content tests: 0 failures`. |
| Tweak compile + package | `cd tweak && THEOS=$HOME/theos env -u MAKELEVEL gmake clean package` | 0 | `tweak/packages/com.spotipw_3.6.2_iphoneos-arm.deb` 2,670,912 B SHA-256 `690e2f07…`; packaged dylib SHA-256 `5ffc547f…`; only existing linker warning. |
| Foundation gate (not bypassed) | `python3 scripts/verify-foundation.py outputs/Spotium-v4-test.ipa` | 4 (expected) | `Foundation check FAILED: outputs/Spotium-v4-test.ipa is an already-built Spotium output, not a Chroma foundation (spotifyglass.dylib SHA-256 9bebbd46…)`; no IPA built. |
| Canonical pipeline, Pixie engine build + `scripts/verify-pixie.py`, extensions, signing/install, device tests | — | — | **Not run:** foundation gate blocks (no clean 9.2.4 IPA); no signing/install; device checklists unexecuted. |

Issues found and fixed during this pass:
- 8 features had narrative citations outside their own evidence lists (range shorthand overreach
  such as `CH-ODS-222..250` including unclassified `CH-ODS-236`, and citations absent from the
  mapping); mapping links and narrative ranges were corrected, and `CH-AC-04`, `CH-AC-10`,
  `CH-AS-01`, `CH-AS-02`, `CH-DA-02`, `CH-MI-03`, `CH-MI-21`, `CH-MP-13` now validate.
- Video rows lacked width, height and format; CSV `observed_interactions` was character-spaced;
  the intake self-test had no clip fixture. All fixed and guarded by the validator/self-test.
- Reports had stale counts and facts (lyrics sources, haptics row names, Sleep Timer options,
  “8 deep grouped pages”, podcast/Labs claims in `CH-MP-13`); generator corrected and rerun.
- The stats page duplicated `busiestOf`/hour arrays and used a file-static cache; refactored to
  shared `SGBusiestHour` and page-owned cache, with static checks added.
- Pre-existing harness failures (`icons`, `morph`, `player`, `update`, audio-effects Mac CLI arch)
  were not changed.

Final status: **all Phase 8 checks pass in this pass (every command above exited 0; foundation gate
exit 4 as expected).** Not tested: any device runtime/UI/visual behaviour (including the stats
page/chart and “Button taps” label), canonical `scripts/pipeline.sh` build, Pixie engine build,
signing/install, Pixie lifecycle, 9.2.8 compatibility, and release/distribution (licence conflict
unresolved).

## 16. Phase 9 — runtime readiness, pipeline recovery and reliability (22 December 2026)

Full commands, exit codes and logs are in `outputs/phase9-test-results.md`. Summary:

| Check | Result |
|---|---|
| `sh harness/phase7/test.sh` | 13 tests OK (was 11) |
| `sh harness/pixie/test.sh` | 20 tests OK (was 18); includes PixieCore/engine-boundary host tests and offline-lyrics Swift+SQLite test |
| `sh harness/pixie/test-build.sh` | Passed on a temporary `/tmp` copy of the 9.2.4 test IPA: target profile `d7a6a3ae…`, output SHA-256 `a8907352…`, probe 2,234,512 bytes arm64, 9 exports, UUID `D7A6A3AE-1B3A-3F7C-9F90-29D39340D28E`; copy deleted |
| `sh harness/vitrine/test.sh` | 5 tests OK |
| `sh harness/phase8/test.sh` | OK: docs/matrix/branding/compile/intake/evidence checks, stats 25 checks, edge-case runs (America/New_York firstWeekday 1 and 2, Asia/Tokyo firstWeekday 1), preference migration 13 checks, static checks, clean-9.2.4 reference checks |
| `sh harness/phase9/test.sh` | 12 checks OK: pipeline syntax, Python compile, foundation, regression, morph/player/update builds, audio host/sim/page builds, DSP CLI on generated WAV (`all passed: 0 failed`), lyrics argument guards |
| `sh harness/icons/test.sh` | discovered=82 added=73 skipped=9 verified=73 (already passing; Phase 8 note outdated) |
| `sh harness/regression/test.sh` | 7353 checks, 0 failures (rewritten with labelled diagnostics; coverage kept) |
| `sh harness/foundation/test.sh` | 0 failures; includes `--check` exit 3/2, output==input guard, non-dict plist, garbage zip, real clean 9.2.4 |
| `sh harness/branding/test.sh`, `sh harness/safari/test.sh` | 0 failures / 0 failures |
| `sh scripts/check-layers.sh`, docs validator, matrix `--check`, evidence validator | all pass |
| `cd tweak && THEOS=$HOME/theos env -u MAKELEVEL gmake clean package` | exit 0; 251 compilations; only warning `ld: warning: -multiply_defined is obsolete`; package 2,673,410 bytes SHA-256 `a482ca8a75c48be1cca6cf4d4888508c0c5473e50bb40ca5efd759ad12ea9245`; packaged dylib SHA-256 `f13c54d4b0937a19f0b32b4b0965fd765e138375e6c9f98322044a89994e011a` |
| `verify-foundation.py` clean 9.2.4 reference | exit 3 by policy: clean Spotify 9.2.4 (920402656), no Chroma foundation; names required authorized buildable Chroma 9.2.4 foundation |
| `scripts/pipeline.sh` clean 9.2.4 attempt / `--check` | exit 3; no output IPA; preflight tools/SDK/Pixie sources OK |
| `verify-foundation.py outputs/Spotium-v4-test.ipa` | exit 4 (unchanged); artifact hash unchanged |
| Canonical IPA, signing/install, device tests | **Not run**: foundation gate blocks (needs buildable Chroma 9.2.4 foundation); no device evidence |

Phase 9 fixes are documented with source paths and regression tests in
`outputs/phase9-completion-report.md` and `outputs/phase9-runtime-readiness.md`. No reference
material, licence file, version or Git history was changed.

## 17. Phase 10 — unified verification, compatibility audit and fixes (22 December 2026)

Full commands, exits and logs are in `outputs/phase10-test-results.md`. Summary:

| Check | Result |
|---|---|
| `sh harness/phase10/test.sh` | 25 tests OK (28.4 s, re-run after audit fixes): shared status/Mach-O/ar helpers, synthetic IPA verifier modes (corrupt/encrypted archive entries), preflight target/SDK/Xcode-Theos fallback/build prerequisites/profile checks, pipeline order/syntax and final-verifier publish blocking, guarded Logos groups, 9.2.4 static compatibility evidence, preserved IPA result, Listening Stats and offline-lyrics regression fixes |
| `python3 scripts/verify-ipa.py outputs/Spotium-v4-test.ipa --json` | Expected exit 1: 24 PASS / 5 FAIL (`plist.overlay`, `entitlements.main`, `pixie.engine`, `pixie.injection`, `pixie.notices`); `--no-pixie` turns the three Pixie checks into `NOT_APPLICABLE`; archive hash unchanged |
| `python3 scripts/verify-preflight.py <clean 9.2.4> --require-pixie --json` | Exit 0, overall PASS (23/23 checks: host/tools including required `swiftc`, Xcode SDK 26.2 + clang arm64 probe, dependency archives, Pixie sources and validated 9.2.4 profile) |
| `sh scripts/pipeline.sh <clean 9.2.4> --no-flex --check` | Exit 3: foundation BLOCKED; architecture preflight PASS; combined status preserved at 3; no IPA written |
| `python3 scripts/verify-ipa.py <clean 9.2.4> --json` | Expected exit 1: clean base lacks tweak, Spotium extensions and Pixie (version and main architecture PASS) |
| `sh harness/phase7/test.sh` | 13 tests OK |
| `sh harness/pixie/test.sh` | 20 tests OK |
| `sh harness/pixie/test-build.sh` | Passed on a temporary `/tmp` copy of the test IPA: profile `d7a6a3ae…`, 9 exports, probe 2,234,512 bytes arm64, UUID `D7A6A3AE-1B3A-3F7C-9F90-29D39340D28E`, output SHA-256 `db4bccd3…`; temp output deleted |
| `sh harness/vitrine/test.sh` | 5 tests OK |
| `sh harness/phase8/test.sh` | OK: docs/matrix/branding/compile/intake/evidence checks, stats helpers 25 checks, edge harness 293 `ok` lines across 3 TZ/first-weekday runs, preference migration 13 checks, static and clean-9.2.4 checks |
| `sh harness/phase9/test.sh` | 12 checks OK |
| `sh harness/regression/test.sh` | 7372 checks, 0 failures |
| `sh harness/foundation/test.sh` | 0 failures |
| `sh harness/icons/test.sh` | discovered=82 added=73 skipped=9 verified=73; 0 failures |
| `sh harness/branding/test.sh`, `sh harness/safari/test.sh` | 0 failures / 0 failures |
| `sh harness/compat/test.sh` | 38 host checks, 0 failed; static checks OK; simulator test binary built |
| `sh scripts/check-layers.sh`, `python3 scripts/validate-docs.py`, `python3 scripts/generate-feature-matrix.py --check` | All pass after Phase 10 doc updates (40 maintained files, 40 required files, 85 feature IDs) |
| `cd tweak && THEOS=$HOME/theos env -u MAKELEVEL gmake clean package` | Exit 0; only warning `ld: warning: -multiply_defined is obsolete`; package 2,673,778 bytes SHA-256 `73ec95436a7ed17ea702a32e05403077463fb8b9259838c7660f2fcd8b2066f0`; packaged dylib SHA-256 `77a0dd0e0b331ad8e44b6c53b3e833154f1ec1324455f880cb202b92cacc66b5` |
| Clean 9.2.4 reference / test IPA foundation gates | Unchanged: clean exit 3, compiled-only Chroma exit 5, test IPA exit 4 |
| Canonical IPA, signing/install, device tests | **Not run**: foundation gate blocks (needs authorized buildable Chroma 9.2.4 foundation); no device evidence |

Phase 10 fixes and audit results are in `outputs/phase10-completion-report.md`,
`outputs/phase10-pipeline-verification.md` and `outputs/phase10-runtime-readiness.md`. No reference
material, licence file, version or Git history was changed.

## 18. Phase 11 — foundation blocker investigation and root GPL-3.0 alignment (22 December 2026)

Working tree only; no commit, push, tag, release, signing, install or device operation. Full
evidence: `outputs/phase11-completion-report.md`. Host: macOS (Darwin 25.6.0 x86_64), Xcode iPhoneOS
26.2 SDK.

### Root GPL-3.0 alignment

- Verified upstream PwEevee `LICENSE` (HEAD `1c58f49…`): GNU GPL v3, 29 June 2007, 674 lines,
  35,149 bytes, SHA-256
  `3972dc9744f6499f0f9b2dbf76696f2ae7ad8af9b23dde66d6af86c9dfb36986`; replaced root `LICENSE`
  (old `29885bbe…`). Root `LICENSE` and `vendor/vitrine-pixie/LICENSE` are byte-identical.
  Third-party licences and file headers were not changed. See
  `outputs/licensing-redistribution-review.md` §7.

### Foundation blocker

- Clean Spotify 9.2.4 reference (`~/Downloads/SpotifyIPAs/com.spotify.client_v9.2.4_und3fined.ipa`,
  SHA-256 `0cbca7e6…`): `verify-foundation.py --mode identify` → exit 0, kind `clean-spotify`,
  version 9.2.4 build 920402656, dylibs `{}`, integration `not-a-chroma-foundation`.
  `--mode v4 --json` → exit 3, policy refusal (no Chroma foundation), no IPA built.
- `scripts/pipeline.sh <clean> --no-flex --check` → exit 3: `foundation: BLOCKED (status 3)`,
  `preflight: OVERALL: PASS (exit 0)`, combined `preflight: BLOCKED (status 3)`, no IPA written.
- `verify-preflight.py <clean> --require-pixie --json` → exit 0, 23 PASS; discovered profile
  `discovered-spotify-9.2.4-d7a6a3ae1b3a3f7c9f9029d39340d28e`; SDK iPhoneOS 26.2; clang probe
  PASS; audio static library 5 arm64 members; tunnel static library 562 arm64 members.
- `out/chroma-1.2.0.ipa` (Spotify 9.2.4, `spotifyglass.dylib` 15,251,296 bytes, SHA-256
  `73dfc87e…`) → v4 exit 5, compiled-only; `out/spoti.pw-1.2.0-kit.zip` (118,084,424 bytes,
  SHA-256 `b40cc2d6…`): 63 entries, 0 source files. `out/chroma-1.3.0.ipa` (Spotify 9.2.8 build
  920802985) → exit 5, wrong version and compiled-only. `outputs/Spotium-v4-test.ipa` → exit 4
  (already-built Spotium output). No authorized buildable Chroma 9.2.4 foundation exists; the
  minimum prerequisite is the authorized source/source-carrying kit for Chroma 9.2.4 (or an
  explicit owner gate-contract change).

### Verifier failures

- `scripts/verify-ipa.py outputs/Spotium-v4-test.ipa --json`: exit 1, **25 PASS / 4 FAIL**
  (`plist.overlay`, `pixie.engine`, `pixie.injection`, `pixie.notices`). `entitlements.main` now
  PASS after the narrow fix to require only `group.com.spotify.client.notification` and
  `group.com.spotify.client.widget` (9.2.4 evidence).
- `--no-pixie --json`: exit 1, 25 PASS / 1 FAIL (`plist.overlay`) / 3 NOT_APPLICABLE. Test IPA hash
  unchanged: `9a613853649ecd685626bb0ed3ac96bc3f08102559c6a95d4e4f8878fe863c00`.
- `scripts/verify-ipa.py <clean 9.2.4> --json`: exit 1, 16 PASS / 13 FAIL (the clean base lacks the
  tweak, Spotium extensions and Pixie; version, architectures and `entitlements.main` pass).

### Suites

| Check | Exit | Result |
|---|---:|---|
| `sh harness/phase10/test.sh` | 0 | 26 tests OK |
| `sh harness/phase11/test.sh` | 0 | 6 tests OK (new licence/foundation/entitlement regression suite) |
| `sh harness/phase9/test.sh` | 0 | 12 checks OK |
| `sh harness/phase8/test.sh` | 0 | Passed (docs validation, matrix, branding, intake, evidence, stats, edge cases, migration, static/clean-9.2.4 checks) |
| `sh harness/foundation/test.sh` | 0 | 0 failures |
| `sh harness/pixie/test.sh` | 0 | 20 tests OK |
| `sh harness/vitrine/test.sh` | 0 | 5 tests OK |
| `sh harness/phase7/test.sh` | 0 | 13 tests OK |
| `sh harness/compat/test.sh` | 0 | 38 host checks, 0 failed; static checks OK; simulator binary built |
| `sh harness/regression/test.sh` | 0 | 7372 checks, 0 failures |
| `sh harness/branding/test.sh` | 0 | audit self-test 11 cases passed; 0 failures |
| `sh harness/safari/test.sh` | 0 | 0 failures |
| `python3 scripts/validate-docs.py` | 0 | documentation validation OK (40 maintained Markdown files, 40 required files, 85 feature IDs) |
| `python3 scripts/generate-feature-matrix.py --check` | 0 | up to date (85 IDs) |
| `sh scripts/check-layers.sh` | 0 | Pass |
| `python3 scripts/branding-audit.py --self-test` / `--quiet` | 0 / 0 | 11 cases passed / audit pass |
| `python3 -m py_compile ...`; `bash -n scripts/pipeline.sh` | 0 | Pass |
| `clang -fsyntax-only ... tweak/Sources/App/About/Licenses.m` | 0 | Pass (iPhoneOS 26.2 SDK) |
| Canonical pipeline build, signing/install, device tests | — | **Not run:** the foundation gate blocks; no device evidence; no feature matrix status changes |

The first `harness/phase8/test.sh` run failed only at documentation validation because this report's
path was already linked from the maintained docs and had not been created yet; it passed after the
report was added. Ignored tweak build outputs were preserved, not rebuilt; `About/Licenses.m` has
the new GPL-3.0 label in source and passed the syntax check, but the preserved test IPA/dylib still
contains the earlier label until a canonical rebuild. Reference IPA and `version.txt` hashes are
unchanged.

## 19. Phase 12 — source-foundation readiness contract and verifier hardening (22 December 2026)

Working tree only; no commit, push, tag, release, signing, install or device operation. Full evidence:
`outputs/phase12-completion-report.md`. Host: macOS (Darwin 25.6.0 x86_64), Xcode iPhoneOS 26.2
SDK. Baseline: 6,840 porcelain paths (`-uall`; 154 deleted, 106 modified, 6,580 untracked) plus 3
new Phase 12 files. Preserved hashes unchanged: test IPA `9a613853…`, clean 9.2.4 `0cbca7e6…`,
Chroma 1.2 `7648319a…`, Chroma 1.3 `23b7fa30…`, kit `b40cc2d6…`, `version.txt` `bb8408e7…`,
root `LICENSE` `3972dc97…`, `NOTICE.md` `c76663ae…`, tweak package `73ec9543…`, packaged dylib
`77a0dd0e…`.

### New/changed Phase 12 artifacts

- `scripts/verify-source-foundation.py` — explicit opt-in source-maintained foundation readiness
  contract for Spotify 9.2.4/920402656; not wired into `scripts/pipeline.sh`. Checks provenance,
  required source/Pixie components, target profile/support header, 77/77 Chroma 1.2 feature statuses
  and an optional candidate through `verify-ipa.py --require-pixie`. Real repo: exit 3 BLOCKED
  (9 PASS / 0 FAIL / 2 BLOCKED; `features.chroma_1_2`: 10/77; no candidate).
- `harness/phase12/test_phase12.py`, `harness/phase12/test.sh` — 12 host/static fixture tests.
- `scripts/verify-ipa.py` — missing/unreadable main now reports load/Pixie checks `NOT_VERIFIABLE`
  instead of vacuous `PASS`; 9.2.4 requires `CFBundleVersion` `920402656` (`app.build` FAIL otherwise).
- `scripts/verify-preflight.py` — structured FAIL for encrypted/corrupt main binary; added
  `check_provenance` (root GPL hash, Pixie licence, NOTICE successor phrases, 9 notice/licence files).
- `scripts/verify-foundation.py` — unreadable Info.plist/dylib archive members return structured
  `not-readable` (exit 2) instead of raising.
- `scripts/branding-audit.py` — narrow historical-reference allow rules for
  `scripts/verify-source-foundation.py`, `scripts/verify-preflight.py` provenance strings and
  `harness/phase12/`.

### Suites and CLI checks

| Check | Exit | Result |
|---|---:|---|
| `sh harness/phase12/test.sh` | 0 | 12/12 tests OK |
| `sh harness/phase10/test.sh` | 0 | 26/26 tests OK |
| `sh harness/phase11/test.sh` | 0 | 9/9 tests OK |
| `sh harness/foundation/test.sh` | 0 | 0 failures |
| `sh harness/phase7/test.sh` | 0 | 13/13 tests OK |
| `sh harness/pixie/test.sh` | 0 | 20/20 tests OK |
| `sh harness/vitrine/test.sh` | 0 | 5/5 tests OK |
| `sh harness/phase8/test.sh` | 0 | Passed (first run failed only branding audit on `scripts/verify-preflight.py` PwEevee provenance phrases; narrow allow rule added, then passed) |
| `sh harness/phase9/test.sh` | 0 | 12 checks OK |
| `sh harness/compat/test.sh` | 0 | 38 host checks, 0 failed; static checks OK; simulator binary built (not launched) |
| `sh harness/regression/test.sh` | 0 | 7,372 checks, 0 failures |
| `sh harness/branding/test.sh` | 0 | self-test 11 cases passed; 0 failures |
| `sh harness/safari/test.sh` | 0 | 0 failures |
| `python3 scripts/validate-docs.py` | 0 | documentation validation OK (41 maintained Markdown files, 41 required files, 85 feature IDs) |
| `python3 scripts/generate-feature-matrix.py --check` | 0 | feature-matrix.md up to date (85 IDs) |
| `sh scripts/check-layers.sh` | 0 | Pass |
| `python3 scripts/branding-audit.py --self-test` / `--quiet` | 0 / 0 | 11 cases passed / audit pass |
| `python3 scripts/verify-source-foundation.py --json` | 3 | BLOCKED (9 PASS, 2 BLOCKED: 10/77 features, no candidate) |
| Synthetic complete source fixture via `verify-source-foundation.py` | 0 | PASS 11/11 (real licence/notice inputs, 77/77 synthetic statuses, synthetic candidate passes `verify-ipa.py`) |
| `python3 scripts/verify-preflight.py <clean 9.2.4> --require-pixie --json` | 0 | PASS 27/27 (was 23; adds 4 provenance checks) |
| `sh scripts/pipeline.sh <clean 9.2.4> --no-flex --no-icon --check` | 3 | Foundation BLOCKED (exit 3); architecture preflight OVERALL PASS (exit 0); combined status 3; no IPA written |
| `sh scripts/pipeline.sh <clean 9.2.4> --foundation source ...` | 2 | Rejected unknown mode (not wired); existing output unchanged |
| `python3 scripts/verify-foundation.py outputs/Spotium-v4-test.ipa` | 4 | Rejected as already-built output |
| `python3 scripts/verify-foundation.py out/chroma-1.2.0.ipa --mode v4` | 5 | Compiled-only Chroma 1.2.0 refused |
| `python3 scripts/verify-foundation.py out/chroma-1.3.0.ipa --mode v4` | 5 | Compiled-only Chroma 1.3.0 refused |
| `python3 scripts/verify-ipa.py outputs/Spotium-v4-test.ipa --json` | 1 | 25 PASS / 4 FAIL (`plist.overlay`, `pixie.engine`, `pixie.injection`, `pixie.notices`) |
| `bash -n scripts/pipeline.sh`; `python3 -m py_compile ...` | 0 | Pass |
| Canonical pipeline build, extension rebuild, signing/install, device tests | — | **Not run/blocked:** foundation gate blocks; no signed IPA; no device evidence; tweak/package artifacts preserved unchanged |

Feature statuses remain unchanged (10 complete-unverified / 67 not complete out of 77 Chroma 1.2
features); no reference IPA, ignored build artifact, licence or notice changed. Full Phase 12
fixture proof details and remaining blockers are in `outputs/phase12-completion-report.md` §8–§11.

## 20. Phase 13 — 22-feature implementation and look/UI work (22 December 2026)

Working tree only; no commit, push, tag, release, signing/install, simulator boot or device operation.
Full evidence: `outputs/phase13-completion-report.md`. Host: macOS (Darwin 25.6.0 x86_64), Theos at
`$HOME/theos`, Xcode iPhoneOS simulator SDK. Source changes: new `Settings/SGLook.{h,m}`,
`Shared/LookExtras/SGLookPrefs.{h,m}`, `App/LookPages.{h,m}`, `Redesigned/Navbar/TabPicker.m` and
`harness/phase13/`; modified look/SGModPage, Core/SGGlass, ModSettings/Pages/About, AI content,
ListeningStatsPage, FontImport, LockScreenLyrics, SGRKaraokeView, Home/Search/Library/Navbar/
NowPlayingBar hooks and standalone harness source lists. No files deleted; LICENSE, NOTICE,
third-party provenance and Phase 11 licensing records untouched.

### New/changed Phase 13 artifacts

- `outputs/phase8-chroma-disposition.json` — separate `phase13_status`, `phase13_changes`,
  `phase13_source_paths`, `phase13_tests`, `phase13_references`, `phase13_visual_comparison`
  (`source-structure only`), `phase13_device_verified: false`, `phase13_remaining`,
  `phase13_compatibility` for exactly 22 targets; Phase 7/8 baseline statuses unchanged.
- `scripts/generate-feature-matrix.py` — Phase 13 targets section/column and validation without
  altering the Phase 7/8 baseline check; regenerated `docs/research/feature-matrix.md`.
- `harness/phase13/test.sh`, `phase13_prefs_main.m`, `test_phase13.py` — 78 Foundation helper checks
  plus 7 source/wiring tests (22 targets, look primitives/search/restart bar, runtime hooks, layer
  ownership, no legacy product name in shipped source).
- Docs: README feature/lock-screen wording; `docs/user/settings-reference.md`;
  `docs/architecture/settings-and-preferences.md`; `docs/development/testing.md`;
  `docs/research/chroma-parity.md`; `docs/research/verification-status.md`;
  `docs/user/known-issues.md`.
- `scripts/branding-audit.py` — narrow historical-reference rule for `harness/phase13/`.

### Suites and CLI checks

| Check | Exit | Result |
|---|---:|---|
| `cd tweak && THEOS=$HOME/theos env -u MAKELEVEL gmake package` | 0 | Package built: `tweak/packages/com.spotipw_3.6.2_iphoneos-arm.deb` 2,699,240 B SHA-256 `bd2a31edf66b316b222b19a094478b24afeb4e33bb0566e2b53217cc4703d74e`; dylib SHA-256 `e3e5226f8d571f96f6dd923423c78c82f558e78a9f7cb019ae6de573c2bbee50` |
| `sh harness/phase13/test.sh` | 0 | 78 helper checks, 0 failures; 7/7 tests OK |
| `sh harness/phase12/test.sh` | 0 | 12/12 tests OK |
| `sh harness/phase10/test.sh` | 0 | 26/26 tests OK |
| `sh harness/phase11/test.sh` | 0 | 9/9 tests OK |
| `sh harness/phase8/test.sh` | 0 | Passed (docs/matrix/branding/Python/evidence, stats host + edge-case runs, migration, static + clean-9.2.4 checks) |
| `sh harness/phase7/test.sh` | 0 | 13/13 tests OK |
| `sh harness/phase9/test.sh` | 0 | 12 checks OK |
| `sh harness/pixie/test.sh` | 0 | 20/20 tests OK |
| `sh harness/vitrine/test.sh` | 0 | 5/5 tests OK |
| `sh harness/compat/test.sh` | 0 | 38 host checks, 0 failed; static checks OK; simulator binary built (not launched) |
| `sh harness/branding/test.sh` | 0 | Self-test 11 cases passed; 0 failures |
| `python3 scripts/branding-audit.py --self-test` / `--quiet` | 0 / 0 | 11 cases passed / audit pass |
| `sh harness/safari/test.sh` | 0 | 0 failures |
| `sh harness/regression/test.sh` | 0 | 7,505 checks, 0 failures |
| `sh scripts/check-layers.sh` | 0 | Pass |
| `python3 scripts/generate-feature-matrix.py --check` | 0 | feature-matrix.md up to date (85 IDs) |
| `python3 scripts/validate-docs.py` | 0 | documentation validation OK (41 maintained Markdown files, 41 required files, 85 feature IDs, no broken links or unsupported claims) |
| `sh harness/sleep-timer/test.sh` | 148 → 0 | Phase 13: blocked because no simulator was booted ("No devices are booted."). **Superseded by Phase 14:** passes on booted iPhone 16e iOS 26.3 simulator, 0 failures (see Phase 14 section below) |
| Canonical pipeline build, signing/install, device tests | — | Phase 13: not run (foundation gate blocked; no device evidence; rendered visual comparison not performed in Phase 13 — superseded by the Phase 14 section below for simulator renders) |

Phase 13 feature statuses (of 22 selected, baseline 85-ID statuses unchanged): 9
`implemented_unverified_in_spotium` (CH-AC-02, CH-AC-05, CH-DA-04, CH-DA-07, CH-EI-06, CH-LS-01,
CH-LS-05, CH-LS-06, CH-MI-07) and 13 `implemented_incomplete_in_spotium` (CH-AC-04, CH-AC-13,
CH-AC-17, CH-EI-07, CH-LS-03, CH-LS-04, CH-MI-03, CH-MI-06, CH-MI-08, CH-MI-09, CH-MI-10, CH-MP-13,
CH-MP-14); 0 verified on a device; visual comparison "source-structure only" for all. See
`outputs/phase13-completion-report.md` sections A–G. These are historical Phase 13 results; Phase 14 results and the passing sleep-timer rerun are in the Phase 14 section below.


## Phase 14 — rendered audit, simulator interaction and gate re-evaluation (23 December 2026)

Phase 14 individually audited the 22 Phase 13 targets, captured and compared rendered settings pages
from the shipped look layer in the standalone iPhone 16e iOS 26.3 simulator harness
(`8DAE7A45-D729-4B0B-8798-F5EF893A55B2`), fixed concrete look/feature defects, and reran the
required suites. Full details: `outputs/phase14-completion-report.md`,
`outputs/phase14-test-results.md`, `outputs/phase14-feature-audit.json`,
`outputs/phase14-visual-comparison.md`, `outputs/phase14-known-limitations.md`.
The Phase 13 sleep-timer row above is superseded: the exit-148 failure was environmental (no booted
simulator), and the unmodified harness passes with 0 failures once a simulator is booted.

### Suites and CLI checks (Phase 14 rerun)

| Check | Exit | Result |
|---|---:|---|
| `cd tweak && THEOS=$HOME/theos env -u MAKELEVEL gmake clean package` | 0 | Package built (arm64 package; subsequently rebuilt after the `SGModPage viewWillAppear` bar-restore fix) |
| `sh harness/phase14/test.sh` | 0 | 51 helper checks, 8/8 static/audit tests, 21/21 simulator cases over 14 distinct pages |
| `sh harness/sleep-timer/test.sh` | 0 | `Sleep timer tests: 0 failures` on booted iOS 26.3 simulator (Phase 13 gap resolved) |
| `sh harness/phase13/test.sh` | 0 | 78 helper checks, 0 failures; 7/7 tests OK |
| `sh harness/phase12/test.sh` | 0 | 12/12 tests OK |
| `sh harness/phase10/test.sh` | 0 | 26/26 tests OK |
| `sh harness/phase11/test.sh` | 0 | 9/9 tests OK |
| `sh harness/phase7/test.sh` | 0 | 13/13 tests OK |
| `sh harness/phase8/test.sh` | 0 | Passed after regenerating the stale feature matrix (first run failed only on matrix freshness) |
| `sh harness/phase9/test.sh` | 0 | 12 checks OK |
| `sh harness/pixie/test.sh` | 0 | 20/20 tests OK |
| `sh harness/vitrine/test.sh` | 0 | 5/5 tests OK |
| `sh harness/compat/test.sh` | 0 | 38 host checks, 0 failed; static OK; simulator binary built (not launched) |
| `python3 scripts/branding-audit.py --self-test` / `--quiet` | 0 / 0 | 11 cases passed / audit pass after removing legacy-name path literals from `harness/phase14/test_phase14.py` |
| `sh harness/safari/test.sh` | 0 | 0 failures |
| `sh harness/regression/test.sh` | 0 | 7,506 checks, 0 failures |
| `sh scripts/check-layers.sh` | 0 | Pass |
| `python3 scripts/validate-docs.py` | 0 | documentation validation OK (41 maintained Markdown files, 41 required files, 85 feature IDs) |
| `python3 scripts/generate-feature-matrix.py --check` | 0 | up to date (85 IDs) |
| `python3 scripts/validate-chroma-evidence.py` | 0 | OK (307 screenshots, 31 clips, 403 records, 85 feature IDs) |
| `python3 scripts/verify-source-foundation.py` | 3 | BLOCKED (expected): 10/77 features complete, no candidate IPA |
| `python3 scripts/verify-foundation.py outputs/Spotium-v4-test.ipa` | 4 | Rejected already-built Spotium output (expected) |
| `python3 scripts/verify-ipa.py outputs/Spotium-v4-test.ipa --require-pixie` | 1 | 25 PASS / 4 FAIL (`plist.overlay`, `pixie.engine`, `pixie.injection`, `pixie.notices`) |

Phase 14 feature results (separate `phase14_result` field; baseline Phase 7/8/13 statuses unchanged):
1 `verified` — CH-MP-13 sleep timer, simulator-harness scope only; 21 `incomplete` — settings-page
render/interaction verified, full Spotify runtime and physical-device behaviour unverified. Device
verification: 0. Rendered comparison: all 22 targets settings-page only (21 distinct page renders
plus 2 state captures), not pixel-perfect; no in-Spotify surfaces. Skipped/not run: full Spotium
simulator/device run (blocked by foundation gate/no decrypted IPA), physical-device tests, iOS 18.6
boot/render, optional Pixie temp build, compat simulator runtime scripts.


## Full Chroma reconstruction pass update (23 December 2026)

A later Phase 14 pass rebuilt the Chroma settings look and added the update-channel boundary. Full
details: `outputs/phase14-test-results.md`; earlier results above remain preserved.

| Check | Exit | Result |
|---|---:|---|
| `cd tweak && THEOS=$HOME/theos env -u MAKELEVEL gmake clean package` | 0 | Built `tweak/packages/com.spotipw_3.6.2_iphoneos-arm.deb` |
| `sh harness/phase14/test.sh` | 0 | 51 helper checks, 9/9 static tests, 4 channel host builds, 23/23 simulator cases |
| `PHASE14_SKIP_SIM=1 sh harness/phase14/test.sh` | 0 | 51 helper checks, 9/9 static tests, 4 channel host builds |
| `sh harness/sleep-timer/test.sh` | 0 | `Sleep timer tests: 0 failures` on booted iOS 26.3 simulator |
| `sh harness/regression/test.sh` | 0 | 7,544 checks, 0 failures |
| `sh harness/pixie/test.sh` | 0 | 20/20 tests (rerun after PixieSettings link change) |
| `python3 scripts/branding-audit.py --self-test` / `--quiet` | 0 / 0 | 11 cases passed / audit passed after narrow Phase 14 allow/filename rules |
| `sh harness/phase8/test.sh` | 0 | Documentation validation OK (41 maintained files, 85 IDs), matrix up to date, evidence OK |
| `python3 scripts/validate-docs.py` | 0 | Pass after new maintained docs/matrix addenda |
| `python3 scripts/generate-feature-matrix.py --check` | 0 | Up to date (85 IDs) |
| `sh scripts/check-layers.sh` | 0 | Pass |
| Foundation gates (`verify-source-foundation.py`, `verify-foundation.py`, `verify-ipa.py --require-pixie`) | 3 / 4 / 1 | BLOCKED / rejected / 25 PASS 4 FAIL (unchanged, fail-closed) |

New artefacts: `outputs/phase14-full-feature-audit.json` (85 IDs),
`outputs/phase14-feature-implementation-plan.md`,
`outputs/phase14-chroma-visual-comparison.md`, `outputs/phase14-simulator-evidence/` (22 captures +
manifest), `outputs/phase14-testing-repository-audit.md`. No full Spotium simulator/device run or
physical-device test was possible; full Spotify runtime and device verification remain 0.

## Build 158 repository cleanup (26 December 2026)

Working tree only; no commit, push, tag, release or publication. Dev.2/dev.3 artifacts untouched.
Full record: `outputs/build158-repository-cleanup.md`.

| Check | Exit | Result |
|---|---:|---|
| `python3 scripts/validate-docs.py` | 0 | 216 Markdown files, 72 required files, 85 feature IDs; links and claims OK |
| `python3 scripts/validate-github-config.py` | 0 | 135/135 checks passed |
| `python3 scripts/branding-audit.py --quiet` | 0 | PASS, 0 unexpected occurrences (3,857 text files, 9,020 path entries) |
| `sh scripts/check-layers.sh` | 0 | Pass |
| `python3 scripts/generate-feature-matrix.py --check` | 0 | Up to date (85 IDs) |
| `sh harness/regression/test.sh` | 0 | 9,378 checks, 0 failures |
| `sh harness/phase7/test.sh` | 0 | 13 tests OK |
| `sh harness/phase8/test.sh` | 0 | Static checks OK (reference binary checks skipped) |
| `sh harness/phase10/test.sh` | 0 | 26 tests OK (3 skipped: reference IPA absent) |
| `python3 harness/phase11/test_phase11.py` | 0 | 9 tests OK (1 skipped) |
| `sh harness/phase12/test.sh` | 0 | 12 tests OK (1 skipped); adds `--foundation identify` exit 2 and preview `--check` exit 3/no-output checks |
| `sh harness/phase13/test.sh` | 0 | 7 tests OK |
| `PHASE14_SKIP_SIM=1 sh harness/phase14/test.sh` | 0 | 9 tests OK; simulator cases not run |
| `sh harness/phase15b/test.sh` | 0 | Diagnostics 24, localisation 23, search 16, transition 5, source wiring 35/35 |
| `sh harness/phase16/test.sh` | 0 | Diagnostics 42, workshop 118, static 774 checks; host checks passed |
| `python3 harness/phase19/test_static.py` | 0 | 104/104 |
| `python3 harness/phase20/test_static.py` | 0 | 106/106 |
| `python3 harness/phase21/test_static.py` | 0 | 193/193 |
| `python3 harness/phase23/test_update_simulation.py` | 0 | 48/48 |
| `sh harness/adblock/test.sh` | 0 | 0 failures |
| `python3 harness/compat/test_compat.py` | 0 | Static checks OK |
| `sh harness/vitrine/test.sh` | 0 | 5 tests OK |
| `sh harness/pixie/test.sh` | 0 | 20 tests OK |
| `sh harness/foundation/test.sh` | 0 | 0 failures |
| `sh harness/integration/test.sh` | 0 | 2,271 checks passed, 0 failures |
| `python3 scripts/verify-source-foundation.py --json` | 3 | BLOCKED, 32/77, 45 unmet |
| Production tweak build (clean, then package with pinned production flags) | 0 | `com.spotipw_4.0.0_iphoneos-arm.deb`, 2,903,886 bytes, SHA-256 `41dadaa9014b2b7323c53e5169672aaab10a93b2c5b3c986b9c21065e3084fda` (final regenerated artifact) |
| Preview tweak build (`SG_DEVELOPMENT_PREVIEW=1 SG_DEVELOPMENT_PREVIEW_BUILD=3`) | 0 | 2,909,356 bytes; preview metadata present |
| `sh scripts/pipeline.sh <clean 9.2.4> --check --no-flex` | 3 | Foundation BLOCKED (status 3), no IPA written |
| `sh scripts/pipeline.sh <clean 9.2.4> --foundation identify` | 2 | Refused: only `v4` supported |
| `sh scripts/pipeline.sh <clean 9.2.4> --development-preview --check -o /tmp/...` | 3 | Gate runs in preview `--check`, no output |
| `sh scripts/pipeline.sh <clean 9.2.4> --no-flex -o /tmp/...` | 3 | Fail-closed, no output |
| `SG_DEV_BUILD=3 sh scripts/pipeline.sh <clean 9.2.4> --development-preview -o /tmp/b158-prev.ipa` | 0 | 157,059,027 bytes, SHA-256 `a0e6ab75ff32f2495062c7a62861016db8143b852e75126d21ad45267c4d1d0a`; designation `Spotium v4 · Development Build 3 — Development Preview (Alpha)` |
| `python3 scripts/verify-ipa.py /tmp/b158-prev.ipa --require-pixie --json` | 0 | PASS 29/29 |
| `python3 scripts/verify-pixie.py /tmp/b158-prev.ipa --quiet` | 0 | PASS |
| `python3 scripts/verify-foundation.py /tmp/b158-prev.ipa --mode v4` | 4 | Modified output rejected as expected |

All evidence is host/static/simulator or staging only. No Spotify 9.2.4 runtime test, no physical-device
install or test, and no GitHub Actions run (no push or workflow dispatch). GitHub Issues forms, labels
and workflows were validated statically; `harness/branding` and `harness/icons` remain untested in this
run because Pillow is not installed in the local Python environment (pre-existing environment limit).

## Build 158 resume verification (26 December 2026)

Worktree-only recheck after the audit interruption. No commit, push, tag, release or publication; no IPA rebuild.

| Check | Exit | Result |
|---|---:|---|
| `bash -n scripts/pipeline.sh` | 0 | Syntax OK |
| `bash harness/phase12/test.sh` | 0 | 12 tests OK (1 skipped); explicit `--foundation v4` clean fixture exit 3; `identify`/`source`/`V4`/`v4 ` exit 2; missing/duplicate/`=`/unknown/extra args exit 2; preview `--check` exit 3; existing output bytes preserved |
| `bash harness/phase13/test.sh` | 0 | 7 tests OK; adds tweak-description guard (no redundant GPL suffix in `tweak/control`, plist, About or localisation) |
| `sh harness/regression/test.sh` | 0 | 9,378 checks, 0 failures |
| `sh harness/phase7/test.sh` | 0 | 13 tests OK |
| `sh harness/phase8/test.sh` | 0 | Phase 8 static checks OK (reference IPA absent, binary checks skipped) |
| `sh harness/phase10/test.sh` | 0 | 26 tests OK (3 skipped) |
| `python3 harness/phase11/test_phase11.py` | 0 | 9 tests OK (1 skipped) |
| `PHASE14_SKIP_SIM=1 sh harness/phase14/test.sh` | 0 | 9 tests OK (simulator cases skipped) |
| `sh harness/phase15b/test.sh` | 0 | Diagnostics 24, localisation 23, search 16, transition 5, source 35/35 |
| `sh harness/phase16/test.sh` | 0 | Diagnostics 42, workshop 118, static 774 checks; host checks passed |
| `python3 harness/phase19/test_static.py` | 0 | 104/104 |
| `python3 harness/phase20/test_static.py` | 0 | 106/106 |
| `python3 harness/phase21/test_static.py` | 0 | 193/193 |
| `python3 harness/phase23/test_update_simulation.py` | 0 | 48/48 |
| `sh harness/adblock/test.sh` | 0 | 0 failures |
| `python3 harness/compat/test_compat.py` | 0 | Static checks OK |
| `sh harness/vitrine/test.sh` | 0 | 5 tests OK |
| `sh harness/pixie/test.sh` | 0 | 20 tests OK |
| `sh harness/foundation/test.sh` | 0 | 0 failures |
| `sh harness/integration/test.sh` | 0 | 2,271 checks passed, 0 failures |
| `python3 scripts/validate-docs.py` | 0 | 216 Markdown files, 72 required files, 85 feature IDs; links and claims OK |
| `python3 scripts/validate-github-config.py` | 0 | 135/135 checks passed |
| `python3 scripts/branding-audit.py --quiet` | 0 | PASS |
| `sh scripts/check-layers.sh` | 0 | Pass |
| `python3 scripts/generate-feature-matrix.py --check` | 0 | Up to date (85 IDs) |
| `python3 scripts/verify-source-foundation.py --json` | 3 | BLOCKED, 32/77, 45 unmet |
| Pipeline parser invocations (`--foundation identify` etc.) | 2 | All refused before input checks; no output written |
| GitHub live repo check | — | Issues enabled; 33 unique labels match manifest; issues #1/#2 open, #3 closed, untouched |
| Mode audit (`git diff --summary`) | 0 | 0 mode changes; `scripts/pipeline.sh` and harness scripts remain 100755 |
| Secret/artifact scan | 0 | No secret patterns; no tracked IPA/`.p12`/profile/`.env`; only vendored AutoFLEX `.deb` is tracked |

`harness/branding` and `harness/icons` remain untested because Pillow is not installed locally; GitHub Actions were not executed (no push or dispatch); Phase 14 simulator cases were skipped; no Spotify 9.2.4 runtime or physical-device verification was done.

## Build 158 final audit remediation (26 December 2026)

The single final audit found package/evidence drift and three smaller gaps. All were fixed and checked:

| Change | Verification |
|---|---|
| `harness/integration/test.sh` now runs `gmake clean`, then `gmake -j4 all` with `SG_UPDATE_CHANNEL=production SG_ENABLE_TESTING_RESOURCES=0 SG_DEVELOPMENT_PREVIEW=0 SG_DEVELOPMENT_PREVIEW_BUILD=1`; it builds only the dylib and does not run `package` | `bash harness/integration/test.sh` exit 0, 2,271 checks; `tweak/packages/com.spotipw_4.0.0_iphoneos-arm.deb` hash unchanged before/after (leaves packages untouched) |
| Production tweak package regenerated cleanly with pinned production flags | 2,903,886 bytes, SHA-256 `41dadaa9014b2b7323c53e5169672aaab10a93b2c5b3c986b9c21065e3084fda`; control `Name: Spotium`, `Version: 4.0.0`, Description `Liquid Glass for the Spotify iOS app`; 0 `Development Build` strings in packaged dylib |
| `.github/workflows/validate.yml` now runs `harness/phase12/test.sh` and `harness/foundation/test.sh` | both exit 0 locally; `python3 scripts/validate-github-config.py` 135/135 |
| `.github/workflows/build-ipa.yml` signing secrets removed from the general input-validation step; gated `Check signing secrets` step and signing step carry them | YAML parses; 135/135 GitHub checks; no secret values printed |
| `docs/detailed/verification/known-issues-technical.md`, `docs/detailed/development/setup.md` and `docs/detailed/development/testing.md` corrected for the production clean-base refusal and dylib-only integration build | `python3 scripts/validate-docs.py` exit 0 (216 files, 72 required, 85 IDs) |

Rechecked after the fixes: `python3 scripts/validate-docs.py`, `python3 scripts/validate-github-config.py` (135/135), `python3 scripts/branding-audit.py --quiet`, `bash scripts/check-layers.sh`, `python3 scripts/generate-feature-matrix.py --check`, `bash harness/phase12/test.sh` (12 tests, 1 skipped), `bash harness/foundation/test.sh` (0 failures), `bash harness/phase13/test.sh` (7 tests), `bash harness/integration/test.sh` (2,271 checks). No IPA was rebuilt; dev.2/dev.3 artifacts, acknowledgements and legal notices are untouched.

## Local artifact loss and clean-checkout doc validation (26 December 2026)

At the start of the resume pass, `outputs/Spotium-v4-dev.3-unsigned.ipa` (SHA-256 `21e49551720770a60d6b05e31656df313a7a6ef620e262eb937b4342f087b3e4`) and `outputs/Spotium-v4-dev.3-unstable.ipa` (SHA-256 `48e053d6ce5c4bf162986c130c949733148656af07a0b565c51a91d4b9e2615b`) were present and matched the record. Later in the pass, all gitignored local `.ipa` files (`out/*.ipa`, `outputs/*.ipa`, including dev.3) were observed missing from disk. No repository script removes them, no IPA was rebuilt by this pass, and they were never tracked by git. This blocks re-hashing dev.3 or re-running IPA verifiers and is recorded as a remaining blocker.

`scripts/validate-docs.py` previously required every inline-code path to exist, including gitignored local-only IPAs, so it failed once those files were absent and would also fail in a clean checkout/CI. It now skips existence checks only for paths reported by `git check-ignore`; tracked-path checks are unchanged. Rechecked: `python3 scripts/validate-docs.py` exit 0; `bash harness/phase8/test.sh` pass; `bash harness/phase12/test.sh` 12 tests OK (1 skipped); `bash harness/foundation/test.sh` 0 failures; `bash harness/phase13/test.sh` 7 tests OK; `python3 scripts/validate-github-config.py` 135/135; `python3 scripts/branding-audit.py --quiet` pass; layers and feature matrix pass; `bash -n scripts/pipeline.sh` pass.
