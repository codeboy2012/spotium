# Chroma 1.3.0 — Component Architecture, Dependencies and Provenance

**Date:** 21 December 2026  
**Scope:** Chroma 1.3.0 reference C13 (`out/chroma-1.3.0.ipa`, 174,006,779 bytes, SHA-256 `23b7fa30…a2ed29`; main dylib 1.3.0-beta.4, Spotify 9.2.8 build 920802985), compared with Chroma 1.2.0 (`out/chroma-1.2.0.ipa`, C12) and the supplied 1.2.0 kit (`out/spoti.pw-1.2.0-kit.zip`).  
**Nature:** Static analysis only. No runtime behavior is claimed from symbols, strings or resources. Nothing in the reference artifacts, kit, app source, build configuration, gate or Git history was changed. Temporary extraction under `/tmp` was deleted after inspection.  
**Machine-readable companions:** `outputs/chroma-1.3.0-component-inventory.json` (278 changed/added/removed entries), `outputs/chroma-kit-manifest.json` (54 kit members), `outputs/chroma-evidence-register.json`, `outputs/chroma-dependencies.md`.

## 1. Component inventory summary

- Reference files: clean Spotify 9.2.8 has 856 files; C13 has 1033 files.
- Relative to clean Spotify 9.2.8: **225 added**, **5 changed stock**, **48 removed** (46 Watch-app files + 2 Apple ZIP metadata files). Prior audits describe 230 expected Chroma components = 225 added + 5 changed stock (the 225 = main dylib + 3 helper dylibs + 10 Links appex files + 5 Live Activity appex files + 164 icon frames + 42 icon previews).
- Icons: **41 alternate icon entries** + primary `SGPrimaryIcon`/look `DiscoChroma`; **206 `SGAppIcon` PNGs** in the bundle root (164 frames + 42 previews: 41 alternates + `Spotify.png` default preview). No standalone `.metal`, `.metallib`, `.mlmodel`, lyrics package, font or sound files were found; shaders, models, timing, ambient and copy are compiled in or fetched at runtime.

### 1.1 Added component groups

| Category | Count | What it is | Related features | Chroma source? | In 1.2.0 kit? |
|---|---:|---|---|---|---|
| `helper-dylib-appgroups` | 1 | App Group shim `SpotifyGlassAppGroups.dylib` | Shared app/extension storage | Compiled only | Yes, byte-identical |
| `helper-dylib-automix` | 1 | AutoMix helper `SpotifyGlassAutoMix.dylib` | CH-MP-08 AutoMix | Compiled only; weak-links private SonicKit | Yes, byte-identical |
| `helper-dylib-automix26` | 1 | AutoMix iOS 26 helper `SpotifyGlassAutoMix26.dylib` | CH-MP-08 AutoMix | Compiled only; weak-links private SonicKit | Yes, byte-identical |
| `main-tweak-dylib` | 1 | Main tweak binary `Payload/Spotify.app/Frameworks/spotifyglass.dylib` | Nearly all 85 features | Compiled only | No (kit has 1.2.0 dylib) |
| `extension-spotifyglasslinks` | 10 | Safari web extension `SpotifyGlassLinks.appex` (10 files) | CH-EI-01 | Compiled + JS/JSON resources | No (new in C13) |
| `extension-spotifyglassliveactivity` | 5 | Live Activity `SpotifyGlassLiveActivity.appex` (5 files) | CH-EI-02, CH-MP-13, CH-EI-03 | Compiled + metadata | 1.2.0 appex exists; 5 C13 members differ / not matched |
| `alternate-icon-asset` | 164 | 164 `SGAppIcon*` frame PNGs at bundle root | CH-AC-06 | Artwork assets | No (kit has protected icon blobs) |
| `alternate-icon-preview` | 42 | 42 icon preview PNGs under `SGAppIconPreviews` (names listed below) | CH-AC-06 | Artwork assets | No |

### 1.2 Key binary hashes and sizes

| Component | Path in C13 | Size (bytes) | SHA-256 | Notes |
|---|---|---:|---|---|
| helper-dylib-appgroups | `Payload/Spotify.app/Frameworks/SpotifyGlassAppGroups.dylib` | 68,976 | `b6ae743750aee940a0e919bb6f91b06c8efd40c41500af7a79354f2864623ea2` | Binaries compared in `chroma-1.3.0-vs-1.2.0.md` |
| helper-dylib-automix | `Payload/Spotify.app/Frameworks/SpotifyGlassAutoMix.dylib` | 116,576 | `b49bcab6652380f7d76fb8dafb595583088c58d2f303101b346218df7384c69a` | Binaries compared in `chroma-1.3.0-vs-1.2.0.md` |
| helper-dylib-automix26 | `Payload/Spotify.app/Frameworks/SpotifyGlassAutoMix26.dylib` | 84,560 | `46fc3b5917682cdfc216f2a27430f8c25b452dd418abacd5e93027503c1bcb58` | Binaries compared in `chroma-1.3.0-vs-1.2.0.md` |
| main-tweak-dylib | `Payload/Spotify.app/Frameworks/spotifyglass.dylib` | 19,059,088 | `597068a7cbf3268eb876d011884947c972cd0c61cc4b425631f10c54e6d63198` | Binaries compared in `chroma-1.3.0-vs-1.2.0.md` |

Helper identity across versions (from prior audits and this pass): `SpotifyGlassAutoMix.dylib`, `SpotifyGlassAutoMix26.dylib` and `SpotifyGlassAppGroups.dylib` are byte-identical across C12, C13 and the 1.2.0 kit (3 of the 5 kit members matching C13; the other 2 are `version.json` metadata files).

### 1.3 Changed stock components and removed files

