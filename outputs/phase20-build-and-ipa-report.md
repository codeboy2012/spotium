# Phase 20 — Development IPA build report

Date: 2026-12-24. This is a **development preview** rebuild, not an official Spotium v4 candidate.
It was built locally, verified, and is neither committed to Git nor published to GitHub.

## Artifact

| Field | Value |
|---|---|
| Artifact | `outputs/Spotium-3.6.2-dev.1-unstable.ipa` (local only, gitignored) |
| Size | **157,023,786 bytes** |
| SHA-256 | `b22933bd73fe861951928643f7f851ec5ab33b4835d4b748bce3a0466fab16b5` |
| Build command | `scripts/pipeline.sh <clean-9.2.4.ipa> --development-preview` (local clean input `com.spotify.client_v9.2.4_und3fined.ipa`, SHA-256 below) |
| Build exit status | **0** (success; local build log not committed) |
| Clean input IPA | `com.spotify.client_v9.2.4_und3fined.ipa`, SHA-256 `0cbca7e6761c71cb98ce87fd0d0f427d043a2c462842f7c581358ed587cf9793` |
| Spotify target | Spotify **9.2.4**, build `920402656`, `com.spotify.client` |
| Signing | Ad-hoc/testing signature produced by the existing pipeline (Pixie and IPA verifiers pass). No Apple developer profile, distribution certificate or notarization; not installed on a device. |
| Earlier artifact | Phase 19 artifact (157,016,132 bytes, SHA-256 `aded27266fe19e1a23f3858ae4ae45b7dc673d49e547e47917436cb4dc46f064`) is superseded and is not the Phase 20 artifact. |

## Build pipeline behavior

`--development-preview` skips only the blocked Chroma source-foundation build gate, discloses that
the official v4 gate remains blocked, and still requires: preflight architecture/toolchain and
dependency checks, publishable input check, clean 9.2.4 input checks, Theos tweak/package build
with `SG_DEVELOPMENT_PREVIEW=1` and `SG_DEVELOPMENT_PREVIEW_BUILD=1`, Pixie 1.5 injection and
verification, extension/App Intents preservation, metadata application, and final
`scripts/verify-ipa.py --require-pixie`. No verifier or threshold was changed.

Build log highlights:

- Input hash recorded: `0cbca7e6761c71cb98ce87fd0d0f427d043a2c462842f7c581358ed587cf9793`.
- Preflight: `OVERALL: PASS (exit 0)`; toolchain clang compiled/linked arm64 dylib against iPhoneOS 26.2; required audio/tunnel libs, Pixie prerequisites and Pixie 1.5 `discovered-spotify-9.2.4-d7a6a3ae1b3a3f7c9f9029d39340d28e` profile selected.
- Tweak package built with `SG_DEVELOPMENT_PREVIEW=1`, `SG_VERSION=3.6.2`, `SG_DEVELOPMENT_PREVIEW_BUILD=1`.
- Output name `Spotium-3.6.2-dev.1-unstable.ipa`; plist metadata applied.
- Icons: 82 discovered, 73 added, 9 skipped (4 blank, 5 Chroma-branded excluded); verified 73.
- Live Activity intents: 7 actions added to the app's App Intents metadata.
- Pixie applied/built with target profile `d7a6a3ae1b3a3f7c9f9029d39340d28e`; vendor compiler warnings were emitted (strong block capture, unused function, deprecated API, nonnull argument) but did not fail the build.
- Final pipeline verification: `OVERALL: PASS (exit 0)`.

## Extra build checks

### Production build free of preview configuration

Production tweak built separately with:
`THEOS="$HOME/theos" env -u MAKELEVEL gmake -C tweak clean package SG_DEVELOPMENT_PREVIEW=0`
→ build/package succeeded (exit 0; `tweak/packages/com.spotipw_3.6.2_iphoneos-arm.deb`). The final
clean production rebuild left `tweak/.theos/obj/spotifyglass.dylib` (arm64, 9,347,888 bytes,
SHA-256 `ebfa4d81bbd78e630abe40041b99a623df2e450aa625b39b6fedb10e226f159c`) in place for
reproducible scanning; the production endpoint string is present (1 match) and the scanned
output is recorded in the non-committed local log. An incremental `gmake package
SG_DEVELOPMENT_PREVIEW=0` was also run earlier after gating preview-only UI copy and succeeded. The
final production dylib was scanned with `strings`:

| String | Production dylib |
|---|---|
| `Spotium development preview (unstable)` | ABSENT |
| `unstable development preview` | ABSENT |
| `development preview` | ABSENT |
| `no development previews` | ABSENT |
| `temporary testing repository` | ABSENT |
| `codeboy2012/spotium` | ABSENT |
| `spotifyglass.update.preview` | ABSENT |

Production update endpoint ownership and stable-only filtering are covered by `harness/phase20/
test_static.py` (106/106) and the production parser/compile tests (53/53). The default channel
configuration is unchanged.

### Embedded IPA metadata and preview contents

Extracted from `Payload/Spotify.app/Info.plist` of the Phase 20 IPA:

| Key | Value |
|---|---|
| `CFBundleIdentifier` | `com.spotify.client` |
| `CFBundleShortVersionString` | `9.2.4` |
| `CFBundleVersion` | `920402656` |
| `SpotiumDevelopmentPreview` | `True` |
| `SpotiumDevelopmentPreviewBuild` | `1` |
| `SpotiumBuildDesignation` | `Spotium 3.6.2 — Development Preview (unstable)` |

Extracted `Payload/Spotify.app/Frameworks/spotifyglass.dylib` (9,328,304 bytes, arm64) contains:

- `Spotium development preview (unstable)` — preview parser marker: PRESENT
- `(unstable development preview)` — preview labels: PRESENT
- `codeboy2012/spotium` — preview repository constants: PRESENT
- `spotifyglass.update.preview` — scoped preview cache namespace: PRESENT
- `https://api.github.com/repos/codeboy2012/spotium/releases?per_page=20` — preview endpoint: PRESENT
- Development warning template `Spotium %@ is not released to the public yet. This build is marked as unstable and should not be used for daily use.` — PRESENT (dynamic `SG_VERSION`; localized table in binary)
- Preview build version compiled as `3.6.2-dev.1` (`SG_DEVELOPMENT_PREVIEW_BUILD=1`).

Warning banner localization and layout were also re-exercised in Phase 19 simulator checks
(60/60 default + 60/60 Accessibility XXXL, 3 widths × 3 languages); no in-Spotify visual check
was performed.

## Verifier outcomes

| Check | Command | Result |
|---|---|---|
| Unified IPA verifier | `python3 scripts/verify-ipa.py outputs/Spotium-3.6.2-dev.1-unstable.ipa --require-pixie --report outputs/phase20-ipa-verification.json` | **PASS exit 0 — 29/29 checks**; report saved as `outputs/phase20-ipa-verification.json` |
| Pixie verifier | `python3 scripts/verify-pixie.py outputs/Spotium-3.6.2-dev.1-unstable.ipa` | **PASS exit 0** — `Pixie verified: Spotium-3.6.2-dev.1-unstable.ipa on Spotify 9.2.4 (920402656)`; `SpotifyAudioProbe.dylib` 2,234,512 bytes arm64, 9 exports; `LC_LOAD_DYLIB` UUID `D7A6A3AE-1B3A-3F7C-9F90-29D39340D28E`; Pixie 1.5 target profile |
| Source-foundation verifier | `python3 scripts/verify-source-foundation.py --ipa outputs/Spotium-3.6.2-dev.1-unstable.ipa --json` | **BLOCKED exit 3** — 10 PASS / 1 BLOCKED / 0 FAIL; candidate IPA PASS (29/29); `features.chroma_1_2` BLOCKED: **32/77** complete, **45 unmet** (19 incomplete, 10 missing source, 10 authorization-blocked, 2 reconstructable, 3 unknown, 1 Vitrine-only) |
| Foundation verifier (dev output) | `python3 scripts/verify-foundation.py outputs/Spotium-3.6.2-dev.1-unstable.ipa` | **Refused exit 4** — modified output is not an untouched Spotify base or verified Chroma foundation (expected; official gate unchanged) |
| Foundation verifier (clean 9.2.4 input) | `python3 scripts/verify-foundation.py <clean-9.2.4.ipa>` | **BLOCKED exit 3** — clean Spotify 9.2.4 has no authorized Chroma 9.2.4 foundation (expected; unchanged) |
| File hash/size | `shasum -a 256` / `ls -l` | **PASS** — `b22933bd73fe861951928643f7f851ec5ab33b4835d4b748bce3a0466fab16b5`, 157,023,786 bytes |
| Production build free of preview strings | arm64 production dylib `strings` scan | **PASS** — all seven preview-only strings ABSENT |
| Production and preview parser/cache tests | `harness/phase20/update_policy_main.m`, compiled cache probe | **PASS** — 53/53 production, 119/119 preview, cache isolation PASS |

The unified verifier's 29 passing checks cover main executable architecture/load commands, embedded
tweak and App Groups framework (arm64), extension bundles (Intents, Notification Content,
Notification Service, Widget, Live Activity, Links), App Intents metadata, main/widget entitlements,
Pixie engine/injection/notices, app version/build/Info.plist metadata, overlay plist keys and IPA
integrity. See `outputs/phase20-ipa-verification.json` for each check.

## Limitations

- The artifact is **not** a verified Chroma-compatible release; the unchanged official source
  foundation gate is BLOCKED (32/77 complete, 45 unmet).
- It is ad-hoc/testing signed, has no distribution profile/notarization, and was not installed on a
  device or run in Spotify 9.2.4. No audio, lyrics, hooks, Live Activity, renderer, Local Files,
  update-UI or Pixie runtime behavior is verified.
- No IPA is committed, attached to a GitHub release or otherwise published. The live temporary
  prerelease remains asset-less; the preview update parser honestly reports `missing_ipa_asset`.
- The earlier Phase 19 artifact is superseded; this report records the Phase 20 hash above.
