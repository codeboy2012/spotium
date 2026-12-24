# Phase 9 — Spotify 9.2.4 build pipeline audit

Date: 22 December 2026. Working tree only. Host: macOS 26.7.3, x86_64. No commit, push, tag or
release was made. No IPA was produced and `outputs/Spotium-v4-test.ipa` was not changed.

## 1. Result in one paragraph

The Phase 8 statement that "no clean 9.2.4 IPA is available" is **not accurate**. A clean Spotify
9.2.4 IPA is present at `~/Downloads/SpotifyIPAs/com.spotify.client_v9.2.4_und3fined.ipa`
(165,540,314 bytes, SHA-256 `0cbca7e6761c71cb98ce87fd0d0f427d043a2c462842f7c581358ed587cf9793`). It is
not in the repository or `ipa/` folder. `scripts/verify-foundation.py --mode identify` classifies it
as `clean-spotify` (9.2.4, build 920402656, `integration: not-a-chroma-foundation`) and **exit 3**
in `--mode v4`. The real blocker is the v4 gate contract: it accepts only an authorized, buildable
Chroma foundation, and no Chroma 9.2.4 source or source-carrying kit exists in this workspace (both
Chroma 1.2.0 for 9.2.4 and Chroma 1.3.0 for 9.2.8 exist only as compiled binaries). The gate was
not bypassed. The pipeline itself was hardened and given a read-only `--check` preflight; the
Pixie 1.5 engine build and `scripts/verify-pixie.py` were exercised on temporary copies of the
Spotium test IPA and passed for the 9.2.4 target profile.

## 2. Input inventory and classification

| Input | Size (bytes) | SHA-256 | Classification (`verify-foundation.py`) | v4 gate |
|---|---:|---|---|---:|
| `~/Downloads/SpotifyIPAs/com.spotify.client_v9.2.4_und3fined.ipa` (clean Spotify 9.2.4) | 165,540,314 | `0cbca7e6761c71cb98ce87fd0d0f427d043a2c462842f7c581358ed587cf9793` | `clean-spotify`, Spotify 9.2.4 (920402656), `not-a-chroma-foundation` | exit 3 |
| `outputs/Spotium-v4-test.ipa` | 155,270,196 | `9a613853649ecd685626bb0ed3ac96bc3f08102559c6a95d4e4f8878fe863c00` | `spotium-output`, `already-built`, spotifyglass.dylib SHA-256 `9bebbd46…` | exit 4 |
| Chroma 1.2.0 reference IPA/kit (9.2.4) | — | spotifyglass.dylib `73dfc87e…` | `chroma-1.2.0`, `blocked-compiled-only` | exit 5 |
| Chroma 1.3.0 reference IPA (9.2.8) | — | spotifyglass.dylib `597068a7…` / `72802066…` | `chroma-1.3.0`, `blocked-compiled-only` | exit 5 |

The clean 9.2.4 IPA is an external reference under `~/Downloads/SpotifyIPAs/` per
`outputs/chroma-foundation-audit.md`. It was read only; the pipeline attempt was pointed at a
`/tmp` output path.

Commands run:

```sh
python3 scripts/verify-foundation.py outputs/Spotium-v4-test.ipa            # exit 4 (expected)
sh scripts/pipeline.sh "$HOME/Downloads/SpotifyIPAs/com.spotify.client_v9.2.4_und3fined.ipa" \
  --no-flex -o /tmp/spotium-phase9/p9-should-not-build.ipa                # exit 3, no output file
sh scripts/pipeline.sh "$HOME/Downloads/SpotifyIPAs/com.spotify.client_v9.2.4_und3fined.ipa" --check
                                                                           # exit 3, preflight table only
```

The clean-input attempt printed:

```text
Foundation check FAILED: …/com.spotify.client_v9.2.4_und3fined.ipa is clean Spotify 9.2.4 (920402656) with no Chroma foundation.
Spotium v4 requires a verified Chroma foundation; a stock Spotify IPA with the current Spotium tweak is not acceptable.
The base itself is clean and readable; the v4 gate refuses it by policy. To pass, supply an authorized, buildable Chroma foundation for Spotify 9.2.4 (source or a source-carrying kit), not a compiled-only IPA or kit.
No IPA was built.
refusing to build: foundation verification failed (status 3)
```

`ls /tmp/spotium-phase9/p9-should-not-build.ipa` confirmed no file was created.

## 3. The precise missing prerequisite

**Missing:** an authorized, buildable Chroma foundation for Spotify 9.2.4 — a source tree, or a
foundation kit that carries buildable source — which the v4 gate can recognize as an accepted
foundation and into which the current Spotium tweak can be merged without overwriting Chroma's
compiled `spotifyglass.dylib`.

