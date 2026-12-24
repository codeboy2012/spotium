# Chroma 1.3.0 — Desktop IPA Tweak Extraction and Component Forensics

**Date:** 21 December 2026  
**Scope:** the five IPA files in `/Users/codeboy2012/Desktop/PwEevee UI's` (read-only), compared with the workspace reference builds: Chroma 1.3.0 (`out/chroma-1.3.0.ipa`, C13), Chroma 1.2.0 (`out/chroma-1.2.0.ipa`, C12), the 1.2.0 kit (`out/spoti.pw-1.2.0-kit.zip`), and the Spotium test IPA (`outputs/Spotium-v4-test.ipa`).  
**Nature:** static forensic analysis only. No IPA was installed, executed, rebuilt, re-signed or repackaged. No encryption, DRM, entitlement control, signing check or server protection was bypassed. All Mach-O files inspected have `cryptid = 0`. Original archives and the workspace source/configuration/Git history were not changed.  
**Addresses:** U-26 from the Phase 3 visual evidence intake; adds U-30.  
**Machine-readable companions:** `outputs/ipa-forensics/component-index.json` (CH-IPC-001..016), `outputs/ipa-forensics/manifests/<variant>.json` (full 739/1,033-file inventories), `outputs/ipa-forensics/extraction-verification.json` (archive verification and preservation hashes), `outputs/chroma-evidence-register.json` (S25/S26 and `ipa_forensics`).

## 1. Investigation methodology

1. **Inventory first.** All 51 files in the Desktop folder were hashed and fingerprinted before work; the five IPAs were hashed, sized, ZIP-parsed and checked for metadata with `plutil`, `file`, `lipo`, `otool`, `nm`, `strings` and `codesign` on read-only or extracted copies only.
2. **Independent extraction.** Each IPA was extracted with macOS `ditto -x -k` into its own directory under `outputs/ipa-forensics/<variant-name>/` (outside the Desktop folder). No flattening (`unzip -j`) was used. Directory hierarchy, Unix modes and bundle structure were preserved; no symlinks were present in any archive.
3. **Verification.** Every extracted regular file was compared with its ZIP entry for size, SHA-256 and Unix mode. All five extractions reported **0 errors, 0 mismatches, 0 extra files and 0 symlinks**. The only extra directories were implicit parent directories created by extraction (1 for `9tmvx3`, 7 for each Chroma-named variant).
4. **Tweak identification.** Files were classified from path, bundle identifier, load commands, Objective-C class names, exports/imports, strings, dependency links and comparison with clean Spotify 9.2.8 / reference C13 / C12 / kit. File presence alone was not treated as proof of runtime loading.
5. **Mach-O and signing metadata.** `file`, `lipo`, `otool -h/-l/-L/-D`, `nm`, `strings` and `codesign -d*` were used statically. No decryption or entitlement-bypass step was performed or needed; all inspected Mach-O files have `cryptid = 0`.
6. **Variant comparison.** ZIP containers, full extracted trees, Mach-O hashes, resources, plists, signing metadata and ZIP timestamps were compared across the five Desktop IPAs and the workspace C13 reference. The reference IPA was extracted temporarily under `/tmp` only for comparison and removed afterwards; reference files remain unchanged.
7. **xkvm.** The repository was inspected from GitHub API/raw source only. No downloaded xkvm binary or script was executed; manual `ditto` extraction already preserves more information.
8. **Evidence handling.** Findings are static only. Feature mappings refer to `CH-*` IDs in `chroma-feature-inventory.json`; no feature status or runtime-verification status was upgraded. Compiled Chroma/PwEevee components remain proprietary and are not licensed for reuse by this extraction.

## 2. IPA inventory

### 2.1 Desktop IPAs

| IPA | Size (B) | SHA-256 | ZIP entries / dirs / files | Bundle ID | Version / build | Min iOS | Arch | Executable | Extensions | Frameworks | Dylibs |
|---|---:|---|---|---|---|---|---|---|---|---|---|
| `9tmvx3.ipa` | 138,223,149 | `6928cdfdad92a400534ee2ce91d0b8263a9fd405e9fac626867bca9502d2bcb7` | 974 / 235 / 739 (0 symlinks) | `com.spotify.client` | Spotify 9.1.90 / 919002269 | 16.1 | arm64 thin | `Spotify` | 6: Intents, NotificationContent, NotificationService, Widget, `SpotifyGlassLiveActivity`, `TaurusOpenSpotify` | `CydiaSubstrate.framework` (ElleKit 1.1.3), `MetaSmartGlassesKit`, `SpotifyShared` | `spotifyglass.dylib`, `SpotifyAudioProbe.dylib`, `SpotifyGlassAppGroups.dylib` |
| `chroma-1.3.0.ipa` | 174,006,779 | `84ddd8664da1c2a9455c19be20e3da9db9a6366f8ec746633ec97a3c462c83dc` | 1,258 / 225 / 1,033 (0 symlinks) | `com.spotify.client` | Spotify 9.2.8 / 920802985 | 16.1 | arm64 thin | `Spotify` | 7: stock Intents, LocalFilesShare, NotificationContent, NotificationService, Widget + Chroma `SpotifyGlassLinks`, `SpotifyGlassLiveActivity` | `MetaSmartGlassesKit`, `RiveRuntime`, `SpotifyShared` (all stock) | `spotifyglass.dylib`, `SpotifyGlassAppGroups.dylib`, `SpotifyGlassAutoMix.dylib`, `SpotifyGlassAutoMix26.dylib` |
| `chroma-1.3.0-no-duo.ipa` | 174,006,779 | `84ddd8664da1c2a9455c19be20e3da9db9a6366f8ec746633ec97a3c462c83dc` | 1,258 / 225 / 1,033 (0 symlinks) | `com.spotify.client` | Spotify 9.2.8 / 920802985 | 16.1 | arm64 thin | `Spotify` | same as standard | same as standard | same as standard |
| `chroma-1.3.0-only-duo.ipa` | 174,006,779 | `e2590cd822701d5a33f150fd90e2344e860853fa17b168b03d0d7e729bce0e4c` | 1,258 / 225 / 1,033 (0 symlinks) | `com.spotify.client` | Spotify 9.2.8 / 920802985 | 16.1 | arm64 thin | `Spotify` | same as standard | same as standard | same as standard |
| `chroma-1.3.0-pweevee.ipa` | 169,101,738 | `8c69b6bb57ccbe8acfd1e1ed12c539309500c2bb0d50e9c2c37d84757f4be396` | 1,258 / 225 / 1,033 (0 symlinks) | `com.spotify.client` | Spotify 9.2.8 / 920802985 | 16.1 | arm64 thin | `Spotify` | same as standard | same as standard | same names as standard; main `spotifyglass.dylib` differs (CH-IPC-009) |

**Integrity:** all five ZIP archives parsed and extracted with zero errors; every regular file matched its ZIP entry by size, SHA-256 and mode. `no-duo` is a byte-identical ZIP container to standard; `only-duo` shares identical payload bytes with standard/reference; details in §8.

**Signing summary (static `codesign` metadata only):**

