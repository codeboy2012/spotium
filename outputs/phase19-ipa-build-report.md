# Phase 19 — Development IPA Build Report

Date: 2026-12-24. **Development preview only; not an official release, not verified on a device or
in Spotify runtime.**

## Artifact

| Field | Value |
|---|---|
| Path | `outputs/Spotium-3.6.2-dev.1-unstable.ipa` |
| Size | 157,016,132 bytes |
| SHA-256 | `aded27266fe19e1a23f3858ae4ae45b7dc673d49e547e47917436cb4dc46f064` |
| Build command | `scripts/pipeline.sh /Users/codeboy2012/Downloads/SpotifyIPAs/com.spotify.client_v9.2.4_und3fined.ipa --development-preview` |
| Build exit status | 0 (success; log `/tmp/p19/dev-build-final.log`, local only) |
| Build configuration | `SG_DEVELOPMENT_PREVIEW=1`; `SG_VERSION=3.6.2`; default production update channel code unchanged; development warning enabled; iOS packaging target iPhoneOS, arm64 |
| Spotium version / designation | `3.6.2` / `Spotium 3.6.2 — Development Preview (unstable)` |
| Spotify compatibility target | Spotify **9.2.4** build `920402656` |
| Clean input IPA | `com.spotify.client_v9.2.4_und3fined.ipa`, SHA-256 `0cbca7e6761c71cb98ce87fd0d0f427d043a2c462842f7c581358ed587cf9793` |
| Signing | Ad-hoc/testing signature produced by the existing pipeline (Pixie and IPA verifiers pass). No Apple developer profile, distribution certificate or notarization; not installed on a physical device. |
| Physical device used | **No.** No install, launch or Spotify-runtime test was performed. |
| Earlier build | The initial seed build (`296ded21…`, 157,015,389 bytes) was superseded after audit fixes; it is not the final artifact. |

## Pipeline behavior

`--development-preview` skips only the blocked Chroma source-foundation build gate. The pipeline
still enforces publishable-input checks, metadata/version checks, Theos tweak/package build, Pixie
injection/verification (`scripts/pixie-build.py` selects `@rpath/SpotifyAudioProbe.dylib`),
App Intents, extensions and final `verify-ipa.py`. `verify-foundation.py` thresholds and source
foundation requirements were not changed.

## Verification results

| Check | Result |
|---|---|
| `scripts/pipeline.sh ... --development-preview` | **PASS** exit 0; Theos package built; Pixie verified; final IPA verifier 29/29 PASS |
| `scripts/verify-ipa.py <IPA> --require-pixie --report outputs/phase19-ipa-verification.json` | **PASS**, exit 0, 29/29 checks (report saved) |
| `scripts/verify-pixie.py` (in pipeline) | **PASS** — `Pixie verified: Spotium-3.6.2-dev.1-unstable.ipa on Spotify 9.2.4 (920402656)`; `SpotifyAudioProbe.dylib` 2,234,512 bytes arm64, 9 exports; LC_LOAD_DYLIB UUID `D7A6A3AE-1B3A-3F7C-9F90-29D39340D28E`; Pixie 1.5 target profile |
| `scripts/verify-source-foundation.py --ipa <IPA> --json` | **BLOCKED exit 3** — 10 PASS / 1 BLOCKED / 0 FAIL; `candidate.ipa` PASS (29/29, size/hash above); `features.chroma_1_2` BLOCKED (32/77 complete, 45 unmet) |
| `scripts/verify-foundation.py <IPA>` | **Refused exit 4** — modified output is not an untouched Spotify base or verified Chroma foundation (expected; official v4 gate unchanged) |
| Clean input baseline (`verify-foundation.py` on clean 9.2.4 IPA) | **BLOCKED exit 3** (preserved baseline; not altered) |
| `verify-pixie.py` host tests | **PASS** (20 tests) |

## Warning and metadata verification in the built artifact

- `Info.plist`: `CFBundleShortVersionString=9.2.4`, `CFBundleVersion=920402656`,
  `SpotiumDevelopmentPreview=true`,
  `SpotiumBuildDesignation=Spotium 3.6.2 — Development Preview (unstable)`.
- `spotifyglass.dylib` contains the exact English warning template
  `Spotium %@ is not released to the public yet. This build is marked as unstable and should not be used for daily use.`,
  the `Development Preview` title/about strings and all localization values; no
  `codeboy2012/PwEevee` string in the development-preview binary.
- Development update endpoint present: `api.github.com/repos/codeboy2012/spotium/releases`;
  cache-scoped preview keys compiled; `SGUpdateFailureMessage` and `SGUpdateCacheKey` symbols
  present; `SGDSPSetReverbRestore` symbol present.
- Main executable load dylibs include `@rpath/SpotifyAudioProbe.dylib`,
  `@rpath/spotifyglass.dylib`, `@rpath/SpotifyGlassAppGroups.dylib`.
- Simulator UI test verifies the banner layout/labels at default and Accessibility XXXL; simulator
  execution is not device or Spotify-runtime verification.
- No IPA is committed or published to GitHub. The artifact remains local-only with proprietary
  Spotify content.

## Limitations

Packaging and static/simulator checks are not feature-completeness or runtime evidence. No
Spotify 9.2.4 runtime launch, no physical-device install/test, no signed release profile. Official
v4 remains BLOCKED.