| Path | Change | Category | Notes |
|---|---|---|---|
| `Payload/Spotify.app/Assets.car` | changed | stock-assets-catalog-modified | Stock Spotify 9.2.8 file changed by Chroma; modified version is part of the Chroma delta. |
| `Payload/Spotify.app/Info.plist` | changed | stock-main-info-plist-modified | Stock Spotify 9.2.8 file changed by Chroma; modified version is part of the Chroma delta. |
| `Payload/Spotify.app/Metadata.appintents/extract.actionsdata` | changed | stock-app-intents-metadata-modified | Stock Spotify 9.2.8 file changed by Chroma; modified version is part of the Chroma delta. |
| `Payload/Spotify.app/PlugIns/WidgetExtension.appex/WidgetExtension` | changed | stock-widget-binary-modified | Stock Spotify 9.2.8 file changed by Chroma; modified version is part of the Chroma delta. |
| `Payload/Spotify.app/Spotify` | changed | stock-main-binary-modified | Stock Spotify 9.2.8 file changed by Chroma; modified version is part of the Chroma delta. |
| `META-INF/com.apple.FixedZipMetadata.bin` | removed | apple-zip-metadata-removed | Removed by Chroma relative to stock Spotify 9.2.8; must stay absent. |
| `META-INF/com.apple.ZipMetadata.plist` | removed | apple-zip-metadata-removed | Removed by Chroma relative to stock Spotify 9.2.8; must stay absent. |
| `Payload/Spotify.app/Watch/WatchApp.app/Assets.car` | removed | watch-app-removed | Watch app file removed by Chroma relative to stock 9.2.8 (46 files total); must stay absent. |
| `Payload/Spotify.app/Watch/WatchApp.app/Fonts.bundle/SpotifyMixMono-Regular.otf` | removed | watch-app-removed | Watch app file removed by Chroma relative to stock 9.2.8 (46 files total); must stay absent. |
| `Payload/Spotify.app/Watch/WatchApp.app/Fonts.bundle/SpotifyMixUI-Arab-Bold.ttf` | removed | watch-app-removed | Watch app file removed by Chroma relative to stock 9.2.8 (46 files total); must stay absent. |
| `Payload/Spotify.app/Watch/WatchApp.app/Fonts.bundle/SpotifyMixUI-Arab-Regular.ttf` | removed | watch-app-removed | Watch app file removed by Chroma relative to stock 9.2.8 (46 files total); must stay absent. |
| `Payload/Spotify.app/Watch/WatchApp.app/Fonts.bundle/SpotifyMixUI-Bold.ttf` | removed | watch-app-removed | Watch app file removed by Chroma relative to stock 9.2.8 (46 files total); must stay absent. |
| `Payload/Spotify.app/Watch/WatchApp.app/Fonts.bundle/SpotifyMixUI-BoldItalic.ttf` | removed | watch-app-removed | Watch app file removed by Chroma relative to stock 9.2.8 (46 files total); must stay absent. |
| `Payload/Spotify.app/Watch/WatchApp.app/Fonts.bundle/SpotifyMixUI-Cyrl-Bold.ttf` | removed | watch-app-removed | Watch app file removed by Chroma relative to stock 9.2.8 (46 files total); must stay absent. |
| `Payload/Spotify.app/Watch/WatchApp.app/Fonts.bundle/SpotifyMixUI-Cyrl-Regular.ttf` | removed | watch-app-removed | Watch app file removed by Chroma relative to stock 9.2.8 (46 files total); must stay absent. |
| `Payload/Spotify.app/Watch/WatchApp.app/Fonts.bundle/SpotifyMixUI-Grek-Bold.ttf` | removed | watch-app-removed | Watch app file removed by Chroma relative to stock 9.2.8 (46 files total); must stay absent. |
| `Payload/Spotify.app/Watch/WatchApp.app/Fonts.bundle/SpotifyMixUI-Grek-Regular.ttf` | removed | watch-app-removed | Watch app file removed by Chroma relative to stock 9.2.8 (46 files total); must stay absent. |
| `Payload/Spotify.app/Watch/WatchApp.app/Fonts.bundle/SpotifyMixUI-Hebr-Bold.ttf` | removed | watch-app-removed | Watch app file removed by Chroma relative to stock 9.2.8 (46 files total); must stay absent. |
| `Payload/Spotify.app/Watch/WatchApp.app/Fonts.bundle/SpotifyMixUI-Hebr-Regular.ttf` | removed | watch-app-removed | Watch app file removed by Chroma relative to stock 9.2.8 (46 files total); must stay absent. |
| `Payload/Spotify.app/Watch/WatchApp.app/Fonts.bundle/SpotifyMixUI-Regular.ttf` | removed | watch-app-removed | Watch app file removed by Chroma relative to stock 9.2.8 (46 files total); must stay absent. |
| `Payload/Spotify.app/Watch/WatchApp.app/Fonts.bundle/SpotifyMixUI-RegularItalic.ttf` | removed | watch-app-removed | Watch app file removed by Chroma relative to stock 9.2.8 (46 files total); must stay absent. |
| `Payload/Spotify.app/Watch/WatchApp.app/Fonts.bundle/SpotifyMixUI-Thai-Bold.ttf` | removed | watch-app-removed | Watch app file removed by Chroma relative to stock 9.2.8 (46 files total); must stay absent. |
| `Payload/Spotify.app/Watch/WatchApp.app/Fonts.bundle/SpotifyMixUI-Thai-Regular.ttf` | removed | watch-app-removed | Watch app file removed by Chroma relative to stock 9.2.8 (46 files total); must stay absent. |
| `Payload/Spotify.app/Watch/WatchApp.app/Fonts.bundle/SpotifyMixUITitle-Arab-Bold.ttf` | removed | watch-app-removed | Watch app file removed by Chroma relative to stock 9.2.8 (46 files total); must stay absent. |
| `Payload/Spotify.app/Watch/WatchApp.app/Fonts.bundle/SpotifyMixUITitle-Arab-Extrabold.ttf` | removed | watch-app-removed | Watch app file removed by Chroma relative to stock 9.2.8 (46 files total); must stay absent. |
| `Payload/Spotify.app/Watch/WatchApp.app/Fonts.bundle/SpotifyMixUITitle-Cyrl-Bold.ttf` | removed | watch-app-removed | Watch app file removed by Chroma relative to stock 9.2.8 (46 files total); must stay absent. |
| `Payload/Spotify.app/Watch/WatchApp.app/Fonts.bundle/SpotifyMixUITitle-Cyrl-Extrabold.ttf` | removed | watch-app-removed | Watch app file removed by Chroma relative to stock 9.2.8 (46 files total); must stay absent. |
| `Payload/Spotify.app/Watch/WatchApp.app/Fonts.bundle/SpotifyMixUITitle-Grek-Bold.ttf` | removed | watch-app-removed | Watch app file removed by Chroma relative to stock 9.2.8 (46 files total); must stay absent. |
| `Payload/Spotify.app/Watch/WatchApp.app/Fonts.bundle/SpotifyMixUITitle-Grek-Extrabold.ttf` | removed | watch-app-removed | Watch app file removed by Chroma relative to stock 9.2.8 (46 files total); must stay absent. |
| `Payload/Spotify.app/Watch/WatchApp.app/Fonts.bundle/SpotifyMixUITitle-Hebr-Bold.ttf` | removed | watch-app-removed | Watch app file removed by Chroma relative to stock 9.2.8 (46 files total); must stay absent. |
| `Payload/Spotify.app/Watch/WatchApp.app/Fonts.bundle/SpotifyMixUITitle-Hebr-Extrabold.ttf` | removed | watch-app-removed | Watch app file removed by Chroma relative to stock 9.2.8 (46 files total); must stay absent. |
| `Payload/Spotify.app/Watch/WatchApp.app/Fonts.bundle/SpotifyMixUITitle-Thai-Bold.ttf` | removed | watch-app-removed | Watch app file removed by Chroma relative to stock 9.2.8 (46 files total); must stay absent. |
| `Payload/Spotify.app/Watch/WatchApp.app/Fonts.bundle/SpotifyMixUITitle-Thai-Extrabold.ttf` | removed | watch-app-removed | Watch app file removed by Chroma relative to stock 9.2.8 (46 files total); must stay absent. |
| `Payload/Spotify.app/Watch/WatchApp.app/Fonts.bundle/spoticon.ttf` | removed | watch-app-removed | Watch app file removed by Chroma relative to stock 9.2.8 (46 files total); must stay absent. |
| `Payload/Spotify.app/Watch/WatchApp.app/Info.plist` | removed | watch-app-removed | Watch app file removed by Chroma relative to stock 9.2.8 (46 files total); must stay absent. |
| `Payload/Spotify.app/Watch/WatchApp.app/PkgInfo` | removed | watch-app-removed | Watch app file removed by Chroma relative to stock 9.2.8 (46 files total); must stay absent. |
| `Payload/Spotify.app/Watch/WatchApp.app/PlugIns/WatchIntentsExtension.appex/Info.plist` | removed | watch-app-removed | Watch app file removed by Chroma relative to stock 9.2.8 (46 files total); must stay absent. |
| `Payload/Spotify.app/Watch/WatchApp.app/PlugIns/WatchIntentsExtension.appex/PrivacyInfo.xcprivacy` | removed | watch-app-removed | Watch app file removed by Chroma relative to stock 9.2.8 (46 files total); must stay absent. |
| `Payload/Spotify.app/Watch/WatchApp.app/PlugIns/WatchIntentsExtension.appex/Protobuf_Protobuf.bundle/PrivacyInfo.xcprivacy` | removed | watch-app-removed | Watch app file removed by Chroma relative to stock 9.2.8 (46 files total); must stay absent. |
| `Payload/Spotify.app/Watch/WatchApp.app/PlugIns/WatchIntentsExtension.appex/WatchIntentsExtension` | removed | watch-app-removed | Watch app file removed by Chroma relative to stock 9.2.8 (46 files total); must stay absent. |
| `Payload/Spotify.app/Watch/WatchApp.app/PlugIns/WatchIntentsExtension.appex/_CodeSignature/CodeResources` | removed | watch-app-removed | Watch app file removed by Chroma relative to stock 9.2.8 (46 files total); must stay absent. |
| `Payload/Spotify.app/Watch/WatchApp.app/PlugIns/WatchWidgetExtension.appex/Info.plist` | removed | watch-app-removed | Watch app file removed by Chroma relative to stock 9.2.8 (46 files total); must stay absent. |
| `Payload/Spotify.app/Watch/WatchApp.app/PlugIns/WatchWidgetExtension.appex/PrivacyInfo.xcprivacy` | removed | watch-app-removed | Watch app file removed by Chroma relative to stock 9.2.8 (46 files total); must stay absent. |
| `Payload/Spotify.app/Watch/WatchApp.app/PlugIns/WatchWidgetExtension.appex/SPTStrings.bundle/Assets.car` | removed | watch-app-removed | Watch app file removed by Chroma relative to stock 9.2.8 (46 files total); must stay absent. |
| `Payload/Spotify.app/Watch/WatchApp.app/PlugIns/WatchWidgetExtension.appex/SPTStrings.bundle/Info.plist` | removed | watch-app-removed | Watch app file removed by Chroma relative to stock 9.2.8 (46 files total); must stay absent. |
| `Payload/Spotify.app/Watch/WatchApp.app/PlugIns/WatchWidgetExtension.appex/WatchWidgetExtension` | removed | watch-app-removed | Watch app file removed by Chroma relative to stock 9.2.8 (46 files total); must stay absent. |
| `Payload/Spotify.app/Watch/WatchApp.app/PlugIns/WatchWidgetExtension.appex/_CodeSignature/CodeResources` | removed | watch-app-removed | Watch app file removed by Chroma relative to stock 9.2.8 (46 files total); must stay absent. |
| `Payload/Spotify.app/Watch/WatchApp.app/PrivacyInfo.xcprivacy` | removed | watch-app-removed | Watch app file removed by Chroma relative to stock 9.2.8 (46 files total); must stay absent. |
| `Payload/Spotify.app/Watch/WatchApp.app/Protobuf_Protobuf.bundle/PrivacyInfo.xcprivacy` | removed | watch-app-removed | Watch app file removed by Chroma relative to stock 9.2.8 (46 files total); must stay absent. |
| `Payload/Spotify.app/Watch/WatchApp.app/SPTStrings.bundle/Assets.car` | removed | watch-app-removed | Watch app file removed by Chroma relative to stock 9.2.8 (46 files total); must stay absent. |
| `Payload/Spotify.app/Watch/WatchApp.app/SPTStrings.bundle/Info.plist` | removed | watch-app-removed | Watch app file removed by Chroma relative to stock 9.2.8 (46 files total); must stay absent. |
| `Payload/Spotify.app/Watch/WatchApp.app/WatchApp` | removed | watch-app-removed | Watch app file removed by Chroma relative to stock 9.2.8 (46 files total); must stay absent. |
| `Payload/Spotify.app/Watch/WatchApp.app/_CodeSignature/CodeResources` | removed | watch-app-removed | Watch app file removed by Chroma relative to stock 9.2.8 (46 files total); must stay absent. |

