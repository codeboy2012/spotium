# Pixie Download Manager — implementation and provenance audit

> **Historical provenance record.** This page preserves the provenance and implementation record from the Pixie/Vitrine integration period. Some statements, paths and licence states below describe the state at that time and are superseded by the current root [NOTICE.md](../../../NOTICE.md), [COMMERCIAL-USE.md](../../../COMMERCIAL-USE.md), [third-party components](third-party-components.md) and [licensing review](../../../outputs/licensing-redistribution-review.md). Do not treat old paths or pre-alignment licence statements as current.


Date: 21 December 2026. Phase 5 source audit. Read-only source inspection; no source, reference IPA or
configuration was changed for this document. Companion IPA metadata is in the separate Phase 5 IPA inventory
document; this document refers to IPA versions only where the source-to-IPA trace needs them.

**Status labels used in this document**

- **[verified-static]** — read directly in the named source, manifest or binary, with the command result recorded here.
- **[tested-local]** — a command actually run in this audit on this machine (macOS 26.7.3, x86_64) and passed.
- **[device-verified upstream]** — reported by upstream documentation for a physical device; not repeated here.
- **[upstream-documented]** — stated by upstream documentation, not independently re-verified here.
- **[blocked]** — cannot be established from available source or this host.
- **[unknown]** — no evidence found.

## 1. Summary of findings

1. Pixie is a **companion library** (`SpotifyAudioProbe.dylib`) that makes Spotify's own native offline
   download service work, adds its own manager/export/diagnostics UI, and patches the Spotify executable at
   fixed addresses or by instruction shape. It is not an independent downloader that stores its own library
   outside Spotify; the core downloads are Spotify's stock offline items. **[verified-static]**
2. Three distinct source lineages exist locally:
   - **PIXIE-L1 — Vitrine Pixie Manager v1.5** (`vendor/vitrine-pixie/NativeDownloads`, cloned from
     `codeboy2012/vitrine` at `25deb9a6c40ed23696f982c8744a3b7daf0757a8`). Full current source; 204 files under
     `src/`, 92 companion sources in the 9.1.90 target, optional `--pixie` build, generic code-shape builds for
     versions without a profile. **[verified-static]**
   - **PIXIE-L2 — EeveeSpotifyReincarnated Pixie v1.4** (`EeveeSpotifyReincarnated-Master/NativeDownloads`).
     Complete v1.4-era source with checked-in 9.2.0 and 9.2.2 targets, export, UI, Swift share bridge; 186 files
     under `src/`, 84 sources per target. **[verified-static]**
   - **PIXIE-L3 — PwEevee/Taurus trimmed Pixie v1.2** (`PwEevee-main/extension/Downloads`, mirrored with small
     differences in `taurus-main/extension/Downloads`). Trimmed companion for verified Spotify 9.1.90 and 9.2.4
     with the host UI in `tweak/Sources/Shared/Downloads/`; 53 files under `src/`, 22 compiled units. No export,
     library, playlist, artist-session or built-in settings modules. **[verified-static]**
3. The PwEevee 3.6.2 IPA (`PwEevee-3.6.2.ipa`) and the Taurus 0.60.6 IPA (`Taurus v0.60.6.ipa`, also
   `Desktop/PwEevee UI's/9tmvx3.ipa`) both contain the trimmed Pixie v1.2 companion named
   `SpotifyAudioProbe.dylib`. They are **not** the full Pixie 1.5 engine. **[verified-static]**
4. The EeveeSpotify prebuilt 9.2.2 IPA contains the full Pixie v1.4 companion (2,233,584 bytes) and
   `PixieExportLicenses/M4A-NOTICES.md`. Its binary identifies itself as
   `9.2.2-v1.4-eevee-7.5.0-tg-build001`. **[verified-static]**
5. No built IPA in the workspace contains Vitrine Pixie v1.5. `outputs/Spotium-v4-test.ipa` has no
   `SpotifyAudioProbe.dylib`; the current Spotium workspace has no Pixie source or host integration at all.
   **[verified-static]**
6. Pixie is GPL-3.0. The Spotium workspace `LICENSE` is still PolyForm Strict 1.0.0 while untracked
   `COMMERCIAL-USE.md` claims GPL-3.0. A distributed combined work containing GPL-3.0 Pixie must satisfy
   GPL-3.0; this conflict is a release blocker for any Spotium distribution until the project license is
   reconciled. **[verified-static]**
7. Vitrine's Pixie build is opt-in (`PIXIE=0` default in `Makefile`; workflow input default `false`). The
   Spotium v4 requirement that Pixie must not be optional therefore needs a default-on integration, not a copy
   of Vitrine's default. **[verified-static]**
8. Vitrine's engine auto-adds its Mod Settings row only when `SGModPage` is created with title `"Vitrine"`.
   Spotium's root page title is `"Spotium"`, so Spotium must add its own row (the engine exports
   `SAPCreateDownloadsSettings()`) or adapt the hook. **[verified-static]**

## 2. Lineage identity and verified counts

| ID | Source location | Identity / revision | Scope | Files / size | License |
|---|---|---|---|---|---|
| PIXIE-L1 | `/tmp/vitrine-audit/vendor/vitrine-pixie` (clone of `https://github.com/codeboy2012/vitrine.git`) | Vitrine commit `25deb9a6c40ed23696f982c8744a3b7daf0757a8` (2026-12-21 08:38:28 +0000), `version.txt` `1.0.0-beta.24`; vendor commits `f5d478273fad2086ddb06b4e46d583b1592b8272` (2026-12-17, "Pixie 1.5 (#403)") and `6a8d9a5d41e380ea415f9be3e2fd70c2e4579244` (2026-12-21, "Pixie builds on Spotify 9.2.10… (#420)"); target `targets/spotify-9.1.90.json` has `pixie_version: "1.5"`, 92 companion sources, 1 Swift source, 8 groups | Full Pixie 1.5 companion: native downloads, export, library manager, artist/playlist flows, offline backup/lyrics, UI, diagnostics, multi-version build tools | 361 files total; `src/` 204 files (7 `.c`, 111 `.h`, 85 `.m`, 1 `.swift`); 3.8 MB; 18,730 lines of `.m`/`.c`/`.swift` (headers excluded) | GPL-3.0; `vendor/vitrine-pixie/LICENSE` SHA-256 `3972dc9744f6499f0f9b2dbf76696f2ae7ad8af9b23dde66d6af86c9dfb36986` |
| PIXIE-L2 | `~/Documents/EeveeSpotifyReincarnated-Master/NativeDownloads` | EeveeSpotify tree `control` Version 7.5.1; `provenance-pixie-v1.4.json` release `eevee-spotify-9.2.0-pixie-1.4`, `eevee_version: "7.5.0"`, `pixie_version: "1.4"`, Spotify 9.2.0/920002054 UUID `b49e75781d8635d38bb57daf68fed8a8`; second target `spotify-9.2.2.json` (build 920202587, UUID `bedf0071845d39bbb2d096f9a8095e66`) | Full fit-for-purpose v1.4 companion: downloads, artist/playlist flows, export, library UI, diagnostics, Swift native share, offline lyrics patch | 314 files total; `src/` 186 files; 4.9 MB; 84 sources per target; 20,231 lines including headers | GPL-3.0 (EeveeSpotify `LICENSE`); notices in `NativeDownloads/vendor/` |
| PIXIE-L3 | `~/Documents/PwEevee-main/extension/Downloads` | PwEevee 3.6.2 snapshot (README; no `.git` in local copy); `README.md`: "Pixie Download Manager engine by Glongq (v1.2, source originally pinned to Spotify 9.1.90), taken from Vitrine-Pixie and trimmed for PwEevee, with a second verified profile for Spotify 9.2.4" | Trimmed companion for verified Spotify 9.1.90 / 9.2.4; host page, bridge and downloaded-file browser live in `tweak/Sources/Shared/Downloads/`; no export/library/playlist/artist engines or settings UI | 61 files total; `src/` 53 files (21 `.m`, 31 `.h`, 1 `.c`); 624 KB; 22 compiled units; 5,901 lines including headers | GPL-3.0; `LICENSE-Pixie-GPL-3.0` SHA-256 `3972dc9744f6499f0f9b2dbf76696f2ae7ad8af9b23dde66d6af86c9dfb36986` |
| PIXIE-L3T | `~/Documents/taurus-main/extension/Downloads` | Taurus 0.60.6 copy of the trimmed v1.2 engine for Spotify 9.1.90 | Same trimmed role as PIXIE-L3, Taurus-branded bridge and 9.1.90 profile only | Same file set plus `TaurusBridge.m` instead of `PwEeveeBridge.m`; 44+ files byte-identical to PIXIE-L3 | GPL-3.0 (same license hash) |

Deterministic tree digest command and results (files under `src`, `tools`, `tests`, `targets`, sorted path + SHA-256 lines hashed again):

| Tree | Digest |
|---|---|
| Vitrine `vendor/vitrine-pixie/NativeDownloads` | `22177a10f3d5e0d58b74d90ac9100c8c92e67839aba8595c06a0587e09661137` |
| EeveeSpotify `NativeDownloads` | `2430fb700e3261e5381d0503eb946c35262b998f7edbba5ebce90950ceab9a44` |
| PwEevee `extension/Downloads` | `f52f6418b4f97c0a98daede61cbb216b2319b0346e06d8c06b3e41b6e7fde04a` |

Vitrine's `docs/pixie.md` and `vendor/vitrine-pixie/NativeDownloads/README.md` call the current engine
**Pixie 1.5**; `vendor/vitrine-pixie/SOURCE.md` still says "Current source snapshot: Pixie Manager v1.4", and
`provenance-pixie-v1.3.json` describes `pixie_version: "1.4"` with 312 hashed files. Those metadata files are
stale relative to the 361-file v1.5 tree and must not be used as the v1.5 manifest. **[verified-static]**

## 3. Components (stable IDs)

