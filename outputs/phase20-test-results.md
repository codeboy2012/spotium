# Phase 20 — Test results

Date: 2026-12-24. Host: macOS (darwin, x86_64 host), booted iOS 26.3 simulator `iPhone 16e`
(UDID `8DAE7A45-D729-4B0B-8798-F5EF893A55B2`), arm64 production/preview tweak builds for iOS.
No test in this table is Spotify-runtime or physical-device verification.

## Phase 20 targeted suites

| Suite / command | Result | Evidence |
|---|---|---|
| `sh harness/phase20/test.sh` (exit 0) | **PASS** | Static **106/106**; compiled production update policy **53/53**; compiled development-preview update policy **119/119**; compiled cache/state isolation probe **PASS** (preview and production `releases`/`checked`/`told` never collide); per-song memory **48/48**; simulator reverb/preset restore **20/20**; live preview GitHub check **15/15** |
| `env PHASE19_OFFLINE=0 sh harness/phase19/test.sh` (exit 0) | **PASS** | Phase 19 static **98/98**; parser **51/51** production + **51/51** preview; per-song **48/48**; localization **10/10**; reverb **20/20**; banner layout **60/60** default + **60/60** Accessibility XXXL; live GitHub check **8/8** |
| `python3 scripts/phase20-roadmap-audit.py` (exit 0) | **PASS** | Roadmap audit **20/20** checks; output regenerated (`-check` style freshness covered by rerun; script writes deterministic JSON/Markdown) |
| `python3 scripts/generate-feature-matrix.py --check` (exit 0) | **PASS** | `feature-matrix.md is up to date (85 IDs)` |
| `python3 scripts/validate-docs.py` (exit 0; rerun after audit fixes and audit report) | **PASS** | `documentation validation OK: 41 maintained Markdown files, 41 required files, 85 feature IDs, no broken links or unsupported claims` |
| `sh harness/phase8/test.sh` (exit 0; rerun after audit fixes and audit report) | **PASS** | Ends `Phase 8 checks: OK`; docs validator, matrix freshness, branding audit, Python compile, intake/evidence/stats/edge/migration checks and 9.2.4 reference checks |
| `python3 scripts/branding-audit.py --quiet` (exit 0; rerun after audit fixes) | **PASS** | Branding audit exit 0 with the narrow Phase 20 historical-reference rule for roadmap/test tooling |

### Phase 20 test inventory (exact checks)

- `harness/phase20/test_static.py`: 106/106 checks (includes Phase 20 feature-status accounting and 77-requirement consistency).
- `harness/phase20/update_policy_main.m` production: 53/53 checks; preview: 119/119 checks. Covers all
  16 required cases, release/asset validation rules, HTTP 403/429/404 handling, malformed JSON,
  sorting, labels, cache-entry policy and production preview stubs.
- `harness/phase20/cache_probe.m`: compiled production + preview binaries read/write only their own
  namespace; cross-reads absent; values preserved.
- Live `harness/phase20/live_update_check.py`: 15/15 read-only checks; authenticated GitHub API
  (token via `git credential fill`, never printed); temporary prerelease id `495732370`
  `v3.6.2-dev.1-preview` is `prerelease=true`, `draft=false`, 0 assets; compiled preview parser
  `valid=1 offered=0 reason=missing_ipa_asset expected=Spotium-3.6.2-dev.1-unstable.ipa`; production
  parser `valid=1 offered=0`; `/releases/latest` HTTP 404. No IPA uploaded, no download claimed.
- Per-song audio: `harness/phase19/per_song_main.m` 48/48 (save/restore/migration/invalid/master
  switch/cross-song isolation/500-entry deterministic pruning); `harness/phase19/reverb_restore_main.m`
  20/20 on simulator (clamp 0..8, master and reverb switch preservation, legacy entry behavior).
- Banner/warning layout: 60/60 default and 60/60 Accessibility XXXL (Phase 19 simulator harness).
- Localization: 10/10 Phase 19 plus Phase 15B 23/23.

## Full regression batch

A temporary local batch script (not committed) ran each suite with separate temporary logs. Aggregate
result: **all suites pass after the two fixes below**.

