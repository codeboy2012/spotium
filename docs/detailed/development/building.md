# Building

There are two build scopes: the **tweak package** (available now, no base IPA needed) and the
**full IPA pipeline** (currently blocked by the foundation gate). See
[setup](setup.md) for prerequisites. Phase 12 adds an opt-in source-foundation readiness contract
(`sh scripts/verify-source-foundation.py --json`, exit 3 BLOCKED on this repo) that is not wired
into `scripts/pipeline.sh`; see [packaging](../architecture/packaging-and-installation.md) and the
[Phase 12 completion report](../../../outputs/phase12-completion-report.md).

## 1. Tweak package only

```sh
cd tweak
THEOS=$HOME/theos env -u MAKELEVEL gmake clean package
```

What happens:

- `tweak/Makefile` runs `scripts/check-layers.sh` before compiling. A layer import violation stops
  the build.
- All `.m`, `.x` and `.swift` files under `tweak/Sources/` are compiled and linked into the
  `spotifyglass` dylib (`com.spotipw` package, display name Spotium). No file list needs editing when you add
  a source file.
- Logos uses the internal runtime generator. Frameworks and libraries (UIKit, QuartzCore, CoreText,
  UniformTypeIdentifiers, MediaPlayer, CoreImage, AudioToolbox, AVFoundation, CoreHaptics, Accelerate,
  Security, NaturalLanguage, CoreMotion, Network, PhotosUI, SystemConfiguration, `sqlite3`, `iconv`,
  the vendored `vendor/audio/build/ios/libsgaudio.a`) are linked by `tweak/Makefile`.
- Output: `tweak/packages/com.spotipw_<version>_iphoneos-arm.deb`. `version.txt` is `4.0.0` since Build 158, so the package is `tweak/packages/com.spotipw_4.0.0_iphoneos-arm.deb`. Legacy persisted identifiers and feed URLs stay as compatibility safeguards; see [versioning](versioning.md).
- Build warnings are printed; the only warning in the Phase 10 package link was
  `ld: warning: -multiply_defined is obsolete` (pre-existing). Treat new warnings as issues in
  your change (the tweak compiles with `-Werror`).

Sanity checks after a successful package build: the `.deb` exists and a quick
`dpkg-deb -c`/`ar t` listing shows `Library/MobileSubstrate/DynamicLibraries/spotifyglass.dylib`
and its plist. The tweak has no Substrate dependency inside the IPA, but the package layout keeps the
standard path.

If you use a simulator harness instead, see [Testing](testing.md).

## 2. Full IPA pipeline

```sh
sh scripts/pipeline.sh <base.ipa>
sh scripts/pipeline.sh <base.ipa> --check   # read-only preflight; builds nothing
```

Read the header of `scripts/pipeline.sh` before first use; it accepts the base IPA path/kit inputs
and flags. The important behaviours:

- **`--check` preflight:** verifies the input and foundation without waiving the gate, lists
  `python3`, `gmake`, `ldid`, `dpkg-deb`, `cyan`, `unzip`, `plutil`, `xcrun`, the iPhoneOS 26+ SDK,
  optional `lzma`, Pixie source presence and icon presence, and runs `scripts/verify-preflight.py`
  (host/tools including required `swiftc`, one concrete SDK path — Xcode 26+ or newest 26+ Theos
  SDK — used for a real arm64 clang compile-and-link probe, project inputs, audio/tunnel static
  library architectures or build prerequisites, Pixie sources and a validated target profile). It exits with the foundation/tool
  status without compiling or writing an IPA. Missing Pixie sources are reported in the preflight
  table and set a non-zero status; without `--check` the pipeline stops before the foundation
  check when they are missing.
- **Pre-build architecture validation:** on the build path `scripts/verify-preflight.py` runs after
  the foundation gate and before compilation. It reports `PASS`/`FAIL`/`BLOCKED`/
  `NOT_APPLICABLE`/`NOT_VERIFIABLE` per check; any non-zero status stops before compilation with
  `no IPA was written to $OUT`. With `--no-pixie` the Pixie prerequisite and profile checks are
  `NOT_APPLICABLE`.