- Chroma standard/no-duo/only-duo (and reference C13): host app and stock `WidgetExtension`/`LocalFilesShareExtension` retain Apple iPhone OS Application Signing metadata (TeamIdentifier `2FNC3A47ZF`); host app has 18 entitlements (app groups `group.com.spotify.client.{notification,widget,localfiles}` and related keys). `codesign --verify` reports a modified Info.plist seal, as expected for a modified IPA. Chroma Links/LiveActivity extensions are ad-hoc signed with placeholder identifiers `HOST_BUNDLE_ID.links` / `HOST_BUNDLE_ID.liveactivity` and have no entitlements. Main tweak and AutoMix helpers carry embedded CodeDirectory with no CMS signature; `SpotifyGlassAppGroups.dylib` is not signed.
- PwEevee: same except the main dylib's signature region is 92,080 B smaller (embedded CodeDirectory, no CMS signature).
- `9tmvx3.ipa`: app and stock extensions have an embedded CodeDirectory without CMS signature ("no signature"); codesign reports an invalid entitlements blob ("The OS will ignore these entitlements"); no Apple authority metadata. All key binaries have no CMS signature.

### 2.2 Reference builds

| Reference | Size (B) | SHA-256 | Target | Notes |
|---|---:|---|---|---|
| Chroma 1.3.0 C13 (`out/chroma-1.3.0.ipa`) | 174,006,779 | `23b7fa30cbe5bcec8f48e358db4e099f0604d0d04309cf384bb4cb1bbea2ed29` | Spotify 9.2.8 / 920802985 | All 1,033 extracted files byte-identical to Desktop standard/no-duo/only-duo; 7 ZIP entry timestamps differ (Desktop 2026-12-17 vs reference 2026-12-19) |
| Chroma 1.2.0 C12 (`out/chroma-1.2.0.ipa`) | — | `7648319ad2c2f260bc945c1782e7149d6675e5e86fa02aa076e35151902ff9f3` | Spotify 9.2.4 | Main dylib 15,251,296 B (`73dfc87e…`); helper dylibs byte-identical to C13; different main dylib, extensions and iOS 26 helper set |
| Chroma 1.2.0 kit (`out/spoti.pw-1.2.0-kit.zip`) | — | `b40cc2d6f1c08e2e8e74e65c714f29960c9fe5630f890c47ba4cb477d28932fe` | Spotify 9.2.4 | 54 members; matches C12 main/helper payloads; 5/54 members match C13 (3 helper dylibs + 2 metadata files); not a 1.3.0 source |
| Spotium test IPA (`outputs/Spotium-v4-test.ipa`) | — | `9a613853649ecd685626bb0ed3ac96bc3f08102559c6a95d4e4f8878fe863c00` | Spotify 9.2.4 | Main tweak 8,554,192 B (`9bebbd46…`); app 253,776,288 B; none equal any Desktop Chroma variant or C12/C13 |

None of the Desktop variants equals the C12/kit/Spotium test artifacts by main-dylib hash. The Desktop folder's kit copy is identical to the workspace 1.2.0 kit.

## 3. Archive extraction results

| Variant | Extraction root | ZIP entries | Directories | Regular files | Symlinks | Errors | Extra content |
|---|---|---:|---:|---:|---:|---:|---|
| `9tmvx3` | `outputs/ipa-forensics/9tmvx3/` | 974 | 235 | 739 | 0 | 0 | 1 implicit dir: `Payload/Spotify.app/SGAppIconPreviews` |
| `chroma-1.3.0` | `outputs/ipa-forensics/chroma-1.3.0/` | 1,258 | 225 | 1,033 | 0 | 0 | 7 implicit dirs under `Payload/Spotify.app` |
| `chroma-1.3.0-no-duo` | `outputs/ipa-forensics/chroma-1.3.0-no-duo/` | 1,258 | 225 | 1,033 | 0 | 0 | same 7 implicit dirs |
| `chroma-1.3.0-only-duo` | `outputs/ipa-forensics/chroma-1.3.0-only-duo/` | 1,258 | 225 | 1,033 | 0 | 0 | same 7 implicit dirs |
| `chroma-1.3.0-pweevee` | `outputs/ipa-forensics/chroma-1.3.0-pweevee/` | 1,258 | 225 | 1,033 | 0 | 0 | same 7 implicit dirs |

Total extracted regular files: **4,871** (4 × 1,033 Chroma-named + 739 `9tmvx3`). All five have **0 symlinks**. The implicit directories are parent paths created by extraction, not content differences. Full per-file path, size, SHA-256, mode and classification are in `outputs/ipa-forensics/manifests/<variant>.json`.

### 3.1 File-type inventory

| Type / metric | Chroma-named variants (each) | `9tmvx3` |
|---|---:|---:|
| `.dylib` files | 4 | 3 |
| `.framework` directories | 3 (stock) | 3 (2 stock + `CydiaSubstrate.framework` = ElleKit) |
| `.appex` directories | 7 | 6 |
| `.bundle` directories | 27 | 28 |
| `.deb` | 0 | 0 |
| `.metallib` | 0 | 0 |
| `.plist` files | 117 | 118 |
| `.strings` files | 494 | 346 |
| `.json` files | 4 | 4 |
| `.car` files | 6 | 6 |
| `.png` files | 222 (206 `SGAppIcon*` assets + 16 other) | 20 (9 icon previews included) |
| `.ttf` / `.otf` | 27 / 1 | 40 / 1 |
| `SC_Info` files / `Payload/decrypt.day` | prior clean-base set, no encryption (`cryptid 0`) | 43 `SC_Info` files; `decrypt.day` = `und3fined` (9 B) |

**Chroma-named variants classification counts (each 1,033):** `CHROMA_TWEAK` 1, `CHROMA_HELPER` 3, `CHROMA_EXTENSION` 15, `CHROMA_RESOURCE_ASSET` 206, `SPOTIFY_STOCK_MODIFIED` 5, `SPOTIFY_STOCK_OR_UNMODIFIED` 803. In `pweevee`, the main dylib is `PWEEEVEE_VARIANT_TWEAK` 1 instead of `CHROMA_TWEAK` (remaining 1,032 files identical to C13).

**`9tmvx3` classification counts (739):** `SPOTIFY_STOCK_OR_UNMODIFIED` 664, `SPOTIFY_STOCK_MODIFIED` 2, `APPSTORE_PROTECTION_METADATA` 43, `DECRYPT_MARKER` 1, `LEGACY_TAURUS_TWEAK` 1, `LEGACY_TAURUS_HELPER` 1, `LEGACY_TAURUS_EXTENSION` 14, `LEGACY_TAURUS_RESOURCE` 9, `THIRD_PARTY_LOADER` 3, `PWEEEVEE_HELPER` 1.

## 4. Component inventory (stable IDs CH-IPC-001..016)

The full component records (original IPA, original path, extracted path, size, SHA-256, architecture, Mach-O type, bundle ID, min iOS/SDK, dependencies, resources, injection configuration, confidence, feature IDs, limitations, occurrence files across variants) are in `outputs/ipa-forensics/component-index.json`.

