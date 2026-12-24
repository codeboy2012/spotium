# Chroma Foundation Audit — Spotium v4

**Audit date:** 21 December 2026
**Scope:** Read-only foundation audit of the Chroma / spoti.pw / PwEevee / Spotium artifacts, followed by
a fail-closed foundation gate in the build pipeline and this report.
**Preservation:** `outputs/Spotium-v4-test.ipa` was not modified, overwritten, or deleted. It remains
155,270,196 bytes, SHA-256 `9a613853649ecd685626bb0ed3ac96bc3f08102559c6a95d4e4f8878fe863c00`.
All existing build reports and logs under `outputs/` are preserved. No commit, push, merge, reset,
clean, release, or personal signing was done. No new IPA was built.

## Verdict

**Spotium v4 cannot be built from Chroma on the evidence available in this workspace.**

- The open repository contains Chroma's **0.22.0-era base source** (`spoti.pw`, 278 files under
  `tweak/Sources`), not Chroma 1.2.0 or 1.3.0. The current Spotium worktree descends from that base.
- Chroma **1.2.0 and 1.3.0 are compiled-only**. No Chroma 1.2.0 or 1.3.0 source tree or 1.3.0 kit is
  present in the workspace, its refs/tags, or the reference folders. Chroma 1.2.0 has a compiled kit;
  Chroma 1.3.0 has only compiled IPAs. `AGENTS.md` confirms releases are made in a private repo that
  publishes `.deb` and kit assets.
- The previous Spotium v4 test IPA was built from clean Spotify 9.2.4 plus the current Spotium tweak.
  It contains 142 named Objective-C classes against 1,070 in Chroma 1.3.0 and 906 in Chroma 1.2.0
  (top-level `__objc_classlist` entries; see the counting note in Section 3). It is not a
  continuation of Chroma 1.2.0/1.3.0 and lacks their feature set and visual evolution.
- Chroma 1.3.0 targets **Spotify 9.2.8**, not 9.2.4. Its compiled `spotifyglass.dylib` has the same
  install name/class namespace as Spotium's `spotifyglass.dylib` and is not open source. Overlaying the
  current Spotify 9.2.4 Spotium tweak would overwrite or collide with it, and reusing the compiled
  Chroma binary is not a safe/licensed integration without permission.
- `scripts/pipeline.sh` now defaults to `--foundation v4` and refuses both a clean Spotify base and an
  unmergeable compiled Chroma IPA before any compilation or packaging.

---

## 1. Chroma foundation identified

### IPA and kit artifacts

| Artifact | Path | Spotify | Size (bytes) | SHA-256 | Contents / role |
|---|---|---|---:|---|---|
| **Chroma 1.3.0** | `out/chroma-1.3.0.ipa` | 9.2.8 (920802985) | 174,006,779 | `23b7fa30cbe5bcec8f48e358db4e099f0604d0d04309cf384bb4cb1bbea2ed29` | Reference IPA. 1,033 files. `spotifyglass.dylib` 19,059,088 bytes `597068a7…e6d63198`; `SpotifyGlassAutoMix.dylib`, `SpotifyGlassAutoMix26.dylib`, `SpotifyGlassAppGroups.dylib`; 41 alternate icons; 7 appex; `SGPrimaryIcon` / `SGPrimaryIconLook=DiscoChroma`. |
| Chroma 1.3.0 (Desktop copy) | `~/Desktop/PwEevee UI's/chroma-1.3.0.ipa` | 9.2.8 | 174,006,779 | `84ddd8664da1c2a9455c19be20e3da9db9a6366f8ec746633ec97a3c462c83dc` | Every file member has the same hash as `out/chroma-1.3.0.ipa`; only the outer ZIP container differs. `chroma-1.3.0-no-duo.ipa` has the same SHA as this file; `chroma-1.3.0-only-duo.ipa` (`e2590cd8…`) has identical members. |
| Chroma 1.3.0 "pweevee" variant | `~/Desktop/PwEevee UI's/chroma-1.3.0-pweevee.ipa` | 9.2.8 | 169,101,738 | `8c69b6bb57ccbe8acfd1e1ed12c539309500c2bb0d50e9c2c37d84757f4be396` | Same 1,033 file members except `spotifyglass.dylib` (18,967,008 bytes, `72802066…27c0f5`). Same 1,070 named Objective-C classes (1,056 `SG`/`SPT`-prefixed) and resources; no PwEevee/Spotium classes or strings; it is not evidence of an integrated PwEevee build. |
| **Chroma 1.2.0** | `out/chroma-1.2.0.ipa` | 9.2.4 (920402656) | 168,720,658 | `7648319ad2c2f260bc945c1782e7149d6675e5e86fa02aa076e35151902ff9f3` | 1,017 files. `spotifyglass.dylib` 15,251,296 bytes `73dfc87e…b1974d9c`; AutoMix/AutoMix26/AppGroups dylibs; 41 alternate icons; 5 appex (no Links extension). |
| **Chroma 1.2.0 kit** | `out/spoti.pw-1.2.0-kit.zip` | 9.2.4 | 118,084,424 | `b40cc2d6f1c08e2e8e74e65c714f29960c9fe5630f890c47ba4cb477d28932fe` | `kit.json`: format 1, version 1.2.0, Spotify 9.2.4; contains compiled `spotifyglass.dylib` matching Chroma 1.2.0, helper dylibs, Live Activity appex, icons. Desktop copy has the same SHA. |
| Clean Spotify 9.2.4 | `~/Downloads/SpotifyIPAs/com.spotify.client_v9.2.4_und3fined.ipa` | 9.2.4 (920402656) | 165,540,314 | `0cbca7e6761c71cb98ce87fd0d0f427d043a2c462842f7c581358ed587cf9793` | Previous build base. No Chroma/Spotium dylibs, icons, or extensions. |
| Clean Spotify 9.2.8 | `~/Downloads/SpotifyIPAs/com.spotify.client_v9.2.8_und3fined.ipa` | 9.2.8 (920802985) | 169,137,134 | `7d624cbd31176e53d5cea3253f56d41c04aaa5279d35d5fafdb59124533fb87b` | Clean base matching Chroma 1.3.0's target version; used to separate Spotify originals from Chroma additions. |
| Current Spotium IPA | `outputs/Spotium-v4-test.ipa` | 9.2.4 | 155,270,196 | `9a613853649ecd685626bb0ed3ac96bc3f08102559c6a95d4e4f8878fe863c00` | Previous build. `spotifyglass.dylib` 8,554,192 bytes `9bebbd46…230ae0a2`; rebuilt `SpotifyGlassAppGroups.dylib` 86,704 bytes; 73 alternate icons; 6 appex; no AutoMix dylibs. |
| PwEevee 3.6.2 (reference) | `~/Downloads/PwEevee-3.6.2.ipa` | 9.2.4 | 223,886,012 | `f6ded79bb52ebeb66274c34d5d71ddda20589033e4ba252fd97cfa5918cba0d0` | PwEevee reference (EeveeSpotify + PwEeveeTurkish + SpotifyAudioProbe + AppGroups + spotifyglass 3,891,504 bytes; 49 alt icons; `PwEeveeOpenSpotify.appex`). Not Chroma. |

