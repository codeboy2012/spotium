# Chroma 1.3.0 Component Preservation Report — Spotium v4

**Date:** 21 December 2026
**Scope:** Complete Chroma 1.3.0 kit reconstruction attempt, mandatory initial inspection, component inventory, preservation assessment, and blocker report.
**Verdict:** **RECONSTRUCTION BLOCKED — no Spotium v4 IPA was built.**

The supplied `out/spoti.pw-1.2.0-kit.zip` is a compiled **Chroma 1.2.0 kit for Spotify 9.2.4**, not a Chroma 1.3.0 kit for Spotify 9.2.8. No Chroma 1.2.0/1.3.0 source, Chroma 1.3.0 kit, kit patcher/decoder, or redistribution permission is present. Copying or re-branding the compiled Chroma binaries cannot produce a verified complete reconstruction and is not licensed by the available terms. The build was stopped before any modification or packaging; no replacement IPA was fabricated.

All original artifacts were preserved unchanged:

| Artifact | Size (bytes) | SHA-256 (verified after this pass) |
|---|---:|---|
| `out/spoti.pw-1.2.0-kit.zip` | 118,084,424 | `b40cc2d6f1c08e2e8e74e65c714f29960c9fe5630f890c47ba4cb477d28932fe` |
| `out/chroma-1.2.0.ipa` | 168,720,658 | `7648319ad2c2f260bc945c1782e7149d6675e5e86fa02aa076e35151902ff9f3` |
| `out/chroma-1.3.0.ipa` | 174,006,779 | `23b7fa30cbe5bcec8f48e358db4e099f0604d0d04309cf384bb4cb1bbea2ed29` |
| `~/Desktop/PwEevee UI's/chroma-1.3.0-pweevee.ipa` | 169,101,738 | `8c69b6bb57ccbe8acfd1e1ed12c539309500c2bb0d50e9c2c37d84757f4be396` |
| `outputs/Spotium-v4-test.ipa` (preserved, not a v4 continuation) | 155,270,196 | `9a613853649ecd685626bb0ed3ac96bc3f08102559c6a95d4e4f8878fe863c00` |

Reference paths and sizes were also compared with clean Spotify bases: 9.2.4 (`0cbca7e6…f9793`, 165,540,314 bytes) and 9.2.8 (`7d624cbd…fb87b`, 169,137,134 bytes).

## 1. Complete supplied kit inventory

The complete 54-file manifest is in:

- `outputs/chroma-kit-manifest.csv` (all required fields: relative path, file type, size, SHA-256, category, dependencies, executable/compiled/resource/documentation classification, required-for-final-IPA flag, rationale, kit-declared hash comparison, C12/C13 match).
- `outputs/chroma-kit-manifest.json` (same data plus summary, integrity checks, and per-icon declared/actual hash checks).
- Generator: `scripts/chroma-inventory.py`.

### 1.1 Kit identity and structure

`kit.json` identifies format 1, **version 1.2.0**, **Spotify 9.2.4**, `spotifyVersions = ["9.2.4"]`.

