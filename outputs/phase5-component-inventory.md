# Spotium v4 — Phase 5 Unified Component and Dependency Inventory

Date: 21 December 2026. Static source/build inventory. Existing Chroma component IDs and
`outputs/chroma-1.3.0-component-inventory.json` are preserved and not renamed. Statuses are static
unless marked tested-local; no device runtime was performed.

## 1. Build inputs and artifacts (read-only references, not modified)

| ID | Path | Size (B) | SHA-256 | Notes |
|---|---|---:|---|---|
| IPA-008 | `outputs/Spotium-v4-test.ipa` | 155,270,196 | `9a613853649ecd685626bb0ed3ac96bc3f08102559c6a95d4e4f8878fe863c00` | Spotify 9.2.4 build 920402656; existing Spotium test IPA; read-only base for the `/tmp` Pixie build test. |
| IPA-001..004 | Desktop `PwEevee UI's/chroma-1.3.0*.ipa` | see export IPA inventory | see `outputs/phase5-ipa-inventory.json` | Chroma 1.3.0 (9.2.8, build 920802985), compiled-only; never injected into Spotium. |
| IPA-005/010/012 | Desktop/Downloads Taurus 9.1.90 artifacts | see inventory | `6928cdfd…2bcb7` (9tmvx3) | Taurus 0.60.6 with Pixie-derived `SAPTaurusBridge`; not the PwEevee/Pixie build. |
| IPA-009 | `/Users/codeboy2012/Downloads/PwEevee-3.6.2.ipa` | see inventory | `f6ded79b…ba0d0` | PwEevee 3.6.2 on 9.2.4 with trimmed Pixie 1.2 (`SAPPwEeveeBridge`). |
| IPA-015 | `/Users/codeboy2012/Downloads/SpotifyIPAs/EeveePrebuilt-Unpatched_bab99bf-9.2.2.ipa` | see inventory | `486645eb…c2e6` | Pixie 1.4 on 9.2.2 with export stack. |
| IPA-017 | `/Users/codeboy2012/Downloads/SpotifyIPAs/com.spotify.client_v9.2.8_und3fined.ipa` | 169,137,134 | `7d624cbd31176e53d5cea3253f56d41c04aaa5279d35d5fafdb59124533fb87b` | Stock 9.2.8; `select_target.py` exits 3 (no profile). |
| — | `/tmp/vitrine-audit` | — | HEAD `25deb9a6c40ed23696f982c8744a3b7daf0757a8` | Read-only Vitrine clone used for the audit; not part of Spotium. |

Full artifact fields (architectures, min OS, extensions, frameworks, icon counts, etc.) remain in
`outputs/phase5-ipa-inventory.json` (17 artifacts, IPA-001..IPA-017) and
`docs/research/pixie/ipa-and-artifact-inventory.md`.

## 2. Spotium tweak components added/changed in Phase 5

| Component | Files | Layer | Source / licence | Phase 5 status |
|---|---|---|---|---|
| Pixie runtime bridge | `tweak/Sources/Shared/Pixie/PixieDownloads.{h,m}` | Shared | Adapted from Vitrine (GPL-3.0) + Spotium | Built in tweak `[tested-local]`; runtime untested |
| Pixie settings bridge | `tweak/Sources/Shared/Pixie/PixieSettings.m`, `tweak/Sources/App/ModSettings.x` | Shared/App | Spotium code; engine export looked up via dlsym | Built; UI not viewed on device |
| Pixie player download row | `tweak/Sources/Native/Player/PlayerDownload.x` | Native | Adapted from Vitrine (GPL-3.0) + Spotium adaptations | Built; runtime untested |
| Pixie artist entry | `tweak/Sources/Shared/Pixie/PixieArtistMenu.x` | Shared | Spotium adaptation (GPL-3.0-compatible host integration) | Built; runtime untested |
| Pixie network hooks | `tweak/Sources/Shared/AdBlock/AdNetwork.x`, `tweak/Sources/Shared/Pixie/PixieNetwork.{h,m}` | Shared | Spotium base + adapted Vitrine blocks (GPL-3.0) | Built; runtime untested |
| Offline lyrics host | `tweak/Sources/Shared/Pixie/OfflineLyrics.x`, `OfflineLyricsStore.swift` | Shared | Adapted from Vitrine/Pixie (GPL-3.0); Swift store adapted from GPL-licensed upstream work | Swift + ObjC compiled in tweak; runtime untested |
| Lyrics cache additions | `tweak/Sources/Shared/LyricsSources/LyricsSources.{h,m}`, `Shared/Lyrics/Lyrics.h`, `Shared/Lyrics/KaraokeSource.x` | Shared | Spotium | Built; runtime untested |
| Player menu helper | `tweak/Sources/Shared/Player/SpeedPitch.{h,x}`, `SpeedPitchMenu.x` | Shared | Spotium | Built (refactor to export `SGPlayerMenuIsPlayers`) |
| Build/pipeline scripts | `scripts/pipeline.sh`, `scripts/pixie-report.py`, `scripts/verify-pixie.py`, `scripts/phase5-chroma-disposition.py` | scripts | Spotium | Syntax/tests pass; Pixie build test in completion report |
| Tests | `harness/pixie/test.sh`, `test_pixie.py`, `test-build.sh` | harness | Spotium | See completion report |
| Tweak link change | `tweak/Makefile` | build | Spotium | `sqlite3` linked; Theos package built (exit 0) |
| Branding audit rules | `scripts/branding-audit.py` | scripts | Spotium | Narrow Phase 5 research/vendor rules; self-test 11 passed; audit exit 0 |

