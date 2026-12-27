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

Simulator coverage exists on iOS 17.5, 18.6, 26.3 and 27.3 for parts of the redesign compatibility
layer, on iPad Pro 11-inch simulators for the compatibility harness, and on iPhone 16e iOS 26.3 for
settings, Workshop, shader and player harnesses. Simulator results are not device verification.
Features that rely on absent Spotify 9.2.4 host classes (such as double-tap artwork gesture zones)
remain inert or **In development**.

## Apple-silicon Mac compatibility (Designed for iPad)

Spotium continues to distribute one `.ipa` and produces no `.dmg`, `.pkg`, separate native macOS
target or installer. The bundle identity, versioning, Spotify 9.2.4 target and feature configuration
stay the same. The IPA's Info.plist carries the Apple-supported Designed for iPad settings
(`plist/liquid-glass.plist`): `UIDeviceFamily` 1 and 2, `UIRequiresFullScreen=false` for resizable
windows, all four `UISupportedInterfaceOrientations~ipad` orientations,
`UIApplicationSupportsIndirectInputEvents=true` for pointer and trackpad input, and
`LSMinimumSystemVersion=13.0` (macOS 13 Ventura or later; the tweak strong-links AppIntents and the
Swift concurrency runtime, so macOS 11–12 are not claimed). Availability on Mac in App Store Connect
is a distribution-side setting, not a repository build flag.

- **Hardware:** intended for Apple-silicon (M-series) Macs running macOS 13 or later in the iPad app
  compatibility environment. Intel Macs, Intel Hackintosh systems and Apple-silicon Hackintosh
  configurations are unsupported and not claimed. ARM64 architecture or compilation is not Mac
  runtime evidence.
- **Interface:** the iPad layout is reused on Mac. The phone-only landscape lyrics window and its
  settings rows are hidden on Mac; iPad keeps its existing landscape lyrics window and rows. The
  artwork field falls back to screen bounds instead of a fixed iPhone size, and action/share sheets
  always carry a valid popover anchor and source rectangle. On a regular-width window wider than a
  700 pt column (iPad landscape or a resized Mac window), Spotium's settings pages keep their table
  centred in that readable column instead of stretching cards across the whole window; compact
  widths are unchanged. On regular width the glass tab bar also makes room above Spotify's
  fixed-height bar when the glass bar measures taller, so the now playing bar and pages clear it.
  Existing keyboard commands stay available; UIKit indirect-input support supplies pointer and
  trackpad interaction.
- **Disabled gracefully on Mac:** Live Activities (root row and page hidden/unavailable; ActivityKit
  stays optional, the Swift bridge is never called, and the Live Activity extension picks an empty
  WidgetKit bundle on Mac with ActivityKit weak-linked), lock-screen lyrics, the lock-screen widget
  settings page, animated lock-screen artwork, Game Mode, Vibrations/Music Haptics and other Taptic
  Engine feedback, and AirPods gestures/head tracking. Their rows are hidden on Mac, their hooks are
  not installed, lock-screen Workshop styles are not registered, and settings pages show a
  "Not available on Mac" note if opened directly. Environment warnings do not report these as iOS
  configuration faults on Mac.
- **Appearance:** Liquid Glass and the other appearance options keep their runtime capability checks
  and blur/solid fallbacks.
- **Other systems:** App Groups use the system entitlement API; the App Groups shim exits without
  swizzling when the re-signed app has no group entitlement. Spotify's own widget extension,
  notifications, media controls, audio session, Local Files, Web Player and settings have no separate
  Mac code path.

### Platform test status (27 December 2026)

| Platform | Status | Evidence and limits |
|---|---|---|
| iPad simulator | Partial | The source compatibility harness passed on iPad Pro 11-inch (M4) iOS 18.6 (62 redesign + 21 native checks) and iPad Pro 11-inch (M5) iOS 27.3 (64 + 21 checks), 0 failures. The device-slice `.ipa` (arm64, `UIRequiredDeviceCapabilities=arm64`) cannot be installed in the iOS Simulator, so the IPA and Spotify 9.2.4 were not run there. |
| iPhone simulator | Partial | The same harness passed on iPhone 16 Pro iOS 18.6 (62 + 21 checks) and iPhone 18 Pro iOS 27.3 (64 + 21 checks), 0 failures. The `.ipa` is not simulator-installable; iPhone source behaviour is covered by static checks and the harness, not by running Spotify. |
| Apple-silicon Mac (Designed for iPad) | Unavailable here / unverified | Host is arm64 macOS 27.3.1 (build 26C91) with Xcode 27.3. The rebuilt unsigned ad-hoc IPA passes final IPA verification, including the new Mac compatibility plist checks, and the Live Activity extension weak-links ActivityKit (verified with `otool`). A sideloaded ad-hoc/unsigned IPA has no supported install path into the Mac Designed-for-iPad runtime here (no code-signing identity, and the undocumented wrapper launch expects a development-signed/provisioned app). The app was not launched on Mac, so Mac support is not claimed as verified. |

Feature-level Mac status follows the same evidence: iPad layout, resizable windows, pointer/trackpad,
keyboard, scrolling, navigation, settings, context menus, dialogs, lyrics and media controls are
implemented or statically audited but unverified at Mac runtime. Live Activity, lock-screen lyrics
and widget settings, animated lock-screen artwork, Game Mode, Taptic Engine/Vibrations and AirPods
gestures are unavailable by design on Mac. Liquid Glass and App Groups
are capability/entitlement checked, not Mac-runtime verified. See
[Mac compatibility testing](detailed/development/testing.md#apple-silicon-mac-compatibility-testing-designed-for-ipad).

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
clean decrypted Spotify 9.2.4 input; it produces an unsigned development-preview (alpha) IPA and
publishes nothing. This repository's only GitHub prerelease (`v3.6.2-dev.1-preview`) is an
earlier test entry, **not Spotium v4**, and has no IPA asset. The predecessor **PwEevee**
repository keeps historical public releases with IPA/.deb assets (21 releases, 44 assets); those
legacy PwEevee builds are not Spotium v4. No Spotium v4 prerelease or stable release has been
published yet. See [release notes](release-notes.md).