- **Output safety:** refuses an output path that is the input file or a directory; builds in a
  private stage, runs `scripts/verify-ipa.py` on the staged IPA (archive/CRC/path checks, host
  plist/version/overlay, arm64 main and load commands, tweak/AppGroups dylibs, stock and Spotium
  extensions/resources/App Intents metadata, widget load, embedded entitlements/App Groups, Pixie
  engine/injection/notices), then runs `scripts/check-publishable.sh` before publish. Any failure in
  either verifier stops before publish; an empty or missing staged IPA or a changed input SHA-256 is
  also refused. With `--no-pixie`, Pixie verifier checks are `NOT_APPLICABLE`.

- **Pixie is required and on by default:** `PIXIE=${PIXIE:-1}`; `--no-pixie` or `PIXIE=0` is the
  diagnostic escape hatch and writes `out/Spotium-$MOD_VERSION-nopixie-DIAGNOSTIC.ipa`.
- **Foundation gate first:** the chosen IPA must pass
  `python3 scripts/verify-foundation.py <ipa> --mode v4` (exit 0; no available input currently
  reaches 0). Exit codes: 2 not readable Spotify, 3 clean Spotify not accepted for v4, 4
  modified/compiled/unrecognized, 5 compiled-only Chroma.
- **Pixie preflight/build:** checks `vendor/vitrine-pixie/` files and the helper scripts, runs
  `vendor/vitrine-pixie/NativeDownloads/tools/select_target.py` for the 9.2.4 profile
  (`d7a6a3ae1b3a3f7c9f9029d39340d28e`), builds `SpotifyAudioProbe.dylib` (arm64) with the upstream
  builder, and verifies its exports and linkage with `scripts/verify-pixie.py`. Spotify 9.2.8 makes
  the target selector exit 3 and the pipeline stops.
- **Extensions:** `scripts/build-extension.sh` builds the Live Activity AppEx (iOS 17.0);
  `scripts/merge-appintents.py` merges App Intents metadata; `scripts/build-safari-extension.sh`
  builds `SpotifyGlassLinks.appex` (iOS 16.0); `extension/AppGroups/AppGroups.m` is compiled into
  `out/SpotifyGlassAppGroups.dylib` and the widget's load command is patched by
  `scripts/insert-dylib.py`.
- **Icons/plist:** icon sets come from `icons/` via `scripts/app-icons.py`; `plist/liquid-glass.plist`
  keys are merged into the patched Info.plist.
- **Staging and cleanup:** the pipeline uses a `mktemp -d` staging directory with a cleanup trap;
  `trees/` and `ipa/` working directories are created on demand and are gitignored.
- **Output:** `out/Spotium-$MOD_VERSION.ipa` (and the diagnostic no-Pixie IPA when requested),
  published atomically only after `verify-ipa.py` and `check-publishable.sh` pass. Verification
  exit codes are 0 PASS, 1 FAIL, 3 BLOCKED and 4 NOT_VERIFIABLE; see
  `outputs/phase10-pipeline-verification.md`.

### Why the IPA build is currently blocked

- A clean Spotify 9.2.4 reference **is** present at
  `~/Downloads/SpotifyIPAs/com.spotify.client_v9.2.4_und3fined.ipa` (SHA-256 `0cbca7e6…`), but the
  v4 gate refuses it by policy: a stock Spotify IPA plus the Spotium tweak is not an accepted
  foundation (**exit 3**). The missing prerequisite is an authorized, buildable Chroma foundation
  for Spotify 9.2.4 (source or source-carrying kit). Compiled-only Chroma 1.2.0 (9.2.4) and 1.3.0
  (9.2.8) return **exit 5**; the reference 9.1.90/9.2.8 clean bases and the already-built
  `outputs/Spotium-v4-test.ipa` (exit 4) are not valid v4 bases. Run
  `python3 scripts/verify-foundation.py <ipa> --json` in `identify` mode for details. See
  `outputs/phase9-build-pipeline-audit.md`.
- `.github/workflows/build-ipa.yml` is manual only, uses read-only permissions and the same gate
  (`verify-foundation.py spotify.ipa --mode v4`), pins the production channel, creates no release
  or upload and cannot produce a canonical IPA until an authorized buildable foundation passes
  the gate (clean Spotify input exits 3). The obsolete Chroma kit/patcher workflow and its
  `chroma.pw/patcher.mjs` download path were removed in Build 158; `.github/workflows/validate.yml`
  runs read-only static checks on pushes and pull requests.