| Component ID | Component | Where it lives | Status |
|---|---|---|---|
| PIX-C01 | Vitrine Pixie 1.5 source snapshot | `/tmp/vitrine-audit/vendor/vitrine-pixie` (copy of `codeboy2012/vitrine` @ `25deb9a…`) | [verified-static] |
| PIX-C02 | EeveeSpotify Pixie 1.4 source snapshot | `EeveeSpotifyReincarnated-Master/NativeDownloads` | [verified-static] |
| PIX-C03 | PwEevee trimmed Pixie 1.2 source | `PwEevee-main/extension/Downloads` | [verified-static] |
| PIX-C04 | Taurus trimmed Pixie 1.2 source | `taurus-main/extension/Downloads` | [verified-static] |
| PIX-C05 | Compiled companion `SpotifyAudioProbe.dylib` | Embedded in host IPAs (`PwEevee-3.6.2.ipa`, Taurus/9tmvx3, Eevee prebuilt 9.2.2) | [verified-static] |
| PIX-C06 | Host bridge/UI integration | Vitrine `tweak/Sources/Shared/Pixie/` + player/artist/network/lyrics hooks; EeveeSpotify `Sources/` Pixie files; PwEevee `tweak/Sources/Shared/Downloads/` | [verified-static] |
| PIX-C07 | Notice and vendored third-party material | `vendor/M4A-NOTICES.md` (SHA-256 `42345ecf49580c014cafbed9138c16b45141d269c2885db1162c61d415f0fe2b`), `vendor/stb_vorbis.c` (SHA-256 `4e7c9d33825a87c0a13796e0d4af70b83e7f229f5f749854a7d8c63b6b962d2d`); Eevee additionally has `LAME-COPYING`, `MP3-LICENSES.md`, `lame-4.0.tar.gz` | [verified-static] |
| PIX-C08 | Build, discovery and guarded patch toolchain | Per lineage: `tools/` Python scripts, target manifests, generated headers; PwEevee `harness/downloads` | [verified-static] |

## 4. Source module map (PIXIE-L1, Vitrine 1.5)

| Module directory | Files | Responsibility (per `docs/INTEGRATION-MAP.md`, headers and source) |
|---|---:|---|
| `src/Artwork` | 3 | Artist artwork loading and playlist artwork fetch/cache |
| `src/Catalog` | 2 | Album and artist metadata fetch/parse |
| `src/Devices` | 4 | Offline device list/removal and quota/license compatibility checks; native download quality observation |
| `src/Diagnostics` | 22 | Track journal, player/native-key trace, support log serialization/export, diagnostics preferences, AVAudio hooks, audio probe/source graph, encoded audio (legacy helper) |
| `src/Downloads` | 10 | Manual track download job, artist download session state/ownership/scheduling/cancellation/observation, release download operation, evidence rules |
| `src/Export` | 59 | Offline-cache export: track cache read/mapping/keys/vault, Ogg validation/export/artwork, M4A conversion/artwork/metadata, refresh policy, native share hooks and Swift share bridge |
| `src/Generated` | 15 | Checked-in generated guards/identity/headers for the 9.1.90 profile (`TargetProfile.h`, `GenericBuild.h`, `OfflineBackupPatch.h`, `OfflineLyricsPatch.h`, etc.) |
| `src/Library` | 18 | Offline library catalog/UI/chrome/selection/progress/delete/export/package, Spotify cache clear |
| `src/Playlists` | 6 | Playlist download tasks, incremental release append, repository, task registry, item observation |
| `src/Public` | 31 | Public compatibility headers (`SAP*` API surface) |
| `src/Runtime` | 2 | `PixieBootstrap.m` constructor and process-scope check |
| `src/Spotify` | 18 | Native offline adapter, account attributes/customize/bootstrapping rewrite, offline flags/backup/lyrics, transport registry/hooks/service calls/commands, protobuf wire helpers, native album command, key-mode policy, restriction-setter shape |
| `src/UI` | 14 | Pixie settings pages (`PixieManagerSettings.m`), manager actions, page controller, feedback banner, artist downloads UI/components, playlist picker, localization, progress animation |
| `src/vendor` (outside `src/`, under `NativeDownloads/vendor`) | 2 | `stb_vorbis.c` (Ogg Vorbis decoder) and `M4A-NOTICES.md` |

Selected public entry points found in `src/Public/*.h` **[verified-static]**:

- Download/manager: `SAPFetchAlbumMetadata`, `SAPParseAlbumMetadata`, artist-session functions
  (`SAPContinueArtistDownloads`, `SAPReserveArtistDownloadSessionReleases`, `SAPAppendArtistDownloadSessionReleases`,
  `SAPStopArtistDownloadSession…`, `SAPCancelArtistDownloadSession`), playlist functions
  (`SAPClosePlaylistDownloadFeed`, `SAPForgetPlaylistDownloadIntent`), `SAPShowArtistDownloads`,
  `SAPReadTrackOfflineState` (declared in the Eevee/PwEevee variant surface; Vitrine exposes equivalent through
  `Public/TrackDownload.h`), `SAPInstallDownloadSettings`, `SAPDownloadSettingsInstallReport`.
- Export/share: `SAPExport…` entry points in `Public/TrackExport.h`, `Public/ExportLibrary.h`,
  `Public/NativeShareHooks.h`; Swift `NativeShareBridge.swift` is compiled into an object linked into the
  companion.
- Diagnostics: `SAPTrace*`, `SAPSupportLog*`, `SAPDiagnosticsEnabled`, `SAPDiagnosticsSetEnabled`.
- Settings factories exported from `src/UI/PixieManagerSettings.m`: `SAPCreateDownloadsSettings()`
  and `SAPCreateLyricsSettings()` (`__attribute__((visibility("default")))`; lines 1085–1087). **[verified-static]**

## 5. Feature-by-feature implementation inventory (Pixie 1.5 unless noted)

Every feature below is present in source for PIXIE-L1. Whether a given built IPA includes it depends on the
lineage and build target: see §6 and §7.

### 5.1 Native device downloads and executable patches

**Behaviour.** Pixie does not implement a separate audio fetcher. It makes Spotify's own download/offline
service accept and complete downloads by (a) rewriting the server configuration that tells the client the
account may not download, (b) clamping the native download limits via a code patch plus runtime limit update,
(c) fixing the native offline key-request argument to mode 0, and (d) driving Spotify's native download
commands and observing Spotify's own state; export is a later read of Spotify's offline cache. **[verified-static;
upstream-documented]**

**Owning source.**

- `src/Spotify/NativeOfflineAdapter.m`, `Public/NativeOffline.h` — guarded native manager access, setup/readiness,
  quota reads, key-request-mode report/change, native offline reports.
- `src/Downloads/ManualTrackDownload.m` — sends Spotify's offline download command and watches the track's state;
  reports success only after two consecutive native downloaded states (documented in `docs/pixie.md` and
  `docs/CONTRACTS.md`).
- `src/Spotify/SpotifyCommands.m`, `SpotifyServiceCalls.m`, `SpotifyTransportRegistry.m`, `SpotifyTransportHooks.m`,
  `SpotifyTransport.h`, `WireProto.{h,m}` — native transport hooks, bounded read-only calls, single-shot
  mutations, protobuf helpers, request/response observation.
- `src/Spotify/OfflineFlags.m`, `Public/OfflineFlags.h` — remote/feature flag forcing for the offline UI and
  service paths.
- `src/Spotify/KeyModePolicy.h`, `RestrictionSetterShape.h`, `Generated/NativeRestrictionsPatch.h`,
  `Generated/NativeTracePatch.h`, `Generated/TargetProfile.h` — target-specific offsets, guards and source
  fingerprints.
- `src/Spotify/NativeAlbumCommand.{h,m}` — native album save/command support used by album downloads.
- Build-time patchers: `tools/patch_native_restrictions.py` (or `patch_restriction_guard.py` in 1.5 build path),
  `tools/patch_key_request_mode.py` / `patch_key_request_shape.py`, `tools/patch_native_trace.py`,
  `tools/patch_imports.py`, `tools/patch_audio_export.py` equivalents (`patch_export_port.py`,
  `patch_export13/14/15.py`, `patch_export_boundaries.py`), `tools/patch_media_*.py`.
- `src/Runtime/PixieBootstrap.m` — constructor entry point: skips app-extension processes, initializes
  diagnostics, flags, config, offline backup, native offline, track downloader, export observer, and installs
  UI/share hooks on the main queue.

**Patching mechanism.** Target profiles (`targets/*.json`, plus `targets/patterns-*.json` for diagnosis) name
Spotify version, `CFBundleVersion`, executable UUID, native function/vtable addresses, instruction windows and
padding caves. Patch scripts verify expected bytes/UUID and write only into verified instruction sites or
zero-filled `__TEXT` header padding; the companion re-checks launch identity (`SAPRuntimeProfileAdmitted`) before
using profile addresses. Pixie 1.5 adds code-shape patchers that need no profile: restriction guard trampoline
(`patch_restriction_guard.py`) and key-request `mov w2, #1` → `mov w2, #0` at a window in
`tools/key_request_shapes.json` (`patch_key_request_shape.py`). **[verified-static]**

**Native state evidence.** `docs/CONTRACTS.md` and `Downloads/DownloadEvidence.h` distinguish native context
state 3 (whole album/playlist context completed) from item state 3 (one track completed); an accepted command or
progress UI is not proof of completed offline audio; unknown/missing state is never treated as state 0. Commands
are attempted once; unconfirmed mutations are not blindly replayed. **[verified-static]**

### 5.2 Account/configuration rewrite and Offline Backup

- `src/Spotify/OfflineConfig.m` rewrites bootstrap/customize configuration replies and caches rewritten bodies for
  304 replay; `src/Spotify/AccountAttributes.m` rewrites 9.2+ account attributes; Vitrine calls the exported
  `SAPRewriteOfflineAccountAttributes` from `Shared/AdBlock/AdNetwork.x`. **[verified-static]**
- `src/Spotify/OfflineBackup.m`, `Public/OfflineBackup.h` — Offline Backup state/watch and library-row creation;
  only active when build header `SAPOfflineBackupPatched` is 1. Build applies `patch_offline_access_default.py`
  and `patch_offline_backup_default.py` as a pair (both must apply), setting the core's Offline access/backup
  defaults so Spotify does not request a refused key and delete downloads. **[verified-static]**