Evidence that would satisfy it:

1. **Provenance and authorization:** the foundation is supplied by the owner/rights holder with
   permission to build and combine it, and its license terms are compatible with the GPL-3.0
   Pixie/Vitrine code and the root license situation (or the license conflict is resolved
   separately).
2. **Buildable source for 9.2.4:** source matching Spotify 9.2.4 (build 920402656), with a
   reproducible build path and the resulting artifact's identity (hashes, version, bundled
   dylibs/helpers/extensions).
3. **Gate contract:** either the new source-carrying foundation is added to
   `scripts/verify-foundation.py` as an accepted v4 base with deterministic classification tests,
   or the project owner explicitly changes the v4 gate contract and this record is updated. A clean
   stock IPA alone does not satisfy v4 ("stock Spotify + Spotium tweak is not acceptable").

Compiled-only Chroma 1.2.0 cannot be merged: the available kit contains only compiled binaries,
its `spotifyglass.dylib` collides with Spotium's, and there is no source from which to build a
combined foundation.

## 4. Stage-by-stage pipeline audit

`scripts/pipeline.sh` is the full IPA pipeline; `tweak/Makefile` builds the tweak package only.
Stages below are in pipeline order. "Reached" means the stage was executed in this phase.

| Stage | Implementation | Phase 9 status | Findings / gaps |
|---|---|---|---|
| IPA discovery | Input path argument (Makefile finds `ipa/*.ipa`); output default `out/Spotium-$MOD_VERSION.ipa` | Hardened | No automatic discovery of IPAs outside `ipa/`; an explicit path is required, which is deliberate. Output default naming preserved. |
| Output safety | `realpath` input/output comparison, directory check, `mktemp -d` stage in output directory, publish only after all checks | Fixed + tested | Added refusal when output equals input, is a directory, staged IPA is empty, or input SHA-256 changes during the build. |
| Pixie source preflight | One required-path list (`vendor/vitrine-pixie/LICENSE`, tools, `src/`, `targets/`, `scripts/pixie-report.py`, `scripts/verify-pixie.py`) drives both the fail-fast check and the `--check` table | Fixed + tested | A real build stops before the foundation check and compilation when a path is missing; `--check` still prints the full preflight table and marks `Pixie sources: MISSING` with a non-zero status; `--no-pixie` diagnostic path skips the check with a warning. |
| Input validation | `verify-foundation.py` (zip readability, one `Payload/*.app`, Info.plist dictionary, bundle id `com.spotify.client`, `Spotify` executable, version/build, dylibs, extensions, icon markers); `plistlib`-based | Fixed + tested | Non-dictionary Info.plist or malformed `CFBundleIcons`/`CFBundlePrimaryIcon`/`CFBundleAlternateIcons` returns `not-spotify` (exit 2) instead of raising; error messages say "No IPA was built." |
| Foundation gate (`--foundation v4`) | `verify-foundation.py --mode v4` before compile/packaging | Unchanged policy; messages clarified | Exit 3 for clean 9.2.4/9.2.8; exit 4 for `outputs/Spotium-v4-test.ipa` and modified/unknown; exit 5 for compiled-only Chroma. Clean 9.2.4 error now names the required buildable Chroma 9.2.4 foundation. |
| Extraction / app identification | `unzip` lists `Payload/*.app/`; `CFBundleShortVersionString` read with `plutil` | Fixed + tested | Empty or unreadable version now exits 2 with a specific message; the earlier silent failure path is removed. |
| Mach-O architecture checks | Indirect: target is always arm64; cyan injects arm64 tweak/engine; `verify-pixie.py` checks the probe is arm64; no pre-build main-binary architecture check | Not reached past gate | A standalone pre-build check of the Spotify executable's architectures is not present. The 9.2.4 clean IPA executable is arm64 per the Pixie builder and prior records. Adding a deterministic preflight arch check is a follow-up (section 6). |
| Symbol / selector discovery | `scripts/extract-flags.py` generates gitignored `tweak/Sources/Shared/Flags/SGFlagList.m` from the input IPA when absent; Pixie `select_target.py` discovers target/UUID; static host-class checks in `harness/pixie` and `harness/phase7` against reference binaries | Verified on references | `SGFlagList.m` generation succeeded earlier from 9.2.4 (2,504 flags). `select_target.py` discovered `d7a6a3ae1b3a3f7c9f9029d39340d28e` on the 9.2.4 input. |
| Compatibility-profile selection | `Core/SGSpotifySupport.h` exact 9.2.4/9.1.90/other; `select_target.py` profile for 9.2.4, exit 3 for 9.2.8; 9.1.90 profile legacy | Unchanged | 9.2.8 remains unsupported/fail-closed at the pipeline and target selector. A manual load outside the pipeline only warns (see `outputs/phase9-runtime-readiness.md`). |
| Patch application | `cyan -i <in> -o <out> -f <deb/flex> -l plist/liquid-glass.plist -w -s --overwrite`; icons via `cyan -k`; extensions: Live Activity, Safari `SpotifyGlassLinks.appex`, App Groups shim | Not reached past gate | Pipeline builds live-activity/safari extensions only when `swiftc`/`clang` for iphoneos are available; it logs and continues without them. Not changed in Phase 9. |
| Spotify executable / widget patching | `scripts/insert-dylib.py` adds `@rpath/SpotifyGlassAppGroups.dylib` to the widget executable and re-signs it; `scripts/merge-appintents.py` merges App Intents metadata | Not reached past gate | `outputs/Spotium-v4-test.ipa` was built earlier with these stages; Phase 9 did not rerun them. |
| Pixie engine compilation | Preflight → `select_target.py` → `build_vitrine_9190.py` with target profile → `pixie-report.py` → `verify-pixie.py` | Exercised on temp copies | `sh harness/pixie/test-build.sh` passed on a temp copy of `outputs/Spotium-v4-test.ipa` (see section 5). Canonical pipeline still cannot reach this stage because of the gate. |
| Dylib injection | cyan injects tweak deb, `SpotifyAudioProbe.dylib` (Pixie builder), App Groups dylib; host/engine sharing one UUID is checked by `verify-pixie.py` | Verified on temp Pixie build only | Temp build: probe 2,234,512 bytes, arm64, 9 exports, linked `LC_LOAD_DYLIB`, UUID `D7A6A3AE-1B3A-3F7C-9F90-29D39340D28E`. |
| Resource handling | Alternate icons (`scripts/app-icons.py`, 82 discovered / 73 added / 9 skipped), plist overrides, extensions, App Intents metadata | Icons harness fixed and passing | Icon harness previously failed on a stale fixture; now passes without weakening (section 5 and `outputs/phase9-test-results.md`). |
| Repackaging | cyan repackages; widget load command patched by unzip/zip; then Pixie output replaces the staged IPA | Not reached in canonical run | Final move to `$OUT` happens only after all checks; no partial IPA under the final name. |
| Signing preparation | Output is fakesigned by cyan (`-s`); `--install` hands to `scripts/install.sh`, which needs `.signing.env`, `zsign`, `ideviceinstaller` | Not run | Signing/install remains out of scope and unavailable (no certificate/profile). Distribution remains blocked by the license conflict. |
| Final verification | `scripts/check-publishable.sh` (input SHA unchanged, staged IPA present and non-empty) before publish; `verify-pixie.py` on Pixie output; icon step failure aborts; docs mention `check-safari-ipa.py` as a separate tool | Hardened + tested | No unified post-build verification of the final IPA (zip integrity, main binary arm64, `LC_LOAD_DYLIB` for tweak dylib, App Group widget linkage, plist keys) inside `pipeline.sh`. Recommended as the next pipeline improvement once a foundation exists. |