## 3. Vendored Pixie engine (one copy, GPL-3.0)

| Item | Value |
|---|---|
| Location | `vendor/vitrine-pixie/` (363 files, 3.8 MB) |
| Upstream | Vitrine `vendor/vitrine-pixie` from commit `25deb9a6c40ed23696f982c8744a3b7daf0757a8`; Pixie Manager 1.5 |
| Licence files | `vendor/vitrine-pixie/LICENSE` (GPL-3.0); `NativeDownloads/vendor/M4A-NOTICES.md` (stb_vorbis MIT option + Apple system AAC note, embedded as `PixieExportLicenses/M4A-NOTICES.md`) |
| Engine source | `NativeDownloads/src/` (17 subdirectories; 204 source files, 92 companion TUs in the 9.1.90 profile; companion list from `pixie_target.companion_sources()`) |
| Targets/patterns | `targets/spotify-9.1.90.json` (UUID `fbce22c17e1b3e0d9be866ff9291943e`), `patterns-9.2.2/9.2.4/9.2.6.json`; 9.2.4 is runtime-discovered (`d7a6a3ae1b3a3f7c9f9029d39340d28e`) |
| Build tools | `tools/build_vitrine_9190.py` (entry), `select_target.py`, `discover_target.py`, `patch_*.py`, `signing_metadata.py`, `export_release_materials.py`, `fix_sideload_dependencies.py`, `build_native_share.py` etc. |
| Tests | `NativeDownloads/tests/` (upstream Python tests + fixtures; Apple-Silicon-only host fixtures skip on x86_64) |
| Documented Spotium changes | `build_identity()` revision label + `SAP_SPOTIUM_SOURCE_COMMIT`; About footer `Spotium Pixie (Vitrine-Pixie v1.5)`; new `SPOTIUM-INTEGRATION.md` |
| Linked engine output | Companion `SpotifyAudioProbe.dylib` built per IPA (expected ~2 MB arm64); exports `SAPCreateDownloadsSettings`, `SAPDownloadTrackReporting`, `SAPShowBanner`, `SAPShowArtistDownloads`, `SAPReadTrackOfflineState`, `SAPOfflineBackupPatched`, `SAPOfflineLyricsPatched`, `SAPRewriteOfflineAccountAttributes`, `SAPFetchOfflineLyricsMetadata` (checked by `scripts/verify-pixie.py`) |
| Duplicate engine check | Exactly one `build_vitrine_9190.py` in the workspace; no second download engine added to Spotium (`harness/pixie/test_pixie.py`) |

## 4. Existing Spotium components relied on (unchanged ownership)

| Capability | Spotium component(s) | Interaction with Phase 5 |
|---|---|---|
| Flag provider/overrides | `Core/SGFlagForce.{h,m}`, `Shared/Flags/*`, `Core/SGPrefs.{h,m}` | Pixie registers a non-overriding forcer; All flags keeps precedence. |
| Mod Settings | `Settings/SGModPage.{h,m}`, `Settings/SGPage.{h,m}`, `App/ModSettings.x` | Adds one page row; no duplicate settings pages. |
| Player state/menu | `Shared/Player/PlayerState.x`, `SpeedPitch.h`, `SpeedPitchMenu.x`, `Native/Player/*` | Player download row shares player-menu ownership with Speed and pitch. |
| Ad/network hooks | `Shared/AdBlock/AdBlock.{h,m}`, `AdNetwork.x` | Same delegate hooks extended for Pixie; ad blocking behavior preserved (static). |
| Lyrics stack | `Shared/Lyrics/Lyrics.h`, `KaraokeSource.x`, `Shared/LyricsSources/*`, `Shared/Lyrics/Protobuf.{h,m}` | Saved-line fallback, name cache, per-track forget, protobuf walker for remote-config forcing. |
| Local lyrics | `Shared/LyricsSources/LocalLyrics.{h,m}`, imported LRC notifications | Offline lyrics signature and refresh observe imported LRC changes. |
| Build system/extensions | Theos tweak, `extension/` (Live Activity, Safari links, AppGroups), `scripts/app-icons.py`, `merge-appintents.py` | Pipeline order unchanged; Pixie applied after extension/icon/intent steps. |