The final removed Watch paths are 46 stock files (Watch/WatchKit directories and Watch placeholder metadata) plus Apple ZIP metadata. Prior gate rules require the stock Watch files to stay absent in a Chroma 1.3.0 reconstruction; they are not Chroma-authored components.

### 1.4 Alternate icon names (41)

SGAppIconArcs, SGAppIconArcsLight, SGAppIconBlue, SGAppIconBlueInverse, SGAppIconChromaGlass, SGAppIconChromaGlassLight, SGAppIconChromaLiquid, SGAppIconCobalt, SGAppIconDisco, SGAppIconDiscoBlue, SGAppIconDiscoChroma, SGAppIconDiscoChromaPrism, SGAppIconDiscoCobalt, SGAppIconDiscoGold, SGAppIconDiscoLime, SGAppIconDiscoOrange, SGAppIconDiscoPink, SGAppIconDiscoPurple, SGAppIconDiscoRed, SGAppIconDiscoSilver, SGAppIconFrost, SGAppIconGlass, SGAppIconGraphite, SGAppIconGreen, SGAppIconLime, SGAppIconLimeInverse, SGAppIconMidnight, SGAppIconMusic, SGAppIconOrange, SGAppIconOrangeInverse, SGAppIconPalms, SGAppIconPalmsFlat, SGAppIconPaper, SGAppIconPink, SGAppIconPinkInverse, SGAppIconPurple, SGAppIconPurpleInverse, SGAppIconSpotifyChroma, SGAppIconSunset, SGAppIconVinyl, SGAppIconWhite

Preview names (42, including `Spotify.png` default): Arcs.png, ArcsLight.png, Blue.png, BlueInverse.png, ChromaGlass.png, ChromaGlassLight.png, ChromaLiquid.png, Cobalt.png, Disco.png, DiscoBlue.png, DiscoChroma.png, DiscoChromaPrism.png, DiscoCobalt.png, DiscoGold.png, DiscoLime.png, DiscoOrange.png, DiscoPink.png, DiscoPurple.png, DiscoRed.png, DiscoSilver.png, Frost.png, Glass.png, Graphite.png, Green.png, Lime.png, LimeInverse.png, Midnight.png, Music.png, Orange.png, OrangeInverse.png, Palms.png, PalmsFlat.png, Paper.png, Pink.png, PinkInverse.png, Purple.png, PurpleInverse.png, Spotify.png, SpotifyChroma.png, Sunset.png, Vinyl.png, White.png

## 2. Extensions and registration

| Extension | Bundle ID | Executable | Principal / point | Min iOS | C13 size / contents |
|---|---|---|---|---|---|
| SpotifyGlassLinks.appex | `com.spotify.client.links` | `SpotifyGlassLinks` | `SGLinksHandler`; `com.apple.Safari.web-extension` | 16.0 | Binary 66,752 B; Info.plist 1,325 B; `manifest.json` MV3; `content.js` 1,886 B; 5 icons (48/96/128/256/512); `_CodeSignature/CodeResources`; 10 files total |
| SpotifyGlassLiveActivity.appex | `com.spotify.client.liveactivity` | `SpotifyGlassLiveActivity` | `com.apple.widgetkit-extension`; WidgetKit extension | 17.0 | Binary 492,048 B (C12/kit 492,016 B); 10 App Intent action entries in C13 vs 9 in kit; timer widget/control; `Metadata.appintents` |

**Links extension facts (content.js and manifest):** content script runs at `document_start` on `https://open.spotify.com/*`, `https://spotify.app.link/*` and `https://spotify-alternate.app.link/*`. It converts track/album/playlist/artist/show/episode/user URLs to `spotify:` URIs (handling `intl-*`, `embed`, legacy `/user/<name>/playlist/<id>`), skips non-navigate entries so a back/reload can stay in the web player, and handles `.app.link` campaign pages that would otherwise send the user to the App Store. This is Chroma-authored. Spotium currently has an independently written `SpotifyGlassLinks.appex` with the same bundle ID and principal class but different content/routing (see conflict register).

**Live Activity facts:** C13 Info.plist display name is `Spotify`, min iOS 17.0; WidgetKit extension; 10 action entries vs 9 in kit; host `/Metadata.appintents/extract.actionsdata` changed. Host App Intents include `SGLiveActivityActionIntent`, `SGLikeSongIntent`, `SGNextTrackIntent`, `SGPlayPauseIntent`, `SGPlayQueuedTrackIntent`, `SGPreviousTrackIntent`, `SGRecognizeSongIntent`, `SGSingIntent`, `SGSleepTimerIntent`; widget metadata adds sleep-timer control configuration.

**Host Info.plist changes vs C12 (Spotify-version related, not necessarily Chroma-authored):** `CFBundleShortVersionString` 9.2.4→9.2.8, `CFBundleVersion` 920402656→920802985, `SpotifyVersionLong` 9.2.4.2656.g6696cff→9.2.8.2985.g9edcdb6, `SpotifyBuildTimestamp`, `SpotifyVersionCommit`, RemoteConfigPropertySet, document types and queried schemes updated by Spotify 9.2.8. Chroma-specific plist entries observed: `UIDesignRequiresCompatibility=false`, `NSSupportsLiveActivities=true`, `NSSupportsLiveActivitiesFrequentUpdates=true` (same as kit `infoPlist` section), `CFBundleIconName=SGPrimaryIcon` for phone and iPad, alternate icons. Main app min OS is **16.1**; no `.xcent`/entitlements files are embedded in the IPA.

## 3. Dependency map

