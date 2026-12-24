# Spotium v4 test IPA — contents and embedded-component verification

Artifact: `outputs/Spotium-v4-test.ipa`
Size: 155,270,194 bytes (148 MiB / 155.3 MB)
SHA-256: `2ded030da9b1004f3b11201d380d6eb1deda78103a52e497e2ee83b065e56f10`
Verification date: 21 December 2026 (local session 20–21 December 2026).

## Archive and payload

- `unzip -tq`: **No errors detected** in compressed data.
- Entry count: **1,417**; duplicate entries: **none**.
- Single host payload: `Payload/Spotify.app`; no Watch app remains (base's Watch directory was removed; no Watch paths in the output).
- All **116** plists in the extracted payload pass `plutil -lint`; no lint failures.
- `scripts/check-safari-ipa.py outputs/Spotium-v4-test.ipa`: **passed** — artifact `Spotium-v4-test.ipa`, Spotify `9.2.4`, Safari extension `com.spotify.client.links`.

## Host app (`Payload/Spotify.app`)

| Key | Value |
|---|---|
| `CFBundleIdentifier` | `com.spotify.client` |
| `CFBundleExecutable` | `Spotify` |
| `CFBundleName` / DisplayName | `Spotify` / `Spotify` (unchanged) |
| `CFBundleShortVersionString` | `9.2.4` |
| `CFBundleVersion` | `920402656` |
| `MinimumOSVersion` | `16.1` |
| `UIDeviceFamily` | `[1, 2]` (iPhone, iPad) |
| `DTPlatformName` / `DTSDKName` | `iphoneos` / `iphoneos27.1` (inherited base value) |
| `UIDesignRequiresCompatibility` | `False` (iOS 26 Liquid Glass path; base value preserved/set by plist) |
| `NSSupportsLiveActivities` | `True` |
| `NSSupportsLiveActivitiesFrequentUpdates` | `True` |
| `UIFileSharingEnabled` / `LSSupportsOpeningDocumentsInPlace` | `True` / `True` |
| `NSLocalNetworkUsageDescription` | Present: Web Player second-screen page on local Wi-Fi |
| Phone orientations | Portrait, LandscapeLeft, LandscapeRight |
| iPad orientations | LandscapeRight, LandscapeLeft, PortraitUpsideDown, Portrait |
| Background modes | inherited audio/external-accessory/remote-notification/fetch/processing/bluetooth modes |

### Embedded components

| Component | Path | Identifier | Min iOS | Architecture | Notes |
|---|---|---|---|---|---|
| Main Spotify binary | `Payload/Spotify.app/Spotify` | `com.spotify.client` | 16.1 | arm64 | loads `@rpath/spotifyglass.dylib` and `@rpath/SpotifyGlassAppGroups.dylib`; rpath `@executable_path/Frameworks` |
| Spotium tweak | `Frameworks/spotifyglass.dylib` | tweak | — | arm64 | 8,554,192 bytes packaged; stripped; linked with audio + Rust tunnel static libraries |
| App Group shim | `Frameworks/SpotifyGlassAppGroups.dylib` | — | — | arm64 | 86,704 bytes packaged; loaded by app and widget |
| Live Activity extension | `PlugIns/SpotifyGlassLiveActivity.appex` | `com.spotify.client.liveactivity` | **17.0** (higher than the app's 16.1 floor) | arm64 | WidgetKit extension; `SpotifyGlassLiveActivity` executable; `Metadata.appintents` included |
| Safari web extension | `PlugIns/SpotifyGlassLinks.appex` | `com.spotify.client.links` | 16.0 | arm64 | `SpotifyGlassLinks` executable; `manifest.json`, `content.js`, `images/icon-{48,96,128,256,512}.png`; version 9.2.4 (920402656) matches host |
| Spotify's existing widget | `PlugIns/WidgetExtension.appex` | `com.spotify.client.widgetnowplaying` | 16.1 | arm64 | patched to load `@rpath/SpotifyGlassAppGroups.dylib` (weak; rpath `@executable_path/../../Frameworks` resolves to app `Frameworks`); existing `WidgetExtension` binary retained |
| Spotify's existing intents extension | `PlugIns/IntentsExtension.appex` | host extension | — | arm64 | retained |
| Spotify's notification extensions | `NotificationContentExtension.appex`, `NotificationServiceExtension.appex` | host extensions | — | arm64 | retained |

Other existing embedded frameworks (`MetaSmartGlassesKit.framework`, `RiveRuntime.framework`, `SpotifyShared.framework`) are retained.

**iOS floor mismatch:** the host app targets iOS 16.1, but the Live Activity extension's `MinimumOSVersion` is 17.0 (built with target `arm64-apple-ios17.0`). Live Activity is therefore only supported on iOS 17+ in this build; on iOS 16.1–16.x the app floor is met but the Live Activity widget is outside its declared minimum. This was not changed in this pass because the Swift widget/App Intents code targets iOS 17 APIs; it is documented for the device-testing plan.

### App Intents

- `Metadata.appintents/extract.actionsdata` in the host grew to 108,479 bytes; merge log: **“7 actions added to 18 of the app's”**. The widget extension also carries its own `Metadata.appintents`.
- This metadata is what lets Live Activity / App Intent actions resolve inside Spotify. Runtime behavior in Shortcuts/Action Button was **not** device-tested.

### App icons

- **Primary icon:** cyan replaced the icon via `-k assets/branding/spotium-icon-1024.png`; output plist points to `cyan_e0d1e82a60x60` / `cyan_e0d1e82a76x76` (`CFBundleIconName cyan_e0d1e82a`). Generated files: `cyan_e0d1e82a60x60@2x.png` (120×120 RGBA, 23,363 bytes) and `cyan_e0d1e82a76x76@2x~ipad.png` (152×152 RGBA, ~35 KB). Their pixel content is close to a resized copy of the supplied Spotium icon. **Note:** cyan generated only @2x phone and iPad 2x files; there is no 60x60@3x (180×180) primary loose PNG, and `Assets.car` was left unchanged from base. Whether 3x iPhones fall back cleanly to the 120×120 file must be checked on device; the base app's loose `AppIcon60x60@2x.png` / `AppIcon76x76@2x~ipad.png` files are unchanged but are no longer referenced by `CFBundleIcons`.
- **Alternate icons:** 73 alternates in both `CFBundleIcons` (phone) and `CFBundleIcons~ipad`, 73 `SGAppIconPreviews/` images, `SGAppIconCatalog.json`, four generated files per icon (120, 180, 152, 167 px RGBA), reported verified by `scripts/app-icons.py`: `discovered=82 added=73 skipped=9 (blank=4, picker=0, chroma=5, unrelated=0, duplicate=0) verified=73`. Original `icons/` files were not modified. The picker and icon switching were **not** visually run.

## Architectures and linkage

- `Spotify`, `spotifyglass.dylib`, `SpotifyGlassAppGroups.dylib`, `SpotifyGlassLiveActivity`, `SpotifyGlassLinks`, and the existing `WidgetExtension` are all **thin arm64** Mach-O binaries. No 32-bit or x86_64 slices are present (matches the arm64 decrypted base).
- `spotifyglass.dylib` links only system frameworks/libraries (39 lines in `otool -L`, including weak `ActivityKit`, `AppIntents`, `AVFAudio`, `CoreHaptics`, `CoreMotion`, `Network`, `NaturalLanguage`, `Security`, `SystemConfiguration`, `PhotosUI`, `-liconv`, system Swift runtime dylibs). Audio and Cloudflare-tunnel code are statically linked (no separate vendor dylibs needed).
- The widget's `@rpath/SpotifyGlassAppGroups.dylib` is a weak load with the correct `../../Frameworks` rpath; the app's load command uses `@executable_path/Frameworks`. Both files exist at those paths.
- Flag symbols **`_SGFlagTable`** and **`_SGFlagCount`** are present in the packaged tweak dylib. 219 unique `spotifyglass.*` preference keys are visible in the binary (for example `spotifyglass.adblock.ads`, `spotifyglass.adblock.upsells`, `spotifyglass.adblock.searchVideos`, `spotifyglass.adblock.socialProof`, `spotifyglass.accent`, `spotifyglass.amoled`).
- Feature strings/symbols checked in the packaged dylib include Audio effects/AutoEq, imported LRC, Web Player, Public Web Player/Cloudflare Quick Tunnel, Local Files, Mod Info, and “Premium, ads & privacy”.

## Preferences and settings registration

- There is no Settings.app preference bundle; settings are registered in code and stored in the app's `NSUserDefaults` under the `spotifyglass.` key prefix (219 unique literal keys present in the packaged dylib). The project plist (`plist/liquid-glass.plist`) contributes app-level Info.plist keys; no separate tweak filter plist is needed for the injected app (the Theos `.deb` carries the Substrate filter plist).
- Settings export/import/reset and hooks are compiled in the dylib; visual layout and per-hook settings behavior were not device-tested.

## Signing state in the output (important)

- The IPA is **fakesigned/ad-hoc**, as produced by `cyan -s` with ldid. Each checked executable/bundle has an embedded CodeDirectory (no CMS signature, `TeamIdentifier=not set`), and `codesign --verify` reports **“code object is not signed at all”**. This is expected for ldid fakesigning and is **not** a valid Apple-signed bundle for stock iOS installation.
- The main app still carries the base Spotify entitlements inherited during fakesign, including `application-identifier 8W66MEA7DD.com.spotify.client`, `com.apple.developer.team-identifier 2FNC3A47ZF`, `aps-environment production`, associated domains, Apple Sign In, Siri, HealthKit, multicast, and application groups `group.com.spotify.client.notification` and `group.com.spotify.client.widget`. The widget carries Spotify's original team ID and group `group.com.spotify.client.widget`.
- The App Groups shim exists to redirect those Spotify group suites into whichever application group the **re-signed** install actually has. If the re-signing profile has no `com.apple.security.application-groups` entitlement, the shim has no host group to redirect to and the Spotify home-screen widget will stay on its placeholder.
- Re-signing is therefore required before normal device installation; see `signing-and-install.md`.

## Build log scope

The pipeline redirects Theos compile output to `/dev/null`. `outputs/build.log` therefore contains the full pipeline log plus a separate clean compile/package run of the same source (exit 0). The packaged tweak in the final IPA is 8,554,192 bytes after cyan's fakesign; the standalone clean package's pre-signing `.theos/obj` dylib is 8,487,520 bytes and staged dylib 8,554,240 bytes.

## Logos and layer checks

- All **94 `.x` Logos sources** in `tweak/Sources` have matching compiled objects under `tweak/.theos/obj/arm64` (94 built `.x.*.o`), plus 130 `.m` and 3 `.swift` objects = 227 total. `scripts/check-layers.sh` exited 0.
- `scripts/check-safari-ipa.py` passed.
- Original decrypted IPA SHA-256 list is unchanged after the build and test runs.

## Not verified here

Device installation, launch, UI, hooks, audio output, network features, icon picker switching, primary icon on a 3x device, Live Activity, widget data sharing, Shortcuts/Action Button, Safari enablement, and all on-device behavior remain unverified. No real iPhone test was possible because signing credentials/profile and signing/install tools are missing. See `blocked-and-unverified.md`.