`~/Downloads/Taurus v0.60.6.ipa` and `~/Desktop/PwEevee UI's/9tmvx3.ipa` are identical
(`6928cdfd…`); they are unrelated to Chroma. `~/Documents/PwEevee-main`, `~/Documents/taurus-main`,
and `~/Documents/EeveeSpotifyReincarnated-Master` contain no Chroma 1.2/1.3 source or kit.

### Source history and version mapping

- Workspace `main` / `upstream/main` HEAD is `031be5d` ("Merge pull request #248 from
  skopevoj/docs/readme-1.2", 2026-12-03). `version.txt` is **0.22.0**. Its `tweak/Sources` has 278
  files. `git diff 425d68b..031be5d -- tweak scripts extension Makefile plist ipa` is empty: the code
  is the 0.22.0-era spoti.pw source, while the README/docs were updated to call it Chroma 1.2.
- The git tag `v1.2.0` (and `v1.0.0-beta.1`, `v1.0.0-beta.2`, `v0.51.0`, `v0.51.0-beta.1`, `v0.50.0`)
  resolves to `425d68b` (`version.txt` 0.22.0). **The `v1.2.0` tag is not a Chroma 1.2.0 source tag.**
- `pweevee/main` (`2c8494c`, "Update README to reflect project name change to Spotium") is a fork of
  `v0.22.0` (`f0fd8ef`) with 281 commits and 530 `tweak/Sources` files (PwEevee 3.6.2 lineage). It has
  PwEevee features, not Chroma 1.3 features.
- Current dirty worktree: 335 `tweak/Sources` files, 142 named Objective-C classes in the built dylib
  (all `SG`/`SPT`-prefixed).
  Working-tree additions include Web Player, Local Files, head gestures, AdBlock/privacy, lyrics
  translation, audio presets/AutoEq/balance, sleep timer, landscape player, Shortcuts, Safari links,
  icon picker, and Spotium banner/branding. `version.txt` is still 3.6.2. (The older
  `SPOTIUM-IMPLEMENTATION-RECORD.md` entries saying Web Player/Local Files were not ported are stale
  relative to the current worktree and built IPA.)
- Chroma 1.2.0 and 1.3.0 release behavior is consistent with `AGENTS.md`: releases are made in a
  private repo, which publishes the `.deb` and the kit that `build-ipa.yml` patches IPAs with.
  `git show 879d69d` is the upstream "build from patcher" workflow change. The public repo's last
  source-tree code state is 0.22.0, while compiled Chroma 1.2/1.3 ship separately.

### Separating Spotify originals from Chroma additions

Diffing zip members against the matching clean Spotify base:

- **Chroma 1.3.0 vs clean 9.2.8:** 225 added, 48 removed, 5 changed files.
  - Added: `Frameworks/spotifyglass.dylib`; `SpotifyGlassAppGroups.dylib`; `SpotifyGlassAutoMix.dylib`;
    `SpotifyGlassAutoMix26.dylib`; 10-file `SpotifyGlassLinks.appex`; 5-file
    `SpotifyGlassLiveActivity.appex`; 164 top-level `SGAppIcon*` icon files and 42 other app-root files
    (including Chroma-named `ChromaGlass*.png`, `ChromaLiquid.png`, etc.).
  - Removed: Watch app (46 files) and 2 `META-INF` Apple zip-metadata files.
  - Changed: `Spotify` (main binary; injected load commands and signature), `Info.plist`, `Assets.car`,
    `PlugIns/WidgetExtension.appex/WidgetExtension`, and app-intents metadata.
- **Spotium vs clean 9.2.4:** 386 added, 46 removed, 10 changed files.
  - Added: `Frameworks/spotifyglass.dylib`, rebuilt `SpotifyGlassAppGroups.dylib`, 10-file
    `SpotifyGlassLinks.appex`, 5-file `SpotifyGlassLiveActivity.appex`, 293 `SGAppIcon*`/preview files,
    73 app-root files.
  - Removed: Watch app and 2 `META-INF` files.
  - Changed: `Spotify`, `Info.plist`, 4 stock extension binaries, 3 framework binaries, and
    app-intents metadata (10 files total; `Assets.car` is unchanged from clean 9.2.4).
  - No Chroma `SpotifyGlassAutoMix*.dylib` files are present.

## 2. Previous build's architectural mistake

The previous build used:

1. `~/Downloads/SpotifyIPAs/com.spotify.client_v9.2.4_und3fined.ipa` as the base (clean Spotify
   9.2.4, no Chroma content).
2. The current worktree's tweak built with Theos, plus its own extensions and rebuilt App Groups shim.
3. `cyan -i "$IN" -o "$OUT" -f ... -w -s --overwrite` to inject those files.

`scripts/pipeline.sh` accepted any decrypted IPA and had no check for a Chroma foundation. It treated
"current Spotium source on clean Spotify 9.2.4" as equivalent to "Spotium v4 continues from Chroma".
Even though the open 0.22-era source is Chroma-derived (so the redesign layer is not wholly
independent), the result is not a continuation of Chroma 1.2.0 or 1.3.0:

| Measure | Chroma 1.3.0 IPA | Chroma 1.2.0 IPA | Previous Spotium IPA |
|---|---:|---:|---:|
| Spotify target | 9.2.8 | 9.2.4 | 9.2.4 |
| `spotifyglass.dylib` size | 19,059,088 | 15,251,296 | 8,554,192 |
| Named Objective-C classes | 1,070 (1,056 `SG`/`SPT`) | 906 (889 `SG`/`SPT`) | 142 (all `SG`/`SPT`) |
| Classes shared with C13 | — | 880 total / 866 `SG`/`SPT` | 102 |
| Classes only in this build vs C13 | — | — | 40 Spotium-only (C13 has 968 absent from Spotium; 954 `SG`/`SPT`) |
| Key-like strings in dylib (heuristic) | 3,966 | — | 202 |
| AutoMix helper dylibs | present | present | absent |
| Alternate app icons | 41 | 41 | 73 (0 Chroma-named) |
| Extensions | 7 | 5 | 6 |
| Chroma Plus / `plusLocked` strings | present | present | 0 |

Also, the later branding pass intentionally removed Chroma-branded icons and copy (five Chroma icon
files skipped; Chroma promo strings removed) while the current documentation still displays inherited
Chroma media/feature claims (e.g., shaders) that the current source does not implement.

Additional pipeline risk: because `cyan` injects with `--overwrite`, passing a Chroma IPA to the old
pipeline would overwrite Chroma's compiled `spotifyglass.dylib` with Spotium's 9.2.4 build rather than
merge with it.

## 3. Chroma-to-Spotium comparison

### Binary, resource, and configuration comparison

Class counts use top-level `__objc_classlist` entries from `otool -ov` (not raw `name` lines, which
include nested protocol names); the totals match `CHROMA-PLUS-FEATURE-AUDIT.md` (906 and 1,070).
`SG`/`SPT`-prefixed counts are 889 (C12), 1,056 (C13), and 142 (Spotium); Spotium shares 102 classes
with C13 (954 C13 `SG`/`SPT` classes absent) and has 40 `SG`/`SPT` classes not in C13.

| Area | Chroma 1.3.0 | Chroma 1.2.0 | Spotium v4 test |
|---|---|---|---|
| Base Spotify | 9.2.8 / 920802985 | 9.2.4 / 920402656 | 9.2.4 / 920402656 |
| Main load commands | `@rpath/spotifyglass.dylib`, `@rpath/SpotifyGlassAppGroups.dylib` (weak) | same | same names, rebuilt binaries |
| Injected dylibs | 19,059,088-byte main dylib; AutoMix 116,576; AutoMix26 84,560; AppGroups 68,976 | 15,251,296-byte main dylib; same three helper hashes as C13 | 8,554,192-byte main dylib; rebuilt AppGroups 86,704; no AutoMix |
| Named Objective-C classes | 1,070 (1,056 `SG`/`SPT`) | 906 (889 `SG`/`SPT`) | 142 (all `SG`/`SPT`) |
| Chroma 1.3 classes absent | — | — | 968 (954 `SG`/`SPT`) |
| Strings / features present only in C13 | Chroma Plus copy, `plusLocked`, Hub/Looks/Workshop, Shazam, Rhyme, Visualizer, Ambient, Recaps, Sing/Stage, games, shader stores | Plus gates too | 0 Chroma Plus/Hub/Workshop/Shazam/Rhyme/Visualizer; AutoMix only as two stock Spotify flag names |
| Extensions | 7: Intents, LocalFilesShare, NotificationContent, NotificationService, **SpotifyGlassLinks**, **SpotifyGlassLiveActivity**, Widget | 5: stock 3 + LiveActivity + Widget | 6: stock 3 + SpotifyGlassLinks + SpotifyGlassLiveActivity + Widget (no stock LocalFilesShare because base 9.2.4 lacks it) |
| Links extension | Compiled `SpotifyGlassLinks.appex` (66,752-byte binary), display **"Open in Chroma"**, id `com.spotify.client.links` | absent | Source-built `SpotifyGlassLinks.appex` (68,240-byte binary), display **"Open in Spotify"**, same id `com.spotify.client.links` |
| Live Activity id | `com.spotify.client.liveactivity` | same | same |
| Alternate icons | 41; `SGPrimaryIcon`, `SGPrimaryIconLook=DiscoChroma`; includes 6 Chroma-named families (`ChromaGlass`, `ChromaGlassLight`, `ChromaLiquid`, `DiscoChroma`, `DiscoChromaPrism`, `SpotifyChroma`) | 41; same scheme | 73 (`icons/` via `scripts/app-icons.py`), primary `cyan_215570aa`, no `SGPrimaryIconLook`, 0 Chroma-named entries |
| Brand strings in dylib | Chroma strings present, including `chroma.pw`, "Chroma Plus", "Support Chroma" | Chroma strings present | 0 Chroma Plus/Hub/Support/chroma.pw; Spotium banner/Mod Info present |
| Main binary entitlements | Original Spotify entitlement blob: `application-identifier` `8W66MEA7DD.com.spotify.client`, team `2FNC3A47ZF`, app groups `group.com.spotify.client.notification`, `group.com.spotify.client.widget`, `group.com.spotify.client.localfiles`; Apple signing identity retained | Same two groups (no localfiles) | Copy of 9.2.4 blob: same app id/team keys and two groups (no localfiles); ad-hoc final signature (`codesign` TeamIdentifier=not set); rebuilt App Groups shim provides the re-signed group behavior |
| Base localization | 93 `.lproj`, 494 `.strings` files from Spotify base | same | same 93/494 from base; Chroma's added compiled UI strings are absent |
| Watch app | removed | removed | removed |

`SpotifyGlassAutoMix.dylib` / `SpotifyGlassAutoMix26.dylib` are byte-identical across C12, C13, and
the 1.2.0 kit (hashes in Section 1 and `scripts/verify-foundation.py`); no AutoMix helper exists in
Spotium.

### Feature-by-feature matrix

Statuses below are based on source and compiled-IPA evidence. "Implemented" and "Preserved" do **not**
mean device/runtime verified: no device install, signing, or visual review was done in this audit.

| Feature | Chroma implementation | Spotium implementation | Status |
|---|---|---|---|
| Redesigned Liquid Glass UI / design system | C13: 1,070 named classes overall; `SGR*` kit, looks, themes, palette, many redesigned pages; base source under `Redesigned/Kit` and `Redesigned/*` at HEAD | `tweak/Sources/Redesigned/*` present (same 0.22-era base); 142 named classes overall, 102 shared with C13; no `SGLook*`/`SGRLook*`/`SGRTheme*` classes | **Partial** — older base redesign only; Chroma 1.2/1.3 design evolution missing |
| Native-look tweaks (declutter, AMOLED, accent, edge, etc.) | Source-base `Native/*` + shared classes in C13 | `tweak/Sources/Native/*` with same shared class names | **Preserved** (common source lineage, static) |
| Lyrics: word-by-word, sources, translation, meanings, lock-screen lyrics | C13: shared `SGRKaraokeView`, `SGKaraokeLine/Word`; adds `SGAlign*`, word-timing model, rhyme highlighting, `SGLockStyle*` lock styles | `Redesigned/Lyrics/SGRKaraokeView.m`, `Shared/Lyrics`, `Shared/LyricsSources` (LrcLib, SGTTML, LocalLyrics), `Shared/LyricsMeanings`, `Shared/LyricsTranslation`, `Shared/LockScreenLyrics`; no `SGAlign*`, no `SGLockStyle*` | **Partial** — base lyrics features present; 1.3 timing model, rhyme, lock styles/Workshop missing |
| Imported lyrics / Sync and Share | C13 Plus-gated imported lyrics row and automatic lyric timing (`SGAlign*`, `SGAWord`, `SGATables`, endpoints) | `Shared/LocalFiles/LocalFiles.m`, `Shared/LyricsSources/LocalLyrics*`, `SGImportedLRCController`, `SGLRCSheet`; manual timing/delay only; no alignment model | **Partial** — imported LRC exists independently; automatic timing/Sync and Share missing |
| Animated covers, Canvas, lock-screen artwork | C13: shared `SGCanvas` and lock artwork plus `SGRCover*` cover editor/custom clip/share classes | `Shared/LockScreenArtwork` (`SGCanvas`, `SGAppleArtwork`), lock screen lyrics from base; no `SGRCover*` classes | **Partial** — Canvas/Apple artwork preserved; cover editor/custom clips/share missing |
| Player/tab-bar shaders and Visualizer | C13: Metal shader code, `SGRPlayerShaderElements`, `SGRBarShader*` shader classes/stores/Workshop, Visualizer strings | 0 `shader`/`Visualizer` source files; no shader/Visualizer classes in built dylib; README/docs still show inherited shader media | **Missing** |
| Tab bar / mini player redesign | Shared base `Redesigned/Navbar`, `SGRSystemTabBar`, etc.; C13 adds shared bar shaders/Workshop | `Redesigned/Navbar/*`, `SGRSystemTabBar`, `SGRTabBarHost`, `SGRTabItemView` from base | **Partial** — base tab bar present; shaders and 1.3 additions missing |
| Home / Album / Artist / Playlist / Search redesign | Shared base pages; C13 adds Apple/artist/album/photo and 1.3 classes (hundreds of C13-only classes) | Base redesign files present (`Redesigned/{Home,Album,Artist,Playlist,Search,Library}`); no C13-only classes | **Partial** |
| Audio effects engine, presets, AutoEq, balance | C13 Plus-gated `SGDSP*` engine, preset store (`SGDSPPresetStore`, `SGDSPPresetTile`, `SGDSPPresetsCell`, `SGDSPMyPreset`), script/screen pages, AutoEq headphone list | Independent/retained `Shared/AudioEffects` engine + added `AudioEffectsPresets.*`, `AutoEq.m`, `SGDSPBalance.m` (owner-authorized PwEevee files); no Plus gate | **Partial** — core engine and added presets/AutoEq/balance exist; Chroma preset store/scripts/files pages and Plus gate absent |
| Settings framework and Mod Settings | C13 includes account/Plus pages, Hub, Looks, and stores | `Settings/SGPage*`, `App/ModSettings.x`: Mod Info, Audio effects, Web Player, Local Files, Navbar, Player, Live Activity, Home & Library, Premium/ads/privacy, Labs, All flags | **Partial** — base framework and Spotium pages present; Chroma-specific pages absent |
| Live Activity / lock screen / Shortcuts | Base LiveActivity; C13 Plus-gated Siri/Shortcuts actions (Sing, recognition, etc.) | `Shared/LiveActivity/*`, `AppShortcuts.swift`, `Shortcuts.m`, `Shared/Player/SleepTimer.m`; Live Activity and Links extensions built | **Partial** — Spotium's Shortcuts/live controls exist; Chroma's full Plus action set absent |
| App icons / Chroma visual identity | 41 icons including six Chroma-named families; Chroma logo/glass artwork; `SGPrimaryIconLook=DiscoChroma` | 73 icons via `scripts/app-icons.py`; Chroma-branded files excluded; Spotium primary icon; Spotium banner in `App/Banner/*` | **Replaced** — intentional Spotium branding, but Chroma visual icon identity not retained |
| Safari / Spotify links | Compiled `SpotifyGlassLinks.appex` (66,752 B; "Open in Chroma") | Independent source-built `SpotifyGlassLinks.appex` (68,240 B; "Open in Spotify"), `scripts/build-safari-extension.sh`, `extension/OpenSpotify/*`, `SGLinksHandler.m` | **Replaced** — same extension ID, different implementation |
| Local Files | C13: stock `LocalFilesShareExtension.appex`, compiled `SGRLocal*` editor classes, Plus-gated Find Tags / Suggest Tags | Independent `Shared/LocalFiles` scan/library/edit/import with `SGLocal*` classes and `LocalLyrics`; no share extension in 9.2.4 output; no tags | **Partial** — different implementation, no share extension or Plus tag features |
| Web Player | C13: compiled Chroma Live Plus feature (`SGWebPlayer*`: CodeSheet/CodeView/Crypto/LinkCard/Preview/Watch; `chroma.pw` server endpoints; 103 chroma.pw strings) | `Shared/WebPlayer` independent LAN page on port 8787 (`SGWebPlayerHTTPServer`, `...Model`, `...Runtime`, `...Tunnel`, `...QRController`); explicitly not audio streaming/Web Jam | **Replaced** — LAN second-screen page, not Chroma Live |
| Gestures / AirPods / head gestures | Base `Shared/Gestures`; C13 Plus-gated gestures and head tracking (`plusLocked`) | Base `Shared/Gestures` + new `Shared/HeadGestures` (`SGHeadDetector`, `SGHeadGestureObserver`, `SGHeadTeach*`); free | **Partial** — gesture/head features exist; Chroma Plus gate behavior not copied |
| Landscape player ("Turn sideways") | C13 Plus-gated `SGRLandscapeLyricsController` | `Redesigned/Player/PlayerLandscape.m`, `SGRLandscapeLyricsController` class in built dylib; no Plus gate | **Partial** — exists in Spotium source/IPA; runtime unverified |
| Rhyme highlighting | C13: `SGRKaraokeWord` rhyme support and Rhyme strings, Plus English-only | None (0 Rhyme strings/classes) | **Missing** |
| Shazam song recognition | C13: Shazam strings, recognition UI, Shortcuts intent | None | **Missing** |
| Ambient sounds | C13: `SGAmbient*` classes, library fetch checks `plusLocked` | None | **Missing** |
| Recaps / Stats | C13: `SGRecap*` classes and Recap strings; weekly/monthly Plus-gated | 0 Recap source/classes | **Missing** |
| Playlist games (1.3) | C13: `SGCoverGame`, `SGGame*` classes | None | **Missing** |
| Chroma Hub / Workshop / shared content | C13: `SGHub*` classes, shared shader/logo/cover stores, maker/search UI, `/api/app/...` endpoints; Plus-gated | 0 Hub/Workshop strings/classes; `Shared/LyricsSources`/shader share absent | **Missing** |
| Looks / light theme / logo effects / lock styles / fonts | C13: `SGLook*`, `SGRLook*`, `SGRTheme*`, `SGRLogo*`, `SGLockStyle*`, `SGRFont*`; Plus-gated | 0 equivalents; the only `SGLookCard` match is an onboarding tour card in `App/Onboarding/Tour.m`, not Chroma Looks | **Missing** |
| Sing / Stage / Stem mixer | C13: `SGSingController`, `SGSingModelStore`, `SGSingSession`, `SGRStage*`, `SGRSing*`, `SGStemSeparator`; Plus-gated | None (no Sing implementation; earlier Sound/Sing work was held) | **Missing** |
| AutoMix | C12/C13: `SGAMX*` classes, AutoMix strings, helper dylibs `SpotifyGlassAutoMix.dylib` + `SpotifyGlassAutoMix26.dylib`; Spotify Premium gate | 0 SGAMX classes, no helper dylibs; only two stock Spotify flag-name strings contain "automix" | **Missing** |
| Chroma Plus account, cloud backup, server gates | C12/C13: `plusLocked`, "Chroma Plus", "Needs Plus", "The Hub comes with Plus", 34 Plus-gated features per the prior audit, sign-in/account/backup pages | 0 `plusLocked`/Chroma Plus/Support Chroma strings; local backup/export/reset in `App/About/Backup.m`; no sign-in, no entitlement bypass | **Missing by design** — not copied; server entitlements untouched |

#### Spotium additions (N/A in Chroma)

| Feature | Chroma implementation | Spotium implementation | Status |
|---|---|---|---|
| Spotium branding, banner, Mod Info, app icon picker | N/A | `assets/branding/*`, `App/Banner/*`, `App/About/AppIcon.m`, `AboutSettings.m`, `scripts/app-icons.py`; 73 icons in IPA; branding audit passed previously | **Implemented** (static; not visually viewed) |
| LAN Web Player | N/A (Chroma has different Chroma Live) | `Shared/WebPlayer/*`; `SGWebPlayerHTTPServer/Model/Runtime/Tunnel/QRController` classes in IPA; simulator/Web tests recorded earlier, no device/network test | **Implemented** (static; runtime unverified) |
| Local Files scan/edit/import and imported LRC | N/A | `Shared/LocalFiles/*`, `Shared/LyricsSources/LocalLyrics*`; `SGLocal*`, `SGImportedLRCController`, `SGLRCSheet` in IPA | **Implemented** (static; runtime unverified) |
| Head gestures / AirPods gestures | N/A (Chroma has Plus-gated gestures/head tracking with a different compiled implementation) | `Shared/HeadGestures/*`; `SGHeadDetector`, `SGHeadGestureObserver`, `SGHeadTeach*` in IPA; unit harness exists | **Implemented** (static; device unverified) |
| Premium, ads & privacy / AdBlock | N/A (Chroma gates audio effects behind Plus; no AdBlock found in audit) | `Shared/AdBlock/*` + `Shared/Privacy/*`; flag forcing, URL/popup/feed filtering, no Premium spoofing | **Implemented** (static; runtime unverified) |
| Audio presets, AutoEq, balance | Chroma has Plus-gated versions in compiled binary | `Shared/AudioEffects/{AudioEffectsPresets,AutoEq,SGDSPBalance}.*` (owner-authorized PwEevee files), free | **Implemented** (static; device unverified) |
| Cloud lyrics translation / saved translations | Chroma translation internals compiled-only | `Shared/LyricsTranslation/*` (`CloudTranslation`, `SavedTranslations`); no API-key/source claims verified | **Implemented** (static; unverified) |
| Sleep timer / Live Activity shortcuts / landscape player | Chroma has Plus-gated landscape and its own Live Activity/Shortcuts | `Shared/Player/SleepTimer.m`, `SpotifySleepTimer.m`, `Shared/LiveActivity/{AppShortcuts.swift,Shortcuts.m}`, `Redesigned/Player/PlayerLandscape.m`; classes/extension in IPA | **Implemented** (static; device unverified) |
| Safari extension ("Open in Spotify") | Chroma compiled "Open in Chroma" appex | `extension/OpenSpotify/*`, `scripts/build-safari-extension.sh`, `SGLinksHandler.m`; appex in IPA | **Implemented** (static; enablement unverified) |
| PwEevee integration | N/A | Current tree includes owner-authorized audio/AutoEq/balance, shortcuts, translation, head-gesture and other source additions; it does not merge PwEevee's EeveeSpotify/StatsFM/downloads stack (PwEevee dylib has 256 named classes, 241 `SG`/`SPT`-prefixed, plus EeveeSpotify; Spotium has 142) | **Partial** |

## 4. Source-level versus binary-only findings

**A. Represented in source (source-level):**

- The open `spoti.pw` / Chroma 0.22-era base: `tweak/Sources` at HEAD `031be5d` (278 files), including
  the `Redesigned/` Liquid Glass layer, native tweaks, base lyrics, tab bar, lock screen, Live Activity,
  audio engine core, flags, and settings framework. This is the legitimate source lineage of the
  current Spotium tweak.
- Spotium's working-tree additions (Web Player, Local Files, head gestures, AdBlock/privacy, cloud
  translation, imported LRC, audio presets/AutoEq/balance, sleep timer, Shortcuts, landscape player,
  Safari links, icon picker, Spotium banner/branding). These are source-buildable but target Spotify
  9.2.4 and were not runtime-verified in this audit.

