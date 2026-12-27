# Spotium v4 Development Build 159 handoff report

Date: 27 December 2026. This is a pre-testing handoff, not a release. The source commits are on
top of `11db1ea2fec2940a23c908b87f5ac00c6354ca39`. The final verified source state is
`f8330dccb038122927a726b66d3d88f24bbfbeaa` (the sanitized recovery records and their narrow
branding-audit rule are committed earlier; the first handoff build used `85ed499`, and the final
commit adds the wide-page restore, deterministic feature-matrix formatting and committed Premium
overview localization checks, then the final preview was rebuilt). No tag, GitHub Release,
prerelease or IPA upload was created.

## Audit and changes

- **Build identity:** public name `Spotium v4`, development build `159`, preview display
  `Spotium v4 · Development Build 159`. `version.txt` and metadata are `4.0.0`; `SGVersion.h`
  derives identity and build text. Stable builds show only `Spotium v4` and no development
  build number; the pipeline defaults `SG_DEV_BUILD` to 159 and refuses conflicting values.
  No development build number 4 remains in identity code or docs.
- **EeveeSpotify attribution:** `tweak/Sources/Shared/Legal/SGLicenseCatalog.m` lists
  EeveeSpotify (`eeveespotify`) as the third-party GPL-3.0 entry with the full GPL-3.0 text and
  the `licenses.eevee_subtitle` key in all ten languages (`en`, `zh-Hans`, `nl`, `fr`, `de`,
  `it`, `ko`, `pt-BR`, `es`, `vi`). README, third-party provenance docs and the in-app page match
  the existing `NOTICE.md` lineage credit; `NOTICE.md` itself is unchanged. Licence-page host,
  static and simulator tests cover the new entry and the branding audit allows it as attribution.
- **Premium overview localization:** the four `premium.plan_*` keys are present for all ten
  languages in `SGLocalization.m`; no English-only overview strings remain in that table. The
  subscription-entitlement spoofing implementation and its tests are **excluded** from the
  pushed tree (see below); the 165-check Premium host suite was run only in the development
  worktree that still contains those excluded files.
- **Apple-silicon Mac compatibility:** one IPA, no DMG/PKG; `UIDeviceFamily` is `[1, 2]` and the
  Mac uses the iPad idiom; iOS-only pages and controls stay gated through `SGCapabilities.h`.
  The concrete visual fixes in this pass are a 700 pt readable, centred settings column on
  regular width that restores the full parent width when the rule no longer applies after a
  rotation, Split View or window resize (`SGPageStyle.h/.m`, called from `SGPage.m`) and correct
  tab-bar safe-area room on regular width (`TabBar.x`). The owner's Mac launch observation is
  separate; the Mac UI was not viewed on a Mac during this audit, and the tab-bar room and
  restore changes are checked by static/host harnesses only.

### Excluded from Git and the pushed branch

- Premium entitlement-bypass implementation: `tweak/Sources/Shared/Premium/{Premium.h,Premium.m,Premium.x}`
  and the Premium-specific hunks in the other modified files.
- Premium suite: `harness/premium/` (`test.sh`, `test_host.m`).
- Untracked local reports in `outputs/`: `Spotium-3.6.2-dev.1-device-test-checklist.md`,
  `Spotium-3.6.2-dev.1-signing-checklist.md`,
  `Spotium-3.6.2-dev.1-unstable.audit-final.ipa-verification.json`,
  `Spotium-3.6.2-dev.2-crashfix-checklist.md`, `build158-repository-cleanup.md`.
- Modified `NOTICE.md` remains unstaged at its pre-existing HEAD content.
- Binaries and local generated inputs: Spotify IPAs, the preview IPA, prebuilt static libraries,
  `icons/`, generated `SGFlagList.m`, the simulator parity matrix, signing material, device
  identifiers and upstream clones.

## Verification on the final source state

