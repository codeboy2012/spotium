# Development environment setup

Spotium builds on macOS. A Linux or Windows machine can edit files and run the host/static tests
that need only Python and a C compiler, but the tweak build, iOS extensions, simulator harnesses
and IPA pipeline need Xcode.

## Required tools

| Tool | Why | Notes |
|---|---|---|
| macOS + Xcode | iOS SDKs, `clang`, `xcrun`, simulator | The tweak build needs an **iPhoneOS 26 SDK or newer** (Liquid Glass/artwork APIs are compiled behind `@available(iOS 26.0, *)`; the redesign itself runs on iOS 18 with system-material fallbacks) |
| Xcode command line tools | `git`, `make`, Python 3, `swiftc` | `xcode-select --install` if needed |
| [Theos](https://theos.dev) | Logos preprocessor, tweak build system | Default `$THEOS` is `$HOME/theos`; set `THEOS` if elsewhere. The Makefile uses `gmake` (GNU make 4) and expects `ldid` and `dpkg-deb` on `PATH` or provided by Theos |
| GNU make (`gmake`) | Theos makefiles require GNU make | `brew install make`; `env -u MAKELEVEL gmake …` avoids nested-make env issues from some shells/IDEs |
| `ldid`, `dpkg-deb` | Signing the tweak binary; building the `.deb` package | Theos provisioning or Homebrew (`ldid-procursus`, `dpkg`)—use the names that provide `ldid` and `dpkg-deb` |
| Python 3.9+ | Scripts, flag generation, validation, harnesses | Standard library only for most scripts; the docs validator and generators use only the standard library |
| [cyan](https://github.com/aoaostar/cyan) + Pillow | IPA injection/repackaging, icon generation | Typically installed with `uv tool install cyan` (or pipx); verify `cyan --help` works and Pillow is importable with the same Python |
| `xz`/`lzma` (optional) | Decompressing certain reference assets | Only needed when a step asks for it |
| Rust 1.86+ | Building the on-device Cloudflare Quick Tunnel engine | Needed only for the full pipeline/Web Player public link; `rustup target add aarch64-apple-ios` |
| Node.js 24 | Safari extension test harness (`harness/safari`) | Not needed for the tweak package build |
| `zsign`, `ideviceinstaller` (`libimobiledevice`) | Signing and installing an IPA on a device | Optional; only for `scripts/install.sh` |

## Get the source and check status

```sh
git status
git branch --show-current
git remote -v
```

The Phase 5–10 work lives in an uncommitted working tree on top of the existing history. Preserve
branches and remotes; do not reset, rebase, squash or push. Reference artifacts (`*.ipa` under
`outputs/` and the workspace) are read-only evidence.

## Environment variables

| Variable | Default | Used by |
|---|---|---|
| `THEOS` | `$HOME/theos` | Theos Makefiles; pass explicitly if not at the default |
| `MOD_VERSION` | read from `version.txt` (`4.0.0` since Build 158 — see [versioning](versioning.md)) | `scripts/pipeline.sh` output naming/packaging |
| `PIXIE` | `1` | `scripts/pipeline.sh`; `0` is the diagnostic-only no-Pixie path (`--no-pixie` is equivalent). Required/on by default |
| `SIGN_P12`, `SIGN_PROFILE`, `SIGN_P12_PASSWORD` | none | Read by `scripts/install.sh` from the gitignored `.signing.env`; never commit these |

Signing secrets belong only in `.signing.env` (ignored) or your shell environment. Certificates and
profiles can live under the ignored `Developer/` folder. Do not print or commit their contents.

## First checks

From the repository root:

```sh
sh scripts/check-layers.sh
cd tweak && THEOS=$HOME/theos env -u MAKELEVEL gmake clean package; cd ..
sh harness/phase7/test.sh
sh harness/pixie/test.sh
sh harness/vitrine/test.sh
python3 scripts/branding-audit.py --quiet
python3 scripts/validate-docs.py
```

Expected: the layer check, tweak package build, the three harnesses, the branding audit and the
docs validator pass. `harness/icons`, `harness/morph`, `harness/player` and `harness/update` have
known pre-existing failures; see [Testing](testing.md) and `outputs/test-results.md`.

## Base IPA and signing (only if building/installing)

- A **clean, unmodified Spotify 9.2.4 IPA** is accepted as input only for the explicit
  `--development-preview` path. The production foundation gate (`--foundation v4`) rejects clean
  Spotify bases with exit 3: it requires an authorized, buildable Chroma 9.2.4 foundation. The
  gate also rejects modified, already-compiled, other-version and compiled-only Chroma inputs
  (`scripts/verify-foundation.py`, exit codes 2–5). The reference test IPA in this workspace is
  rejected on purpose.
- Read `scripts/pipeline.sh` header comments and `--help` before use. `--check` always runs the
  canonical foundation gate, `--foundation` accepts only `v4` (other modes, malformed arguments and
  `identify` are refused with exit 2), and the explicit `--development-preview` path still requires
  clean decrypted 9.2.4 input, Pixie and the publishable checks. Do not bypass the gate.
- For installation, copy `.signing.env.example` if present (or create `.signing.env`) with:

  ```sh
  SIGN_P12=/absolute/path/to/cert.p12
  SIGN_PROFILE=/absolute/path/to/profile.mobileprovision
  SIGN_P12_PASSWORD=…
  ```

  `scripts/install.sh` uses `zsign` and `ideviceinstaller`. The provisioning profile must match the
  bundle identifier and entitlements of the patched app (including App Groups used by the widget
  extensions). No installation is performed by this phase.
- **Current blocker:** the canonical IPA pipeline cannot run until an authorized, buildable Chroma
  9.2.4 foundation is supplied (a clean 9.2.4 reference exists under `~/Downloads/SpotifyIPAs/`
  but is refused by v4 policy); see [Building](building.md) and
  `outputs/phase9-build-pipeline-audit.md`.

## Next steps

- [Building](building.md)
- [Testing](testing.md)
- [Debugging](debugging.md)
- [Adding a feature](adding-a-feature.md)
- [Repository structure](repository-structure.md)