**B. Existing only in prebuilt Chroma binaries (compiled-only):**

- The entire Chroma 1.2.0/1.3.0 delta above the 0.22 base: Chroma Hub/Workshop, Looks, light themes,
  logo effects, shader stores/Visualizer, Sing/Stage/stem mixer, AutoMix + helper dylibs, word-timing
  model/Sync and Share, rhyme highlighting, Shazam recognition, ambient sounds, Recaps, playlist games,
  lock-screen styles/fonts, Plus gates/account/cloud backup, Chroma Live, compiled links extension,
  Chroma icons/artwork, and hundreds of `SG*`/`SGR*` classes.
- No source tree for Chroma 1.2.0 or 1.3.0, and no Chroma 1.3.0 kit, was found in the repository,
  reachable tags/refs, `out/`, `~/Desktop/PwEevee UI's`, `~/Downloads`, `~/Documents/PwEevee-main`,
  `~/Documents/taurus-main`, or `~/Documents/EeveeSpotifyReincarnated-Master`.
- Chroma 1.2.0's kit exists, but it contains only compiled binaries/resources (`spotifyglass.dylib`,
  helper dylibs, Live Activity, icons, `kit.json`) — no source.

## 5. Correct architecture and pipeline

**Decision: hybrid A/B, with the v4 foundation missing (B is blocked).** There is source for the 0.22
base and Spotium additions, but Chroma 1.2/1.3 functionality exists only in prebuilt binaries.
Therefore there is no safe path to produce a genuine Spotium v4 IPA now:

- Using clean Spotify 9.2.4 + current Spotium tweak is explicitly rejected (it is the previous
  mistake; it drops Chroma 1.2/1.3 features and visual identity).
- Using `out/chroma-1.3.0.ipa` as a base and injecting the current Spotium tweak is not safe:
  Chroma 1.3.0 targets Spotify 9.2.8, the Spotium tweak is built for Spotify 9.2.4, and both use
  `spotifyglass.dylib` with overlapping `SG*` classes. `cyan -f ... --overwrite` would overwrite
  Chroma's compiled dylib; loading both would duplicate classes/hooks.
- Repackaging/rebranding the compiled Chroma 1.3.0 IPA would retain a third-party compiled binary
  (private-release, PolyForm Strict lineage; no source/permission established here) and would leave
  Chroma strings/servers/icons inside, with no way to integrate Spotium's source features safely.
- Copying/injecting Chroma's compiled dylibs/helpers/model weights is not permitted under the task's
  licensing/attribution rules without established permission. No Chroma Plus/server gate was bypassed
  or spoofed.

**Correct target pipeline (blocked until foundation is available):**

1. Obtain Chroma 1.3.0 source, or an authorized Chroma 1.3.0 kit/source handoff from its owner, for
   Spotify 9.2.8 (or a documented compatible target).
