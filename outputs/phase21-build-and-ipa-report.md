# Phase 21 — Build and IPA report

Date: 2026-12-24. All builds are local host builds. No Spotify 9.2.4 runtime test, installation test
or physical-device test was performed. The development IPA was not uploaded or published.

## Final development-preview IPA

- Command:
  `sh scripts/pipeline.sh <clean Spotify 9.2.4 IPA> --development-preview`
  (local input `com.spotify.client_v9.2.4_und3fined.ipa`, size 165,540,314 bytes, SHA-256
  `0cbca7e6761c71cb98ce87fd0d0f427d043a2c462842f7c581358ed587cf9793`; path not committed).
- Result: **exit 0**, `OVERALL: PASS (exit 0)`, final output
  `outputs/Spotium-3.6.2-dev.1-unstable.ipa` (local/gitignored).
- Size: **157,052,035 bytes**.
- SHA-256: **`fb4de1087d96d46ceb22789845c12ed3925ddae941495315da1d41b19408a0c5`**.
- Build ID/metadata: version 3.6.2, build `3.6.2-dev.1`, preview channel; Spotify input
  **9.2.4 (920402656)**, bundle `com.spotify.client`; Pixie target selected and injected.
- The final artifact above was rebuilt after the independent audit fixes (disabled-slider
  hit-testing/hint, synced starts/texts normalization and offline cache save, non-line filtering,
  dead `SGLicenseCatalog.urlString` removal, shared card-switch geometry constants and doc/NOTICE
  corrections). Earlier Phase 21 builds (`9a641b70…`, `8869efbf…`, `f4641cb6…`) are superseded.
  The hash above matches `outputs/phase21-ipa-verification.json` and the final source-foundation
  candidate.

### Embedded preview-library check

Extracted `Payload/Spotify.app/Frameworks/spotifyglass.dylib` from the final IPA:

- **arm64**, 9,444,528 bytes, SHA-256
  `4a628c3a1c7d5afd1d70f7f1be6e0348aa8d73f136787023b922f771c37deea9`.
- `Info.plist`: `SpotiumDevelopmentPreview = true`, `SpotiumDevelopmentPreviewBuild = 1`,
  `SpotiumBuildDesignation = Spotium 3.6.2 — Development Preview (unstable)`.
- Strings scan: `Spotium development preview (unstable)` **1**;
  `(unstable development preview)` **1**; the exact warning
  `Spotium 3.6.2 is not released to the public yet. This build is marked as unstable and should not
  be used for daily use.` — the format string
  `Spotium %@ is not released to the public yet. This build is marked as unstable and should not be used for daily use.`
  is **1** (localized runtime string); preview update endpoint
  `https://api.github.com/repos/codeboy2012/spotium/releases?per_page=20` **1**; production endpoint
  `https://api.github.com/repos/codeboy2012/PwEevee/releases?per_page=20` **0**.
- Preview/production update channels remain isolated in the compiled library.

## Clean production build and preview-string scan

- Command: `THEOS="$HOME/theos" env -u MAKELEVEL gmake -C tweak clean package SG_DEVELOPMENT_PREVIEW=0`.
- Result: **exit 0** (`spotifyglass` arm64 stripped/signed into local `.deb`; package build artifact
  not committed and not an IPA).
- Production dylib: `tweak/.theos/obj/spotifyglass.dylib`, **9,448,272 bytes**, SHA-256
  `c7d7eea0a71dc88d79d2ff284ad112c2fb7ff5d738798f88fc5da5e0fb6cf691`.
- Production strings scan (all zero): `Spotium development preview (unstable)` **0**,
  `unstable development preview` **0**, `development preview` **0**, `no development previews` **0**,
  `temporary testing repository` **0**, `codeboy2012/spotium` **0**,
  `spotifyglass.update.preview` **0**, and `codeboy2012/spotium/blob/main/LICENSE` **0**.
- Production update endpoint
  `https://api.github.com/repos/codeboy2012/PwEevee/releases?per_page=20`: **1** (unchanged).
