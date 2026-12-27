# Packaging and installation

Packaging is built around `scripts/pipeline.sh` (full IPA) and `tweak/Makefile` (tweak package
only). The full IPA pipeline is currently **blocked** by the foundation gate; the root licence was
aligned to GPL-3.0 in Phase 11, but distribution is still not authorized while provenance questions
remain. Phase 12 retained the v4 gate and added an explicit **opt-in** source-foundation readiness
contract (`scripts/verify-source-foundation.py`), not wired into the pipeline; on this repository it
reports BLOCKED (exit 3) because 32/77 Chroma 1.2 features are complete source-level. The tweak
package builds. No signed IPA was produced or installed in Phases 5–12. See
`outputs/phase12-completion-report.md` for the Phase 12 inventory, architecture decision, contract
and verifier hardening, `outputs/phase11-completion-report.md` for the Phase 11 foundation/licence
investigation, `outputs/phase10-pipeline-verification.md` for the unified verifier/preflight and
`outputs/phase9-build-pipeline-audit.md` for the Phase 9 pipeline audit and missing prerequisite.

## Pipeline overview

```mermaid
flowchart TD
    A["scripts/pipeline.sh (MOD_VERSION, PIXIE=1 by default)"] --> B["Select clean base IPA"]
    B --> C["scripts/verify-foundation.py <ipa> --mode v4"]
    C -->|"exit 3 / 4 / 5"| STOP["Stop: build blocked (needs authorized buildable Chroma 9.2.4 foundation)"]
    C -->|exit 0| P["scripts/verify-preflight.py <ipa>"]
    P -->|"non-zero"| STOP
    P -->|exit 0| D["scripts/check-layers.sh"]
    D --> E["Build tweak package (Theos gmake package)"]
    E --> F["Pixie preflight + select_target.py (9.2.4) + build engine"]
    F --> G["scripts/verify-pixie.py (exports, UUID linkage)"]
    G --> H["Build extensions: Live Activity widget, Open in Spotify AppEx, App Groups shim"]
    H --> I["Stage payload: tweak deb, SpotifyAudioProbe.dylib, AppEx bundles, plist overrides, icons"]
    I --> J["Inject tweak (cyan) + merge App Intents + patch widget load command"]
    J --> V["scripts/verify-ipa.py + scripts/check-publishable.sh"]
    V -->|"pass"| K["Package IPA atomically → out/"]
```

Staging uses a temporary directory (`mktemp -d`) cleaned by a `trap`; intermediate `trees/` and
`ipa/` folders are created on demand and are gitignored. Flags handled by the pipeline include
`--pixie` / `--no-pixie` (or `PIXIE=0`), which only control Pixie; the diagnostic no-Pixie IPA is
named `out/Spotium-$MOD_VERSION-nopixie-DIAGNOSTIC.ipa`. Environment: `THEOS` (default
`$HOME/theos`), `MOD_VERSION` (from `version.txt`, now `4.0.0` since Build 158 — see
[versioning](../development/versioning.md)), `PIXIE`. The pipeline accepts only `--foundation v4`
and `--check` always runs the canonical foundation gate, including with `--development-preview`.

### Foundation gate

`scripts/verify-foundation.py` classifies the input IPA and is the hard stop before building:

| Exit | Meaning |
|---:|---|
| 0 | Accepted v4 base — no input currently reaches this; `--mode identify` returns 0 for any readable Spotify IPA |
| 2 | Not a readable Spotify IPA (bad zip, missing Info.plist, non-dictionary Info.plist, wrong bundle id/executable) |
| 3 | Clean Spotify, refused by v4 policy (stock Spotify plus Spotium is not an accepted foundation) |
| 4 | Modified, already-patched, compiled or unrecognized binary — rejected |
| 5 | Compiled-only Chroma input — integration blocked |

A clean Spotify 9.2.4 reference is present at
`~/Downloads/SpotifyIPAs/com.spotify.client_v9.2.4_und3fined.ipa` (SHA-256 `0cbca7e6…`) but the v4
gate refuses it by policy (exit 3): the missing prerequisite is an **authorized, buildable Chroma
foundation for Spotify 9.2.4** (source or source-carrying kit). Compiled-only Chroma 1.2.0 (9.2.4)
and 1.3.0 (9.2.8) return exit 5. `outputs/Spotium-v4-test.ipa` (hash in `outputs/phase9-test-results.md`)
is an already-compiled test artifact and returns exit 4. Do not work around the gate with a
different base.