2. Merge/rebase Spotium's source additions onto that foundation (or build a non-overlapping overlay),
   preserving Chroma's compiled/source features and replacing branding with Spotium branding.
3. Validate the selected foundation before packaging, and after packaging verify Chroma dylib hashes,
   companion dylibs, extension IDs/entitlements, Chroma feature markers, Spotium additions, and
   branding.
4. Only then build and test on device.

**Changes made now (fail-closed gate):**

- **`scripts/verify-foundation.py`** (new): classifies an IPA against exact reference fingerprints
  (Chroma 1.3.0, Chroma 1.2.0, Spotium output, clean Spotify, or modified/unknown).
  - `--mode v4` (default): rejects clean Spotify (exit 3), rejects an already-built/unrecognized
    modified IPA (exit 4), and for a verified Chroma 1.2.0/1.3.0 IPA reports **integration blocked**
    (exit 5) because Chroma is compiled-only and the overlay would collide. It prints the fingerprint
    and points to this report. No IPA is built.
  - `--mode identify`: JSON classification for diagnostics/tests (exit 2 for non-Spotify or
    unreadable input).
  - Clean detection requires `com.spotify.client`, a `Spotify` executable, the exact stock extension
    set for 9.2.4/9.2.8, no `.dylib` files in `Frameworks/`, and no `SGAppIcon`/`Chroma` app markers.
    Any other dylib/extension is rejected as modified; there is no clean-base opt-in.