| ID | Component | Original IPA / path | Size (B) | SHA-256 | Classification / evidence confidence | Feature IDs |
|---|---|---|---:|---|---|---|
| CH-IPC-001 | Chroma 1.3.0 main tweak dylib | `chroma-1.3.0.ipa` (and no-duo/only-duo) `Payload/Spotify.app/Frameworks/spotifyglass.dylib` | 19,059,088 | `597068a7cbf3268eb876d011884947c972cd0c61cc4b425631f10c54e6d63198` | Confirmed Chroma main tweak; High (byte-identical to C13) | all 85 |
| CH-IPC-002 | App Group helper | Chroma variants `.../Frameworks/SpotifyGlassAppGroups.dylib` | 68,976 | `b6ae743750aee940a0e919bb6f91b06c8efd40c41500af7a79354f2864623ea2` | Confirmed Chroma helper; High (byte-identical C12/C13/kit/all Chroma variants) | CH-EI-02, CH-EI-03, CH-MP-13 |
| CH-IPC-003 | AutoMix helper | Chroma variants `.../Frameworks/SpotifyGlassAutoMix.dylib` | 116,576 | `b49bcab6652380f7d76fb8dafb595583088c58d2f303101b346218df7384c69a` | Confirmed Chroma AutoMix helper; High presence, runtime loading inferred | CH-MP-08 |
| CH-IPC-004 | AutoMix iOS 26 helper | Chroma variants `.../Frameworks/SpotifyGlassAutoMix26.dylib` | 84,560 | `46fc3b5917682cdfc216f2a27430f8c25b452dd418abacd5e93027503c1bcb58` | Confirmed Chroma AutoMix helper; High presence, runtime loading inferred | CH-MP-08 |
| CH-IPC-005 | Live Activity extension | Chroma variants `.../PlugIns/SpotifyGlassLiveActivity.appex` (5 files) | 492,048 executable | `ac993a23130a5fd790a983a9182b03f3b15bf15032e95b01f518353e7be9f8d1` | Confirmed Chroma WidgetKit extension; High static, runtime lifecycle unverified | CH-EI-02, CH-EI-03, CH-MP-13 |
| CH-IPC-006 | Links Safari web extension | Chroma variants `.../PlugIns/SpotifyGlassLinks.appex` (10 files) | 66,752 executable | `ed1e2c19866a0ef1891fea2dec5e81327464618ae35f5dfed791cae56d1b8c4d` | Confirmed Chroma Safari web extension; High static, runtime enablement unverified | CH-EI-01 |
| CH-IPC-007 | Alternate-icon asset set | Chroma variants `Payload/Spotify.app/SGAppIcon*.png` + `SGAppIconPreviews/*.png` (206 files) | per-file in manifest | per-file in manifest | Confirmed Chroma icon artwork; High existence/hash; on-device switching unverified | CH-AC-06 |
| CH-IPC-008 | Chroma-modified stock host files | Chroma variants 5 files: `Spotify`, `Info.plist`, `Assets.car`, `WidgetExtension`, `Metadata.appintents/extract.actionsdata` | see §5 | see §5 | Stock Spotify 9.2.8 modified by Chroma build; High static | CH-AC-06, CH-EI-02, CH-EI-03, CH-MI-01 |
| CH-IPC-009 | PwEevee-rebranded main dylib | `chroma-1.3.0-pweevee.ipa` `.../Frameworks/spotifyglass.dylib` | 18,967,008 | `728020664c80b505774388f35d6ec764165dccae215e96a5f30aeb83f727c0f5` | PwEevee branding-only variant of C13 main dylib; High static comparison | all 85 |
| CH-IPC-010 | Taurus 0.60.6 legacy main tweak | `9tmvx3.ipa` `.../Frameworks/spotifyglass.dylib` | 4,053,696 | `94e622a456463dc33488f04572f7e35b4f12c30cd9aa7918cfb4d07ab0344632` | Third-party legacy Taurus tweak, **not Chroma 1.3.0**; High static | CH-MI-01, CH-AC-06, CH-MP-08, CH-LS-01, CH-LS-07, CH-DA-02, CH-DA-04, CH-AC-12, CH-EI-06 |
| CH-IPC-011 | SpotifyAudioProbe Downloads engine | `9tmvx3.ipa` `.../Frameworks/SpotifyAudioProbe.dylib` | 537,296 | `bccc52a472424dad76fa07c30b8c852846def8d1dd7b4bbc7aaff2433a320cd4` | PwEevee/Taurus native Downloads engine helper; not a Chroma component; High static | none (outside Chroma 85) |
| CH-IPC-012 | Legacy App Group helper | `9tmvx3.ipa` `.../Frameworks/SpotifyGlassAppGroups.dylib` | 86,592 | `64f238e1f88b4a15968a16a557801c064007bf2958ab842e2a85295964b889dd` | Legacy helper, not byte-identical to C13 helper; High static | CH-EI-02 (inferred) |
| CH-IPC-013 | ElleKit 1.1.3 as `CydiaSubstrate.framework` | `9tmvx3.ipa` `.../Frameworks/CydiaSubstrate.framework` (3 files) | 377,952 executable | `748d129f68a3a262e8908d5748d185dec301c737acb496db36ab9497ce3c794d` | Third-party hooking runtime; not Chroma; High static | none |
| CH-IPC-014 | TaurusOpenSpotify Safari extension | `9tmvx3.ipa` `.../PlugIns/TaurusOpenSpotify.appex` (9 files) | 68,400 executable | `0f00ec5ac3a10fc85616088b66ab0f8ea6e9c61d8f726b0abb2740f53b0f8f2a` | Legacy Taurus Safari web extension; High static | CH-EI-01 (architectural predecessor only) |
| CH-IPC-015 | Legacy Live Activity extension | `9tmvx3.ipa` `.../PlugIns/SpotifyGlassLiveActivity.appex` (5 files) | 422,448 executable | `2551cc80faae3bcb55c5c2e5d6a27101c4f1f287ad001d5d617a0f475fd196cb` | Legacy Taurus Live Activity extension; High static | CH-EI-02, CH-EI-03, CH-MP-13 (inferred) |
| CH-IPC-016 | Legacy Taurus icon previews/declarations | `9tmvx3.ipa` `.../SGAppIconPreviews/` (9 PNGs) + Info.plist 8 alternates | per-file in manifest | per-file in manifest | Legacy Taurus icon resources; High plist/files (Assets.car not decoded) | CH-AC-06 |

**Coverage:** 16 component records; 8 Chroma-specific component records (CH-IPC-001..008), 1 PwEevee variant (009), 5 legacy Taurus records (010, 012, 014, 015, 016), and 2 third-party/legacy helper/runtime records (011 AudioProbe, 013 ElleKit). 85/85 Chroma feature IDs are mapped across the component records; 0 unresolved binaries require an unknown-library bucket.

## 5. Tweak identification and separation