Checks ran in a clean detached worktree of `85ed499` with the ignored local build inputs that
the pipeline itself generates or requires: `SGFlagList.m` from
`python3 scripts/extract-flags.py <clean Spotify 9.2.4 input>`, `icons/`, and the ignored
prebuilt `vendor/cloudflare-tunnel/build/ios/libspotium_cloudflare_tunnel.a`. Documentation
validation ran on the clean worktree without those ignored files.

| Check | Command | Exit | Result | Type |
|---|---|---|---|---|
| Build identity and versioning | `sh harness/phase19/test.sh` | 0 | static 110/110; update parser 51/51 (production and preview); per-song 48/48; identity host cases pass (public `Spotium v4`, build 0; preview `Spotium v4 · Development Build 159`, build 159; conflicting build values refused); localization 13/13; reverb 20/20; banner layout 60/60; live GitHub check 8/8 | host, static, simulator, live GitHub |
| Phase 20 (deterministic) | `PHASE20_OFFLINE=1 sh harness/phase20/test.sh` | 0 | static 107/107; update policy 53/53 production and 119/119 preview; cache isolation PASS; per-song 48/48; reverb simulator 20/20 | host, static, simulator |
| Phase 20 (default, with live check) | `sh harness/phase20/test.sh` | 1 | all deterministic checks above pass; live preview update check 10/15 (5 FAIL because the temporary repository has no non-draft development prerelease or asset) | host, static, simulator, live GitHub |
| Phase 21 (licences, layers, lyrics, settings UI) | `sh harness/phase21/test.sh` | 0 | licence texts up to date; layer boundaries pass; static 254/254 (includes the EeveeSpotify entry and the four `premium.plan_*` keys in all ten languages); licence catalogue host test 271 assertions, 0 failures; lyrics simulator 103/103; settings/licences UI simulator 125/125 | host, static, simulator |
| Phase 23 update simulation | `python3 harness/phase23/test_update_simulation.py` | 0 | 48/48 simulated-update checks | host (synthetic fixtures) |
| Pixie tests | `python3 harness/pixie/test_pixie.py` | 0 | 20 tests OK; 9.2.4 target/host-symbol checks ran against the clean input linked as `outputs/Spotium-v4-test.ipa`; 9.1.90 and 9.2.8 branches skipped because those reference IPAs are absent | host, static |
| Pixie IPA verification | `python3 scripts/verify-pixie.py <preview IPA>` | 0 | engine `SpotifyAudioProbe.dylib` arm64, loaded by the Spotify executable, notices present | static |
| Compatibility harness | `sh harness/compat/test.sh` | 0 | static wiring checks OK; host 43 checks, 0 failed; simulator binary built | host, static |
| Compatibility runtime | `sh harness/compat/run_sim.sh <udid>` on iPad Pro 11-inch (M5) iOS 27.3, iPhone 18 Pro iOS 27.3 and iPhone 16 Pro iOS 18.6 | 0 | 21/21 checks on each simulator, 0 failed, 0 skipped | simulator |
| Integration (compiled arm64 tweak) | `sh harness/integration/test.sh` | 0 | 2271 passed, 0 failures | host/static against compiled arm64 dylib |
| Integration (static only) | `python3 harness/integration/test_production_integration.py --static-only` | 0 | 2194 passed, 0 failures | static |
| Regression suite | `sh harness/regression/test.sh` | 0 | 9385 checks, 0 failures | static |
| Phase 15b | `sh harness/phase15b/test.sh` | 0 | diagnostics 24; localization 23; settings search 16; page transition 5; source wiring 35/35 | host, static |
| Vitrine port tests | `python3 harness/vitrine/test_vitrine_ports.py` | 0 | 5 tests OK | host, static |
| Foundation verifier self-test | `sh harness/foundation/test.sh` | 0 | Foundation checks: 0 failures on the clean checkout (see caveat below about the Pixie reference symlink) | host, static (synthetic IPAs) |
| Source-foundation gate | `python3 scripts/verify-source-foundation.py --source-root . --ipa <preview IPA>` | 3 | BLOCKED: `features.chroma_1_2` 32/77 complete, 45 unmet; `candidate.ipa` PASS. Without `--ipa` also BLOCKED (no candidate). On a checkout without the ignored `icons/` folder it fails `source.components` (exit 1) | static/host, fail-closed |
| Pipeline check | `sh scripts/pipeline.sh <clean input> --check` | 3 | canonical v4 foundation gate refuses the clean Spotify 9.2.4 input by policy; dependency/toolchain preflight 27/27 PASS when the prebuilt tunnel library is present | static/host, fail-closed |
| Documentation validation | `python3 scripts/validate-docs.py` | 0 | 212 Markdown files, 72 required files, 85 feature IDs, no broken links, stale layout or unsupported claims; passes on a clean checkout and with the ignored `icons/` folder present | static |
| Branding audit | `python3 scripts/branding-audit.py --self-test` and `python3 scripts/branding-audit.py --quiet` | 0 | self-test 14 cases passed (including a sanitized recovery record); full workspace audit clean | static |
| Layer boundaries | `sh scripts/check-layers.sh tweak/Sources` | 0 | pass | static |
| Licence texts | `python3 scripts/generate-license-texts.py --check` | 0 | licence texts up to date | static |
| GitHub configuration | `python3 scripts/validate-github-config.py` | 0 | 135/135 checks | static |
| Git hygiene | `git diff --check 11db1ea..HEAD`; conflict-marker grep; `git ls-tree`; added-line scan | 0 | no whitespace errors or conflict markers; no `Shared/Premium` or `harness/premium` paths; only negative assertions in the regression test name the removed spoof keys; `NOTICE.md` unchanged | static |
| Premium host suite (excluded files, development worktree only) | `sh harness/premium/test.sh` | 0 | Premium host: 165/165 checks passed; suite is not in the pushed tree | host |