| Category | Files | Required in final IPA? | Notes |
|---|---:|---|---|
| Kit manifest (`kit.json`) | 1 | No | Patcher metadata; not embedded. `protection.profile=1`, `protection.textSHA256` unexplained. |
| App Intents metadata (`appintents/`) | 2 | Yes (kit input) | Host quick-action metadata: 8 actions including `SGSingIntent`, `SGSleepTimerIntent`. Not embedded verbatim; merged by a patcher. |
| Main tweak dylib | 1 | Yes | `files/Frameworks/spotifyglass.dylib`, 15,251,296 bytes, SHA-256 `73dfc87e…b1974d9c`. Exact match to Chroma 1.2.0; **not** Chroma 1.3.0. |
| Helper dylib (`SpotifyGlassAppGroups.dylib`) | 1 | Yes | 68,976 bytes, SHA-256 `b6ae7437…3ea2`; loaded by main app and WidgetExtension. |
| Helper dylibs (`SpotifyGlassAutoMix.dylib`, `SpotifyGlassAutoMix26.dylib`) | 2 | Yes | 116,576 / 84,560 bytes; byte-identical in C12, C13, and this kit. Loaded/referenced by name from the main dylib. |
| Live Activity extension executable | 1 | Yes | 492,016 bytes, SHA-256 `bbcf36fa…b54`; **C12 build**, differs from C13's 492,048-byte executable. |
| Live Activity Info.plist template | 1 | Yes | Contains `HOST_BUNDLE_ID`, `HOST_SHORT_VERSION`, `HOST_VERSION` placeholders; requires kit patcher substitution. |
| Live Activity App Intents metadata | 2 | Yes | `version.json` + `extract.actionsdata` (9 actions). Differs from C13's 10-action metadata. |
| Live Activity signature resource | 1 | No | `_CodeSignature/CodeResources` is stale after any re-sign. |
| Icon catalog package | 1 | Yes | `icons/9.2.4.bin`, 7,776,213 bytes; protected high-entropy format-2 payload. |
| Alternate icon blobs | 41 | Yes | `icons/9.2.4/<Name>.bin` for 41 named `SGPrimaryIcon` looks (Arcs, ChromaGlass, ChromaLiquid, DiscoChroma, etc.). |
| **Total** | **54** | **52 yes / 2 no** | 126,811,399 uncompressed bytes; 4 compiled Mach-O dylibs, 1 Mach-O executable, 49 resources/metadata, 0 source/documentation files. |

There are no source files, no patcher/installer script, no decoder key for protection profile 1, and no documentation in the kit.

### 1.2 Integrity and reference comparisons