| Class | Files / components | Evidence |
|---|---|---|
| **Confirmed Chroma 1.3.0 tweak** | CH-IPC-001 `spotifyglass.dylib`; byte-identical in standard/no-duo/only-duo/C13 | `Chroma 1.3.0` string lineage, 1,148 `__objc_classname` names (prior count 1,070 named ObjC classes; section includes protocols/delegates), 356 exported / 3,162 imported symbol lines, Chroma-specific classes/resources; exact C13 hash |
| **Confirmed Chroma helper/extension components** | CH-IPC-002..007 | AppGroups/AutoMix helpers byte-identical to C12/C13/kit; Live Activity/Links bundle IDs, plists, symbols; 206 SGAppIcon PNGs; all match C13 |
| **Chroma-modified stock host** | CH-IPC-008: 5 files (not a standalone tweak) | Main app adds `LC_LOAD_WEAK_DYLIB @rpath/spotifyglass.dylib` and `@rpath/SpotifyGlassAppGroups.dylib`; WidgetExtension weak-loads AppGroups; Info.plist adds icon catalog, document types, live-activity keys and SGPrimaryIcon; Assets.car and App Intents metadata changed; exact C13 match |
| **PwEevee-branded Chroma variant** | CH-009 (pweevee main dylib) | Same LC_UUID `16688E95-877B-3642-B58F-E15EA4657260`, classes, exports/imports and all strings ≥28 chars as C13; only two embedded WebP banners changed lettering to "PwEevee", plus 19 bytes `__text`, 8 header bytes and a 92,080 B smaller signature blob |
| **Stock Spotify components** | CH-IPC-008 stock members + 803 unmodified files in Chroma variants; 664 unmodified + 2 modified in `9tmvx3` | Match clean 9.2.8 reference for Chroma variants; prior clean-9.2.8 diff; stock extensions (`IntentsExtension`, `NotificationContentExtension`, `NotificationServiceExtension`, `WidgetExtension`, `LocalFilesShareExtension`); stock frameworks `MetaSmartGlassesKit`, `RiveRuntime`, `SpotifyShared` |
| **Legacy Taurus / spoti.pw build (not Chroma)** | CH-IPC-010, 012, 014, 015, 016 in `9tmvx3` | Strings `Taurus 0.60.6`, `github.com/samj-exe/taurus` update URL, `spoti.pw` paths, 264 SG-prefixed class-like tokens, AutoMix/Lyrics/Ambient/Listening stats strings; Spotify 9.1.90 base; 8 icon alternates vs 41 |
| **Third-party loader** | CH-IPC-013 ElleKit 1.1.3 packaged as `CydiaSubstrate.framework` | `CFBundleIdentifier=ellekit`, BSD LICENSE © 2022 Évelyne Bélanger, `$s7ellekit` exports; needed by legacy Taurus dylib's `LC_LOAD_DYLIB @rpath/CydiaSubstrate.framework/CydiaSubstrate`; absent from all Chroma 1.3.0 builds |
| **PwEevee/Taurus-only helper** | CH-IPC-011 `SpotifyAudioProbe.dylib` | Exports `_OBJC_CLASS_$_SAPTaurusBridge`, `SpotifyAudioProbe*`; native Downloads engine; absent from Chroma 1.3.0; outside 85-feature parity |
| **Unknown requiring further investigation** | None found | Every regular file has a component ID or a stock/modified/legacy classification in the manifests; 9tmvx3 `Assets.car` frames were not decoded (limitation) |

**Injection configuration:** no standalone MobileSubstrate/Cydia filter `.plist` exists in any variant. Chroma 1.3.0 uses direct weak `@rpath` load commands embedded in the modified host `Spotify` executable (and AppGroups in WidgetExtension); the main dylib contains string references to the AutoMix helper filenames consistent with runtime dynamic loading. `9tmvx3` uses the same direct weak-load pattern for three dylibs plus a legacy `LC_LOAD_DYLIB` on the bundled `CydiaSubstrate`/ElleKit framework.

## 6. Mach-O analysis