- **`scripts/pipeline.sh`**: added `--foundation v4` (default and only supported mode) and runs
  `scripts/verify-foundation.py` before dependency checks, compilation (`gmake`), extension builds,
  and injection (`cyan`). Any failure exits before touching an output path.
- **`.github/workflows/build-ipa.yml`**: added `actions/checkout` and the same
  `scripts/verify-foundation.py spotify.ipa --mode v4` gate before the kit/patcher download, so the
  legacy workflow also fails closed on clean or unverified bases. The workflow was not executed here.
- **`harness/foundation/test.sh`** (new): tests clean 9.2.4/9.2.8 rejection, malformed/non-Spotify
  input, unexpected dylibs/extensions, real C13/C12/previous-output fingerprints when present, and a
  real `pipeline.sh` refusal on a clean base with no output file created.
- **`outputs/chroma-foundation-audit.md`** (new): this report. No existing report/log was changed.

## 6. Files changed and reasons

| File | Change | Reason |
|---|---|---|
| `scripts/verify-foundation.py` | New executable validator with reference fingerprints, modes, and exit codes | Prevent silent clean-base v4 builds and make the Chroma 1.3 compiled-only integration blocker explicit |
| `scripts/pipeline.sh` | Added `--foundation v4`, help text, and pre-build validator call | Fail closed before compilation/packaging; no silent fallback |
| `.github/workflows/build-ipa.yml` | Added checkout and the `verify-foundation.py --mode v4` gate before kit/patcher download | Close the second build entry point so it cannot patch a clean base into a misleading v4 IPA |
| `harness/foundation/test.sh` | New harness for gate behavior and pipeline refusal | Regression coverage for the new safety gate |
| `outputs/chroma-foundation-audit.md` | New audit report | Record findings, matrix, architecture decision, and limitations |