## 5. Third-party dependencies and licences (provenance summary)

| Component | Upstream | Source location | Licence | Modifications in Phase 5 | Remaining restrictions |
|---|---|---|---|---|---|
| Spotium / PwEevee tweak | `codeboy2012/PwEevee` (future `codeboy2012/Spotium`) | workspace `tweak/`, `scripts/`, `outputs/` | Root tracked `LICENSE`: PolyForm Strict 1.0.0; untracked `COMMERCIAL-USE.md` claims GPL-3.0 | New host files; no root licence edit | Combined-distribution conflict with GPL-3.0 Pixie/Vitrine must be resolved by owner/legal before distributing a Pixie-bearing IPA. |
| Pixie engine 1.5 | Glongq/Vitrine-Pixie via `codeboy2012/vitrine` @ `25deb9a…` | `vendor/vitrine-pixie/` | GPL-3.0 | Build identity label, About footer; GPL notices preserved | GPL-3.0 obligations apply to distributed binaries/source; no proprietary relicensing. |
| Vitrine host adaptations | `codeboy2012/vitrine` @ `25deb9a…` | Adapted into `tweak/Sources/Shared/Pixie/*`, `AdNetwork.x`, `LyricsSources` additions | GPL-3.0 | Adapted to Spotium APIs; attribution comments + `SPOTIUM-INTEGRATION.md` | Same GPL-3.0 obligations; upstream Vitrine files not modified. |
| EeveeSpotify / EeveeSpotifyReincarnated | upstream GPL projects | Referenced/adapted via Pixie/Vitrine source (retained attribution) | GPL-3.0 | No new direct import beyond vendored Pixie source and adapted store | Attribution retained in vendor source; not claimed as Spotium-authored. |
| Chroma 1.3.0 | `skopevoj/spoti.pw` (Chroma) | Desktop/Downloads IPAs only; no source | PolyForm Strict 1.0.0 upstream notice; no source/asset licence for compiled 1.3.0 | None (no binaries/assets copied) | No compiled Chroma code, icons, shaders, models or server contracts used; reconstruction blocked. |
| Taurus 0.60.6 | Taurus project | Desktop/Downloads IPA | separate upstream licence (not re-verified for reuse) | None | Not used as a source or engine; `9tmvx3.ipa` remains read-only evidence. |
| Chroma 1.2.0 kit | existing local kit | Desktop kit | see prior review | None | Protected icon payload/decoder gap unchanged. |
| stb_vorbis | Sean Barrett | `vendor/vitrine-pixie/NativeDownloads/vendor/` | MIT option (text in `M4A-NOTICES.md`) | Embedded notice via builder | Keep notice in IPA (`PixieExportLicenses/M4A-NOTICES.md`). |
| Apple system frameworks | Apple SDK | AVFoundation/AudioToolbox/SQLite3 etc. | System frameworks | No new external binaries | M4A/AAC uses system APIs; Ogg uses stb_vorbis. |
| Icons/fonts/assets | Spotium existing assets; Chroma icons not copied | `icons/`, `assets/` | existing project terms | None | Chroma 206 PNGs/artwork not reused. |

## 6. Dependency graph (Spotium tweak ↔ engine ↔ Spotify)

```
Spotium tweak (Core <- Settings <- Shared <- Native | Redesigned <- App)
  Shared/Pixie/PixieDownloads ──dlsym(RTLD_DEFAULT)──► SpotifyAudioProbe.dylib
  Shared/Pixie/PixieSettings  ──SAPCreateDownloadsSettings──► engine manager UI
  Native/Player/PlayerDownload ──SAPDownloadTrackReporting / SAPShowBanner / SAPReadTrackOfflineState──► engine
  Shared/Pixie/PixieArtistMenu ──SAPShowArtistDownloads──► engine artist picker
  Shared/AdBlock/AdNetwork ──SAPRewriteOfflineAccountAttributes / SGPixieForceOfflineBackup──► attributes + remote-config responses
  Shared/Pixie/OfflineLyrics ──SAPOfflineLyricsPatched / SAPFetchOfflineLyricsMetadata / notifications──► engine patches + Spotify lyrics_offline.sqlite3
  sqlite3 ◄── OfflineLyricsStore.swift
SpotifyAudioProbe.dylib (engine 1.5) ── native downloads/export/diagnostics/offline patches ──► Spotify app executable + offline store
scripts/pipeline.sh ── Theos, cyan, xcrun clang/swiftc/codesign, build_vitrine_9190.py, verify-pixie.py
```