| Component | Arch / type | min iOS / SDK | Key load/dependency data | Symbols / classes / strings | Signing/entitlements (static) |
|---|---|---|---|---|---|
| Chroma main `spotifyglass.dylib` (001/009) | arm64 thin dylib | 16.0 / 27.0 | 57 `LC_LOAD_DYLIB` + 16 weak; install name `/Library/MobileSubstrate/DynamicLibraries/spotifyglass.dylib`; LC_UUID `16688E95-877B-3642-B58F-E15EA4657260`; string refs `SpotifyGlassAutoMix.dylib`, `SpotifyGlassAutoMix26.dylib`, `_SonicKit_MusicKit`, `_SonicKit_MusicKit_Packages`; no LC_LOAD_DYLIB on helpers | 1,148 `__objc_classname` tokens (prior 1,070 named classes); 356 export lines, 3,162 import lines; `Chroma 1.3.0 (https://chroma.pw)` string per prior audit | Embedded CodeDirectory, no CMS; PwEevee signature 92,080 B smaller |
| `SpotifyGlassAppGroups.dylib` (002) | arm64 dylib | — | System Foundation/Security/CoreFoundation only; install name `@rpath/SpotifyGlassAppGroups.dylib`; 49 imported / 0 exported symbols; no ObjC class metadata | `[spotifyglass] appgroups` string in legacy helper; C13 helper 68,976 B | Not signed |
| `SpotifyGlassAutoMix.dylib` (003) | arm64 dylib | 26.0 / 27.0 | Weak-links private `_SonicKit_MusicKit.framework`; imports TransitionPlanner/Transition/Song/Criteria (155 imports); install name `@rpath/SpotifyGlassAutoMix.dylib` | 3 exports: `_SGAutoMixPlan`, `_SGAutoMixPlannerMissing` (+ metadata); main dylib contains loader/error strings (`no planner`, `no reason given`, `the plan would not decode`) | Embedded CodeDirectory, no CMS |
| `SpotifyGlassAutoMix26.dylib` (004) | arm64 dylib | 26.0 / 27.0 | Weak-links private `_SonicKit_MusicKit_Packages.framework`; 117 imports; install name `@rpath/SpotifyGlassAutoMix26.dylib` | Same 3 exports; different import set | Embedded CodeDirectory, no CMS |
| `SpotifyGlassLinks.appex` executable (006) | arm64 executable (appex) | 16.0 | Foundation/CoreFoundation/ObjC only; 6 imported symbols; principal `SGLinksHandler`; bundle `com.spotify.client.links`; Safari web extension MV3 `manifest.json` "Open in Chroma" v1.0, `content.js` 1,886 B at `document_start`, hosts `open.spotify.com`, `spotify.app.link`, `spotify-alternate.app.link`, 5 icons | 3 exported symbols incl. `SGLinksHandler` | Ad-hoc `HOST_BUNDLE_ID.links`; no entitlements |
| `SpotifyGlassLiveActivity.appex` executable (005) | arm64 executable (appex) | 17.0 | System frameworks ActivityKit, AppIntents, Foundation, SwiftUI, UIKit, WidgetKit, `_AppIntents_SwiftUI`; 708 imported / 16 exported symbols; bundle `com.spotify.client.liveactivity`; WidgetKit extension point; 5 files | 16 exports incl. `SGShortcutsBridge`; strings `spotifyglass.control.like`, `.sing`, `.sleepTimer`, `spotifyglass.liveactivity.drawn` | Ad-hoc `HOST_BUNDLE_ID.liveactivity`; no entitlements |
| Chroma host `Spotify` (008) | arm64 executable | 16.1 / 27.0 | 263,437,840 B, SHA-256 `61b2f59d17e5199bac807a4bb43bf2997892f6aac55f0c343b9e59170a3c75f4`; 98 load + 33 weak dylibs; non-system deps include stock `MetaSmartGlassesKit`, `SpotifyShared` and custom weak `@rpath/SpotifyGlassAppGroups.dylib`, `@rpath/spotifyglass.dylib`; rpaths `/usr/lib/swift`, `@executable_path/Frameworks` | Host for all Chroma features | Apple signing metadata retained; modified Info.plist seal; 18 entitlements |
| Chroma `WidgetExtension` (008) | arm64 executable | 9.2.8 base | 1,714,240 B; adds weak `@rpath/SpotifyGlassAppGroups.dylib` | Modified stock widget binary | Apple signing metadata retained |
| `SpotifyAudioProbe.dylib` (011) | arm64 dylib | 15.0 | System frameworks Foundation/UIKit/AVFoundation/AVFAudio/AudioToolbox/CoreMedia/CoreGraphics/Network; install name `@rpath/SpotifyAudioProbe.dylib`; 189 imports / 9 exports | Exports `_OBJC_CLASS_$_SAPTaurusBridge`, `_SAPCurrentKeyRequestMode`, `_SAPDiagnosticsSetEnabled`, `_SAPTraceNativeBoundary`, `_SpotifyAudioProbeInitialize`, `_SpotifyAudioProbeMuteForSeconds`, `_SpotifyAudioProbeReadSnapshot` | Embedded CodeDirectory, no CMS |
| Taurus main `spotifyglass.dylib` (010) | arm64 dylib | 16.0 / 26.5 | 4,053,696 B; 39 load + 18 weak; links `@rpath/CydiaSubstrate.framework/CydiaSubstrate`; 1,876 exported / 1,555 imported lines | 315 `__objc_classname` tokens (264 SG-prefixed); Taurus/spoti.pw strings | Embedded CodeDirectory, no CMS |
| ElleKit `CydiaSubstrate.framework` executable (013) | arm64 executable/framework | — | 377,952 B; install name `@rpath/CydiaSubstrate.framework/CydiaSubstrate`; links Foundation/CoreFoundation and Swift runtime; 759 exported / 267 imported lines | `$s7ellekit` Swift symbols; Info.plist `ellekit` 1.1.3; BSD LICENSE | No CMS on 9t app binaries; entitlements invalid |
| Taurus Live Activity (015) | arm64 appex executable | 17.x | 422,448 B; 386 imports / 2 exports (`__mh_execute_header`, `_main`); bundle `com.spotify.client.liveactivity`; 5 files; `extract.actionsdata` 3,755 B | Older/smaller than C13 Live Activity | No CMS; invalid host entitlements |
| TaurusOpenSpotify (014) | arm64 appex executable | — | 68,400 B; SafariServices/UIKit/Foundation/CoreFoundation; principal `TaurusSafariWebExtensionHandler`; bundle `com.spotify.client.TaurusOpenSpotify`; manifest "Open in Spotify · Taurus" v2.0.0, permissions storage/activeTab, popup, hosts incl. open/play.spotify.com, spotify.link, spoti.fi; 9 files | 3 exports; no icons vs C13's 5 | Embedded CodeDirectory, no CMS |
| `9tmvx3` host `Spotify` | arm64 executable | 16.1 / 26.5 | 232,829,312 B, SHA-256 `ad1704ad613b27c12cc3e8a0da5f58c6ccf3c4f5c7ebf64b2982c67358c7f6cb`; 95 load + 32 weak; custom weak deps `SpotifyAudioProbe`, `SpotifyGlassAppGroups`, `spotifyglass`; rpaths include Xcode/Swift toolchain paths (`/Applications/Xcode-2700.app/...swift-6.2/iphoneos`) | Host for Taurus 0.60.6 | No CMS; invalid entitlements blob |

**Encryption check:** every Mach-O file in the five extractions (15 per Chroma-named variant, 13 in `9tmvx3`) has `cryptid = 0`. No encrypted binary was encountered; the 43 `SC_Info` files in `9tmvx3` remain App Store provenance metadata and were not altered or used to bypass anything.

## 7. Dependency graph

```
Spotify host (com.spotify.client) — modified (CH-IPC-008)
 ├─ weak @rpath/spotifyglass.dylib (CH-IPC-001 in std/no-duo/only-duo/C13; CH-IPC-009 in pweevee)
 │    ├─ string refs + inferred dlopen: SpotifyGlassAutoMix.dylib (CH-IPC-003)
 │    │      └─ weak private _SonicKit_MusicKit.framework (Transition/Song/Criteria planners)
 │    ├─ string refs + inferred dlopen: SpotifyGlassAutoMix26.dylib (CH-IPC-004)
 │    │      └─ weak private _SonicKit_MusicKit_Packages.framework
 │    ├─ string refs / runtime WebP banners; calls Spotify app interfaces, chroma.pw endpoints, system frameworks
 │    └─ hooks private Spotify classes (version-specific; C13 targets 9.2.8)
 ├─ weak @rpath/SpotifyGlassAppGroups.dylib (CH-IPC-002)
 ├─ PlugIns/SpotifyGlassLiveActivity.appex (CH-IPC-005) — WidgetKit; strings for like/sing/sleepTimer, SGShortcutsBridge
 ├─ PlugIns/SpotifyGlassLinks.appex (CH-IPC-006) — Safari MV3 handler + content.js + 5 icons
 ├─ PlugIns/WidgetExtension.appex — modified stock; weak-loads AppGroups (CH-IPC-008)
 ├─ PlugIns/LocalFilesShareExtension.appex — stock 9.2.8 (not Chroma-authored)
 ├─ stock frameworks: MetaSmartGlassesKit, RiveRuntime, SpotifyShared
 ├─ Resources: 206 SGAppIcon PNGs (CH-IPC-007), Assets.car, font resources, Localizable/strings
 └─ Metadata.appintents/extract.actionsdata — modified stock metadata (CH-IPC-008)

9tmvx3 (Taurus 0.60.6 / Spotify 9.1.90) — separate legacy graph
 Spotify 9.1.90 host (232,829,312 B)
 ├─ weak @rpath/spotifyglass.dylib (CH-IPC-010) ──LC_LOAD_DYLIB──▶ @rpath/CydiaSubstrate.framework/CydiaSubstrate
 │      │                                                       └─ bundled ElleKit 1.1.3 (CH-IPC-013)
 │      ├─ weak @rpath/SpotifyAudioProbe.dylib (CH-IPC-011) — cooperative bridge; native Downloads engine
 │      ├─ PlugIns/SpotifyGlassLiveActivity.appex (CH-IPC-015, legacy)
 │      └─ PlugIns/TaurusOpenSpotify.appex (CH-IPC-014, legacy Safari v2.0.0)
 ├─ weak @rpath/SpotifyGlassAppGroups.dylib (CH-IPC-012, legacy)
 ├─ stock frameworks MetaSmartGlassesKit, SpotifyShared (older)
 └─ 8 alternate icons + 9 previews (CH-IPC-016); 43 SC_Info; decrypt.day
```

