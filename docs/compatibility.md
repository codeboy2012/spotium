# Compatibility and requirements

Spotium targets a narrow, fail-closed host baseline. A matching class, selector or flag in a
Spotify binary is **presence evidence only**; it is not proof that a hook behaves correctly at
runtime.

## Spotify versions

| Spotify version | Support | Notes |
|---|---|---|
| **9.2.4** (build `920402656`) | **Primary target** | All source, hooks, static checks and host tests target this build. Runtime and device behaviour remain unverified. |
| 9.1.90 (build `919002269`) | Legacy reference | Recognised as “likely” by environment warnings and covered by some Pixie profiles/harness checks; no Spotium runtime claim. |
| 9.2.8 (build `920802985`) | **Unsupported, fail-closed** | No build profile; pipeline and Pixie target selection refuse it. No compatibility is claimed. |
| Any other version | Unsupported | The pipeline refuses it; Mod Settings shows an environment warning if a tweak is loaded manually. |

The 77-requirement foundation gate and Pixie 9.2.4 policy are intentionally not weakened. See
[Spotify 9.2.4 compatibility](detailed/spotify-compatibility/spotify-9.2.4-compatibility.md) and
[compatibility matrix](detailed/spotify-compatibility/spotify-compatibility-matrix.md).

## iOS and device features

| Requirement | Applies to |
|---|---|
| **iOS 16+** | Minimum tweak deployment target; Native look. |
| **iOS 17+** | Live Activity. |
| **iOS 18+** | Redesigned look. iOS 18 uses dark system-material/solid fallbacks where Liquid Glass is unavailable. |
| **iOS 26+** | Liquid Glass surfaces where available; animated lock-screen artwork. |
| **Physical device** | No feature has verified physical-device evidence yet; checklists remain unexecuted. Device model, iOS version, Spotify build, package/IPA hash and logs must be recorded before marking anything verified. |

Simulator coverage exists on iOS 17.5, 18.6 and 26.3 for parts of the redesign compatibility
layer, and on iPhone 16e iOS 26.3 for settings, Workshop, shader and player harnesses. Simulator
results are not device verification. Features that rely on absent Spotify 9.2.4 host classes
(such as double-tap artwork gesture zones) remain inert or **In development**.

## Build environment

- macOS with full Xcode providing an **iPhoneOS 26+ SDK** and `swiftc`.
- [Theos](https://theos.dev) in `$THEOS` (default `~/theos`).
- `gmake`, `ldid`, `dpkg-deb`, `python3`, `cyan` (`uv tool install 'cyan @ git+https://github.com/asdfzxcvbn/pyzule-rw'`)
  and Pillow; `xz`/`lzma` optional (gzip fallback).
- Rust 1.86+ and targets listed in `vendor/cloudflare-tunnel/README.md` for the optional Web
  Player tunnel engine.
- For signing/installing: `zsign` and `ideviceinstaller` (`brew install zsign ideviceinstaller`).
- Node.js 24+ for Safari content-script tests; iOS Simulator for simulator harnesses.

Detailed prerequisites and commands: [setup](detailed/development/setup.md) and
[building](detailed/development/building.md).

## Installation availability

No public Spotium v4 IPA is distributed. The default v4 IPA pipeline is blocked by the
fail-closed foundation gate (an authorized, buildable Chroma 9.2.4 foundation is missing). An
explicit `--development-preview` path exists for maintainers in an authorized environment with a
clean decrypted Spotify 9.2.4 input; it produces an unstable, unsigned development IPA and
publishes nothing. This repository's only GitHub prerelease (`v3.6.2-dev.1-preview`) is an
earlier test entry, **not Spotium v4**, and has no IPA asset. The predecessor **PwEevee**
repository keeps historical public releases with IPA/.deb assets (21 releases, 44 assets); those
legacy PwEevee builds are not Spotium v4. No Spotium v4 prerelease or stable release has been
published yet. See [release notes](release-notes.md).