No files under `tweak/Sources`, `extension/`, `icons/`, `assets/`, `outputs/Spotium-v4-test.ipa`, or
existing reports/logs were changed in this pass.

## 7. Regression test results

Commands run after the edits (no IPA build/packaging was run):

- `bash -n scripts/pipeline.sh` — PASS.
- `python3 -m py_compile scripts/verify-foundation.py` — PASS.
- `sh harness/foundation/test.sh` — **Foundation checks: 0 failures** (clean 9.2.4/9.2.8,
  wrong bundle/non-Spotify/missing executable, unexpected dylib/extension, real Chroma 1.2.0/1.3.0
  fingerprints, previous Spotium output fingerprint, and a real `pipeline.sh` refusal that creates no
  output).
- `./scripts/pipeline.sh <clean 9.2.4> --no-flex -o /tmp/should-not-build.ipa` — refused with exit 3:
  "clean Spotify 9.2.4 … with no Chroma foundation"; no output created.
- `./scripts/pipeline.sh out/chroma-1.3.0.ipa --no-flex -o /tmp/should-not-build.ipa` — exit 5:
  "verified Chroma 1.3.0 … Integration BLOCKED: compiled-only … No IPA was built."; no output created.
- `./scripts/pipeline.sh <clean 9.2.4> --foundation legacy-clean …` — rejected with exit 2 (mode no
  longer exists); no output created.