```
Spotify 9.2.8 host (com.spotify.client)
 ├─ loads @rpath/SpotifyGlassAppGroups.dylib  (app + WidgetExtension; app-group shim)
 ├─ loads @rpath/spotifyglass.dylib          (C13 main tweak, 1,070 classes)
 │   ├─ dlopen/string refs: SpotifyGlassAutoMix.dylib, SpotifyGlassAutoMix26.dylib
 │   ├─ system frameworks: UIKit, SwiftUI, QuartzCore, CoreGraphics, CoreImage, Metal, MetalKit,
 │   │   CoreText, ImageIO, Symbols, Combine, AudioToolbox, AVFAudio, AVFoundation, CoreMedia,
 │   │   CoreVideo, Accelerate, MediaPlayer, MediaAccessibility, AVKit, CoreML, Vision, CoreMotion,
 │   │   CoreHaptics, ShazamKit, WebKit, JavaScriptCore, AuthenticationServices, Security, CryptoKit,
 │   │   PhotosUI, Photos, UniformTypeIdentifiers, NaturalLanguage, MetricKit, ReplayKit, Network,
 │   │   ActivityKit (weak), AppIntents, libsqlite3, libz, libc++, Swift runtime
 │   ├─ first-party server: https://chroma.pw /api/app/*, /api/crash, /api/update, /api/certificate
 │   ├─ third-party services: Musixmatch, LRCLIB, Genius, Spicy Lyrics, KuGou, QQ Music, NetEase,
 │   │   BiniLyrics, Unison, Apple Music catalog, Google Gemini, Shazam (amp.shazam.com), GitHub API
 │   └─ on-device/runtime downloads: Sing/stem models, word-timing model, ambient files, fonts,
 │       presets/headphones/shaders/styles/covers/logos/Looks (chroma.pw)
 ├─ PlugIns/SpotifyGlassLinks.appex          (Safari web extension; Info.plist + manifest + content.js + icons)
 ├─ PlugIns/SpotifyGlassLiveActivity.appex   (WidgetKit Live Activity; App Intents metadata; sleep timer controls)
 ├─ PlugIns/WidgetExtension.appex            (stock; modified binary; weak-loads AppGroups helper)
 ├─ PlugIns/LocalFilesShareExtension.appex   (stock Spotify 9.2.8, not Chroma)
 ├─ Assets.car + main binary + Info.plist    (stock, modified by Chroma build)
 └─ Metadata.appintents                      (stock metadata merged with Chroma actions)
```

**Private dependencies:** AutoMix helpers weak-link private `_SonicKit_MusicKit` and `_SonicKit_MusicKit_Packages`. Chroma also hooks private Spotify classes/selectors; those are version-specific. A 9.2.4 binary is not evidence for 9.2.8 hook compatibility.

**Kit relation:** the kit is 1.2.0 / Spotify 9.2.4 (`kit.json`: format 1, version 1.2.0, spotify 9.2.4, spotifyVersions `[9.2.4]`; load rules for @main and WidgetExtension; remove Watch/WatchKit/WatchPlaceholder; rpath `@executable_path/Frameworks`; templates Live Activity Info.plist; protection profile 1 with `textSHA256`). 54 members, 126,811,399 uncompressed bytes. 5 of 54 match C13 (AutoMix, AutoMix26, AppGroups dylibs + 2 `version.json`). The kit cannot supply the 1.3.0 main dylib, Links extension, Live Activity binary, icon payload or 1.3.0 resources.

### 3.1 C13 endpoint groups (string evidence, not tested contracts)

New in C13 relative to C12: `/api/app/looks/*`, `/api/app/logo-shaders/*`, `/api/app/logos/*`, `/api/app/lyrics-timing/*`, `/api/app/me/shared`, `/api/app/rhymes/dictionary`, `/api/app/workshop/{,home,item,people,search}`. Full C13 `/api/app/*` families observed: ambient (catalog, file), audio (community, files, headphones, mine, presets), auth/verify, bugs (bugs, claim), covers (choices, file, mine, report, rules), devices, discs, fonts, handoff, live (close, library, open, push, stream), lockscreen (browse, live, mine), logo-shaders, logos, looks, lyrics-shaders, lyrics-timing (incl. model install), me, me/shared, news, rhymes, settings-backup, shader-images, shaders (bar, browse, debug attach/detach/report/stream, live, mine, stops), signout, sing/model, workshop. Non-`/api/app` strings: `/api/crash`, `/api/crash/note`, `/api/update`, `/api/certificate`, `/api/audio/headphones`, plus third-party URLs listed in `chroma-dependencies.md`.

### 3.2 C12 → C13 binary differences measured in this pass

| Metric | C12 | C13 | Delta |
|---|---:|---:|---:|
| Classlist entries (top-level ObjC classes) | 906 (889 `SG`) | 1,070 (1,056 `SG`) | +164 net; +190 added, −26 removed |
| Unique `spotifyglass.*` literal keys in strings | 658 | 731 | +73 |
| Unique strings (`strings -a` lines, not deduplicated across sections) | 80,508 | 114,193 | +33,685 |
| Endpoint literals (C13-only `/api` paths) | — | 23 new paths | see §3.1 |
| Extensions | 5 appex (no Links) | 7 appex (adds Links; stock 9.2.8 LocalFilesShare) | +2 |
| Main dylib size | 15,251,296 B | 19,059,088 B | +3,807,792 B |

Selected added class groups: SGAlign*/SGAWord/SGATables (word timing/alignment), SGHub*/SGStore*/SGShared* (Hub), SGLook*/SGRLook* (Looks), SGRStage*/SGRSingFader/SGRSingModelPanel (Stage/Sing models), SGGame*/SGCoverGame/SGPairsGame/SGPuzzleGame/SGLyricGame/SGSnippetGame/SGYearsGame (games), SGRTheme*/SGRLikedBackdrop (themes/Liked look), SGRPlayerChange*/SGTabTap (player/tab polish), SGSongRecognition*/SGSongRecorder/SGWaveSync (Music Recognition), SGRArtistShelf* (artist shelves), SGLogoShader* (logo effects), SGWhatsNewReleaseRow, SGYearsCard. Removed classes include SGRMixer*/SGRStemMixerView/SGRVocal*/SRSpatialVoice* (replaced by Stage/Stem/Sing model classes), SGLockStyleStoreHeader/SGRLyricsStoreHeader/SGRShaderStoreHeader/SGStoreLedge (store headers reworked), SGRSingDemoCapsule/SGRSingModelArt/SGRArtistMotionRow/SGRBehindArtworkLead/SGRLogoUploads* etc. Presence/deletion is not proof of feature behaviour.

## 4. Kit revalidation and icon hash mismatch

Revalidated independently from `out/spoti.pw-1.2.0-kit.zip` (SHA-256 `b40cc2d6…d28932fe`; 54 members; zip extracted read-only to `/tmp`).

- **Non-icon integrity:** 11 declared integrity entries in `kit.json` all match the actual members (3 helper dylibs, 1 dylib, Live Activity binary/plist/metadata/CodeResources, 2 App Intents files).
- **Icon declarations:** 42 icon checks (41 per-icon blobs `icons/9.2.4/*.bin` + package `icons/9.2.4.bin`) all mismatch their declared `kit.json` SHA-256 (0/42).
- **Size:** for all 41 per-icon blobs the actual byte size equals the declared `size` exactly; the package blob declares no size and is 7,776,213 bytes. Extraction was clean; zip members match their own manifest extraction. This rules out **wrong extraction** and **truncation**.
- **Format:** each blob is high-entropy binary with no gzip/zip/plist magic; `format: 2` in `kit.json`; each entry has a 16-byte `iv`; the IV does not appear verbatim in the blob; the package has `logo` and `iv` fields. The same holds for the package blob. `kit.json` contains a `protection` object (`profile: 1`, `textSHA256`) and prior audits note a protection-profile decoder absent from the kit.
- **Hypothesis (not proven):** the declared SHA-256 values describe the decoded/pre-protection icon payload (or another representation), while the stored `.bin` members are protected payload bytes of equal length; the declared hashes are therefore not hashes of the stored ciphertext. Other explanations considered: stale/incorrect manifest hashes, or a different payload encoding. Standard compression/encoding is ruled out by size equality and high entropy; extraction is ruled out; encryption/protection is strongly indicated by IV/format/profile fields.
- **No decoding:** per the task rules, the protected payloads were not decrypted, patched or decoded. The exact cause cannot be proven without the protection-profile decoder/key. This does not affect the 3D/other kit inputs whose 11 integrity hashes match.
- **C12/C13 comparison:** the kit's 41 icon names exist in C13's 41 alternate entries (plus primary/default); the kit blobs do not byte-match any C13 PNG or resource. The kit is not usable as a 1.3.0 icon source; C13 has its own 206 PNGs.