**Runtime-loading caveat:** only the weak `@rpath` links from the host/WidgetExtension to `spotifyglass.dylib` (or the pweevee variant), `SpotifyGlassAppGroups.dylib`, and in `9tmvx3` to `spotifyglass.dylib`/`SpotifyAudioProbe.dylib` are load-command evidence. The AutoMix helper references are string evidence and no `LC_LOAD_DYLIB` edge exists from the host or main dylib; runtime loading, helper selection between `AutoMix` and `AutoMix26`, extension lifecycles and all feature behaviour remain unverified.

## 8. Variant comparison

Main table columns: **Standard IPA** (`chroma-1.3.0.ipa`) | **No-Duo** | **Only-Duo** | **PwEevee** | **Chroma 1.3.0 reference** (`out/chroma-1.3.0.ipa`). `9tmvx3` is separately listed below because it is a different base build.

| Component | Standard IPA | No-Duo | Only-Duo | PwEevee | Chroma 1.3.0 reference |
|---|---|---|---|---|---|
| IPA size / SHA-256 | 174,006,779 B / `84ddd866…62c83dc` | identical container/hash | 174,006,779 B / `e2590cd8…0e0e4c` | 169,101,738 B / `8c69b6bb…4be396` | 174,006,779 B / `23b7fa30…a2ed29` |
| Base Spotify version | 9.2.8 (920802985) | 9.2.8 (920802985) | 9.2.8 (920802985) | 9.2.8 (920802985) | 9.2.8 (920802985) |
| Payload files | 1,033 | 1,033, all byte-identical to Standard | 1,033, all byte-identical to Standard | 1,033; 1,032 identical, main dylib differs | 1,033; all byte-identical to Standard/No-Duo/Only-Duo |
| ZIP container | Baseline | Byte-identical to Standard | 7 entry timestamps 30 s later (21:21:16 vs 21:20:46) | Same payload paths; 456 entry metadata/flag/compression differences | 7 entry timestamps differ vs Standard (2026-12-19 vs 2026-12-17) |
| Main executable (`Spotify`) | 263,437,840 B / `61b2f59d…3c75f4` | same | same | same | same |
| Main tweak library | `spotifyglass.dylib` 19,059,088 B / `597068a7…e6d63198` (CH-IPC-001) | same | same | 18,967,008 B / `72802066…27c0f5` (CH-IPC-009) | same as Standard (CH-IPC-001) |
| Helper libraries | AppGroups 68,976 / `b6ae7437…3ea2`; AutoMix 116,576 / `b49bcab6…c69a`; AutoMix26 84,560 / `46fc3b59…3cb58` | same | same | same | same |
| Extensions (7) | stock Intents, LocalFilesShare, NotificationContent, NotificationService, Widget + Chroma Links + Chroma Live Activity (all Chroma files identical to reference) | same | same | same | same |
| Frameworks (3 dirs) | stock MetaSmartGlassesKit, RiveRuntime, SpotifyShared | same | same | same | same |
| Resources / icons | 41 alternate declarations, 164 root SGAppIcon PNGs, 42 preview PNGs (206 files) | same | same | same | same |
| Configuration / injection | Modified Info.plist, Assets.car, App Intents metadata; weak-loads spotifyglass + AppGroups; no filter plist | same | same | same | same |
| Entitlements / signing | Apple metadata on host/stock appex (Team `2FNC3A47ZF`); Links/LiveActivity ad-hoc `HOST_BUNDLE_ID.*`; helpers unsigned/no CMS; modified Info.plist seal | same | same | same except main dylib signature blob 92,080 B smaller | same as Standard |
| Build metadata | Host minOS 16.1/SDK 27.0; main dylib 16.0/SDK 27.0; AutoMix helpers 26.0; LiveActivity 17.0; Links 16.0 | same | same | same (same LC_UUID) | same |

### 8.1 Variant interpretation and unique components

- **Standard `chroma-1.3.0.ipa`:** full Chroma 1.3.0 payload for Spotify 9.2.8, byte-identical in extracted file content to the workspace C13 reference. The only difference from the reference is 7 ZIP entry timestamps.
- **`chroma-1.3.0-no-duo.ipa`:** **byte-identical ZIP container** to standard; no unique components and no payload/configuration difference. The "no-duo" name does not correspond to a detectable payload delta.
- **`chroma-1.3.0-only-duo.ipa`:** **no payload difference** from standard/C13; only 7 ZIP entry timestamps changed by 30 s. The "only-duo" name is not backed by any extracted-code, resource, plist or entitlement difference. It is not a distinct Duo/iPad build on the available evidence.
- **`chroma-1.3.0-pweevee.ipa`:** unique component CH-IPC-009. It is the Chroma 1.3.0 codebase with the main dylib's two embedded 1260×306 WebP banners rebranded from "chroma" to "PwEevee" lettering. Same classes, exports/imports, LC_UUID and long strings; only `spotifyglass.dylib` differs (plus its signature blob). It is a branding variant, not a separate feature/configuration build.
- **`9tmvx3.ipa`:** a separate, older **Taurus 0.60.6** build on **Spotify 9.1.90** (spoti.pw lineage). Unique components: legacy Taurus main dylib (CH-IPC-010), `SpotifyAudioProbe.dylib` native Downloads engine (CH-IPC-011), legacy AppGroups helper (CH-IPC-012), ElleKit 1.1.3 as `CydiaSubstrate.framework` (CH-IPC-013), `TaurusOpenSpotify.appex` (CH-IPC-014), legacy Live Activity (CH-IPC-015), and 8-alternate icon previews/declarations (CH-IPC-016). Missing relative to C13: Chroma Links, 33 extra icon alternates/164 root icon frames, modern Live Activity size/actions, Chroma main dylib, AutoMix helpers. It is **not** a Chroma 1.3.0 variant and must not be used as a 1.3.0 parity baseline.
- **Interpretation of all five:** three Chroma-named 9.2.8 IPAs are the same Chroma 1.3.0 payload with packaging timestamps differing; one is a rebranded main-dylib variant of the same payload; one is an unrelated legacy Taurus build. None is a separate Duo/iPad-specific payload, different Spotify base among the Chroma-named four, or different Chroma configuration. Remaining authority/authorization questions are recorded in U-26/U-30.

## 9. Comparison with Chroma 1.3.0 reference and other references