| Suite | Command | Exit | Summary |
|---|---|---:|---|
| Phase 19 | `env PHASE19_OFFLINE=0 sh harness/phase19/test.sh` | 0 | See above; live 8/8 |
| Phase 20 | `sh harness/phase20/test.sh` | 0 | See above; live 15/15 |
| Roadmap | `python3 scripts/phase20-roadmap-audit.py` | 0 | 20/20 audit checks |
| Matrix check | `python3 scripts/generate-feature-matrix.py --check` | 0 | 85 IDs up to date |
| Phase 7 | `sh harness/phase7/test.sh` | 0 | 13/13 tests OK (host + static audio/AI/stats/intake checks) |
| Phase 13 | `sh harness/phase13/test.sh` | 0 | 78 helper checks, 0 failures; 7/7 tests OK |
| Phase 14 | `sh harness/phase14/test.sh` (rerun after fixes) | 0 | 51 helper checks; 9/9 unit/static/audit tests OK; production/testing/testing+resources/unknown/preview channel host binaries pass; simulator **40/40** cases passed, 0 failures |
| Phase 15B | `sh harness/phase15b/test.sh` | 0 | diagnostics 24 (0 failures), localization 23 (0), search 16 (0), transition 5 (0), source 35/35 |
| Phase 16 | `sh harness/phase16/test.sh` | 0 | Workshop 118 (0 failures), diagnostics 42 (0), static 773 checks passed |
| Phase 17 | `sh harness/phase17/test.sh` | 0 | static 401 checks, 20 features, 0 failures; pasted/imported lyrics 42 checks, 0 failures; head detector 0 failures; Safari content 0 failures; guard tests 0 failures |
| Phase 18 | `sh harness/phase18/test.sh` | 0 | static 92 checks, 2 features, 0 failures; flag table 3 checks, 0 failures; seed 8 checks, 0 failures; Local Files harness 105 checks, 0 failures |
| Local Files | `sh harness/local-files/test.sh` | 0 | Local Files tests 0 failures (105 `ok:` checks) |
| Regression | `sh harness/regression/test.sh` | 0 | **8,782 checks, 0 failures** |
| Compat | `sh harness/compat/test.sh` | 0 | static checks OK; compat host **38 checks, 0 failed**; simulator test build OK |
| Pixie | `sh harness/pixie/test.sh` | 0 | **20/20** tests OK (includes Swift SQLite offline-store build/test, Pixie host glue, verifier failure modes) |
| Lyrics LRC | `sh harness/lyrics/test-lrc.sh` | 0 | LRC tests 0 failures (43 `ok:` checks; simulator) |
| Lyrics romanise | `sh harness/lyrics/test-romanise.sh` | 0 | Romanise tests 0 failures (24 `ok:` checks) |
| Shader | `sh harness/shader/test.sh` (rerun after fixes) | 0 | 66 host checks 0 failed; 130 static checks 0 failed; simulator selftest 61 checks 0 failed; 12/12 screenshot files, pairwise diffs pass |

## Independent audit fixes

One `freebuff_auditor` review found no Critical or High issues and three Medium issues, all fixed
before publication (details: `outputs/phase20-independent-audit.md`):

1. **Malformed-type crashes:** production `draft`/`prerelease` and cached `isDevelopmentPreview`
   values now use type-safe boolean parsing; malformed array/dictionary/string/null values fail
   closed without raising. New fixtures cover both builds (production policy 40→53 checks; preview
   98→119 checks; malformed flag fixtures run in both).
2. **Canonical preview tags:** preview tags/versions now require exact lowercase
   `vX.Y.Z-dev.N-preview`/`X.Y.Z-dev.N` with no leading zeros and bounded digits; added
   non-canonical rejection fixtures and a cache-policy round-trip check.
3. **Feature-status accounting:** corrected `phase20-feature-status.json` required-77
   `blocked_authorization` breakdown from 14 to 10 (all-85 count 14 kept separate); static checks
   now enforce the 32/45 sum and 77-row feature accounting.
4. Low fixes: removed dead `SGUpdateChannelPolicy`; live check requires non-draft marked
   prerelease and computes expected asset from the discovered tag; roadmap duplicate check now
   independently preserves inventory entries and recomputes duplicate groups; doc/feature-matrix
   corrections; local absolute paths replaced with placeholders; final clean production build
   scan captured (dylib SHA-256 `ebfa4d81bbd78e630abe40041b99a623df2e450aa625b39b6fedb10e226f159c`,
   all seven preview strings absent, production endpoint present); docs validation and Phase 8
   rerun passed; Phase 14 (51 helper, 9/9 static, 40/40 simulator) and Shader (66 host, 130 static,
   61 selftest, 12/12 screenshots) were rerun after the parser harness rebuild and fixes and passed.
   No verifier, threshold or required test was weakened.