## 5. Component ownership and provenance

| Component / group | Ownership classification | Source availability | Licensing / redistribution status | Dependencies / conflicts |
|---|---|---|---|---|
| `spotifyglass.dylib` (C13) | `CHROMA_ORIGINAL` | Compiled only; public repo source stops at 0.22.0/0.23.0-beta | PolyForm Strict 1.0.0 since 0.50; 1.3.0 has no public source or kit. Redistribution/modification rights not established; do not copy compiled code without written permission | Same install name/namespace as Spotium `spotifyglass.dylib`; must be one source build |
| AutoMix / AutoMix26 / AppGroups helper dylibs | `CHROMA_ORIGINAL` (AutoMix links Apple private frameworks) | Compiled only; identical in C12/C13/kit | Same as main dylib; not independently licensed | AutoMix requires Spotify Premium; helper binaries weak-link private SonicKit; AppGroups shared with extensions |
| SpotifyGlassLinks.appex | `CHROMA_ORIGINAL` | Compiled binary + readable JS/JSON/MV3 manifest | Chroma assets/code; PolyForm terms; do not reuse without permission | Collides with Spotium's source-built appex (same bundle ID/principal) |
| SpotifyGlassLiveActivity.appex + host App Intents metadata | `CHROMA_ORIGINAL` (extension built from Chroma code; metadata merged into stock) | Compiled + metadata; no public 1.3 source | Same as main dylib | Collides with Spotium Live Activity (same bundle/exe) and `Spotium*` intents |
| 206 `SGAppIcon*` PNGs + `Assets.car` changes | `CHROMA_ORIGINAL` artwork (stock catalog is `SPOTIFY_STOCK` modified) | Assets in C13 only; kit icon blobs protected | Artwork rights with Chroma/Spotify; not licensed for reuse | Conflicts with Spotium branding/icon picker; 41 looks to preserve |
| Stock Spotify 9.2.8 main binary, Info.plist, WidgetExtension binary, App Intents metadata, Assets.car | `SPOTIFY_STOCK` with Chroma modifications | Derived from user-supplied Spotify IPA; stock base is `SPOTIFY_STOCK` | Spotify's proprietary app; user must supply own decrypted base; Chroma's modifications follow Chroma terms | Must be produced from authorized inputs in a future build; never distributed here |
| Removed stock Watch app files | `SPOTIFY_STOCK` | Stock 9.2.8 only | Spotify | Must stay absent in reconstruction per gate; not Chroma-authored |
| Embedded third-party code referenced by C13 credits/strings (libbs2b, WDL EEL2, webgl-noise, kawarp, Spleeter, SCNet, fluentui-emoji, SFSymbols, AutoEq, monocypher etc.) | `THIRD_PARTY` for credited components; exact compiled portions `UNKNOWN_PROVENANCE` | Credit URLs appear in C13 strings; public base has some vendored C (libbs2b, WDL EEL2) | Each third party's licence applies; not audited in this pass; do not assume Chroma's licence covers them | Some components (e.g., stem separation models/SCNet/Spleeter lineage, fonts) may carry additional licence obligations; confirm before reuse |
| Apple / system frameworks and private frameworks | Apple system (not a Chroma component) | System | Apple terms | Version-sensitive private hooks |
| Spotium source, extensions, icons, test IPA | `SPOTIUM_ORIGINAL` (ten adapted PwEevee files are `THIRD_PARTY` with owner permission) | In workspace | Spotium/PwEevee terms; owner authorization recorded in project records | Built for 9.2.4; conflicts listed in `chroma-feature-matrix.md` §5 |
| Supplied 1.2.0 kit | `CHROMA_ORIGINAL` compiled kit | Kit ZIP in workspace | Not a 1.3.0 base; redistribution constraints; icon payload protected | 5/54 members match C13; cannot supply 1.3.0 components |

## 6. Feature-to-component mapping (evidence-based)

Representative components/strings only; a class name proves presence, not working behaviour. Full feature data is in `outputs/chroma-feature-inventory.json`.