## 5. Fixes made in Phase 9

| Fix | Source | Regression test |
|---|---|---|
| Removed a stray, uncommented line at the top of `pipeline.sh` that broke the script before argument parsing | `scripts/pipeline.sh` | `harness/phase9/test.sh` ("pipeline syntax": `bash -n scripts/pipeline.sh`); `harness/pixie/test_pixie.py::test_pipeline_wiring` |
| Output path is resolved before Pixie/build steps; refuse output == input (realpath) and output is a directory | `scripts/pipeline.sh` | `harness/foundation/test.sh` (same-file and directory guards) |
| Read-only `--check` preflight: foundation status, tool presence (`python3`, `gmake`, `ldid`, `dpkg-deb`, `cyan`, `unzip`, `plutil`, `xcrun`, iPhoneOS 26+ SDK), optional `lzma`, Pixie source presence, icon file; exits with foundation/tool status and builds nothing; one shared Pixie prerequisite list (no early exit before the table) | `scripts/pipeline.sh` | `harness/foundation/test.sh` (`--check` exit 3 and exit 2 cases); `harness/pixie/test_pixie.py::test_pipeline_preflight_missing_pixie_source` (build fail-fast and `--check` table with missing Pixie sources) |
| Clear error for unreadable/empty `CFBundleShortVersionString` instead of a bare failure | `scripts/pipeline.sh` | `harness/foundation/test.sh` (garbage zip, non-dict plist, missing version paths) |
| Refuse to publish if the input IPA's SHA-256 changed during the build, or if the staged IPA is missing/empty | `scripts/check-publishable.sh`, called by `scripts/pipeline.sh` before publish | `harness/foundation/test.sh` (changed input, empty staged, missing staged, and valid case); `harness/pixie/test_pixie.py::test_pipeline_wiring` (wiring and syntax) |
| `Info.plist` that is not a dictionary, or malformed `CFBundleIcons`/`CFBundlePrimaryIcon`/`CFBundleAlternateIcons`, now classifies as `not-spotify` (exit 2) instead of raising an exception | `scripts/verify-foundation.py` | `harness/foundation/test.sh` (non-dictionary plist and three malformed icon-field fixtures) |
| Clean 9.2.4 message now states that the base is clean, that v4 refuses it by policy, and what would satisfy the gate (authorized, buildable Chroma 9.2.4 foundation) | `scripts/verify-foundation.py` | `harness/foundation/test.sh` (message assertions) |
| Not-readable message now states "No IPA was built." | `scripts/verify-foundation.py` | `harness/foundation/test.sh` |
| Pixie build-test script kept `/tmp`-only and read-only on its base; build and verify result now recorded as Phase 9 evidence | `harness/pixie/test-build.sh` | `sh harness/pixie/test-build.sh` (not part of `test.sh`; temporary copies only) |