- **Exact binary equality:** all 1,033 files of Desktop standard/no-duo/only-duo are byte-identical to workspace C13, including main dylib, helpers, Links and Live Activity appex, 206 icon PNGs, modified host files and modified Info.plist. PwEevee differs only in `spotifyglass.dylib`; its other 1,032 files match C13 exactly.
- **Main dylib hash/class/symbol comparison:** C13/Desktop main dylib is 19,059,088 B, SHA-256 `597068a7…e6d63198`, LC_UUID `16688E95-877B-3642-B58F-E15EA4657260`, 1,148 `__objc_classname` entries (prior classlist 1,070 named classes), 57 load + 16 weak load commands, 356 exported / 3,162 imported symbol lines. PwEevee keeps all of these sets unchanged; only embedded banners, 19 `__text` bytes, 8 header bytes and 92,080 B signature differ. C12's main dylib (15,251,296 B, `73dfc87e…`) and Spotium test main dylib (8,554,192 B, `9bebbd46…`) do not match.
- **Helpers:** `SpotifyGlassAppGroups.dylib`, `SpotifyGlassAutoMix.dylib` and `SpotifyGlassAutoMix26.dylib` are byte-identical across C12, C13, the 1.2.0 kit and all four Chroma-named Desktop IPAs. C13 adds no new helper binary beyond these; `AutoMix26` weak-links the `_Packages` SonicKit framework name.
- **Extensions:** C13 and the four Chroma-named Desktop IPAs carry seven appex: stock 9.2.8 Intents, LocalFilesShare, NotificationContent, NotificationService, Widget, plus Chroma-authored `SpotifyGlassLinks.appex` (new in C13; absent in C12/kit) and `SpotifyGlassLiveActivity.appex` (492,048 B; C12/kit binary 492,016 B; prior metadata count 10 actions in C13 vs 9 in kit). `LocalFilesShareExtension.appex` is stock 9.2.8, not Chroma-authored. 9tmvx3 has six appex: no LocalFilesShare/Links, but legacy TaurusOpen and older Live Activity.
- **Resources:** C13 and Chroma Desktop variants have 41 alternate icon declarations and 206 `SGAppIcon*` PNGs (164 root frames + 42 previews), plus 27 TTF/1 OTF fonts and 6 `.car` catalogs; no `.metallib` or `.deb`. 9tmvx3 has 8 alternates, 9 preview PNGs, 0 root SGAppIcon frames, 40 TTF/1 OTF, 43 SC_Info files.
- **Build markers / strings:** C13 main dylib contains Chroma 1.3.0 identity strings and Chroma endpoints/interfaces (already catalogued in `chroma-dependencies.md`; not re-proved as server contracts here). Links manifest v1.0 and `SGLinksHandler`; Live Activity strings `spotifyglass.control.{like,sing,sleepTimer}`, `spotifyglass.liveactivity.drawn`. PwEevee has the same long strings and endpoints; 9tmvx3 instead contains `Taurus 0.60.6`, `api.github.com/repos/samj-exe/taurus/releases`, spoti.pw paths and Taurus feature strings.
- **No source equivalence inferred:** matching filenames or classes prove at most static relationship; exact equality is asserted only where SHA-256 matches. The source for compiled 1.3.0 components is unavailable, and PolyForm Strict/proprietary restrictions remain (U-04).

## 10. Extracted component manifest

- **Per-variant manifests:** `outputs/ipa-forensics/manifests/9tmvx3.json` (739 files), `chroma-1.3.0.json`, `chroma-1.3.0-no-duo.json`, `chroma-1.3.0-only-duo.json`, `chroma-1.3.0-pweevee.json` (1,033 files each). Each file entry records path, size, SHA-256, Unix mode, extension/category classification and component ID; each manifest contains extraction metadata, inventory counts, component records with member lists and limitations.
- **Component index:** `outputs/ipa-forensics/component-index.json` — 16 component records (CH-IPC-001..016) with original IPA/path, extracted path, hash/size, classification, dependencies, associated resources, injection configuration, confidence, feature mappings, limitations and every occurrence (variant + path + SHA-256). It also contains the variant comparison table used in §8.
- **Extraction verification:** `outputs/ipa-forensics/extraction-verification.json` — archive-level checks, 0-error/0-extra results and original Desktop/reference preservation hashes.
- **Component source trees:** `outputs/ipa-forensics/<variant-name>/Payload/Spotify.app/...`; original relative paths are preserved. No files were copied into source, tweak, extension, icon, build or signing directories.

## 11. xkvm investigation (`https://github.com/blessed0x/xkvm-ios-injector`)

| Question | Finding |
|---|---|
| Repository exists? | Yes: `blessed0x/xkvm-ios-injector`, MIT licence |
| Maintenance status | Created 2026-08-22; single commit `5d768662dc` dated 2026-09-13; 4 stars, 0 forks/issues; not archived; **no GitHub releases** (installer/README claim "latest release" is not backed by releases at inspection) |
| Platform / dependencies | Go 1.26.6 (`go.mod`), pure Go; macOS is the primary platform, core builds on Linux; no downloaded binary/script executed |
| Supported structures / tweak formats | IPA/app/TIPA bundles; `.dylib`, `.framework`, `.bundle`, `.appex`; `.deb` inject/undeb; fakesign; rootless/rootful/roothide; App Store decrypt by Apple ID; device control via go-ios; fetch Cydia repos; cyan config; TUI |
| Source inspectable? | Yes; review was from GitHub API and raw source. No release artifacts exist to inspect |
| Extraction relevance | `xkvm extract -i <app/ipa/tipa> -o <dir>` uses a pure-Go ZIP reader with containment/symlink safety (modes preserved; mtime not set; abs/escaping symlinks skipped/warned), then `artifact.Collect` recursively gathers all `.dylib`, `.framework`, `.bundle`, `.appex` without tweak-vs-stock classification. `exportArtifacts` **flattens to basename**, skips duplicate basenames, and writes `xkvm-manifest.json` with only `{name, kind, placement}` (placement root/frameworks/plugins/other) — it **does not preserve original full relative paths** |
| Operations beyond extraction | Yes: injection, fakesign, rootless/rootful/roothide, debify/undeb, Cydia repo fetch, check/cyan, App Store decrypt, device control/TUI. Re-injection is outside this task |
| Elevated privileges | Extraction path uses user-level file I/O; no elevation needed or observed. README contains only an optional shell-completion `sudo tee` example |
| Decision | **Not used.** Manual `ditto` extraction + full per-file verification + manifests preserves original paths, modes, duplicates and all file types (including stock resources and plists), whereas xkvm flattens paths and skips classification. No xkvm binary or script was downloaded or executed |

## 12. Reconstruction opportunities for Spotium v4

All findings are static evidence for planning; **no Spotium v4 feature status changed and nothing was implemented**. Feature IDs refer to `chroma-feature-inventory.json`.