Missing prerequisites or caveats observed:

- `cargo`/Rust is not installed, so `vendor/cloudflare-tunnel` cannot be rebuilt on this host.
  The pipeline preflight fails `dependency.tunnel_lib` without the ignored prebuilt
  `libspotium_cloudflare_tunnel.a`; the build and integration run used that prebuilt library.
- The integration harness and the pipeline need `tweak/Sources/Shared/Flags/SGFlagList.m`
  (ignored, generated from the input IPA by `scripts/extract-flags.py` / the pipeline) and the
  ignored `icons/` folder for alternate icons. The first integration build attempt failed at
  link with undefined `_SGFlagCount`/`_SGFlagTable` because `SGFlagList.m` had not yet been
  generated; after generating it (2504 flags) the build passed with no source change.
- The static integration run requires the local, ignored parity matrix
  `outputs/simulator-tweak-integration/feature-parity-matrix.json`.
- Pixie legacy reference IPAs for 9.1.90 and 9.2.8 are not present; those two branches skip.
- `node` is not on the default `PATH`; it was not needed for the checks above.
- `harness/foundation/test.sh` treats `outputs/Spotium-v4-test.ipa` as a built Spotium output.
  It passes on the clean checkout; in a test tree where that path is the symlink to the clean
  Spotify input used for Pixie reference checks, its two built-output cases fail until the
  symlink is removed.

## Preview artifact