Earlier Phase 8 harness failures are unrelated to the pipeline script and are recorded in
`outputs/phase9-test-results.md` (icons fixture, morph hard-coded path, player/update link stubs,
audio CLI host architecture; audio-effects architecture test fixed).

## 6. Temporary Pixie engine build test (not a canonical build)

`sh harness/pixie/test-build.sh` copies `outputs/Spotium-v4-test.ipa` into `/tmp`, runs target
selection, the upstream builder with the discovered 9.2.4 target profile, `scripts/pixie-report.py`
and `scripts/verify-pixie.py`, then deletes the temporary directory.

Observed result (exit 0):

- Target selection: `Discovered target; unavailable diagnostics: queue flags, audio source graph, test-only provider lookup`; profile `d7a6a3ae1b3a3f7c9f9029d39340d28e`.
- Output IPA SHA-256 `a8907352590d3df008756dc36ca1a8834ac4856cd21fdc3de66bf2889b135803`.
- `Pixie verified: out.ipa on Spotify 9.2.4 (920402656)`; `SpotifyAudioProbe.dylib: 2234512 bytes, arm64, 9 exports`; `linked to Spotify executable: LC_LOAD_DYLIB; UUID D7A6A3AE-1B3A-3F7C-9F90-29D39340D28E`; Pixie 1.5 target profile.
- Report: `native_limits` applied, `key_request_mode` applied, `offline_backup` applied, `offline_lyrics` applied; native observation/audio export boundaries recorded; `companion_dependency` not added (profiled build redirects audio imports).

This proves the engine build/inject/verify path works on 9.2.4 on a **temporary copy of an
already-built Spotium test IPA**. It is not a canonical pipeline IPA, was not signed or installed,
and does not change the foundation gate.

## 7. Remaining gaps and recommended next steps

1. **Foundation:** obtain the authorized, buildable Chroma 9.2.4 foundation (or an owner decision
   to change the v4 gate contract). Until then `scripts/pipeline.sh` cannot produce a canonical IPA.
2. **Post-build IPA verification:** add one deterministic final verifier called by `pipeline.sh`
   before publish: `unzip -t`, one `Payload/Spotify.app`, arm64 checks on main/extension/dylib
   binaries, `LC_LOAD_DYLIB` contains `spotifyglass.dylib` (and Pixie probe when enabled), App
   Group shim wired to the widget, plist keys merged, and no duplicate archive entries. This would
   turn the Phase 9 ad-hoc checks in `outputs/test-results.md` into an enforced gate.
3. **Pre-build architecture check:** verify the input's `Spotify` executable architecture before
   target selection/builder so an unexpected slice fails early with a clear message.
4. **Signing/install:** a matching certificate/profile with App Group entitlement; not available.
5. **License:** resolve PolyForm Strict vs GPL-3.0 before any distribution.

## Related records

- `outputs/phase9-completion-report.md`
- `outputs/phase9-test-results.md`
- `outputs/phase9-runtime-readiness.md`
- `outputs/chroma-foundation-audit.md`
- `outputs/phase8-completion-report.md`