### Source-maintained foundation readiness contract (Phase 12, opt-in)

`scripts/verify-source-foundation.py` is an explicit readiness checker for a future source-owned
Spotium foundation on Spotify 9.2.4 (build `920402656`). **It is not wired into `scripts/pipeline.sh`
and does not replace or weaken `verify-foundation.py`.** It checks:

- **Provenance inputs:** root `LICENSE` is the verified GPL-3.0 hash (`3972dc97…`), Pixie `LICENSE`
  matches it, `NOTICE.md` keeps the authorized-successor phrases/scope limits, 9 required notice/
  licence files exist, no PolyForm source headers and no known Chroma reference dylib hashes or
  compiled binaries appear under `tweak/Sources` or `extension`.
- **Required source components:** tweak/extension/Pixie host and engine files, tools, target
  profiles, supporting audio/tunnel source or notices, plist overlay, branding asset and icons
  directory must exist and be non-empty.
- **Pixie 1.5 integration:** `vendor/vitrine-pixie` engine sources/tools/licence/notices and the
  `Shared/Pixie/*` host bridges must be present; Pixie is never optional for a passing candidate.
- **Target:** `patterns-9.2.4.json` must declare Spotify `9.2.4`/`920402656` and
  `SGSpotifySupport.h` must list 9.2.4.
- **Feature contract:** every one of the 77 Chroma 1.2 features (`exists_in_chroma_1_2 = true`) in
  `outputs/phase8-chroma-disposition.json` must have status
  `implemented_unverified_in_spotium` (host/static complete; device unverified).
- **Candidate output:** if `--ipa` is supplied, it must pass
  `scripts/verify-ipa.py --require-pixie` with all checks PASS.

Exit codes are 0 PASS, 1 FAIL, 3 BLOCKED, 4 NOT_VERIFIABLE. Current real-repository result: **exit 3
BLOCKED** (features 32/77; no candidate IPA). A synthetic complete source fixture passes
(11/11 checks) and negative Phase 12 fixtures prove wrong version/build, missing components,
missing Pixie, bad load commands, corrupted/encrypted archives and failed-build artifact
preservation. The contract proves only these host/static readiness properties; it does not prove
device behavior, legal clearance, Pixie delta provenance or that the v4 gate should be replaced.
See `outputs/phase12-completion-report.md` §5 and §8 for the replacement criteria and fixture
evidence.

`sh scripts/pipeline.sh <ipa> --check` runs a read-only preflight: it verifies the foundation
(without waiving it), lists required tools, the iPhoneOS 26+ SDK, optional `lzma` and Pixie source
presence, and runs `scripts/verify-preflight.py` (host/tools, real arm64 clang compile-and-link
probe against the 26+ SDK, project inputs, audio/tunnel static-library architectures, Pixie
prerequisites and 9.2.4 target profile, plus Phase 12 provenance/licence input checks). It exits with the foundation/tool status without compiling
or writing an IPA. The build path runs the same verifier after the foundation gate and before any
compilation. The pipeline also refuses an output path equal to the input or a directory; before
publish it runs `scripts/verify-ipa.py` on the staged IPA (archive/CRC/path checks, host
plist/version/overlay, arm64 main and load commands, tweak/AppGroups dylibs, stock and Spotium
extensions/resources/App Intents metadata, widget load, embedded entitlements/App Groups, Pixie
engine/injection/notices) and then `scripts/check-publishable.sh`, refusing an empty or missing
staged IPA or a changed input SHA-256. `--no-pixie` makes Pixie checks `NOT_APPLICABLE` in both
verifiers. Verifier exits: 0 PASS, 1 FAIL, 3 BLOCKED, 4 NOT_VERIFIABLE.

### Tweak package build (available)

```sh
cd tweak
THEOS=$HOME/theos env -u MAKELEVEL gmake clean package
```