- Vitrine host `Shared/AdBlock/AdNetwork.x` forces the remote-config `core-offline.offline_playable_cache` value
  only when `SAPOfflineBackupPatched()` answers true, strips validators on the 9.2+ attributes request, and
  replays cached rewritten attributes on 304. EeveeSpotify's `Premium/Helpers/PixieCustomizeRewrite.swift` and
  Premium hooks provide its equivalent. **[verified-static]**
- Compatibility caution in `docs/pixie.md`: do not force `offline_playable_cache_allow_default` or
  `key-caching-auto-offline`; that causes the refused-key/download-removal path. **[upstream-documented]**

### 5.3 Track, album, artist and playlist flows

| Flow | Owning source | Notes |
|---|---|---|
| Single track | `src/Downloads/ManualTrackDownload.m`, `src/Public/TrackDownload.h`, `src/UI/PixieManagerSettings.m` (Download current track / check / cancel), host player-menu bridge (`SAPDownloadTrackReporting`, `SAPReadTrackOfflineState`) | Manual job; completion after two native downloaded reports |
| Album | `src/Public/AlbumMetadata.h`, `src/Catalog/AlbumMetadata.m` (1.5; Eevee 1.4 uses `Catalog/ArtistMetadata.m` + shared helpers), `src/Spotify/NativeAlbumCommand.{h,m}`, `src/UI/PixieManagerSettings.m` | Fetches album metadata/track list, saves album (required because Spotify keeps an album offline only while saved), downloads its tracks |
| Artist | `src/Downloads/ArtistDownloadSession.m`, `ArtistSessionCancellation/Observation/Ownership/Scheduler/State.m`, `ReleaseDownloadOperation.m`, `Downloads/DownloadEvidence.h`, `Public/ArtistDownloadSession.h`, `UI/ArtistDownloadsUI.m`, `ArtistDownloadComponents.m`, `PlaylistPickerController.{h,m}`, `PlaylistDownloads` | Release catalog fetch/grouping, selection, queue/ownership, per-release progress, stop/continue/cancel; can append releases to an existing or new playlist |
| Playlist | `src/Playlists/PlaylistDownloadTask.m`, `IncrementalPlaylistTask.m`, `PlaylistTaskRegistry.m`, `PlaylistRepository.m`, `ReleaseItemObservation.m`, `Public/PlaylistDownloads.h` | Preserves existing playlist items/order; appends selected releases in order, excludes duplicate URIs; incremental confirmation; stop/cancel semantics per `docs/CONTRACTS.md` |
| Spotify's own download buttons | Native Spotify UI + Pixie config rewrite + patches (`OfflineConfig.m`, `OfflineFlags.m`, native guards) | Playlist/album buttons, ⋯ menus and Your Library download toggle work through Spotify's own code once Pixie's build/runtime changes are active |

Vitrine host integration: player ⋯ menu rows in `tweak/Sources/Native/Player/PlayerDownload.x` and
`tweak/Sources/Redesigned/Player/PlayerMenu.m`; artist-header button in `tweak/Sources/Native/Artist/ArtistDownloads.m`
and `tweak/Sources/Redesigned/Artist/ArtistHeader.x`. Eevee 1.4 instead has `UI/ArtistPageButton.m` compiled into
the companion plus host `Sources/EeveeSpotifyC/PixieArtistDownloads.m` / `PixieArtistFollow.x` and Swift artist
identity/Pixie authentication files. PwEevee's trimmed engine exposes only current-track and current-album
buttons in its host page (`PwEeveeBridge.m`: `downloadTrack`, `downloadAlbum`, `checkTrack`, `cancelDownload`);
other native Spotify download buttons rely on the engine patches. **[verified-static]**

### 5.4 Downloaded content management

- `src/Library/OfflineLibraryCatalog.m` — reads Spotify's downloaded library with cached metadata reuse,
  cancellation/superseded-scan handling.
- `src/Library/OfflineLibraryUI.m`, `OfflineLibraryChrome.{h,m}`, `OfflineLibraryChromeGeometry.h` — the
  Downloaded tracks list UI (browse/select/delete/progress).
- `src/Library/OfflineLibrarySelection.m`, `OfflineLibraryProgress.m`, `OfflineLibraryDelete.m` — selection,
  progress and delete (deleting removes the download only; leaves Your Library membership).
- `src/Library/OfflineLibraryExport.m`, `OfflineLibraryPackage.m` — package selected downloads for export
  (including store/export flow in `Export/ExportLibrary.m`, `ExportLibrary.m` / `ExportLibrary.h`) with unique
  output ordering, cancellation and refresh policy.
- `src/Library/SpotifyCacheClear.m` — clears Spotify cache through native paths.