| Feature ID | Primary C13 component group / evidence |
|---|---|
| CH-MI-01 | `spotifyglass.dylib` redesign classes (`SGR*`) and settings keys |
| CH-MI-02 | Native `SG*` classes + native-only page strings |
| CH-MI-03 | Settings framework classes (`SGModPage`/`SGPage`-lineage), settings search strings |
| CH-MI-04 | `SGHub*`, `SGStore*`, `SGShared*`; `/api/app/workshop/*`, `/api/app/me/shared` |
| CH-MI-05 | `SGHubSearch`, `SGHubSearchRow`; conflicting search copy |
| CH-MI-06 | `SGRSystemTabBar`/`SGRTabBarHost` lineage + C13 tab-bar strings/keys |
| CH-MI-07 | Tab editor/order strings and `SGTabTap`; `Add a Tab` |
| CH-MI-08 | Redesigned Home classes (`SGRHomeSectionInfo`, `SGRHomeSectionReader`, `SGRHomePickShade`, glass shortcuts, top picks keys) |
| CH-MI-09 | Search classes/strings; 1.2 search colour/suggestion notes |
| CH-MI-10 | Redesigned Library classes/strings; Library page |
| CH-MI-11 | Playlist classes (`PlaylistHeader`, `PlaylistField`, `SGRFindPull`); playlist search, games entry, countdown |
| CH-MI-12 | Album classes (`AlbumHeader`, `AlbumRows`, `SGRCoverSource`, `SGRCoverScheme`) |
| CH-MI-13 | Artist classes (`SGRArtistShelf*`, `SGRArtistRelease`, `ArtistHeader`, `SGRLabelPlace`) |
| CH-MI-14 | `SGRLikedBackdrop`; key `redesign.liked.background` |
| CH-MI-15 | Queue/device strings and classes; 1.2 devices-button note |
| CH-MI-16 | Profile page classes/strings |
| CH-MI-17 | iPad resources/full-screen player note |
| CH-MI-18 | iPhone Duo keys/strings/build-option note |
| CH-MI-19 | App language strings; no separate resource bundles (copy compiled into dylib) |
| CH-MI-20 | Welcome/tour strings and classes |
| CH-MI-21 | `SGRPlayerChange*` watcher/card/stage/ticker; transition strings |
| CH-AC-01 | `SGRTheme`, `SGRThemeSession`, `SGRThemeStrip`, `SGRThemePreviewCardView`, `SGRPageBackground`, `SGRThemePageStrip` |
| CH-AC-02 | Accent classes/notifications (`SGAccentDidChangeNotification`, `SGRAccent*`) |
| CH-AC-03 | AMOLED classes (`SGRAmoled` lineage) |
| CH-AC-04 | Glass classes/keys (`SGRGlass*`, glass sliders) |
| CH-AC-05 | Font endpoint/strings (`/api/app/fonts`, `Add a font file`, Workshop fonts) |
| CH-AC-06 | 206 `SGAppIcon*` PNGs, 41 alternate icon entries, `SGPrimaryIcon` |
| CH-AC-07 | Player background/cover classes and hold-cover sheet |
| CH-AC-08 | Canvas/cover classes; animated cover strings |
| CH-AC-09 | `/api/app/covers/*`, cover/shared-clip strings and classes |
| CH-AC-10 | `SGLogoShader*`, `SGRLogoEffect*`, `/api/app/logos/*`, `/api/app/logo-shaders/*` |
| CH-AC-11 | `SGLook*`, `SGRLook*` classes; `/api/app/looks/*` |
| CH-AC-12 | Lock-screen style classes/strings; `/api/app/lockscreen/*` |
| CH-AC-13 | `SGRKaraokeView`, lyrics looks/shaders strings; `/api/app/lyrics-shaders` |
| CH-AC-14 | Player shader classes/stores, Visualizer strings, `/api/app/shaders/*` |
| CH-AC-15 | Tab-bar shader classes/stores, `/api/app/shaders/bar/*` |
| CH-AC-16 | Web shader editor/debug strings, `/api/app/shaders/debug/*`, `/api/app/shader-images/*` |
| CH-AC-17 | Many small settings strings/keys |
| CH-MP-01 | `SGDSP*` engine/classes and audio hook classes (`AudioOutputUnitStart` strings) |
| CH-MP-02 | `SGDSPFilesPage`, `SGDSPPresetStore`; `/api/app/audio/files/*` |
| CH-MP-03 | `SGDSPPresetStore`, `SGDSPPresetTile`, `SGDSPPresetsCell`, `SGDSPMyPreset`; `/api/app/audio/*` |
| CH-MP-04 | `SGDSPHeadphoneList`, AutoEq credit/strings; `/api/app/audio/headphones`, `/api/audio/headphones` |
| CH-MP-05 | Speed/pitch/reverb classes/strings |
| CH-MP-06 | Per-song/per-output keys/strings |
| CH-MP-07 | Volume/output/device strings |
| CH-MP-08 | `SGAMX*` classes + `SpotifyGlassAutoMix.dylib` + `SpotifyGlassAutoMix26.dylib` |
| CH-MP-09 | `SGSing*` classes, `SGRSingModelPanel`, `/api/app/sing/*` |
| CH-MP-10 | `SGRSingFader`, stem classes, `SGRStem*` removed/added classes |
| CH-MP-11 | `SGRStage*`, `SGStageVenue`, stage keys |
| CH-MP-12 | `SGLocalLibrary/Song/Album/Artist/Tags/Match/Track`, `SGRLocal*`; stock LocalFilesShareExtension |
| CH-MP-13 | `SGSleepTimer*`, sleep strings/intents, Live Activity timer control |
| CH-MP-14 | Haptics strings/classes, `SGTabTap`, `haptics.tabs` key |
| CH-LS-01 | `SGRKaraokeView`, karaoke/timing classes in main dylib |
| CH-LS-02 | Lyrics provider code + third-party URLs (Musixmatch, LRCLIB, Genius, Spicy, KuGou, QQ, NetEase, BiniLyrics, Unison, Apple) |
| CH-LS-03 | Translation strings/providers, Gemini endpoint URL |
| CH-LS-04 | Pronunciation/romanisation/RTL classes and strings |
| CH-LS-05 | Meaning sheet classes/strings; Genius URLs |
| CH-LS-06 | Lock-screen lyrics classes/strings |
| CH-LS-07 | Landscape/lyrics classes and strings |
| CH-LS-08 | Local lyrics/import strings; Local Files classes |
| CH-LS-09 | `SGAlign*`, `SGAWord`, `SGATables`, `SGRLyricsTimingPiece`; `/api/app/lyrics-timing/*` |
| CH-LS-10 | Rhyme strings; `/api/app/rhymes/dictionary` |
| CH-DA-01 | `SGSongRecognitionController`, `SGSongRecorder`, `SGSongListener`, `SGSongMatch`, `SGWaveSync` |
| CH-DA-02 | `SGAmbient*` classes; `/api/app/ambient/*` |
| CH-DA-03 | `SGYearsCard`, recap strings/classes |
| CH-DA-04 | `SGSongHistoryController`, `SGSongDayHeader`, stats keys/strings |
| CH-DA-05 | `SGGame*`, `SGCoverGame`, `SGLyricGame`, `SGPairsGame`, `SGPuzzleGame`, `SGSnippetGame`, `SGYearsGame` |
| CH-DA-06 | Podcast/audiobook page strings/classes; 1.2 release notes |
| CH-DA-07 | `ai_content.settings.title` strings |
| CH-EI-01 | `SpotifyGlassLinks.appex` (SGLinksHandler, manifest, content.js, icons) |
| CH-EI-02 | `SpotifyGlassLiveActivity.appex`; SGLiveActivity* classes/keys |
| CH-EI-03 | Host + widget App Intents metadata; 9 SG* intents |
| CH-EI-04 | `SGWebPlayer*` classes; `/api/app/live/*` |
| CH-EI-05 | Problem report strings/classes; `/api/app/bugs` |
| CH-EI-06 | `SGWhatsNewReleaseRow`, update strings; `/api/update`, GitHub releases URL |
| CH-EI-07 | `/api/app/settings-backup`, backup strings |
| CH-EI-08 | Discord link strings (privacy page; no separate class evidence found) |
| CH-EI-09 | Hardware keyboard shortcut strings/classes |
| CH-EI-10 | Head-gesture classes/keys (`SGHead*`, gesture settings), Stage tracking keys |
| CH-EI-11 | Compatibility guard classes/strings |
| CH-AS-01 | Account/sign-in classes/keys; `/api/app/auth/verify`, `/api/app/me` |
| CH-AS-02 | `plusLocked` gates, account pass classes/strings, `/api/app/me`, `/api/app/devices` |
| CH-AS-03 | Device/account strings, `/api/app/devices/`, `/api/app/signout` |
| CH-AS-04 | Donate sheet strings; Ko-fi link |
| CH-AS-05 | Privacy/reporting strings/keys; `/api/crash`, `/api/crash/note` |

## 7. Preserving versus rebuilding components

| Component | Approach | Reason |
|---|---|---|
| Main dylib systems (most features) | `REQUIRES_AUTHORIZED_COMPONENT` or `INDEPENDENT_COMPATIBLE_IMPLEMENTATION` | Compiled-only, no source; preserving the compiled binary is allowed only with written permission and technical compatibility with the target Spotify version. Without that, only independent clean-room implementation from evidence is possible, and server/Plus/model features remain blocked. |
| AutoMix helpers | `REQUIRES_AUTHORIZED_COMPONENT` | Byte-identical compiled helpers weak-linking private SonicKit; Spotify Premium gating must stay. Independent implementation would need private-framework knowledge and licensing. |
| Links Safari extension | `REBUILD_FROM_AVAILABLE_SOURCE` (manifest/content.js are readable) or `INDEPENDENT_COMPATIBLE_IMPLEMENTATION` | Structure and logic are visible in the compiled artifact; Spotium already has an independent source appex. One appex must be chosen. Chroma's files remain Chroma-licensed; do not copy without permission. |
| Live Activity extension + App Intents metadata | `REBUILD_FROM_AVAILABLE_SOURCE` only for public 0.22-era base, otherwise `REQUIRES_AUTHORIZED_COMPONENT` | Public repo has base `LiveActivityWidget.swift` and metadata scripts; 1.3.0 adds actions/timer control. Rebuild in source preserving Chroma action IDs and gates. |
| Icon PNGs + icon catalog payload | `REQUIRES_AUTHORIZED_COMPONENT` for Chroma artwork; `INDEPENDENT_COMPATIBLE_IMPLEMENTATION` for an equivalent look system only with approved replacement records | Artwork rights not established; supplied kit blobs are protected and mismatch declared hashes; 5/54 kit members match C13. |
| Stock Spotify files (main binary, plist, Assets.car, widget binary, metadata) | `REBUILD_FROM_AVAILABLE_SOURCE` from the user's authorized Spotify 9.2.8 base + applied Chroma changes | Spotify files cannot be redistributed apart from the user-supplied base; Chroma changes must come from authorized source/kit. |
| Removed Watch files | `PRESERVE_EXISTING_COMPONENT` (stock removal rule) | Gate requires stock Watch files to stay absent; not Chroma-authored. |
| Server endpoints / content | `REQUIRES_EXTERNAL_SERVICE` (and `BLOCKED` without agreement) | chroma.pw account/Plus/Hub/Looks/timing/ambient/Live/fonts/styles/shaders/models; no server access or agreement in place; do not fake. |
| Models (Sing, stems, word timing) and third-party lyric/translation services | `REQUIRES_EXTERNAL_SERVICE` / `BLOCKED` | Models downloaded by device-bound links; third-party terms and model licences not established. |

## 8. Full added/removed class lists (C12 → C13)