`tweak/Makefile` runs `scripts/check-layers.sh` before compiling, compiles all `.m`/`.x`/`.swift`
under `Sources/`, links the vendored `libsgaudio.a` (`vendor/audio/build/ios/libsgaudio.a`) and
system frameworks/libraries, and emits `tweak/packages/com.spotipw_<version>_iphoneos-arm.deb` (package `com.spotipw`, display name Spotium; `version.txt` is `4.0.0` since Build 158, emitting `tweak/packages/com.spotipw_4.0.0_iphoneos-arm.deb`).
The build requires Xcode with an iPhoneOS 26+ SDK, Theos, `ldid` and `dpkg-deb`. The current
package hash is recorded in `outputs/test-results.md`. Pre-existing build warnings (for example the
unused lyrics harness warning) are not caused by Phase 8; none are hidden.

### Extensions and helpers built by the pipeline

| Item | Source | Build script | Output / use |
|---|---|---|---|
| Live Activity widget | `extension/LiveActivity` (iOS 17.0 target) | `scripts/build-extension.sh` | `SpotiumLiveActivity.appex`; App Intents metadata merged with `scripts/merge-appintents.py` so taps run intents inside Spotify |
| Safari extension “Open in Spotify” | `extension/OpenSpotify` (iOS 16.0 target) | `scripts/build-safari-extension.sh` | `SpotifyGlassLinks.appex`; lets Safari links open in Spotify (enable in iOS Settings → Safari → Extensions) |
| App Groups shim | `extension/AppGroups/AppGroups.m` | compiled in pipeline | `out/SpotifyGlassAppGroups.dylib`; provides the shared container used by the widget. `scripts/insert-dylib.py` patches the widget's load command to load it |
| Cloudflare Quick Tunnel Rust engine | `vendor/cloudflare-tunnel` (MIT/Apache-2.0; wrapper MIT) | pipeline (`cargo` for iOS device, Rust 1.86+) | static library linked into the tweak for the optional Web Player public link |
| Pixie engine | `vendor/vitrine-pixie/` (GPL-3.0) | upstream builder `vendor/vitrine-pixie/NativeDownloads/tools/build_vitrine_9190.py` and target profile | `SpotifyAudioProbe.dylib` (arm64) linked into Spotify; verified by `scripts/verify-pixie.py` |

### Plist overrides, icons and branding

- `plist/liquid-glass.plist` contributes plist keys to the patched app (for example
  `MusicHapticsSupported=true`, local-network usage description, App Group/background settings
  required by the host extensions); `scripts/pipeline.sh` merges its keys. An older IPA built
  before `MusicHapticsSupported` was added shows the Music Haptics environment warning until it is
  rebuilt.
- `icons/` holds source icon PNGs (82 at Phase 8; 73 added, 9 skipped: 4 blank, 5 Chroma-only).
  `scripts/app-icons.py` generates the alternate icon set and `App/About/AppIcon.m` wires the app
  icon picker. Generated icons are not fake content; the skipped names are recorded in the icon
  harness/summary.
- `scripts/branding-audit.py` scans the workspace for legacy identity names that must not appear in
  shipped code/assets. It has an allowlist for documentation/research/harness paths; run
  `python3 scripts/branding-audit.py --quiet` and `--self-test`.
- The app icons and extension Info.plist files use Spotium naming except where the upstream
  Pixie/Vitrine component requires its own identifiers.

## Signing and installation

`scripts/install.sh` signs and installs an IPA built by the pipeline on a connected device:

- Reads `.signing.env` (gitignored; keys `SIGN_P12`, `SIGN_PROFILE`, `SIGN_P12_PASSWORD`). The
  `Developer/` folder (also gitignored) may hold the referenced certificate/profile. Do not read,
  print or commit their contents.
- Signs with `zsign` and installs with `ideviceinstaller` (`libimobiledevice`). Both must be
  installed on the Mac; a trusted developer certificate and a provisioning profile that matches the
  app's bundle ID (`com.spotify.client` or a permitted wildcard/explicit ID) are required.
- The tweak is injected into Spotify's own bundle identifier; that means signing must match the
  modified bundle's Info.plist and entitlements. App Groups and shared containers used by the
  widget require matching entitlements in the profile. Signing failures and App Group mismatches
  are the most common install failure causes.
- No install was run in Phases 5–11.

## Current blockers and licence status