- **Phase 11–12 finding:** the exit 3 result was reproduced and no authorized, source-maintained
  Chroma 9.2.4 foundation exists in the workspace: the public tree is the 0.22.0-era base (under
  PolyForm Strict), the 1.2.0 kit has 0 source files, and Chroma 1.2.0 (9.2.4)/1.3.0 (9.2.8)
  remain compiled-only (exit 5). At that phase only 10/77 required Chroma 1.2 features were complete
  source-level in Spotium; the current contract stands at **32/77 complete and 45 unmet** (see
  [verification status](../verification/verification-status.md));
  `sh scripts/verify-source-foundation.py --json`
  reports BLOCKED (exit 3), including missing candidate IPA. The minimum prerequisite is an
  authorized source-maintained foundation that satisfies the explicit contract, or an owner
  decision that changes the v4 gate with documented criteria. See
  `outputs/phase11-completion-report.md` and `outputs/phase12-completion-report.md`.
- **Distribution is separately not authorized.** Phase 11 aligned the root `LICENSE` to GPL-3.0 to
  match Pixie/Vitrine; provenance questions remain open. See
  [COMMERCIAL-USE.md](../../../COMMERCIAL-USE.md).

Do not disable the gate, substitute a modified IPA, or inject into a 9.2.8 IPA.

## Build environment summary

| Variable / flag | Effect |
|---|---|
| `THEOS` | Theos install path (default `$HOME/theos`) |
| `MOD_VERSION` | Version used for output/package names; defaults to `version.txt` (`4.0.0` since Build 158) |
| `PIXIE=1` (default) / `PIXIE=0` | Include required Pixie engine, or skip for a diagnostic no-Pixie IPA |
| `--pixie` / `--no-pixie` | Command-line form of the above |
| `gmake` | GNU make 4; run `env -u MAKELEVEL gmake` if a parent process sets `MAKELEVEL` |
| `SKIP_TWEAK_BUILD` etc. | **Not documented here**—check `scripts/pipeline.sh` for any developer-only switches; do not rely on unlisted flags |

## Common build errors

| Error | Cause and fix |
|---|---|
| `check-layers.sh` violation | A file imports a layer above it. Move shared code down or use a declared hook; see `docs/detailed/architecture/overview.md` |
| `xcodebuild`/SDK error: iOS 26 APIs missing | Xcode with an iPhoneOS 26+ SDK is required |
| `Logos`/`Theos` not found | Set `THEOS`; ensure Theos is installed and `gmake` is on `PATH` |
| `ldid: command not found` / `dpkg-deb: not found` | Install Theos dependencies or Homebrew equivalents; `gmake package` needs both |
| `Foundation gate failed (exit 3)` | Input is a clean Spotify IPA (for example 9.2.4) refused by v4 policy; a stock base plus Spotium is not an accepted foundation. Supply an authorized, buildable Chroma 9.2.4 foundation; do not patch around |
| `Foundation gate failed (exit 4)` | Input IPA is already built, modified or unrecognized; not a valid v4 base |
| Pixie preflight missing file | `vendor/vitrine-pixie/` is incomplete. Restore the vendored tree; do not disable Pixie for normal builds |
| `select_target.py` exits 3 | Target Spotify profile is unsupported (for example 9.2.8) |
| `verify-source-foundation.py` exits 3 | Opt-in readiness contract: inspect JSON; on this repo 32/77 Chroma 1.2 features are complete and no source-built candidate exists. It is not the pipeline gate |
| `--foundation source` exits 2 | Intended: the pipeline still accepts only `v4` (`identify` is standalone); the source contract is not wired in |
| `verify-pixie.py` failure | The engine build did not export the nine required symbols or was not linked to the app UUID; inspect the engine build log |
| `cyan` missing or Pillow import error | Install `cyan` with Pillow available in the same Python environment |
| Rust tunnel build failure | Only needed for the pipeline's Web Player tunnel: install Rust 1.86+, add the iOS target and retry |

## Related documents

- [Setup](setup.md)
- [Testing](testing.md)
- [Repository structure](repository-structure.md)
- [Packaging and installation](../architecture/packaging-and-installation.md)
- [Release process](release-process.md)