| Area | What the IPA forensics adds | Feature IDs |
|---|---|---|
| Component architecture and host wiring | Confirms Chroma 1.3.0 is a direct injected build: modified host executable weak-loads `@rpath/spotifyglass.dylib` and `@rpath/SpotifyGlassAppGroups.dylib`; no standalone MobileSubstrate filter plist. A v4 candidate must align its load wiring/injection with this host pattern and avoid double-loading Chroma and Spotium `spotifyglass.dylib` | all 85 (CH-IPC-001/009, CH-IPC-008) |
| AutoMix integration | Helper split is concrete: `AutoMix` and `AutoMix26` are separate in-process dylibs weak-linking private SonicKit frameworks; string refs in main dylib suggest runtime selection/loading. Premium gate and private frameworks remain authorization/version-sensitive | CH-MP-08 |
| Live Activity / App Intents / sleep timer | C13 Live Activity is 492,048 B, 17.0 floor, 16 exports incl. `SGShortcutsBridge`, 5 bundle files, control strings for like/sing/sleepTimer; modified host App Intents metadata. One merged extension/App Intents set is still required; runtime lifecycle unverified | CH-EI-02, CH-EI-03, CH-MP-13 |
| Links Safari extension | New in C13; MV3 manifest v1.0, `SGLinksHandler`, `content.js` at `document_start` for open.spotify.com and app-link hosts, 5 icons. 9tmvx3's TaurusOpen is a different predecessor (bundle id/principal/manifest v2.0.0/popup/permissions). Supports preserving Chroma routing while resolving Spotium's independent appex conflict | CH-EI-01 |
| Themes, appearance, icons, resources | Confirms 41 alternates and 206 icon PNGs are packaged directly in the bundle (164 root SGAppIcon frames + 42 previews), alongside 27 TTF/1 OTF and 6 `.car`; no `.metallib`/`.deb`. Embedded main-dylib WebP banners show branding is baked into binary constants; resource loading/replacement must account for both | CH-AC-06, CH-AC-01/02/04/05/17 (context) |
| Lyrics / legacy feature lineage | 9tmvx3's Taurus dylib contains Lyrics, Landscape lyrics, AutoMix, Ambient, Listening stats, Lock Screen Style strings, but on Spotify 9.1.90 with 264 SG-prefixed class-like tokens and no Chroma 1.3.0 parity. Useful only as legacy architectural evidence | CH-LS-01, CH-LS-07, CH-DA-02, CH-DA-04, CH-AC-12 (legacy context) |
| Local file integration / base compatibility | Chroma 1.3.0 IPA is built on Spotify 9.2.8, which includes stock `LocalFilesShareExtension.appex`; C12/kit on 9.2.4 do not. The extension is stock, not Chroma-authored; a 9.2.8 base supplies it automatically | CH-MP-12 (base/extension prerequisite) |
| Settings/config and resource integrity | Modified Info.plist/Assets.car/App Intents metadata and weak-load wiring are byte-identical to C13; no additional hidden Chroma helper/bundle/framework exists. Confirms inventory completeness: 225 added + 5 changed stock components (230 expected) in the C13 delta | all 85 (context), CH-AC-06, CH-EI-02/03 |
| PwEevee/Taurus lineage and Downloads | Confirms `9tmvx3` is Taurus 0.60.6, bundles ElleKit as CydiaSubstrate, and carries `SpotifyAudioProbe.dylib` (SAP/Taurus native Downloads engine). Downloads is a legacy PwEevee/Taurus capability outside the 85-feature Chroma parity set and is not present in Chroma 1.3.0. PwEevee Desktop IPA is a branding-only Chroma variant | none in Chroma 85 for CH-IPC-011/013; CH-IPC-009 all 85 |
| Variant authority / U-26 closure | Desktop standard, no-duo and only-duo have identical payload bytes to workspace C13; any of them can serve as the canonical 1.3.0 payload for static analysis. Variant names do not indicate Duo/iPad payload differences. Authority/authorization and release status remain open | U-26 (partially resolved) |

## 13. Unknowns and limitations

- **U-26 — partially resolved (Phase 4):** identity and payload equality are established: Desktop `chroma-1.3.0.ipa`, `chroma-1.3.0-no-duo.ipa` and `chroma-1.3.0-only-duo.ipa` contain byte-identical payloads to workspace C13; `pweevee` differs only in main-dylib branding; `9tmvx3.ipa` is Taurus 0.60.6 on Spotify 9.1.90, not Chroma 1.3.0. Which variant is "official/authoritative" or authorized for reuse is not resolvable from the files; release status/authority remains under U-01/U-02/U-04/U-30.
- **U-30 (new) — provenance of 9tmvx3 and PwEevee variant:** 9tmvx3 strings identify Taurus 0.60.6 and `github.com/samj-exe/taurus` release URLs; Phase 3 recorded it came from catbox. Who built/authorized either file, whether the PwEevee banner rebrand has a corresponding source, and what else was modified outside the IPA are unknown.
- **U-08 update:** the 206 icon PNGs and 41 alternates are confirmed present and hash-verified in the IPA payload; the 1.2.0 kit's protected icon blobs remain undecoded/hash-mismatched. The 35-vs-41 UI count discrepancy remains open.
- **U-17 update:** main app min iOS 16.1/SDK 27.0, extension floors, Info.plist Chroma keys (live activities, document types, SGPrimaryIcon) and 18 host entitlement entries are recorded statically; exact permission prompt copy and `NaturalLanguage` use remain not fully documented. `9tmvx3` adds `NSBluetoothPeripheralUsageDescription` (iDotMatrix display) absent from C13.
- **Static-only limitation:** no IPA was installed or executed; no extension lifecycle, AutoMix planner/dlopen, icon switch, Safari enablement, Live Activity/App Intents, Downloads or server behaviour is runtime-verified. All feature statuses and 0 runtime-verified features remain unchanged.
- **Licensing:** compiled Chroma 1.3.0 components are proprietary/PolyForm Strict lineage; extraction does not grant reuse, reflection into source, or redistribution. 9tmvx3's ElleKit BSD licence and Taurus/spoti.pw notices do not establish a licence for the whole build.
- **Assets/protection limits:** App Store SC_Info metadata (43 files) in 9tmvx3 was documented but not used to defeat protection; `Assets.car` was not decoded to enumerate 9tmvx3 alternate-icon frames; Live Activity action-entry counts were carried from prior audits, not re-counted in this pass.
- **Provenance of binary inspection:** codesign reports modified seals/unsigned/placeholder IDs as expected for these repackaged IPAs; this is metadata evidence only and does not establish installability. The workspace C13 temporary extraction was deleted after comparison; reference hashes remain unchanged.

## 14. Security and provenance notes

- **Read-only preservation:** all 51 original Desktop files re-hashed unchanged; workspace reference IPAs (C13, C12, kit, Spotium test IPA) unchanged; no source, tweak source, extension, icon, build/signing configuration, gate or Git history/remote was modified; no commit, push, tag, rebuild, re-sign, install or repackage occurred.
- **No protection bypass:** all inspected Mach-O files have `cryptid = 0`; no decryption, DRM removal, entitlement spoofing, server access, sign-in or paywall bypass was attempted. `9tmvx3` SC_Info files and `decrypt.day` are recorded as provenance metadata only.
- **No code reuse:** extracted binaries/resources are catalogued for evidence only. Compiled Chroma/PwEevee code and icon artwork are not licensed for copying into Spotium v4; clean-room/authorized-source rules in `spotium-v4-architecture-proposal.md` and `chroma-dependencies.md` still apply.
- **Tooling:** manual `ditto` extraction was chosen over xkvm; xkvm was inspected from source only and not executed.
- **Validation record:** JSON parse, component ID uniqueness (CH-IPC-001..016), evidence source references, feature mappings (85/85), extraction and preservation hashes, `scripts/branding-audit.py --quiet` (exit 0), `scripts/verify-reconstruction.py` (exit 5, expected BLOCKED) and `scripts/verify-foundation.py out/chroma-1.3.0.ipa` (exit 5, expected) are recorded in the Phase 4 validation addendum in `outputs/chroma-research.md`. `scripts/branding-audit.py` received a narrow `historical_reference` allow-rule for read-only evidence under `outputs/ipa-forensics/` (including the original Links `Info.plist` display name), following the audit's prescribed rule mechanism and prior `outputs/chroma-*` precedent; no product-source rule, self-test, gate or other validation rule was weakened or changed.