Vitrine docs state Spotify keeps an album offline only while it is saved, so Pixie saves each album it
downloads and leaves it saved after a delete (`docs/pixie.md`). PwEevee's trimmed copy has no `Library/`
module; its host page's "Downloaded files" browser only scans `Documents/Pixie Exports` and `Documents/Lossless`
in the tweak, and the trimmed source does not contain a writer for `Pixie Exports` (EeveeSpotify bundled beside
it or PwEevee's lossless module may write `Documents/Lossless`; not established here — **[unknown]**).

### 5.5 Export, formats, artwork and metadata

- **Formats.** M4A (AAC-LC through Apple AVFoundation/AudioToolbox; default) and Ogg Vorbis (optional; decode via
  vendored `stb_vorbis`, validation and re-export). `vendor/M4A-NOTICES.md` states no external AAC encoder is
  distributed; the only vendored decoder there is MIT-licensed `stb_vorbis`. Eevee 1.4's vendor directory also
  carries `lame-4.0.tar.gz`, `LAME-COPYING`, `MP3-LICENSES.md`; the current Vitrine 1.5 tree does not.
  **[verified-static]**
- **Single-track export.** `Export/TrackCacheExport.m` (cache file lookup, storage layer, media layer, validated
  Ogg), `TrackExport.m`, `Public/TrackExport.h`; `M4AExport.m`, `M4AConversionQueue.m`, `MediaDecode.c`,
  `CacheEnvelope.c`, `CacheStorageKey.m`, `NativeCacheMap.m`, `ExportCacheIndex.m`, `ExportKeyStore.m`,
  `ExportKeyVault.m`, `ExportRefreshPolicy.h`, `ExportCancellation.h`.
- **Metadata/artwork.** `Export/ExportAlbumMetadata.m`, `ExportArtwork.m`, `ExportArtworkMetadata.m`,
  `OggArtwork.c`, `OggInspection.c`, `OggValidationTrace.m`; `EXPORT-ARTWORK.md` documents cover resolution via
  album metadata (up to 640 px), JPEG `METADATA_BLOCK_PICTURE` embedding in Ogg, preservation of non-picture
  Vorbis comments, atomic replacement after validation, read-only Spotify cache, and that artwork display in
  receiving players still needs device verification.
- **Batch/library export.** `Export/ExportLibrary.m`, `ExportNativeAdapters.m`, `ExportObservation.m`,
  `ExportRegisterFrame.h`, `ExportShareFolder.m`, `TemporaryOfflineExport.m`; driven from the Downloaded tracks
  manager and native share UI.
- **Verified gaps.** PIXIE-L2 (Eevee 1.4) has export modules; PIXIE-L3 (PwEevee trimmed 1.2) does not, and
  PIXIE-L3's `build_downloads.py` compile list contains no export files. PIXIE-L1's generic code-shape build
  explicitly disables audio export (`audio_export.applied = false`, reason `needs a target profile`), so 9.2.8/
  9.2.10 generic builds do not export audio even though the module is compiled in. **[verified-static]**

### 5.6 Sharing (Share as file)

- `Export/NativeShareHooks.m`, `NativeShareBridge.swift`, `ShareFilePromise.m`, `ShareCompletionRelay.m`,
  `NativeShareRoute.h`, `NativeShareTapPolicy.h`, `NativeShareCreationGuard.h` — replaces link sharing for
  downloaded tracks with a file promise and routes completion; `docs/pixie.md`: native Spotify Share menu offers
  the exported file; `PixieManagerSettings.m`/`PixieManagerActions.m` handle export format and share actions.
- PwEevee trimmed copy: no Swift share bridge or native share hooks in `src/` (Swift linking is absent from its
  clang-only `compile_companion`). Its host page implements system share-sheet export only for files already in
  `Documents/Pixie Exports`/`Documents/Lossless`; that UI is not the Pixie 1.5 native-share replacement.
  **[verified-static]**

### 5.7 Offline lyrics (Pixie 1.5 feature)

- Engine: `src/Spotify/OfflineLyrics.m`, `Public/OfflineLyrics.h`, `Generated/OfflineLyricsPatch.h`; build patch
  `tools/patch_lyrics_offline_cache.py`; reports `SAPOfflineLyricsPatched`. It hooks Spotify's offline download
  add/remove paths and posts `SAPOfflineLyricsRequested`/`SAPOfflineLyricsRemoved`; reads album/playlist track lists
  and metadata for the host. **[verified-static]**
- Host (Vitrine): `tweak/Sources/Shared/Pixie/OfflineLyrics.x`, `OfflineLyricsStore.swift` (Swift/SQLite3; writes
  Spotify's `lyrics_offline.sqlite3` table `lyrics_entities` using Spotify's own Codable types, keeps a
  `vitrine_lyrics_projection_v1` ownership table, restores replaced rows on removal) and `KaraokeSource.x`
  fallback calls (`SGPixieSavedLines`, `SGPixieOfflineLyricsOn`); `PixieManagerSettings.m` Lyrics page drives
  `SGPixieLyricsBridge`. Requires host SQLite3 and the host's lyrics source APIs. PIXIE-L2 has an offline lyrics
  header and patch/test but not the 1.5 store/bridge; PIXIE-L3 has neither. **[verified-static]**

### 5.8 Device management, quotas and licenses

- `src/Devices/OfflineDeviceManager.m`, `Public/OfflineDevices.h` — lists offline-enabled devices, previews free
  device-license slots, enables the current device, releases selected registrations after confirmation; makes
  HTTP calls through host-provided Spotify spclient headers (`SGSpclientHeaders` resolved with `dlsym` in Vitrine;
  Eevee's `PixieAuthentication.swift` captures headers and exposes them to the companion).
- `src/Devices/OfflineCompatibilityChecks.m`, `Public/DownloadCompatibility.h` — read-only quota/license checks and
  human-readable compatibility report; UI in `PixieManagerSettings.m` (`SAPDetailsSettings`,
  `SAPOfflineDevicesSettings`, Troubleshooting).
- `src/Devices/NativeDownloadQuality.{h,m}` — observes Spotify's download quality offer and guides the user to
  switch Normal → High when appropriate.
- PwEevee trimmed copy retains `DownloadCompatibility.m`, `OfflineDevices.m`, `AudioProbeUI.m` slot actions; its
  host page exposes quotas/licenses, device slots, enable-this-copy and key-mode restore. **[verified-static]**

### 5.9 Diagnostics and troubleshooting

- `src/Diagnostics/DiagnosticsPreferences.m` + `SAPDiagnosticsEnabled` — one atomic switch; `SAP_TRACE` /
  `SAP_JOURNAL_ACTION` avoid preparing facts when off (`docs/CONTRACTS.md`). Vitrine uses its own
  `spotifyglass.downloads.diagnostics` key (host mirrors it); Eevee's 1.4 CONTRACTS says the switch follows
  Eevee's debug-logging setting.
- `src/Diagnostics/TrackJournal.m`, `Journal*.m` — durable, generation-checked download journal with rotation and
  lazy payloads; `PlayerTrace.m`, `NativeKeyTrace.m`, `DiagnosticTrace.m`, `TracePlatform.m` — trace events and
  bounded queues; `NativeErrorLog.m` — native error capture; `SupportLogSerializer.m`,
  `SupportLogExporter.m`, `Public/SupportLog.h` — single package for report, events, journal and host debug log
  (reads host `EeveePixieLog` / Vitrine support log where present); `AudioProbe.c`, `EncodedAudio.m`,
  `AVAudioHooks.m`, `SourceGraph.c` — audio-path diagnostics (WAV capture default is off; PwEevee removed it).
- UI: Troubleshooting section (`Send log`, `Diagnostics`, `Reset log`, `Refresh quotas and licenses`, `Offline
  devices`) in `PixieManagerSettings.m`; PwEevee host page exposes diagnostics switch, `Send log`, downloadable
  status/details.

### 5.10 Preferences and UI

- Engine UI (`src/UI/PixieManagerSettings.m`): `SAPDownloadsSettings` is a `UITableViewController` with sections
  for Download and Offline Backup, Export (format + Downloaded tracks), Lyrics (when patched), Troubleshooting and
  About. `SAPOfflineDevicesSettings`, `SAPLyricsSettings`, `SAPTroubleshootingSettings` are pushed pages.
  `SAPDownloadsSettings` reports `Pixie Download Manager`; `About` links `github.com/Glongq/Vitrine-Pixie` and the
  Telegram channel. Strings go through `SAPT()` (`UI/Localization.m`) which looks up host `SGL` when available.
- Engine installation: `SAPInstallDownloadSettings()` (`src/UI/PixieManagerSettings.m:1104`) hooks `SGModPage`'s
  `initWithTitle:intro:sections:footer:` and adds a row only when `title` equals `"Vitrine"` (line 1089); it falls
  back to embedding an entry into EeveeSpotify's settings view controller. `SAPCreateDownloadsSettings()` and
  `SAPCreateLyricsSettings()` are exported factories for explicit host rows. Vitrine's `Shared/Pixie` has no
  settings-page file; the engine draws its own pages.
- Host preferences: Vitrine `Shared/Pixie/PixieDownloads.m` forces three Spotify remote-download flags when Pixie
  is loaded (`ios-feature-remotedownloads-ui.enable_remote_downloads`,
  `ios-feature-remotedownloads-offline2.enable_manager`, `...enable_all_devices`) and the Offline access switch
  flag when `SAPOfflineBackupPatched()` is true; explicit All-flags overrides still win (`SGRegisterFlagForcer(NO, …)`).
- PwEevee host UI: `tweak/Sources/Shared/Downloads/DownloadsSettings.m` (620 lines) builds its own `SGModPage`
  (glass status card, current track/album/check/cancel, key mode, quota/device actions, status, diagnostics,
  downloaded files, local-playlist downloads, Pixie link) and talks to the companion only through the
  `SAPPwEeveeBridge` ObjC class (`DownloadsBridge.m`, runtime lookup, never linked; on-demand `dlopen` repair).

### 5.11 Dependencies, helpers and app-level changes

- The companion is one Mach-O dylib, install name `@rpath/SpotifyAudioProbe.dylib`, built with
  `-fvisibility=hidden`, ObjC ARC, C11, arm64, minimum iOS 15.0; Swift share bridge object linked in for
  v1.4/v1.5; links `-lsqlite3 -lz -lm` plus AudioToolbox, AVFAudio/AVFoundation, Foundation, UIKit, CoreGraphics,
  CoreMedia, Network, ImageIO, QuartzCore, LinkPresentation, Security, MessageUI, UniformTypeIdentifiers
  (`tools/build_vitrine_9190.py`, `companion_build.py`). **[verified-static]**
- App-level changes: signed main executable replacement with guarded patches and entitlement-preserving ad-hoc
  signature; new load dependency/imports; embedded `SpotifyAudioProbe.dylib`; `PixieExportLicenses/M4A-NOTICES.md`
  at app root; Vitrine also checks/pins CydiaSubstrate dependency of its tweak when present; PwEevee pipeline
  ensures every Mach-O has `LC_UUID` and re-signs payload dylibs. No Pixie extension, widget, appex or daemon is
  required. **[verified-static]**
- Runtime dependencies: exact Spotify executable UUID/version/build (profile build) or generic launch identity
  (generic build); Spotify's internal classes/selectors/services present; Spotify account/server responses;
  host tweak for account-attributes hook, UI row, artist header and optional offline lyrics; Eevee/PwEevee host
  for authentication headers (Vitrine resolves `SGSpclientHeaders`). Export additionally needs usable offline keys
  and   complete cache files (`NativeDownloads/README.md`). **[verified-static]**

## 6. Lineage differences and what is source vs binary

### 6.1 PIXIE-L1 (Vitrine 1.5) versus PIXIE-L2 (EeveeSpotify 1.4)

- Both share the same core design and 181 relative source paths; 98 of those shared files are byte-identical. **[verified-static]**
- Files present only in Vitrine 1.5 `src/` (23): `Catalog/AlbumMetadata.m` (split-out metadata parser),
  `Diagnostics/AVAudioHooks.m`, `Diagnostics/EncodedAudio.m`, `Diagnostics/SourceGraph.c`, `SupportLogExporter.{h,m}`,
  `SupportLogSerializer.m`, `Generated/GenericBuild.h`, `NativeCacheMapProfile.h`, `OfflineBackupPatch.h`,
  `OfflineLyricsPatch.h`, `Public/AlbumMetadata.h`, `EncodedAudio.h`, `OfflineBackup.h`, `OfflineLyrics.h`,
  `PixieFeedback.h`, `SourceGraph.h`, `SupportLog.h`, `Spotify/AccountAttributes.{h,m}`, `Spotify/OfflineBackup.m`,
  `Spotify/RestrictionSetterShape.h`, `UI/PixieFeedback.m`. **[verified-static]**
- Files present only in Eevee 1.4 `src/` (5): `Generated/ExportSites.h`, `Generated/ShareCreationLayout.h`,
  `Spotify/OfflineLyrics.h` (1.4 header; 1.5 moved/renamed into `Public/OfflineLyrics.h`), and
  `UI/ArtistPageButton.{h,m}` (direct in-companion artist-page button; Vitrine instead injects via host
  `Native/Artist/ArtistDownloads.m` and `Redesigned/Artist/ArtistHeader.x`). **[verified-static]**
- Tools only in Vitrine 1.5 (27): target discovery/selection (`select_target.py`, `discover_target.py`,
  `compare_patterns.py`, `target_patterns.py`, `generate_patterns_*.py`, `macho_text.py`, `cave_allocator.py`),
  code-shape patchers (`patch_restriction_guard.py`, `patch_key_request_shape.py`, `key_request_shapes.json`,
  `patch_offline_access_default.py`, `patch_offline_backup_default.py`, `patch_lyrics_offline_cache.py`),
  export-port patch set (`patch_export_port.py`, `patch_export13/14/15.py`, `patch_export_boundaries.py`,
  `patch_media_*.py`, `patch_aesblock.py`, `patch_aesctr.py`, `build_export_port.py`), `build_vitrine_9190.py`,
  `fix_sideload_dependencies.py`, `validate_vitrine_9190.py`. Tools only in Eevee 1.4 include `build_eevee_9192.py`,
  `companion_build.py`, `rebuild_companion.py`, `verify_eevee_9192.py`, `validate_eevee_9192.py`, `patch_export.py`,
  `export_headers.py`, `generate_export_headers.py`, `package_lyrics_viewer.py`, `strip_stale_signature.py` and the
  `tools/port/` helper set. **[verified-static]**
- Feature delta in 1.5: multi-version target discovery and generic code-shape builds; Offline Backup patches and
  UI/flow; offline lyrics rewrite + host store/bridge; support-log serializer/exporter; account-attributes rewrite
  export; restriction guard by code shape; key-request-shape patch; Pixie feedback banner; refreshed export
  porting scripts; additional diagnostics/source graph. 1.4 has direct artist page button, its own target
  manifests for 9.2.0/9.2.2, Swift native share, export, library manager and devices. **[verified-static]**

### 6.2 PIXIE-L1/L2 versus PIXIE-L3 (PwEevee trimmed 1.2)

- PIXIE-L3 has 53 `src/` files: 18 files match a Vitrine 1.5 file by basename and hash; 14 basenames are unique to
  PwEevee (`AudioProbeUI.m`, `BuildStamp.{h,m}`, `Diagnostics.m`, `DownloadCompatibility.m`, `Features.h`,
  `NativeOffline.m`, `NativeProfile.h`, `OfflineDevices.m`, `ProbeStubs.{c,m}`, `PwEeveeBridge.m`, `SupportLog.m`,
  `TrackDownload.m`); the remaining shared names have diverged content. **[verified-static]**
- Removed from PwEevee's copy (per its README and file list): built-in settings screens, AudioToolbox import
  redirect/AVFoundation hooks/WAV capture, jailbreak DEB support, plus all current 1.4/1.5 modules for
  `Export/`, `Library/`, `Playlists/`, `Downloads/` artist sessions, `Artwork/`, `Catalog/`, `Diagnostics/` journal
  suite subset, `Generated/` identity (replaced by `NativeProfile.h`) and `UI/` (host tweak draws its page).
  `ProbeStubs.*` answers diagnostics; `PwEeveeBridge.m` exposes the 17-method `SAPPwEeveeBridge` protocol
  (`interfaceVersion == 2`); `BuildStamp.m` prints version/codename. **[verified-static]**
- PwEevee adds a second verified profile for Spotify 9.2.4 (setter `0x104dc5bec`, padding cave `0x100023f00`,
  key call window `0x10643c454`/call site `0x10643c460`, state base `0x340`, no native trace) alongside the 9.1.90
  profile (setter `0x101d1debc`, cave `0x100023f00`, key window `0x103594f54`/site `0x103594f60`, state base `0x2b0`,
  trace on). Taurus's copy keeps only the 9.1.90 profile and `TaurusBridge.m`. **[verified-static]**
- PwEevee's 22 compiled units are listed in `tools/build_downloads.py` (`SOURCE_FILES`); the remaining `src/`
  files are headers. PIXIE-L3 has no test suite in its own tree; PwEevee has `harness/downloads` (two host
  programs plus `test_verification.py`, 4 Python tests) and `tools/verify_downloads.py`. **[verified-static]**

### 6.3 Compiled artifacts and source correspondence

| Artifact | Embedded companion / version evidence | Source correspondence |
|---|---|---|
| `~/Downloads/PwEevee-3.6.2.ipa` (SHA-256 `f6ded79bb52ebeb66274c34d5d71ddda20589033e4ba252fd97cfa5918cba0d0`; Spotify 9.2.4/920402656; min iOS 16.1) | `Payload/Spotify.app/Frameworks/SpotifyAudioProbe.dylib`, 536,992 bytes, SHA-256 `89b136712a3c8f64795dfaefe276c0826ae7051b1e3df8df8a9c7f060c835562`; strings include `PwEevee Downloads 3.6.2`, `SAPPwEeveeBridge` | Matches PIXIE-L3 source tree and checked-in 9.2.4 generated headers; the exact build can be rebuilt with `tools/build_downloads.py --dylib-only` after setting version macros (original dylib itself is a compiled artifact; rebuild reproducibility not executed here) **[verified-static]** |
| `~/Downloads/SpotifyIPAs/EeveePrebuilt-Unpatched_bab99bf-9.2.2.ipa` (SHA-256 `486645eb31b3cb619eab9ef99f45cf165d30c18afdc0b5bf49c7fc51228ac2e6`; Spotify 9.2.2/920202587; min iOS 15.0) | `SpotifyAudioProbe.dylib`, 2,233,584 bytes, SHA-256 `86346a11c3715dc6ab5eec9d74d85a2b9943d572f4b023f5e2e00cb13596b86b`; strings `9.2.2-v1.4-eevee-7.5.0-tg-build001`, `eevee-7.5.0-920-pixie-1.4-tg-build001`; `PixieExportLicenses/M4A-NOTICES.md` (1,308 bytes) | EeveeSpotify `NativeDownloads` contains 1.4 source and a 9.2.2 target (UUID `bedf0071…`), but the local Eevee tree is `control` 7.5.1, has no `.git`, and provenance names Eevee 7.5.0 and 9.2.0; the exact IPA build (filename hash `bab99bf`, `tg-build001`) is not proven identical to this snapshot **[verified-static for contents; unknown for exact commit match]** |
| `~/Downloads/Taurus v0.60.6.ipa` (SHA-256 `6928cdfdad92a400534ee2ce91d0b8263a9fd405e9fac626867bca9502d2bcb7`; Spotify 9.1.90/919002269) and `Desktop/PwEevee UI's/9tmvx3.ipa` (same SHA-256; also `SpotifyIPAs/9.1.90-base-modded.ipa`) | `SpotifyAudioProbe.dylib`, 537,296 bytes, SHA-256 `bccc52a472424dad76fa07c30b8c852846def8d1dd7b4bbc7aaff2433a320cd4`; Pixie strings present | Taurus `extension/Downloads` is the trimmed v1.2 copy with `TaurusBridge` and 9.1.90 profile; the IPA is the Taurus build, not a PwEevee/Spotium build. `9tmvx3.ipa` is therefore not a Pixie-1.5 or Spotium artifact **[verified-static]** |
| `git ls-remote` / source only for Vitrine | No Vitrine-built IPA or companion binary exists in the workspace or reference folders | PIXIE-L1 is source-only for this audit; `build_vitrine_9190.py` would produce a new IPA and is not run here **[verified-static]** |
| `outputs/Spotium-v4-test.ipa` (Spotify 9.2.4/920402656) | No `SpotifyAudioProbe.dylib` (probe extraction size 0); current Spotium tree has no Pixie directory or Downloads source | Spotium v4 has not yet integrated Pixie in source; this audit defines what must be integrated **[verified-static]** |

## 7. Spotify-version compatibility matrix

Evidence types: target profile checked in / discovered by `select_target.py` / code-shape generic build /
test-only patterns / documented device test. No runtime device test was done in this audit.

| Spotify version (build) | PIXIE-L1 Vitrine 1.5 | PIXIE-L2 Eevee 1.4 | PIXIE-L3 PwEevee/Taurus 1.2 | Evidence and limits |
|---|---|---|---|---|
| 9.1.78 / 9.1.88 | Unsupported/untested by current Vitrine README; old source only in historical ui-v4–v7 provenance (9.1.88) | Not in targets | Not supported | `docs/pixie.md`: builds before 9.1.90 get no offline-lyrics patch; README says not supported/tested. **[upstream-documented]** |
| 9.1.90 (919002269, UUID `fbce22c17e1b3e0d9be866ff9291943e`) | Checked-in target profile `targets/spotify-9.1.90.json` (`pixie_version 1.5`, 92 sources); `select_target.py` selects it **[tested-local]** | Not in targets | Supported profile in `patch_native_restrictions.py` (`trace=True`), `patch_native_trace.py`; Taurus 0.60.6 IPA built with it | Vitrine docs: full feature path; Offline Backup on 9.1.90 not run on device; offline lyrics patch “run by hand” on 9.1.90 per docs. PwEevee README verified profile; PwEevee 3.6.2 not device-tested per release note. **[verified-static / upstream-documented]** |
| 9.2.0 (920002054, UUID `b49e7578…`) | No checked-in target; README “likely works”; patterns not provided | Checked-in target `targets/spotify-9.2.0.json` (84 sources, Pixie 1.4) | Not supported | Source manifest stored; no device result in inspected docs. **[verified-static for target; unknown runtime]** |
| 9.2.2 (920202587, UUID `bedf0071…`) | No checked-in profile; `targets/patterns-9.2.2.json` diagnostic catalog; target discovery documented to run | Checked-in target `targets/spotify-9.2.2.json` (84 sources, Pixie 1.4); prebuilt IPA exists | Not supported | Vitrine `docs/pixie.md` reports physical-device test on 2026-12-06 with discovered profile: test track reported downloaded after two state reports. Eevee prebuilt IPA binary carries `9.2.2-v1.4-eevee-7.5.0-tg-build001`. **[device-verified upstream for Vitrine flux; artifact verified]** |
| 9.2.4 (920402656, UUID `d7a6a3ae1b3a3f7c9f9029d39340d28e`) | No checked-in target; in this audit `select_target.py` on `com.spotify.client_v9.2.4_und3fined.ipa` exited 0 and wrote discovered profile `discovered-spotify-9.2.4-d7a6a3ae…` (9,000 bytes) **[tested-local]**; docs report device test 2026-12-06; Offline Backup built/checked address-by-address per docs | Not in targets | Checked-in profile in PwEevee `patch_native_restrictions.py`; `PwEevee-3.6.2.ipa` built | PwEevee README says verified; release notes say untested on device. Vitrine docs say device test confirmed download reporting and account-attributes rewrite on 9.2.4; offline playback/export/other flows not proven. **[verified-static / tested-local select_target / device-verified upstream]** |
| 9.2.6 | No checked-in profile; `patterns-9.2.6.json` diagnostic catalog; docs: remote-download flags tested only on 9.2.6 in another Pixie build | Not in targets | Not supported | `docs/pixie.md` lines 175. **[upstream-documented]** |
| 9.2.8 (Chroma 1.3.0 target; UUID per clean IPA `2a0f170d0bcb30119aa4c7830f500060` as reported by failed discovery) | `select_target.py` on `com.spotify.client_v9.2.8_und3fined.ipa` exited **3** in this audit: discovery failed (`stream-key function: expected one candidate, found 0`) → pipeline falls back to `--generic` code-shape build; export/native trace/profile diagnostics off; offline access/backup default, key-request shape, restriction guard, offline lyrics attempted by shape | Not in targets | Not supported (only 9.1.90/9.2.4) | `docs/pixie.md`: code-shape build was run on a phone with 9.2.8; known issue opening Offline Backup page hangs on 9.2.8 (`SPTCosmosResolver` queue/main-thread deadlock, cause unknown); export row says unavailable. Generic build's launch check requires exact executable UUID and patched key-request arg. **[tested-local select_target / upstream-documented]** |
| 9.2.10 (UUID per docs `822de92a98b6334d9b6b32553faa105b`) | README current target; generic code-shape build; commit `6a8d9a5` fixed builds and Offline Backup defaults for 9.2.10; docs: “builds and finds every patch it applies… has not been launched” | Not in targets | Not supported | `docs/pixie.md` lines 117–124, 200–204. **[upstream-documented]** |
| Other builds | `select_target.py`/discovery requires known patterns; code-shape fallback only for the patches whose shapes are found; any missing shape skips that patch with warning | Targets fixed to 9.2.0/9.2.2 | Exits 3 (build without Downloads) | `tools/build_vitrine_9190.py --generic`, `tools/build_downloads.py` exit 3. **[verified-static]** |

**Proven compatibility caution.** A target profile or discovery success proves only that the guarded patch sites, UUID,
build identity and generated headers were found; it does not prove that offline playback, export, playlist/artist
services, or another Spotify build sharing the same version string behaves correctly. `docs/pixie.md` says the
launch check does not validate `SpotifyShared.framework` UUID. The 9.2.6 remote-download flag test and 9.2.8/9.2.10
builds are explicitly narrower than the 9.2.2/9.2.4 device tests. **[upstream-documented]**

## 8. Source → build → patch → compiled → IPA → runtime traces

### 8.1 Vitrine Pixie 1.5 (PIXIE-L1)

1. **Select target:** `scripts/pipeline.sh` (when `--pixie`; `PIXIE=1` in `make release/install`) runs
   `vendor/vitrine-pixie/NativeDownloads/tools/select_target.py <ipa> --profile-out out/.pixie-target.json` before
   the tweak build. Exit 0 writes a checked-in profile (9.1.90) or a discovered profile (e.g. 9.2.4); exit 3 sets
   `PIXIE_GENERIC=1`; other exit stops the build. **[verified-static]**
2. **Build tweak and extensions:** normal Vitrine pipeline builds `tweak` (`gmake clean package`), Live Activity,
   App Group shim, addon, icons, App Intents metadata, and injects with `cyan`; `--pixie` is applied **after** this
   IPA exists because the builder requires `Payload/Spotify.app/Frameworks/spotifyglass.dylib`. **[verified-static]**
3. **Patch and compile companion:** `tools/build_vitrine_9190.py <ipa> [--generic] --output <out>` reads the
   Spotify executable and Info.plist; verifies target version/build/UUID for profile mode; runs guarded patchers in
   order: audio import redirect (`patch_imports.py`) + key request (`patch_key_request_mode.py`), native trace,
   audio export port, offline access/backup default pair, offline lyrics cache; then restriction guard last.
   Generates headers into a temporary directory (`BuildIdentity.h`, `TargetProfile.h`, `NativeCacheMapProfile.h`,
   `ExportLayout.h`, `CacheStorageLayout.h`, `NativeTracePatch.h`, `ExportObservationV2Patch.h`,
   `ExportMediaUnsealPatch.h`, `NativeRestrictionsPatch.h`, `OfflineLimits.h`, `GenericBuild.h`,
   `OfflineBackupPatch.h`, `OfflineLyricsPatch.h`). Compiles `NativeShareBridge.swift` to an object and clang-links
   the 92 companion sources into `SpotifyAudioProbe.dylib` (arm64, iOS 15.0, hidden visibility, sqlite3/z/math,
   frameworks listed above), ad-hoc signs it. Signs the patched Spotify executable preserving entitlements,
   validates with `dyld_info`, rewrites the IPA without the old companion and adds `PixieExportLicenses/` notices.
   **[verified-static]**
4. **Runtime:** dyld loads the companion (dependency/import added; generic build adds load dependency via
   `patch_imports.add_companion_dependency`); `PixieBootstrap.m` constructor initializes diagnostics, offline flags,
   offline config, offline backup, native offline adapter, track downloader, export observer; posts UI/share
   installation on main queue; `SAPInstallDownloadSettings()` hooks `SGModPage` title `"Vitrine"` or falls back to
   Eevee settings; host `Shared/Pixie/PixieDownloads.m` constructor forces flags; host AdNetwork calls attribute
   rewrite; player/artist menus call exported functions via `dlsym`; lyrics bridge handles offline lyrics when
   `SAPOfflineLyricsPatched`. **[verified-static]**
5. **Host files:** `docs/pixie.md` describes all flows and update procedure; `tweak/Sources/Shared/Pixie/`
   (`PixieDownloads.{h,m}`, `OfflineLyrics.x`, `OfflineLyricsStore.swift`), `tweak/Sources/Native/Player/PlayerDownload.x`,
   `tweak/Sources/Redesigned/Player/PlayerMenu.m`, `tweak/Sources/Native/Artist/ArtistDownloads.m`,
   `tweak/Sources/Redesigned/Artist/ArtistHeader.x`, `tweak/Sources/Shared/AdBlock/AdNetwork.x`,
   `tweak/Sources/Shared/Lyrics/KaraokeSource.x` + `Lyrics.h`, language tables, `scripts/check-languages.py`.
   **[verified-static]**

### 8.2 EeveeSpotify Pixie 1.4 (PIXIE-L2)

1. Target JSON (`targets/spotify-9.2.0.json` or `spotify-9.2.2.json`, 84 sources) selected via
   `PIXIE_TARGET_PROFILE` / `pixie_target.py`.
2. `tools/build_eevee_9192.py` (calls `build_native_share.py`, `companion_build.py`): patches audio imports to the
   companion, key request mode, native trace, export (`patch_export.py`), offline lyrics cache; compiles companion
   with same frameworks/sqlite3/z/Swift share bridge; preserves/re-signs Spotify executable entitlements; replaces
   executable, embeds companion and notice folder; checks ZIP. **[verified-static]**
3. Host: EeveeSpotify tweak (GPL-3.0) calls Pixie via `dlsym`/classes (`SAPCreateDownloadsSettings`,
   `SAPUpdateArtistDownloadsExternal`, `SAPArtistURIForHeader`, `SAPStartupReport`, `EeveePixieLog`);
   `PixieAuthentication.swift` captures spclient headers; `PixieCustomizeRewrite.swift`; Swift/ObjC artist hooks.
   **[verified-static]**
4. IPA: `EeveePrebuilt-Unpatched_bab99bf-9.2.2.ipa` matches the 9.2.2 target family at the binary-string level;
   exact source commit for `bab99bf`/`tg-build001` is not recorded in the local tree. **[verified-static / unknown]**

### 8.3 PwEevee/Taurus trimmed Pixie 1.2 (PIXIE-L3/L3T)

1. `scripts/pipeline.sh` in PwEevee runs `extension/Downloads/tools/build_downloads.py <ipa> --out-ipa out/.downloads-base.ipa --out-dylib out/SpotifyAudioProbe.dylib` before building the tweak unless `--no-downloads`. Exit 0 means patched; exit 3 means unsupported profile → build continues without Downloads; other errors stop. **[verified-static]**
2. `build_downloads.py` checks version/UUID against `PROFILES` (9.1.90, 9.2.4); writes generated `NativeRestrictionsPatch.h`, `NativeKeyModePatch.h`, `NativeProfile.h`, `OfflineLimits.h`, `NativeTracePatch.h` into `src/`; runs restriction patch and key-request patch (9.1.90 also native trace); compiles 22 units with `xcrun --sdk iphoneos clang -dynamiclib -arch arm64 -target arm64-apple-ios15.0 -fobjc-arc -O2 -fvisibility=hidden -DSAP_ENABLE_WAV_CAPTURE=0 -DPWEEVEE_VERSION=…`, frameworks AudioToolbox/Foundation/UIKit/AVFAudio/CoreGraphics/AVFoundation/CoreMedia/Network, install name `@rpath/SpotifyAudioProbe.dylib`, ad-hoc codesign; writes patched IPA. **[verified-static]**
3. Pipeline injects `SpotifyAudioProbe.dylib` beside `spotifyglass.dylib` with `cyan`; re-signs payload dylibs and ensures `LC_UUID`; runs `verify_downloads.py <out.ipa>` whenever Downloads is included. Verifier checks exactly one host app, Spotify executable profile/UUID, patched restriction entry/trampoline bytes, key-request patch bytes, optional trace points, companion load command, companion presence, and `SAPPwEeveeBridge` signature; `check-uuid.py` checks all Mach-O images. **[verified-static]**
4. Host: `tweak/Sources/Shared/Downloads/` looks up `SAPPwEeveeBridge` at runtime (`NSClassFromString`), never links the dylib; on-demand `dlopen` repair; host forces no flags itself (trimmed engine handles), page draws current-track/album/etc. Identity leak: `DownloadsUnavailableReason` names PwEevee releases and Spotify 9.1.90/9.2.4 specifically. **[verified-static]**
5. Taurus copy uses the same pipeline pattern with `TaurusBridge` and 9.1.90 only; Taurus 0.60.6 IPA contains that built companion. **[verified-static]**

## 9. Compiled-only gaps and source completeness

- **PIXIE-L1:** all source, tools, tests, target profile and generated headers for 9.1.90 are present. Missing at
  this snapshot: `SOURCE.md`'s referenced `patches/vitrine-pixie.patch`, `source-manifest.json`, and an up-to-date
  v1.5 provenance manifest (current files: stale v1.4 manifests). No checked-in target profiles for 9.2.0/9.2.2/
  9.2.4/9.2.6/9.2.8/9.2.10; those rely on discovery, diagnostic patterns or generic code-shape builds. No built
  v1.5 IPA was found locally. **[verified-static]**
- **PIXIE-L2:** source snapshot has 9.2.0 and 9.2.2 targets, generated headers, tools, tests, provenance with 620
  hashes. Missing: no README/build guide in `NativeDownloads/`; no local Git metadata to verify upstream commit
  `c211189…`; exact prebuilt IPA build string has `tg-build001`/Eevee 7.5.0 while control says 7.5.1; the 9.2.2
  target UUID in source is `bedf0071…` while the IPA was not re-verified here against that UUID (owned by IPA doc).
  **[verified-static / blocked]**
- **PIXIE-L3:** full source for companion + host page is present in `PwEevee-main`; the IPA's exact binary is a
  build output (not itself source). Export/library/playlist/artist engines and built-in settings are absent by
  design, not hidden binaries. Taurus copy is source-present too, with minor differences (`BuildStamp`, bridge,
  profiles, patched tools, README). **[verified-static]**
- **PIXIE-L3 PwEevee host:** downloaded-file browser advertises `Documents/Pixie Exports`; no writer for that folder
  exists in the PwEevee Downloads source. EeveeSpotify (bundled in the IPA) may provide export/UI through its own
  Pixie symbols, but that link was not traced here; treat as **[unknown]**.

## 10. Distinguishing Pixie from other download-related components

| Thing | What it is | Relationship to Pixie |
|---|---|---|
| **Pixie Download Manager** | Spotify offline-download enablement (patches, account/config rewrite, native service commands), manager/export/library/device/diagnostics engine; shipped as `SpotifyAudioProbe.dylib` (PIX-C05) | The subject of this document. Name "Pixie" comes from Glongq's Vitrine-Pixie / EeveeSpotifyReincarnated native-download implementation |
| **`SpotifyAudioProbe.dylib` name / "AudioProbe"** | Legacy companion dylib name and original diagnostics/audio-probe code inside Pixie (`Diagnostics/AudioProbe.c`, `EncodedAudio`, WAV capture macros) retained for symbol/load-name compatibility | Not a separate product. In PwEevee/Taurus trimmed builds the same dylib name carries trimmed Pixie; in Vitrine/Eevee it carries full Pixie. Release builds set `SAP_ENABLE_WAV_CAPTURE 0`; PwEevee removed audio hooks/WAV capture entirely. Do not infer "audio probe only" from the filename **[verified-static]** |
| **Taurus 0.60.6 / `9tmvx3.ipa`** | Taurus mod build on Spotify 9.1.90 containing the trimmed Pixie v1.2 engine (`TaurusBridge.m`, 9.1.90 profile) | Not the full Pixie 1.5 engine and not a PwEevee/Spotium IPA. Its `SpotifyAudioProbe.dylib` is Pixie-derived, not Chroma AutoMix or stock Spotify **[verified-static]** |
| **PwEevee 3.6.2 Downloads** | Trimmed Pixie v1.2 for 9.1.90/9.2.4 plus its own `Shared/Downloads` page and `PwEeveeBridge` | A Pixie integration, not an older independent engine; lacks current export/library/playlist/artist/UI modules **[verified-static]** |
| **EeveeSpotifyReincarnated Pixie v1.4** | EeveeSpotify's native-downloads fork of Pixie (Glongq), with export/UI/artist flows, 9.2.0/9.2.2 targets, Swift share/auth | Direct ancestor of Vitrine 1.5's source; different host integration and older version **[verified-static]** |
| **Chroma AutoMix helpers** (`SpotifyGlassAutoMix.dylib`, `SpotifyGlassAutoMix26.dylib`) | Chroma feature helpers weak-linking SonicKit/MusicKit for AutoMix | Unrelated to downloads or Pixie; no shared code or name **[verified-static]** |
| **Spotify stock Local Files / offline downloads** | Spotify's own local-file import/playback and offline cache service | Pixie drives stock offline downloads (not a stock Local Files replacement). Export reads Spotify's own offline cache. PwEevee's lossless module and Local Files feature are separate host features; Chroma Local Files share/tags is separate too **[verified-static]** |
| **Older PwEevee/Taurus download code** | None separate found in `PwEevee-main/extension/Downloads`; the README labels this engine Pixie v1.2 from Vitrine-Pixie. PwEevee lossless downloads live under `Shared/Lossless` | Do not count lossless/Pixie Exports browser as a second download engine; they operate on files/folders, not Spotify offline service commands **[verified-static]** |

## 11. Licensing, attribution and provenance

### 11.1 License chain and notices

- **Pixie copyright/license:** GPL-3.0. PwEevee and Taurus each include GNU GPL v3 text as
  `extension/Downloads/LICENSE-Pixie-GPL-3.0` (SHA-256 `3972dc97…`); Vitrine's root and
  `vendor/vitrine-pixie/LICENSE` are the same GPL-3.0 text (same hash). **[verified-static]**
- **Attribution chain:** `vendor/vitrine-pixie/SOURCE.md` says the NativeDownloads implementation evolved from
  **Glongq's EeveeSpotifyReincarnated extension** and was ported to Spotify 9.1.90/Vitrine; development and builds by
  OpenAI Codex under Glongq's direction; device testing by Glongq; base Vitrine 1.0.0-beta.16 pinned at
  `36d3b38ec39c0b8b696f1d2db026ca9e9939bf14`; Vitrine's existing code remains GPL-3.0. `provenance-ui-v4..v7.json`
  name upstream `https://github.com/SideloadLabs/EeveeSpotifyReincarnated` commit
  `c211189324145d20a032eabc83f886ff8b38798d` and maintainer Glongq. PwEevee README credits Glongq/Vitrine-Pixie
  (`https://github.com/Glongq/Vitrine-Pixie`); UI About row links that repo. Taurus README carries the same credit.
  **[verified-static]**
- **Vendored third-party:** `stb_vorbis.c` v1.22 by Sean Barrett (MIT option text in `M4A-NOTICES.md`, also
  public-domain alternative in source header); `vendor/M4A-NOTICES.md` states M4A uses Apple system
  AVFoundation/AudioToolbox AAC-LC and no external AAC encoder is distributed. Eevee 1.4's vendor adds LAME 4.0
  archive and MP3 license notices (`LAME-COPYING`, `MP3-LICENSES.md`); Vitrine 1.5 tree does not include LAME.
  **[verified-static]**
- **Host licenses:** Vitrine GPL-3.0 (root `LICENSE`, SHA-256 `3972dc97…`), PwEevee GPL-3.0, EeveeSpotify GPL-3.0,
  Taurus/spoti.pw/PolyForm lineage as recorded in their own trees. **Spotium workspace** root `LICENSE` is
  PolyForm Strict 1.0.0 (Required Notice: Copyright Vojtěch Škopek), while untracked `COMMERCIAL-USE.md` says
  GPL-3.0 and describes Pixie as a vendored GPL-3.0 component. `git status` shows `COMMERCIAL-USE.md` untracked and
  `LICENSE` unmodified at HEAD `031be5d`. This audit did not alter either file. **[verified-static]**

### 11.2 Provenance artifacts present and their limits

| Artifact | State |
|---|---|
| Vitrine `vendor/vitrine-pixie/SOURCE.md` | Says current snapshot Pixie Manager v1.4; references `patches/vitrine-pixie.patch` and `source-manifest.json` that are absent from the vendored copy; no explicit license line in SOURCE.md (LICENSE beside it is GPL-3.0) |
| Vitrine `provenance-pixie-v1.3.json` | Release `vitrine-b16-spotify-9.1.90-pixie-1.4`, 312 file hashes, `pixie_version: 1.4`; stale vs 361-file current v1.5 tree (204 src files) |
| Vitrine `provenance-ui-v4..v7.json` | 35 file hashes each, release `spotify-ui-v4..v7`, upstream EeveeSpotifyReincarnated commit `c211189…`, Spotify 9.1.88 UUID `f51dbd93…`; historical lineage evidence, not current manifest |
| Vitrine `verification.json` | Release `spotify-ui-v4`, 2026-10-19: 11 portable patcher checks, Apple Silicon ASan/UBSan host suite passed, real source IPA guards passed, UIKit RU/EN fixture passed; scope note says local rebuild/regression only, not a new physical-device test |
| EeveeSpotify `provenance-pixie-v1.4.json` | Release `eevee-spotify-9.2.0-pixie-1.4`, Spotify 9.2.0 UUID `b49e…`, Eevee 7.5.0, 620 file hashes (Pixie + Eevee source); exact prebuilt IPA build string has `tg-build001` and Eevee 7.5.0 despite tree control 7.5.1 |
| PwEevee/Taurus `LICENSE-Pixie-GPL-3.0` + README | Source-level attribution to Glongq/Vitrine-Pixie v1.2, trimmed changes listed in each README; no per-file manifest |
| Compiled IPA binaries | PwEevee 3.6.2, Taurus 0.60.6, Eevee prebuilt 9.2.2 carry compiled Pixie binaries; corresponding source is available for PwEevee/Taurus per extension/Downloads. Rebuilding `SpotifyAudioProbe.dylib` from the PwEevee snapshot or Vitrine/Eevee trees was not run in this audit (task is source audit), so bit-for-bit reproducibility is **[unknown]** |

### 11.3 Licensing blockers for Spotium v4

1. **GPL-3.0 Pixie cannot be distributed as part of a PolyForm Strict-licensed combined work.** Integrating Pixie
   source requires the distributed combined work (or at minimum a clear, GPL-compliant separation with complete
   corresponding source and notices) to satisfy GPL-3.0. Spotium's `LICENSE` vs `COMMERCIAL-USE.md` conflict must be
   resolved by the project before release; this audit records it and does not change licensing files. **[blocked]**
2. **Attribution and notices must travel:** carry GPL-3.0 license text, Glongq/Vitrine-Pixie (and upstream
   EeveeSpotifyReincarnated) credit, `M4A-NOTICES.md`, `stb_vorbis` notice, and a provenance record of local
   modifications. **[verified-static]**
3. **No license grant for compiled Chroma binaries/assets:** Pixie source is GPL-3.0 and independent; do not treat
   Chroma's compiled dylibs as a source substitute or merge them into Pixie. **[verified-static]**

## 12. Tests and validation — what exists and what ran here

### 12.1 Existing test assets

- **PIXIE-L1 Vitrine:** `tools/test.py` runs **67 host fixtures** (`python3 tools/test.py --list | wc -l` = 67),
  organized by suites (library, export, diagnostics, devices, transport, catalog, audio, config, session, playlists,
  packaging, etc.); `tests/` has 9 Python scripts (`cave_allocator.py`, `compare_patterns.py`,
  `discovered_targets.py`, `native_trace_patch.py`, `offline_backup_patches.py`, `offline_success_layout.py`,
  `sideload_dependencies.py`, `signing_metadata.py`, `test_offline_library_package.py`);
  `tools/test_settings_ui.py`, `tools/test_audio_export.py`, `tools/test_m4a_export.py`,
  `tools/test_ogg_artwork.py`, `tools/test_native_restrictions.py`, `tools/test_export_artwork_cache.py`,
  `tools/validate_vitrine_9190.py`. `tests/README.md` states native fixtures need Apple Silicon macOS + full Xcode
  and use ASan/UBSan by default; compile-only UI fixtures need simulator toolchain; none of this proves live Spotify
  service, device registration, actual download completion, offline playback or signing. **[verified-static]**
- **PIXIE-L2 Eevee:** `tools/test.py` runner, `tools/test_*.py`, `tests/*.m/.swift/.c/.py`, `validate_eevee_9192.py`,
  `verify_eevee_9192.py`, `tests/export_patch.py`, `tests/lyrics...`; `tests/README` absent. Same controlled-host
  nature; not run here. **[verified-static]**
- **PIXIE-L3 PwEevee:** `harness/downloads/{main.m, bridge_test.m, build.sh, test_verification.py, README.md}`;
  `tools/verify_downloads.py` verifies a built IPA; `harness/downloads/build.sh` compiles two host programs against
  the real `WireProto.m`, `Premium.m`, `Protobuf.m`, `DownloadsBridge.m`; `python3 -m unittest discover -s
  harness/downloads -p 'test_*.py'` tests verifier metadata. **[verified-static]**
- **Taurus:** no separate tests in `extension/Downloads`; readme documents same build/verify flow as PwEevee
  (verify_downloads.py present). **[verified-static]**

### 12.2 Commands actually run in this audit

Environment: macOS 26.7.3, **x86_64** (`uname -m` = `x86_64`), so Apple-Silicon-only binaries cannot run.

| Command (cwd) | Result |
|---|---|
| `python3 tools/select_target.py <9.1.90-clean.ipa> --profile-out /tmp/pixie-9190-profile.json` (Vitrine `NativeDownloads`) | exit 0; selected checked-in `targets/spotify-9.1.90.json` **[tested-local]** |
| `python3 tools/select_target.py <com.spotify.client_v9.2.4_und3fined.ipa> --profile-out /tmp/pixie-924-profile.json` | exit 0; printed `discovered:d7a6a3ae1b3a3f7c9f9029d39340d28e`; wrote 9,000-byte discovered profile with `pixie_version 1.5` and generated native fields; stderr notes unavailable diagnostics (queue flags, audio source graph, test-only provider lookup) **[tested-local]** |
| `python3 tools/select_target.py <com.spotify.client_v9.2.8_und3fined.ipa> --profile-out /tmp/pixie-928-profile.json` | exit 3; "Automatic target discovery failed: stream-key function: expected one candidate, found 0"; no unique target; candidate diagnostics printed; generic fallback path applies **[tested-local]** |
| `python3 tests/compare_patterns.py` | 4 tests, OK **[tested-local]** |
| `python3 tests/offline_success_layout.py` | 11 tests, OK **[tested-local]** |
| `python3 -m py_compile tools/*.py tests/*.py` | exit 0 **[tested-local]** |
| `python3 tests/offline_backup_patches.py` (no executables supplied) | printed usage help, did not execute patch checks on binaries **[not a pass]** |
| `python3 tests/cave_allocator.py` (no executables supplied) | printed usage help **[not a pass]** |
| `python3 tests/native_trace_patch.py` | failed to run its generated ARM64 fixture on this host: `OSError: [Errno 86] Bad CPU type in executable` **[blocked on host arch]**; generated temp outputs removed after test |
| `python3 tools/test.py --list` | 67 fixtures listed; fixtures not executed (need Apple Silicon macOS + Xcode per README) **[not run]** |
| `python3 -m unittest discover -s harness/downloads -p 'test_*.py'` (PwEevee-main) | 4 tests, OK **[tested-local]** |
| Read-only `unzip -p`/`plutil`/`strings`/`shasum` on reference IPAs | verified versions, companion hashes/sizes/strings and notice folder as listed in §6.3; originals untouched **[verified-static]** |
| Tree digests, file counts and comparisons in §2/§6 | computed from source trees with `find`, `shasum`, Python hashing **[verified-static]** |

**Not tested here:** live Spotify downloads/offline playback, export playback on iPhone, share sheet, device-slot
server calls, account attributes rewrite, offline backup/lyrics SQLite writes, UI rendering, signing/install on a
device, full Vitrine/Eevee/PwEevee builds, and any Apple-Silicon host fixture. Upstream device observations (2026-12-06
for 9.2.2/9.2.4, code-shape 9.2.8 phone run, 9.2.10 build-only) are documentation claims, not repeated here.

## 13. Integration notes for Spotium v4 (recommendations grounded in this audit)

These are recommendations for the main Phase 5 integration; no Spotium source was changed by this subagent.

1. **Choose one engine lineage.** PIXIE-L1 (Vitrine 1.5, GPL-3.0) is the only available source with the full current
   feature set (export M4A/Ogg, library manager, artist/playlist flows, devices, diagnostics, offline backup/lyrics,
   discovered 9.2.4 profile, generic 9.2.8 build). PIXIE-L3 (PwEevee trimmed 1.2) matches Spotium's current 9.2.4
   baseline and has a ready host page/bridge but lacks export/library/artist/playlist/built-in UI, cannot build on
   Chroma's 9.2.8 target, and duplicates the engine if both are kept. If Spotium v4 is to become the Chroma 1.3.0
   successor while preserving Pixie functionality, integrating L1 (or upgrading L3 to L1) is the coherent path;
   keeping both copies would create two download managers. **[verified-static]**
2. **Make it required by default, with honest fallback.** Unlike Vitrine's `PIXIE=0` default, Spotium should run
   Pixie patching/build by default and fail or clearly mark the build when it cannot be applied; a `--no-pixie`
   escape can exist for diagnosis, but the product default must include Pixie. On 9.2.8 the generic build works with
   only code-shape patches (export off, Offline Backup known hang); the pipeline must not claim export or full
   parity there. **[verified-static]**
3. **Host integration required beyond the companion:** add a Mod Settings row via
   `SAPCreateDownloadsSettings()` lookup (do not rely on the `"Vitrine"` title hook), wire
   `SAPRewriteOfflineAccountAttributes` / 304 replay / `SAPOfflineBackupPatched` remote-config forcing into Spotium's
   `Shared/AdBlock/AdNetwork.x` (currently it has none), force the download feature flags with
   `SGRegisterFlagForcer(NO, …)` only when Pixie is loaded, expose player/artist entry points
   (`SAPDownloadTrackReporting`, `SAPShowArtistDownloads`, `SAPReadTrackOfflineState`) where Spotium's menus allow,
   and decide whether to port Vitrine's offline-lyrics host bridge (Spotium has the needed
   `SGLyricsEnabled`, `SGLyricsOrder`, `SGLyricsFetch`, `SGLyricResult` shapes and `SGImportedLRCFiles`, but lacks
   `SGLyricsRestoreKept`, `SGLyricsNoteTrackNames`, `SGSpicyLyricsKeySet`, `SGPrefsWriteUnmemoized` and related
   helpers; that port requires adaptation, not a blind copy). **[verified-static]**
4. **Build/verification tooling:** preserve the guarded patchers, target selection/discovery, generic code-shape
   path, generated headers, companion compile (including Swift share bridge and sqlite3/z/frameworks), entitlement-
   preserving signing, notice embedding (`PixieExportLicenses/M4A-NOTICES.md`), and a post-build verifier that checks
   UUID/version, patched bytes, load command, companion symbols and notices. Add Spotium-specific tests for source
   presence, line/gate checks, target selection and verifier behavior. **[verified-static]**
5. **Licensing first:** do not publish a Spotium build containing Pixie until the PolyForm Strict `LICENSE` vs
   GPL-3.0 `COMMERCIAL-USE.md` conflict is resolved and GPL-3.0 source/notice obligations are met. Keep Pixie's
   LICENSE, `M4A-NOTICES.md`, `stb_vorbis` notice and attribution to Glongq/Vitrine-Pixie and
   EeveeSpotifyReincarnated. **[blocked]**
6. **Documentation truthfulness:** record 9.2.4 as discovered-profile (device-verified upstream, not tested in this
   session) and 9.2.8 as generic code-shape without export (with known Offline Backup hang) until device tests are
   run; do not reuse 9.1.90 or 9.2.4 profile addresses for 9.2.8. **[verified-static]**

## 14. Unknowns and open questions

1. **PwEevee `Documents/Pixie Exports` writer:** the host browser references it, but PwEevee's trimmed
   `extension/Downloads` has no export code. Whether the bundled EeveeSpotify 7.5.x dylib in `PwEevee-3.6.2.ipa`
   provides a Pixie export/host path to that folder was not established. **[unknown]**
2. **Exact Eevee prebuilt source revision:** `EeveePrebuilt-Unpatched_bab99bf-9.2.2.ipa` uses `tg-build001` /
   Eevee 7.5.0 strings; local tree is 7.5.1 with no Git history. Whether its companion matches the local
   `NativeDownloads` byte-for-byte after rebuild is unverified. **[blocked]**
3. **Vitrine 1.5 actual IPA:** no built Vitrine v1.5 IPA exists locally; device claims come from docs dated
   2026-12-06 (9.2.2/9.2.4) and a 9.2.8 phone run; 9.2.10 has not been launched per docs. **[upstream-documented]**
4. **Upstream repository state:** `Glongq/Vitrine-Pixie` itself was not fetched in this audit; source reports
   `My-Name-Is-Jeff/vitrine` base at `36d3b38…` and SideloadLabs upstream commit `c211189…`. License and attribution
   chain is documented locally; external repo identity was not re-verified online. **[unknown]**
5. **Exact 32-bit/64-bit offsets and discovery for unlisted builds:** only 9.1.90 checked-in profile and discovered
   9.2.4 profile were verified here; other builds depend on code-shape patches whose shape matching was not run on
   real executables in this audit. **[not tested]**
6. **Spotium license resolution:** which license will govern the combined Spotium v4 distribution (GPL-3.0 per
   `COMMERCIAL-USE.md` or PolyForm Strict per tracked `LICENSE`) is a project-owner decision and a release blocker.
   **[blocked]**

## Phase 5 implementation addendum (21 December 2026)

Pixie 1.5 is now integrated into Spotium as a required feature (source-vendored at
`vendor/vitrine-pixie/`, built into the tweak, applied by default and verified by
`scripts/verify-pixie.py`). The integration design, host files, compatibility matrix and known gaps
are in `docs/detailed/research-and-evidence/pixie/pixie-integration-architecture.md` and
`docs/detailed/spotify-compatibility/spotify-compatibility-matrix.md`; the verification record is in
`outputs/phase5-completion-report.md`. The audit findings above remain unchanged; where this
addendum differs from an earlier implementation note, the addendum reflects the Spotium build.