Added classes (190, from `otool -ov` `__objc_classlist` name entries, deduplicated):

```
SGAFront SGASeg SGATables SGAWord SGAlignFollower SGAlignLine SGAlignModel SGAlignModelLoader SGAlignPiece SGAlignPlan SGAlignTrack SGAlignedLine SGCoverGame SGCoverMosaicView SGCoverRound SGGameAnswerList SGGameAnswerRow SGGameArtView SGGameAudioWatch SGGameClip SGGameCoverView SGGameDeck SGGameListPage SGGameLyricLine SGGameMusic SGGameMusicSnapshot SGGameNumber SGGamePane SGGamePlate SGGamePress SGGameProgressLine SGGameRow SGGameSong SGGameStat SGGameTimerLine SGHubBars SGHubDayBars SGHubHeroView SGHubHome SGHubLookGridCell SGHubLookPageController SGHubLookTile SGHubLooksBrowse SGHubLooksShelf SGHubMaker SGHubMakerRow SGHubPairCell SGHubPeopleView SGHubPerson SGHubPersonCard SGHubRisingCard SGHubRisingView SGHubSearch SGHubSearchRow SGHubShelfView SGHubTrendRow SGHubTrendingView SGLogoShaderPreset SGLogoShaderTicker SGLogoShaderView SGLook SGLookCustomExtras SGLookDraft SGLookList SGLookLogo SGLookPicture SGLookRefusal SGLookShader SGLyricCandidate SGLyricEntry SGLyricGame SGLyricLinesView SGLyricListenQuestion SGLyricListenRound SGLyricListenRow SGLyricMusicChoice SGLyricQuestion SGLyricSong SGLyricWord SGModCardTop SGModCell SGModOverflowCell SGModUnclippedLayer SGOrbLight SGPageColorFollower SGPairsCard SGPairsGame SGPaletteToken SGPuzzleGame SGPuzzleSizeChoice SGPuzzleTile SGRArtistRelease SGRArtistShelf SGRArtistShelfCard SGRArtistShelvesView SGRBehindArtworkSwitches SGRCoverScheme SGRCoverSource SGRFilterScroll SGRFindPull SGRFooterTrackWatcher SGRHeroVeil SGRHomePickShade SGRHomeSectionInfo SGRHomeSectionReader SGRKaraokeKeys SGRLabelPlace SGRLikedBackdrop SGRLogoEffectPicker SGRLogoEffectTile SGRLogoOwnShader SGRLookCardView SGRLookEditor SGRLookPin SGRLookPreviews SGRLookPreviewsTarget SGRLookResolution SGRLookSheet SGRLookSheetItem SGRLookTile SGRLyricsTimingPiece SGRPageBackground SGRPaneLiftState SGRPlayerChangeCard SGRPlayerChangeStage SGRPlayerChangeSwipe SGRPlayerChangeTicker SGRPlayerChangeWatcher SGRRecognitionLyrics SGRScopeHold SGRSectionRead SGRSheetMenuHolder SGRSingFader SGRSingModelPanel SGRSingPan SGRSingSlider SGRSound SGRStageCardView SGRStageFader SGRStageField SGRStageFieldElement SGRStageFieldLink SGRStageGlass SGRStageLightSwap SGRStageLightView SGRStagePan SGRStagePanelView SGRTheme SGRThemePageStrip SGRThemePreviewCardView SGRThemeSession SGRThemeStrip SGRTimingLook SGRToken SGSharedFilterBar SGSharedItem SGSharedModel SGSharedPage SGSharedTarget SGSharedUpdate SGSnippetDisc SGSnippetGame SGSnippetMarks SGSnippetRing SGSongCandidate SGSongChunk SGSongDayHeader SGSongFind SGSongFindCell SGSongHistoryController SGSongListener SGSongLyricsView SGSongMatch SGSongPlayback SGSongRecognitionController SGSongRecorder SGSongSync SGSongWaveTile SGStageVenue SGStoreGlassBadge SGStoreKindChips SGStoreListHead SGStoreMenuButton SGStoreUnmaskedLayer SGTabTap SGTrackWaveform SGWaveSync SGWhatsNewReleaseRow SGYearsCard SGYearsGame
```

Removed classes (26):

```
SGLockStyleStoreHeader SGMarkRenderer SGMarkTicker SGMarkView SGRArtistMotionRow SGRBehindArtworkLead SGRLogoUploadsModel SGRLogoUploadsPageController SGRLyricsStoreHeader SGRMixerFader SGRMixerKey SGRMixerLinkTarget SGRMixerPan SGRMixerText SGRShaderStoreHeader SGRSingDemoCapsule SGRSingModelArt SGRSpatialVoiceCardView SGRSpatialVoiceScene SGRStemMixerView SGRVocalPan SGRVocalSlider SGStoreLedge _TtC12spotifyglass20SGRSpatialVoiceStage _TtC12spotifyglass23SGRSpatialVoiceRenderer _TtC12spotifyglassP33_E5B0B066445573620C291BA5835011A821SGRSpatialVoiceTicker
```

## 9. Limits

- Static inspection only. Swift symbol counts were not re-derived; class counts are Objective-C classlist entries.
- The compiled C13 binary is the only source of 1.3.0 components; the public repo is 0.22.0-era and the kit is 1.2.0/9.2.4.
- Icon payload protection was not decoded. Third-party licence terms embedded in the binary were not audited.
- Component presence does not prove runtime behaviour, and file/class names do not prove parity.


---

## 10. Phase 3 visual evidence intake — component cross-reference (21 December 2026)

The read-only Desktop UI intake (`~/Desktop/PwEevee UI's`, S24; 31 official clips, 13 unconfirmed stills, 2 duplicates) did **not** perform new binary extraction or change C13/C12/kit analysis. It adds visual confirmation of UI surfaces that should be matched to the existing component map in §6 and inventory in `outputs/chroma-1.3.0-component-inventory.json`. Class/component presence still does not prove runtime behaviour or permission to reuse.