1. **Foundation gate:** the clean 9.2.4 reference is present under `~/Downloads/SpotifyIPAs/` but
   refused by v4 policy (exit 3); only compiled-only Chroma artifacts exist (exit 5) and the test
   IPA is rejected (exit 4). Phase 12 confirmed no authorized, source-maintained Chroma 9.2.4
   foundation exists: public source is the 0.22.0-era base under PolyForm Strict, the C12 kit has 0
   source files; the current contract stands at 32/77 required Chroma 1.2 features complete and
   45 unmet. The opt-in `scripts/verify-source-foundation.py` returns BLOCKED exit 3.
   Canonical builds remain blocked until the replacement contract is justified and satisfied, or
   the owner explicitly changes the v4 gate contract. The Pixie engine build/verify path was tested
   on a temporary copy of the test IPA in Phases 9–10 (not a canonical IPA).
2. **Licence status:** Phase 11 aligned the root `LICENSE` to GPL-3.0 (owner-approved) to match
   Pixie/Vitrine; third-party notices are preserved and other components keep MIT/Apache-2.0/zlib
   terms. Remaining provenance questions (Chroma-derived rights, the Pixie 1.5 source delta,
   AutoFLEX) mean **distribution is not authorized**. See [COMMERCIAL-USE.md](../../../COMMERCIAL-USE.md),
   `outputs/licensing-redistribution-review.md` (Phase 11 addendum) and
   `outputs/phase11-completion-report.md`.
3. **Verification:** no packaged IPA has been installed or exercised on a device since the
   Phase 5–7 work. The historical Phase 10 tweak package build (`com.spotipw_3.6.2_iphoneos-arm.deb`, 2,673,778
   bytes, SHA-256 `73ec9543…`; packaged dylib `77a0dd0e…`), temporary Pixie build/verify run and
   all host/static suites are recorded in `outputs/phase10-test-results.md` and §17 of
   `outputs/test-results.md`. In Phase 12, preflight passes on the clean 9.2.4 reference (27/27 PASS,
   including 4 new provenance checks); `verify-ipa.py` reports 25 PASS/4 FAIL on the preserved test
   IPA; the opt-in source contract reports BLOCKED (32/77 features); no canonical IPA exists.
4. **GitHub Actions:** `.github/workflows/build-ipa.yml` is manual only, uses read-only
   permissions, verifies a maintainer-supplied clean 9.2.4 input with
   `verify-foundation.py spotify.ipa --mode v4`, pins the production channel, creates no release
   or upload and exits 3 on clean input by design. The obsolete Chroma kit/patcher workflow and
   its `chroma.pw/patcher.mjs` download path were removed in Build 158.
   `.github/workflows/validate.yml` runs read-only static checks (documentation validator,
   GitHub config validator, layer checks, generator checks and selected host tests) on pushes
   and pull requests without secrets.

## Reproducibility notes

- `version.txt` is `4.0.0` since Build 158; `MOD_VERSION`, `SG_VERSION` and package metadata
  derive from it. Earlier phases did not change the version or create a release. The upcoming
  release is **Spotium v4**; legacy persisted identifiers and production feed URLs stay as
  compatibility safeguards. See [versioning](../development/versioning.md).
- Generated/source-controlled distinction: `Shared/Flags/SGFlagList.m` is generated (from the 9.2.4
  flag list) and gitignored; `vendor/audio/build/` and `vendor/cloudflare-tunnel/build/` are build
  outputs; `tweak/packages/`, `out/`, `trees/`, `ipa/` are build outputs. `docs/detailed/verification/feature-matrix.md`
  is generated from `outputs/phase8-chroma-disposition.json` (statuses copied from the Phase 7 baseline) and committed by design.
- Hooks/scripts that assume macOS paths (Theos at `$HOME/theos`, `gmake`, `ldid`, `dpkg-deb`,
  `cyan` from `uv` with Pillow) fail early with a clear message when a tool is missing. `ldid`
  can be supplied by Theos; `cyan` is installed with `uv tool install cyan` or equivalent.

## Related documents

- [Repository structure](../development/repository-structure.md)
- [Building](../development/building.md)
- [Release process](../development/release-process.md)
- [Pixie](pixie.md)
- [COMMERCIAL-USE.md](../../../COMMERCIAL-USE.md)
- [Third-party components](../licensing-and-provenance/third-party-components.md)
- [Phase 12 completion report](../../../outputs/phase12-completion-report.md)