- `kit.json.integrity` contains 11 entries (helpers, main dylib, Live Activity binary, template, metadata, CodeResources). **All 11 actual SHA-256 values match.**
- `kit.json.icons` contains 42 declared hashes (41 primary blobs + `icons/9.2.4.bin`). **0 of 42 packaged blobs match the declared SHA-256.** The blobs have entropy ≈ 8.0; primary blobs have 16-byte-aligned sizes and per-icon `iv` fields. This is consistent with an encrypted/protected payload whose decoder/codec is not included, but the declared hashes cannot be validated without it.
- Against Chroma 1.2.0, 9 kit members match exactly: 3 helpers, main dylib, Live Activity executable, Live Activity metadata, Live Activity CodeResources, and the two `version.json` files.
- Against Chroma 1.3.0, only **5 kit members** match by SHA-256:
  - `SpotifyGlassAppGroups.dylib`
  - `SpotifyGlassAutoMix.dylib`
  - `SpotifyGlassAutoMix26.dylib`
  - `appintents/version.json` (identical content to C13's `Metadata.appintents/version.json`)
  - `files/PlugIns/SpotifyGlassLiveActivity.appex/Metadata.appintents/version.json` (same 53-byte content)
- The main dylib, Live Activity executable, Live Activity Info.plist, host/Live Activity action data, and all icon blobs do **not** match Chroma 1.3.0. The kit cannot stand in for a Chroma 1.3.0 kit.

## 2. Chroma 1.3.0 reference inventory

Machine-readable full component inventory: `outputs/chroma-1.3.0-component-inventory.json`.

Reference: 1,033 files, 174,006,779 bytes, SHA-256 `23b7fa30…a2ed29`, Spotify 9.2.8 (920802985), bundle `com.spotify.client`.

Diff against clean Spotify 9.2.8:

| Change | Count | Breakdown |
|---|---:|---|
| Added | 225 | 4 dylibs; 15 files in Chroma extensions; 164 `SGAppIcon*.png` app-root icon assets; 42 `SGAppIconPreviews/*.png` previews |
| Changed stock files | 5 | `Spotify` main binary, `Info.plist`, `Assets.car`, `WidgetExtension` binary, `Metadata.appintents/extract.actionsdata` |
| Removed stock files | 48 | 46 Watch-app files + 2 `META-INF` Apple ZIP metadata files (intentional Chroma removal; no other removals) |
| New expected Chroma components | **230** | 225 added + 5 changed stock files |

Chroma extensions in C13 (7 total; 5 stock 9.2.8 extensions plus 2 Chroma extensions):

- `PlugIns/SpotifyGlassLiveActivity.appex` (5 files; Live Activity, `com.spotify.client.liveactivity`, widgetkit extension, minimum iOS 17.0).
- `PlugIns/SpotifyGlassLinks.appex` (10 files; Safari web extension, `com.spotify.client.links`, principal class `SGLinksHandler`, manifest name "Open in Chroma").
- `LocalFilesShareExtension.appex` is a **stock Spotify 9.2.8 extension**, not a Chroma addition (stock 9.2.4 lacks it). It is still required in the 9.2.8-based final IPA.

### 2.1 Key Chroma components and hashes

| Component | Size (bytes) | SHA-256 |
|---|---:|---|
| `Frameworks/spotifyglass.dylib` | 19,059,088 | `597068a7cbf3268eb876d011884947c972cd0c61cc4b425631f10c54e6d63198` |
| `Frameworks/SpotifyGlassAutoMix.dylib` | 116,576 | `b49bcab6652380f7d76fb8dafb595583088c58d2f303101b346218df7384c69a` |
| `Frameworks/SpotifyGlassAutoMix26.dylib` | 84,560 | `46fc3b5917682cdfc216f2a27430f8c25b452dd418abacd5e93027503c1bcb58` |
| `Frameworks/SpotifyGlassAppGroups.dylib` | 68,976 | `b6ae743750aee940a0e919bb6f91b06c8efd40c41500af7a79354f2864623ea2` |
| `PlugIns/SpotifyGlassLinks.appex/SpotifyGlassLinks` | 66,752 | `ed1e2c19866a0ef1891fea2dec5e81327464618ae35f5dfed791cae56d1b8c4d` |
| `PlugIns/SpotifyGlassLinks.appex/Info.plist` | 1,325 | `c610bf92a25e4129c9bc77b02440af5d5b94589f27db37475cbf22f1e1bed376` |
| `PlugIns/SpotifyGlassLinks.appex/manifest.json` | 568 | `65344342708f5761c8769b8705c390022d5cb9dfb11b3afa41d186c5ccbd6a2a` |
| `PlugIns/SpotifyGlassLinks.appex/content.js` | 1,886 | `adc73ad7bb8980d3aadd7979e8ccefe23339081a61d5565afe7ef2a95aea944b` |
| `PlugIns/SpotifyGlassLiveActivity.appex/SpotifyGlassLiveActivity` | 492,048 | `ac993a23130a5fd790a983a9182b03f3b15bf15032e95b01f518353e7be9f8d1` |
| `PlugIns/SpotifyGlassLiveActivity.appex/Info.plist` | 1,265 | `f97d87b7fe46f38140fc273a931349409a64ccea75f98ada23486807fa7ec800` |
| `PlugIns/SpotifyGlassLiveActivity.appex/Metadata.appintents/extract.actionsdata` | 17,237 | `2d9e5a1fd5182431e761466892c2eafaed21fb1bd99a1bbb1db4bdd1606a150b` |
| `Spotify` (modified stock main binary) | 263,437,840 | `61b2f59d17e5199bac807a4bb43bf2997892f6aac55f0c343b9e59170a3c75f4` |
| `Info.plist` (modified stock) | 34,168 | `85b76067eb5b83da1aea3b782160d68b556b1529353d60819b344cc61e0752c2` |
| `Assets.car` (modified stock) | 9,606,488 | `b741887c90c0585157702f06969f69a19131e57090d7f407b44591e948ad7243` |
| `PlugIns/WidgetExtension.appex/WidgetExtension` (modified stock) | 1,714,240 | `817df1f711b3d414f0d7bfd76ef3f2b3beda5332614de41b227006e2b8bf4df8` |
| `Metadata.appintents/extract.actionsdata` (modified stock) | 110,416 | `0bdbd1bc46d88074f1ed5054f7657852370316c451ce5f61dee2a512a14d5347` |

The remaining 206 icon PNGs (164 app-root frames + 42 previews) and all 15 extension files are listed with hashes in the component inventory JSON.

### 2.2 Configuration, binaries, and discovered dependencies

- **Main binary load commands** add `@rpath/SpotifyGlassAppGroups.dylib` and `@rpath/spotifyglass.dylib`. `WidgetExtension` gains a weak `@rpath/SpotifyGlassAppGroups.dylib` load command.
- **Main `Info.plist`** adds 41 phone + 41 iPad `CFBundleAlternateIcons`, changes primary icon to `SGPrimaryIcon`, adds `SGPrimaryIconLook=DiscoChroma`, `UIDesignRequiresCompatibility=false`, `MusicHapticsSupported=true`, `NSSupportsLiveActivities=true`, `NSSupportsLiveActivitiesFrequentUpdates=true`, and adds `_spotify-connect._tcp` / `_googlecast._tcp` to `NSBonjourServices`.
- **Stock binary entitlements** retained in C13 include `application-identifier=8W66MEA7DD.com.spotify.client`, team `2FNC3A47ZF`, app groups `group.com.spotify.client.notification`, `group.com.spotify.client.widget`, `group.com.spotify.client.localfiles`, associated domains, multicast/wifi-info/Siri/aps/keychain groups. Any reconstruction candidate must preserve or explicitly replace these with evidence.
- **App Intents**: host metadata has 27 actions including 9 Chroma `SG*` actions; Live Activity metadata has 10 actions (including `SGSleepTimerControlConfiguration`, `SGRecognizeSongIntent`, `SGSingIntent`, `SGLiveActivityActionIntent`).
- **No standalone resource bundles** were found for Metal shaders, compiled `.metallib`, CoreML/lyrics timing models, fonts, ambient sounds, or venue assets. Those features are compiled into `spotifyglass.dylib` and/or fetched at runtime from `chroma.pw`/model endpoints. They cannot be recovered as files from the IPA; only their binary code and strings exist.
- **Chroma-only features discovered from the C13 dylib** (beyond the requested list) include: Chroma Plus gates (`plusLocked`, 34 audited gated features), account/cloud backup/device slots, `SGHub*` maker/search/Shared by You, `SGRShaderStore`/`SGRBarShaderStore`/`SGRLyricsShaderStore`, logo effects, custom app language page, `SGLocalTags`/Find and Suggest Tags, `SGCoverGame` and six playlist games, `SGRecognizeSongIntent`, `SGLiveActivityActionIntent`, `SGPlayQueuedTrackIntent`, `SGSleepTimerControlConfiguration`, `SGShortcutRefusal`/`SGShortcutsBridge`, 41-icon `SGPrimaryIconLook` system, and chroma.pw translation/logo/shader APIs.
- **PwEevee/Chroma variant** (`~/Desktop/PwEevee UI's/chroma-1.3.0-pweevee.ipa`): only `Frameworks/spotifyglass.dylib` differs (18,967,008 bytes, SHA-256 `728020664c80b505774388f35d6ec764165dccae215e96a5f30aeb83f727c0f5`). It has no PwEevee/Spotium classes or strings per the prior binary audit and is not an integrated successor.

## 3. Preservation status

No candidate IPA exists, so component preservation is **not** claimed for any file or feature. Status is tracked in `outputs/reconstruction-status.json` and enforced by `scripts/verify-reconstruction.py`:

| Status class | Count in current pass | Notes |
|---|---:|---|
| Preserved unchanged | 0 | No candidate IPA exists. |
| Replaced with verified equivalent | 0 | No candidate IPA exists. |
| Intentionally removed with documented justification | 0 | No candidate IPA exists. |
| Missing or unverified Chroma components | 230 | All 225 added + 5 changed stock components await a real reconstruction. |
| Chroma-removed stock files kept absent | 0 in candidate | 48 removals exist only in the reference; the gate checks a future candidate keeps them absent. |
| Chroma features unverified | 23 feature groups | `features[]` in status JSON; includes every requested feature group and the compiled-only deltas. |
| PwEevee additions unverified | 14 feature groups | `pweevee_additions[]` in status JSON; all expected additions remain unintegrated against 9.2.8. |

## 4. Exact missing inputs required to unblock

The kit does not contain what is needed to reconstruct the complete Chroma 1.3.0 foundation. The following are missing; none was fabricated or replaced with a downgraded 9.2.4 build:

1. **Chroma 1.3.0 kit for Spotify 9.2.8** (preferred) or an owner-authorized handoff, including:
   - `kit.json` for version 1.3.0 / Spotify 9.2.8 with the 9.2.8 target checks and load/template rules;
   - a valid 1.3.0 main payload or source build (the supplied kit has 1.2.0's 15,251,296-byte dylib, not C13's 19,059,088-byte dylib);
   - the 1.3.0 Live Activity executable/template/action metadata (C13 492,048 bytes vs kit 492,016; C13 10-action metadata vs kit 9-action metadata);
   - the `SpotifyGlassLinks.appex` payload (absent from kit 1.2.0 entirely);
   - the 1.3.0 alternate icon catalog (41 blobs) in a decodable form, plus the **protection profile 1 decoder/patcher** needed to verify the 42 icon blobs whose hashes currently do not match;
   - the kit patcher and host-app mutation inputs needed to generate C13's main binary, `Info.plist`, `Assets.car`, `WidgetExtension`, and host App Intent metadata changes.
2. **Chroma 1.3.0 source tree and build inputs** (or permission for the compiled path):
   - Source for the 1.3.0 delta above the 0.22.0 base: 1,070 classes / 1,056 `SG`/`SPT` classes, all compiled-only features, AutoMix behavior/helpers, Sing/Stage/stem pipeline, word timing/rhyme/Shazam, ambient/recaps/games, shader/renderer code, Chroma Live (`SGWebPlayer*`), cloud/account/Plus logic, links extension, Live Activity Swift/ObjC sources, and build scripts/dependencies.
   - The 0.22.0 public repo source and `version.txt` are not a substitute.
3. **Runtime/service/model dependencies and authorization**:
   - chroma.pw endpoint contracts, account/Plus entitlement service, shader compile service, ambient sound downloads, translation/logo/cover sharing services, timing/stem/voice models (no model files or licences in the IPA/kit).
   - Written permission/licence to modify, re-brand, and redistribute Chroma 1.3.0 code, binaries, icons, strings, and assets (see `outputs/licensing-redistribution-review.md`).
4. **PwEevee 9.2.8 compatibility and merge decisions**:
   - Every current Spotium/PwEevee addition targets 9.2.4 and overlaps Chroma classes/extensions/features (details in `outputs/chroma-pweevee-compatibility-matrix.md`). A verified 9.2.8-compatible build/merge is required; the existing `spotifyglass.dylib` must never be injected over Chroma with `cyan --overwrite`.
5. **Signing/device environment** (for runtime verification only; not the build blocker):
   - a valid signing certificate/provisioning profile and device install path. No runtime, UI, audio, network, extension, or entitlement behavior is claimed from static evidence.

## 5. Gate and deliverables

- Automated completeness harness: `scripts/verify-reconstruction.py` + `harness/reconstruction/test.sh`.
- Current gate result: `readiness` **BLOCKED** (exit 5): `missing-chroma-1.3.0-kit`, `supplied-kit-wrong-version`, `manifest-kit-not-1.3.0`, `kit-icon-payload-integrity-unverifiable`, `missing-chroma-1.3.0-source`, `unverified-chroma-features`, `unverified-pweevee-additions`, `compiled-only-kit-and-ipas`, `pwEevee-9.2.8-incompatibility`, `licensing-not-established`, `device-signing-unavailable`.
- Candidate gate: verified by 44 fixture checks (`sh harness/reconstruction/test.sh`), including positive preserved/replaced/justified-removal/absent-stock cases and failures for missing components, helpers, resources, extensions, registration, stock extension identifiers, configuration, entitlements, load commands, feature markers, omitted canonical feature/addition IDs (including emptied status lists), protected feature removal, token justification, PwEevee omissions, incomplete replacement records, protected component removals, restored Watch files, unreviewed extra Framework dylibs, and missing App Intents actions. The canonical 23-feature and 14-addition acceptance lists are embedded in the gate, not derived only from the mutable status JSON.
- **No reconstructed IPA exists.** `outputs/Spotium-v4-test.ipa` remains untouched and is not a valid Chroma 1.3.0 successor.