- Note: the first production scan after the feature edits caught the new `SGLicenseCatalog`
  Spotium document URL (`codeboy2012/spotium/blob/main/LICENSE`) leaking the temporary preview
  repository into the production dylib. Removed the unused URL property/strings entirely; the
  final production build above (rebuilt after all audit fixes) is clean at 0 for all seven preview
  markers and has the production endpoint present. This preserves Phase 20 channel separation.

## Verifier results

| Check | Exit | Result |
|---|---:|---|
| `python3 scripts/verify-ipa.py outputs/Spotium-3.6.2-dev.1-unstable.ipa --require-pixie --report outputs/phase21-ipa-verification.json` | 0 | **PASS 29/29** checks, 0 FAIL (`outputs/phase21-ipa-verification.json`) |
| `python3 scripts/verify-pixie.py outputs/Spotium-3.6.2-dev.1-unstable.ipa` | 0 | **PASS** — `SpotiumAudioProbe.dylib` 2,234,512 bytes, arm64, 9 exports; linked to main executable (`LC_LOAD_DYLIB`, UUID `D7A6A3AE-1B3A-3F7C-9F90-29D39340D28E`); notices present |
| `python3 scripts/verify-source-foundation.py --ipa outputs/Spotium-3.6.2-dev.1-unstable.ipa --json` | **3** | **BLOCKED** overall: 10 PASS / 1 BLOCKED / 0 FAIL. Candidate IPA PASS (29/29); `features.chroma_1_2` BLOCKED: **32/77** complete `implemented_unverified_in_spotium`, **45** unmet (19 `implemented_incomplete_in_spotium`, 10 `blocked_missing_source`, 10 `blocked_authorization`, 2 `missing_reconstructable`, 3 `unknown`, 1 `implemented_in_vitrine_reusable`). No requirement promoted |
| `python3 scripts/verify-foundation.py outputs/Spotium-3.6.2-dev.1-unstable.ipa` | 4 | Refused: modified output, not an untouched base or verified Chroma foundation (`SpotifyAudioProbe.dylib`, `SpotifyGlassAppGroups.dylib`, `autoflex.dylib`, `spotifyglass.dylib`; two extensions; app icons) |
| `python3 scripts/verify-foundation.py <clean Spotify 9.2.4 IPA>` | 3 | Refused by v4 policy: clean base is readable, but no authorized, buildable Chroma foundation is supplied |

The `verify-source-foundation.py --json` output includes the candidate SHA-256 above and confirms
full IPA checks pass; the release gate stays blocked independently of the candidate artifact.

## Live prerelease read-only check

The full Phase 20 suite's live check and a standalone live check with the compiled preview and
production parser binaries passed **15/15** checks (exit 0; `harness/phase20/live_update_check.py`
requires `PHASE20_PREVIEW_PARSER`/`PHASE20_PRODUCTION_PARSER`, as `harness/phase20/test.sh`
supplies them; without those variables the five parser checks fail, so standalone invocation with
the built binaries is the meaningful check). The Phase 19 live check passed **8/8**. These confirm
the current GitHub state read-only:

- Repository `codeboy2012/spotium`; releases endpoint returns **1 release**: 0 stable, 1 non-draft
  prerelease `v3.6.2-dev.1-preview` (id `495732370`, `prerelease=true`, `draft=false`, **0 assets**);
  `/releases/latest` returns **404**.
- Compiled preview parser finds the tag, expects `Spotium-3.6.2-dev.1-unstable.ipa`, and reports
  `valid=1 offered=0 reason=missing_ipa_asset`; the production parser offers **0**.
- No IPA was uploaded to make live tests pass; asset validation is covered by deterministic
  fixtures only. No in-app URLSession update check was run (no Spotify runtime/device).

## Artifact hygiene

- `outputs/Spotium-3.6.2-dev.1-unstable.ipa` is gitignored (`*.ipa`) and stays local.
- `harness/*/build/`, `tweak/.theos/` and `tweak/packages/` build outputs are gitignored and not
  staged. `outputs/phase21-ipa-verification.json` is tracked as verification evidence (matching
  Phase 20's tracked verification report).
- The temporary repository notice in README is preserved; the production update endpoint is
  unchanged; no stable/public/tagged release was created.