- `sh scripts/check-layers.sh` — PASS.
- `sh harness/regression/test.sh` — **Regression checks: 0 failures**.
- `shasum -a 256 outputs/Spotium-v4-test.ipa` — unchanged at
  `9a613853649ecd685626bb0ed3ac96bc3f08102559c6a95d4e4f8878fe863c00`.

## 8. New IPA

**None produced.** The build is blocked by the missing Chroma 1.3.0 source/kit and the unsafe
compiled-only integration. The preserved previous artifact remains:

- Path: `outputs/Spotium-v4-test.ipa`
- Size: 155,270,196 bytes
- SHA-256: `9a613853649ecd685626bb0ed3ac96bc3f08102559c6a95d4e4f8878fe863c00`
- Status: **not a valid Chroma 1.3.0 continuation**; do not treat it as final Spotium v4.

## 9. Remaining limitations and unverified behavior

- Chroma 1.2.0/1.3.0 source and Chroma 1.3.0 kit are absent; the `v1.2.0` git tag is mislabeled at
  the 0.22.0 commit. No permission or license grant for reusing the compiled Chroma binaries was
  established. The Chroma 1.3.0 "pweevee" IPA has the same class/resource set and no PwEevee/Spotium
  markers; its exact code-level changes were not reverse-engineered.
- No runtime/device verification was done for any IPA in this audit: no install, launch, UI visual
  review, playback, network, extension, or entitlement test. "Implemented/Preserved" statuses are
  static/source and class-list evidence only.
- Chroma 1.3.0 targets Spotify 9.2.8 while Spotium's current source/target is 9.2.4; compatibility of
  Spotium's source additions with 9.2.8 is untested.
- Chroma's `SGLinks`/Live Activity and Spotium's rebuilt appex/shim share identifiers
  (`com.spotify.client.links`, `com.spotify.client.liveactivity`) but the compiled binaries differ and
  were not runtime-tested together.
- The GitHub Actions workflow `.github/workflows/build-ipa.yml` now runs the foundation validator
  before downloading a kit/patcher, so it will refuse clean/unverified bases and the compiled-only
  Chroma reference until a foundation is resolved. The workflow itself was not executed in GitHub
  Actions, and its downstream kit patcher is still the legacy upstream release path, not a validated
  Spotium v4 source build.
- Existing limitations from earlier passes remain (no device signing certificate/profile, no
  `zsign`/`ideviceinstaller`, previous IPA/runtime unverified, etc.).