## Failures found and fixes

1. **Phase 14 static assertion false positive.** During the batch,
   `test_chroma_reconstruction_and_channel_boundary_present` failed because it used
   `assertNotIn("codeboy2012/spotium", update_m)`, which matched a prose comment in `Update.m` rather
   than an executable endpoint. The assertion was narrowed to check that no quoted preview base URL
   or repository literal is present in executable string form, while the channel-boundary compiled
   host tests (production, testing, testing+resources, unknown, preview) still run. No runtime check
   was removed; the channel boundary remains enforced by compiled binaries and quoted-URL checks.
2. **Harness link failure after `LookPages.m` gained release-label formatting.**
   `harness/phase14/build.sh` and `harness/shader/build.sh` compile the real `LookPages.m` and
   `UpdateChannel.m` but previously linked Phase 14 stubs that did not define the new production
   symbols `SGUpdateReleaseLabel`/policy helpers. Both simulator builds failed with
   `Undefined symbols ... _SGUpdateReleaseLabel`. Fixed by linking the real production
   `tweak/Sources/App/About/UpdateParser.m` into both harness build scripts. No production code or
   test assertion was changed. Both suites were rerun in full and passed (Phase 14 40/40 simulator
   cases; Shader 66/130/61 + 12/12 screenshots).

No test was skipped, no threshold was relaxed, and no verifier was modified.

## Verifier and build results

| Command | Exit | Result |
|---|---:|---|
| `THEOS="$HOME/theos" env -u MAKELEVEL gmake -C tweak clean package SG_DEVELOPMENT_PREVIEW=0` | 0 | Production arm64 package built; final dylib 9,347,888 bytes, SHA-256 `ebfa4d81bbd78e630abe40041b99a623df2e450aa625b39b6fedb10e226f159c`; production endpoint present (1); preview marker/label/repo/cache strings ABSENT |
| `scripts/pipeline.sh <clean 9.2.4 IPA> --development-preview` | 0 | Development preview IPA built: 157,023,786 bytes, SHA-256 `b22933bd73fe861951928643f7f851ec5ab33b4835d4b748bce3a0466fab16b5` |
| `python3 scripts/verify-ipa.py outputs/Spotium-3.6.2-dev.1-unstable.ipa --require-pixie --report outputs/phase20-ipa-verification.json` | 0 | **29/29 PASS** |
| `python3 scripts/verify-pixie.py outputs/Spotium-3.6.2-dev.1-unstable.ipa` | 0 | PASS — probe 2,234,512 bytes, arm64, 9 exports, UUID `D7A6A3AE-1B3A-3F7C-9F90-29D39340D28E` |
| `python3 scripts/verify-source-foundation.py --ipa outputs/Spotium-3.6.2-dev.1-unstable.ipa --json` | 3 | **BLOCKED** — 10 PASS / 1 BLOCKED / 0 FAIL; 32/77 complete, 45 unmet |
| `python3 scripts/verify-foundation.py outputs/Spotium-3.6.2-dev.1-unstable.ipa` | 4 | Refused (modified output; expected) |
| `python3 scripts/verify-foundation.py <clean 9.2.4 IPA>` | 3 | BLOCKED (no authorized foundation; expected) |

## Not run / limitations

- **No Spotify 9.2.4 runtime test** and **no physical-device test** were run. Host, static and
  simulator tests cannot verify hook ABI, audio output, lyrics sync, Local Files, Live Activity,
  Workshop rendering, in-app update UI/network behavior or Pixie probe loading inside Spotify.
- No live asset download test was possible: the live prerelease has 0 assets. Asset acceptance is
  fixture-tested only. No IPA was uploaded or published.
- No distribution-signed release artifact was built; the development IPA is ad-hoc/testing signed.
- The development-preview channel only functions when compiled with `SG_DEVELOPMENT_PREVIEW=1`;
  production retains the existing stable-only endpoint and cache behavior.
- Roadmap/roadmap test checks verify catalog structure/attribution, not feature behavior in Spotify.