| Observed UI area | Visual refs | Related component evidence already documented | What visual evidence adds / does not add |
|---|---|---|---|
| Appearance cards, preview, accent swatches, top edge, restart banner | CH-VR-001, 015 | `SGRTheme*`/`SGRPageBackground`/accent classes (`SGAccentDidChangeNotification`, `SGRAccent*`), glass classes, settings keys (CH-AC-01/02/04/17) | Confirms visible composition/state labels; does **not** confirm Themes page, light theme or exact defaults. |
| App icon picker (`All icons 35`, 15 names) | CH-VR-004 | 206 `SGAppIcon*` PNGs, 41 alternate entries, `SGPrimaryIcon` (CH-AC-06) | Adds UI-visible count 35 and 15 names; preserves discrepancy with 41 compiled alternates/42 previews (U-08). Protected icon payload was not decoded or extracted. |
| Inline font cards (San Francisco, New York, SF Mono, SF Rounded, More fonts) | CH-VR-015, 016 | Font endpoint `/api/app/fonts`, settings strings (CH-AC-05) | Confirms font selection appears inline on Appearance; separate Fonts page and Workshop/Add file UI unconfirmed. |
| Tab bar editor, tabs, mini-player options, live preview | CH-VR-041, 042 | Tab-bar classes/keys (`SGRSystemTabBar`/`SGRTabBarHost` lineage), `SGTabTap` (CH-MI-06/07/14) | Confirms visible options (`Icons and names`/`Icons only`, Separate last tab, Fade under the tab bar, Apple-style icons, Music app style, Artist under title, tabs, Add a tab, Use Spotify's tabs); shader/glass-colour controls not shown. |
| Audio effects cards, EQ, convolver files | CH-VR-006, 007, 013, 014 | `SGDSP*` engine, `SGDSPFilesPage`, `SGDSPPresetStore` (CH-MP-01/02/03) | Confirms card order/labels, 15-band EQ, output control, convolver/DDC rows, `Preset per output Off`; no DSP/audio verification. |
| Presets list/detail, hearts, Apply→Applied, Remove from Library | CH-VR-030 | `SGDSPPresetStore`, `SGDSPPresetTile`, `SGDSPPresetsCell`, `SGDSPMyPreset`; `/api/app/audio/*` (CH-MP-03) | Confirms list/detail composition and apply state; catalogue content/server behaviour remains blocked. |
| Headphones search/variants/AutoEq credit | CH-VR-007 | `SGDSPHeadphoneList`, AutoEq strings, `/api/app/audio/headphones` (CH-MP-04) | Confirms search interaction and variant rows; full catalogue/download/correction pipeline unverified. |
| Player/lyrics/landscape/glass overlay | CH-VR-003, 016, 021, 029, 034, 038, 043 | `SGRKaraokeView`, player/cover classes, `SGRSingFader`, `SGRLandscapeLyricsController` (CH-MI-21, CH-AC-07/13, CH-LS-01/07, CH-MP-09, CH-MP-10) | Confirms active/blurred lyric layout, translate/wand icons, landscape split view + auto-hide, unlabelled Sing fader; `speed-pitch.webp` does not map to speed/pitch component (U-28). |
| Album/artist headers, CD/motion covers, page tint | CH-VR-003, 005, 008–012, 018–020, 023–024, 028, 031–032, 035, 039 | `AlbumHeader`, `ArtistHeader`, `SGRArtistShelf*`, `SGRCoverSource`/`SGRCoverScheme`, Canvas/cover classes, logo classes (CH-MI-12/13, CH-AC-07/08/10) | Confirms composition and animated header behaviour; source/editor controls and server-backed logo effects not shown. |
| Tab bar shell/mini player | CH-VR-017, 029, 041, 042 | Tab-bar/mini-player classes and glass strings (CH-MI-06, CH-AC-04) | Confirms glass capsule style and content overlay; exact material parameters unknown. |
| Spatial voice settings page | CH-VR-036, 037 | C13 has `SGRStage*`/`SGStageVenue` and stage keys (CH-MP-11); `SGRSpatialVoice*` classes are listed as **removed** from C12→C13 in §8, and C13 classlist notes `SGRSpatialVoiceStage`/renderer/ticker among removed entries | Visual page (orbit preview + toggle + Distance/Room/Back in front After/Instruments width) needs a component owner, but it cannot be assumed to map to removed C12 `SGRSpatialVoice*` classes or to `SGRStage*` without authorized binary/source review (U-27). |
| App language, Listening stats, Vibrations | CH-VR-022, 040, 044 | Language strings, `SGSongHistoryController`/stats keys, haptics strings/`SGTabTap` (CH-MI-19, CH-DA-04, CH-MP-14) | Confirms UI layout/labels; Language switching/restart, stats importing/recaps and non-visible haptic rows remain unverified. |
| Lock screen / Live Activity stills | CH-VR-025, 026, 027 | `SpotifyGlassLiveActivity.appex`, SGLiveActivity* classes/keys, lock-screen strings (CH-AC-12, CH-LS-06, CH-EI-02, CH-MP-13) | Official clip confirms one lyric lock-screen style; queue/timer panel in still not attributed to a component (U-29); extension conflict/merge requirements unchanged. |

**Limits:** no component files, strings, plists, class lists, icon payloads or binaries were extracted, modified or reused in this intake. Component mappings remain static evidence from prior phases; new visuals do not authorize reuse of Chroma artwork/code and do not alter the reconstruction gate.

## 11. Phase 3 limits note

The 31 official clips are byte-identical to live chroma.pw homepage media, but the homepage states built/tested on Spotify 9.2.4 and does not state the demo build; the 13 WebP stills have unconfirmed provenance. Component/behaviour conclusions therefore remain conditional on real-device 1.3.0 evidence and authorized source/kit access.

---

## 12. Phase 4 IPA forensics component extraction addendum (21 December 2026)

All five Desktop IPAs were independently extracted read-only and catalogued in `outputs/ipa-forensics/` (S25). Full detail: `docs/research/chroma/chroma-ipa-forensics.md`; component records `CH-IPC-001..016` and occurrences are in `outputs/ipa-forensics/component-index.json`, per-file hashes/modes in `outputs/ipa-forensics/manifests/<variant>.json`, archive checks in `outputs/ipa-forensics/extraction-verification.json`. **Nothing was executed, rebuilt, re-signed or repackaged; no feature/runtime status changed.**

| ID | Component (Chroma unless marked) | Source variant(s) | Key hash/size | Architecture note |
|---|---|---|---|---|
| CH-IPC-001 | Main tweak `spotifyglass.dylib` | standard/no-duo/only-duo/C13 | 19,059,088 B; `597068a7…e6d63198` | Host weak-loads `@rpath/spotifyglass.dylib`; 1,148 `__objc_classname` tokens; 57 load + 16 weak dylibs; minOS 16.0/SDK 27.0 |
| CH-IPC-002 | App Group helper | all Chroma-named variants/C12/C13/kit | 68,976 B; `b6ae7437…3ea2` | Host and WidgetExtension weak-load it; system deps only; no ObjC class metadata |
| CH-IPC-003/004 | AutoMix and AutoMix26 helpers | all Chroma-named variants/C12/C13/kit | 116,576 / 84,560 B; `b49bcab6…c69a` / `46fc3b59…3cb58` | minOS 26.0; weak-link private `_SonicKit_MusicKit` / `_SonicKit_MusicKit_Packages`; exports `_SGAutoMixPlan`/`_SGAutoMixPlannerMissing`; not `LC_LOAD_DYLIB` of host/main dylib |
| CH-IPC-005 | `SpotifyGlassLiveActivity.appex` | all Chroma-named variants/C13 | binary 492,048 B; `ac993a23…f8d1` | 5 files; bundle `com.spotify.client.liveactivity`; minOS 17.0; 16 exports incl. `SGShortcutsBridge`; controls like/sing/sleepTimer; ad-hoc `HOST_BUNDLE_ID.liveactivity` |
| CH-IPC-006 | `SpotifyGlassLinks.appex` | all Chroma-named variants/C13 | binary 66,752 B; `ed1e2c19…8c4d` | 10 files; bundle `com.spotify.client.links`; minOS 16.0; Safari MV3 manifest v1.0, `SGLinksHandler`, `content.js` 1,886 B, 5 icons; ad-hoc `HOST_BUNDLE_ID.links` |
| CH-IPC-007 | 206 icon PNGs (164 root SGAppIcon frames + 42 previews) | all Chroma-named variants/C13 | per-file hashes in manifests | 41 alternate declarations + `SGPrimaryIcon`/`DiscoChroma`; artwork rights not established |
| CH-IPC-008 | 5 modified stock host files | all Chroma-named variants/C13 | `Spotify` 263,437,840 B `61b2f59d…3c75f4`; `Info.plist`, `Assets.car`, `WidgetExtension`, App Intents metadata | Host/Widget weak-load wiring embedded in binaries; Info.plist adds icon catalog, live-activity keys and document types; byte-identical to C13 |
| CH-IPC-009 | PwEevee-rebranded main dylib | `chroma-1.3.0-pweevee.ipa` | 18,967,008 B; `72802066…27c0f5` | Branding-only diff from CH-IPC-001: two embedded 1260×306 WebP banners, 19 `__text` bytes, 8 header bytes, signature 92,080 B smaller; same LC_UUID/classes/exports/imports |
| CH-IPC-010..016 | Legacy Taurus 0.60.6 components | `9tmvx3.ipa` only | per component index | Main dylib 4,053,696 B (`94e622a4…`); AudioProbe 537,296 B; legacy AppGroups 86,592 B; ElleKit 1.1.3 as CydiaSubstrate 377,952 B; TaurusOpenSpotify 68,400 B; legacy Live Activity 422,448 B; 9 icon previews/8 alternates. Not Chroma 1.3.0 |

**Variant identity:** standard = no-duo byte-identical ZIP; only-duo and standard payloads byte-identical to C13 with only 7 ZIP timestamps differing; PwEevee differs only in main dylib branding/signature; `9tmvx3` is Taurus 0.60.6 on Spotify 9.1.90. No hidden extra Chroma helper/framework/bundle was found; the C13 delta remains the 225 added + 5 changed stock components described above. For the full six-column comparison see `chroma-ipa-forensics.md` §8 and `outputs/ipa-forensics/component-index.json`. Extraction does not grant reuse rights.