| Field | Value |
|---|---|
| File | `Spotium-4.0.0-dev.159-handoff-final-unstable.ipa` (external recovery builds folder, outside Git) |
| Size | 157,064,406 bytes |
| SHA-256 | `2eadb862f20b2f0615710bc440f56b1590fc6e6fa1611c29540a2ec0af9839fb` |
| Build command | `SG_DEV_BUILD=159 THEOS="$HOME/theos" sh scripts/pipeline.sh <clean Spotify 9.2.4 input> --development-preview -o <external builds folder>/Spotium-4.0.0-dev.159-handoff-final-unstable.ipa` (exit 0) |
| Identity | `SpotiumBuildDesignation = Spotium v4 · Development Build 159 — Development Preview (Alpha)`; `SpotiumDevelopmentPreview = true`; `SpotiumDevelopmentPreviewBuild = 159`; `UIDeviceFamily = [1, 2]`; base `com.spotify.client` 9.2.4 (920402656) |
| IPA verification | `python3 scripts/verify-ipa.py <IPA> --require-pixie`: exit 0, 30 PASS, 0 FAIL, 0 BLOCKED; `--report` JSON confirms PASS; `verify-source-foundation.py --source-root . --ipa <IPA>`: candidate IPA PASS (overall still BLOCKED at 32/77 features, exit 3) |
| Pixie / Safari checks | `python3 scripts/verify-pixie.py <IPA>` exit 0; `python3 scripts/check-safari-ipa.py <IPA>` exit 0, verification passed |
| Signing | Unsigned: `codesign -dv` reports "code object is not signed at all"; `codesign --verify --deep --strict` exits 1. Not installable as-is; no Apple developer signature or valid provisioning profile exists on the host |
| Installation / runtime | Not installed or run on a device, simulator or Mac. Only static IPA checks were done |

Earlier preview artifacts are preserved unchanged in the same external builds folder:
`Spotium-v4-Development-Preview-unsigned.ipa` (157,059,173 bytes, SHA-256
`e5f31f78e7f5e3ebe75988560663e46ca154edf12bd3d894f24bdd66bad7970e`),
`Spotium-4.0.0-dev.159-unstable.ipa` (157,072,305 bytes, SHA-256
`3ebc4fa8b65c11e69f2ffafb6fdc1b4dab573a8a7d8282854a997dc8b1d407b6`) and the first build of the
verified `85ed499` state, `Spotium-4.0.0-dev.159-handoff-unstable.ipa` (157,064,041 bytes,
SHA-256 `98c8bbeac01747240e9fa5cae6bce0ab4de49382a343e41ff1f05717701ccf12`). The final rebuild
above is a separate file. See [the artifact manifest](../manifests/preview-artifacts.sha256).

## Remaining failures and limitations

- The Mac UI was not viewed on a Mac. The settings-column fix was checked in the iPad simulator
  and the tab-bar room and width-restore changes are static/compile-checked only; owner visual
  review on macOS is still needed, and no claim is made that every Mac feature is verified
  because the app launches.
- No install or runtime test of the preview IPA exists; it is unsigned and cannot be installed
  as-is.
- The v4 Chroma foundation gate stays fail-closed and BLOCKED at 32/77; production builds are
  refused. Only the explicitly labelled development-preview path skips that gate.
- The default Phase 20 live GitHub check fails 5/15 because the temporary repository currently
  has no non-draft development prerelease or IPA asset; creating one is a release action and was
  not done.
- Rust/`cargo` is missing on the host, so the Cloudflare tunnel static library cannot be rebuilt
  here; generated/ignored inputs (`SGFlagList.m`, `icons/`, prebuilt tunnel library, parity
  matrix) are needed for the clean tree to build or pass those harnesses.
- Legacy Pixie 9.1.90/9.2.8 reference-IPA branches skip (files absent).
- Historical tracked reports under `outputs/` already contain older local paths and simulator
  identifiers from earlier phases; history was not rewritten and no such data was added in the
  new commits.
- The Premium entitlement-bypass implementation and its test suite are intentionally absent
  from the pushed tree; only the ten-language Premium overview strings remain as localization.

## Recovery records

The repository records are under [recovery/](../README.md): environment, provenance, manifests
and this report. The full external recovery folder remains available outside the repository
with the original reports, upstream clones, Spotify input and preview builds; it is not copied
into Git. See [the repository structure](../../docs/detailed/development/repository-structure.md).
