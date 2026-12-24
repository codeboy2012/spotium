# Pixie Download Manager — Spotium v4 integration architecture

Date: 21 December 2026. Phase 5 implementation record. Status labels: **[tested-local]** (command
run in this session), **[verified-static]** (source/build read directly), **[upstream-documented]**
(stated by upstream, not re-run here), **[blocked]**, **[unknown]**. No iOS device, signing,
installation or runtime observation was performed.

## 1. Decision and shape

Pixie Download Manager is a **required Spotium v4 feature**. It is one engine, not a separate app
and not a second download engine: the vendored **Pixie 1.5** companion (`vendored at
vendor/vitrine-pixie/`, GPL-3.0) is compiled by the upstream builder into
`Payload/Spotify.app/Frameworks/SpotifyAudioProbe.dylib`, and Spotium's tweak
(`spotifyglass.dylib`) talks to it through exported C entry points looked up at runtime. Every
`scripts/pipeline.sh` build applies Pixie and verifies it unless `--no-pixie` / `PIXIE=0` is given
for a diagnostic build; that build is explicitly labelled incomplete.

The host integration follows Spotium's layers and conventions: Core <- Settings <- Shared <-
Native | Redesigned <- App. No new layer crossings were added (`scripts/check-layers.sh` passes).
The engine's own settings controller is reused instead of re-drawing a fake download page, and
the existing native download service (Spotify's offline store) remains the single storage engine.

## 2. End-to-end build flow

```
$IN (decrypted Spotify IPA, read-only)
  │
  ├─ scripts/verify-foundation.py --mode v4          (unchanged fail-closed gate)
  ├─ select_target.py $IN --profile-out .pixie-target.json
  │     exit 0 → target profile (checked-in 9.1.90 or discovered 9.2.4 d7a6a3ae…)
  │     exit 3 → pipeline refuses this unsupported target (no profile; fail-closed). Generic
  │              code-shape patching exists only as a direct builder/harness diagnostic and is
  │              never a pipeline fallback.
  │     other  → stop build
  ├─ Pixie source preflight before foundation check; input SHA-256 recorded in report
  ├─ Theos tweak build → tweak/packages/com.spotipw_<version>_iphoneos-arm.deb
  │     (includes Shared/Pixie host bridges, OfflineLyrics.x, OfflineLyricsStore.swift, sqlite3)
  ├─ extension/AppGroups/cyan injection → $OUT
  ├─ icons + App Intents metadata → $OUT
  ├─ build_vitrine_9190.py in a staged copy [--generic diagnostic only] --output …
  │     generates BuildIdentity/TargetProfile/GenericBuild/Offline*Patch headers in a temp dir,
  │     compiles 92 companion TUs (9.1.90 profile; companion_sources()) into
  │     SpotifyAudioProbe.dylib with -fvisibility=hidden, applies executable patches with
  │     signature preservation, embeds PixieExportLicenses/M4A-NOTICES.md and
  │     PixieExportLicenses/GPL-3.0.txt, prints JSON report
  ├─ scripts/pixie-report.py out/.pixie-build.log -o out/.pixie-report.json --input-sha256 …
  ├─ scripts/verify-pixie.py $OUT --report out/.pixie-report.json
  ├─ mv -f $WORK_OUT → $OUT; staging directory/profile/report/log cleaned on exit/failure
  └─ [install.sh only if --install]
```

Pixie application or verification failure deletes the candidate output; an IPA named as a
Spotium v4 build is never silently left without the required engine.

`build_vitrine_9190.py` is the upstream tool with only the documented build-identity adaptation:
`SAP_BUILD_REVISION` is `spotium-<version>-spotify-<build>` and `SAP_SPOTIUM_SOURCE_COMMIT` is
added beside `SAP_VITRINE_SOURCE_COMMIT`. `PixieManagerSettings.m` changes only the About footer
to `Spotium Pixie (Vitrine-Pixie v1.5)`. All other engine source, targets, tests and notices are
unchanged; see `vendor/vitrine-pixie/SPOTIUM-INTEGRATION.md`.

## 3. Components and ownership

| Component | Path | Layer | Responsibility |
|---|---|---|---|
| Pixie engine (vendored) | `vendor/vitrine-pixie/NativeDownloads/` | build-time / companion dylib | Native offline-service integration, track/album/artist/playlist download flows, M4A/Ogg export, sharing, offline devices, diagnostics, offline backup and offline lyrics patches, manager UI and settings pages. |
| Runtime bridge | `tweak/Sources/Shared/Pixie/PixieDownloads.{h,m}`, `PixieCore.{h,m}` | Shared | Exposes `SGPixieProbeSymbol` and typed wrappers (`SGPixieCreateDownloadsSettings`, `SGPixieOfflineLyricsPatched`, `SGPixieFetchOfflineLyricsMetadata`); resolves symbols only from the mapped `SpotifyAudioProbe.dylib` image; forces remote-downloads flags while loaded; exposes loaded state, track download/state, artist picker, account-attribute rewriter and capability flags; nil-completion guards and main-thread marshalling; all no-ops without the engine. `PixieCore` holds Foundation-only URI rules, state-code mapping, timeout clamp and the one-shot callback gate (`SGPixieOnce`). |
| Settings entry | `tweak/Sources/Shared/Pixie/PixieSettings.m`, `App/ModSettings.x` | Shared/App | "Pixie Download Manager" row in Spotium Mod Settings with engine-status value; opens `SAPCreateDownloadsSettings()`; without the engine returns an explanatory `SGModPage` with build instructions, never a placeholder switch. |
| Player action | `tweak/Sources/Shared/Pixie/PlayerDownload.x` | Shared | "Download" / "Downloaded" / "Downloading…" footer row in Spotify's player context menu, registered once for both Spotium looks (no native-look gate); uses Pixie's `SAPDownloadTrackReporting` + `SAPShowBanner` + `SAPReadTrackOfflineState`. |
| Artist action | `tweak/Sources/Shared/Pixie/PixieArtistMenu.x` | Shared | "Download artist…" footer row on an artist page's context menu; identity only from `spt_pageURI` (exact 22-char artist URI); opens Pixie's own `SAPShowArtistDownloads` picker. |
| Network hooks | `tweak/Sources/Shared/AdBlock/AdNetwork.x`, `Shared/Pixie/PixieNetwork.{h,m}` | Shared | Runs even with Hide ads off: rewrites `nebula/v1/configuration/attributes` through `SAPRewriteOfflineAccountAttributes`; `SAPOfflineBackupPatched()` independently forces `core-offline.offline_playable_cache` in `remote-config-resolver/v3/configuration`; hooks install when ads or either Pixie capability is active; 4 MiB buffer cap with bypass pass-through; failed rewrites clear cache; rewritten bodies pinned for matching 304 replay; 9.2 shapes gated by `SGSpotifyUses92Architecture()`. |
| Offline lyrics | `Shared/Pixie/OfflineLyrics.x`, `OfflineLyricsStore.swift`, `OfflineLyricsDatabase.swift`, `Shared/Lyrics/KaraokeSource.x`, `Shared/LyricsSources/LyricsSources.{h,m}`, `Shared/Lyrics/Lyrics.h` | Shared | Saves lyrics for downloaded tracks into Spotify's `lyrics_offline.sqlite3` when Pixie's offline-lyrics patch is present; owns rows reversibly in `spotium_lyrics_projection_v1`; exposes `SGPixieLyricsBridge` to the engine's Lyrics page; falls back to saved lines offline; adds `SGLyricsNoteTrackNames` and `SGLyricsForgetTrack` to Spotium's source cache. `OfflineLyricsDatabase.swift` holds the SQLite/statistics side and counts only `injected` rows. Observer state runs on the main queue; malformed metadata and duplicate/empty removals are ignored. Re-enabling runs the saved-song source check and resumes a queued refresh once statistics are loaded; it does not retroactively queue the playing track or requests that arrived while saving was off. |
| Menu helper | `Shared/Player/SpeedPitch.{h,x}`, `SpeedPitchMenu.x` | Shared | Exports `SGPlayerMenuIsPlayers()` so Speed and pitch, Playlist/Artist rows and Player Download agree on which sheet is the player's. |
| Build integration | `scripts/pipeline.sh`, `scripts/pixie-report.py`, `scripts/verify-pixie.py`, `tweak/Makefile` | build | Default-on Pixie apply + report extraction + static IPA verification; `sqlite3` linked for the offline lyrics store. |
| Tests | `harness/pixie/test.sh`, `test_pixie.py`, `test_host.m`, `test_probe.m`, `test_flagforce_stub.m`, `offline_store_main.swift`, `test-build.sh` | harness | Source/profile/target-selection/upstream tests, static host wiring checks, engine-boundary host tests, offline-lyrics SQLite test, verifier failure modes, and an experimental `/tmp`-only build test on the 9.2.4 Spotium test IPA. |

## 4. Runtime data and state flow

### 4.1 Track download from the player menu
`PlayerDownload.x` hooks the same Spotify context-menu class as `SpeedPitchMenu.x` and
`EditInfoMenu.x`. It places one footer row only when `SGPlayerMenuIsPlayers(menu)` is YES, a free
footer slot exists (after Speed and pitch took the header), and `SGPixieCanDownloadTrack(uri)` is
YES. Tapping dismisses the sheet first, then calls `SGPixieDownloadTrack(uri, title)` which invokes
Pixie's `SAPDownloadTrackReporting`; Pixie's banner (`SAPShowBanner`) shows the first progress line
and the final success/failure line. `SGPixieReadTrackState(uri, 1, …)` maps Spotify offline codes
(3 = downloaded, ≥4 = downloading) and disables the row as Downloaded/Downloading…; timeout or
missing symbol leaves Download available. No second state store is created.

### 4.2 Artist download
Spotium's redesigned artist Kit has no generic action-row slot matching Vitrine's
`downloadAction` extension, so the host entry is the artist page's context menu
(`PixieArtistMenu.x`). It requires `SGPixieCanShowArtistDownloads()` and an exact artist URI from
`spt_pageURI`; no artist is guessed from a title or playing track. The footer row dismisses the
menu and presents Pixie's own artist picker over the page; all release selection and download
state stay in the engine.

### 4.3 Settings
`ModSettings.x` adds a page row under Spotium's parts section. Its value block calls
`SGPixieRowSummary()` ("Downloads, export & offline lyrics" when loaded). Tapping calls
`SGPixieSettingsPage()`, which calls the exported `SAPCreateDownloadsSettings()` and returns the
engine's `SAPDownloadsSettings` controller. The engine page provides Offline Backup (when the build
patched it), Export (downloaded tracks, Ogg toggle), Lyrics (via `SGPixieLyricsBridge`),
Troubleshooting (quotas, offline devices, logs) and About. The engine's own auto-injection hook
only matches a host page titled `Vitrine`, so Spotium's root title `Spotium` does not double-add
the row.

### 4.4 Account attributes and Offline Backup
Spotium's `AdNetwork.x` reads the engine capability flags at `%ctor` time. If ad blocking or either
Pixie capability (`SGPixieOfflineBackupPatched()`, `SGPixieOfflineLyricsPatched()`) is active, it
installs the response hooks on `SPTDataLoaderService` and
`_TtC26Connectivity_HttpClientKit20HttpClientURLSession`. Offline-backup rewriting is independent
of account attributes. Data for the two rewritten paths is buffered up to 4 MiB and delivered via
`deliverBody` (larger responses bypass rewriting and pass through); a failed rewrite clears the
rewrite cache, and a successful rewritten body is pinned (`kPixieReplayKey`) under a lock. Only
`core-offline.offline_playable_cache` is forced in the remote configuration, using the adapted
protobuf walker in `PixieNetwork.m` (all other fields are reserialized untouched). The 9.2-only
attribute and remote-config URL shapes are gated by `SGSpotifyUses92Architecture()`. Request
validators are stripped only for Spotify/spclient hosts carrying those paths. A 304 matching the
pinned rewritten body is converted to a synthetic 200; a 304 with no cache passes through
unchanged.

### 4.5 Offline lyrics
When Pixie's builder sets `SAP_OFFLINE_LYRICS_PATCHED`, the engine posts
`SAPOfflineLyricsRequested`/`SAPOfflineLyricsRemoved` on the main queue with track URIs.
`OfflineLyrics.x` queues track IDs, fetches metadata through the image-scoped wrapper
(`SGPixieFetchOfflineLyricsMetadata`), notes names through `SGLyricsNoteTrackNames`, asks
Spotium's lyrics chain, and writes page lines into `lyrics_offline.sqlite3` using Spotify's own
Codable entity types via `OfflineLyricsStore.swift`. A generation counter (`sg_askGeneration`)
invalidates stale fetch/save callbacks after cancel or a new request; SQLite open, busy-timeout,
prepare/bind/finalize failures are checked and an empty payload binds as a zero-length BLOB. Replaced rows are kept in `spotium_lyrics_projection_v1` and restored on
removal while still ours. The engine's Lyrics page calls the class methods of
`SGPixieLyricsBridge` (settings snapshot, enable/disable, cancel, library scan, batch download,
delete). On playback, `KaraokeSource.x` falls back to `SGPixieSavedLines` when no source answered
and asks for the playing track at prefetch when offline lyrics are available. Source-order changes
refresh saved songs through the source signature (Spotium's `SGKeyLyricsSimulateWords` replaces
Vitrine's word-timing key; Spicy Lyrics is not a Spotium source and is omitted).

## 5. Error handling and safe degradation

| Condition | Behaviour |
|---|---|
| Engine absent from IPA | `SGPixieLoaded()` is false; flag forcer is not registered; menu rows do not appear; settings row still shows "Not loaded in this build" and opens an explanatory page; network hooks are not installed for Pixie (ad hooks unchanged); offline lyrics `patched()` is false and nothing reads/writes the database. |
| Symbol lookup fails or comes from another image | `probeSymbol()` verifies `dladdr` base equals the mapped `SpotifyAudioProbe.dylib`; lookup returns NULL; callers no-op. |
| Account-attribute rewrite returns nil/empty | Original response body is delivered; a log line records the failed rewrite. |
| 304 without cached rewritten body | Original 304 passes through; nothing is fabricated. |
| Engine calls a completion twice or off the main thread | `SGPixieOnce` lets one callback through; UI state is marshalled to the main queue. |
| Malformed track/artist URI or offline-lyrics metadata | Rejected by `PixieCore`/metadata checks; no engine call or database write. |
| Credits/export failure in Pixie | Engine reports through its own status/banner and settings UI; Spotium does not suppress or replace those errors. |
| Engine build patch shape not found | Generic builds print `::warning::` for the skipped restriction-guard/key-request patch; profile builds fail if a required patch (restriction guard) is missing. Report records each `applied` flag. |
| Pipeline Pixie build or verification fails | All work happens in a hidden staging directory (`mktemp -d` beside `$OUT`) removed by `trap cleanup EXIT INT TERM`; an existing `$OUT` is left untouched and no incomplete IPA is moved into place; non-zero exit. |
| Missing `sqlite3`/Swift compile failure | Theos tweak build fails before IPA packaging (`sqlite3` is linked in `tweak/Makefile`). |

## 6. Compatibility boundaries

- Version-specific executable patching lives in the engine (`NativeDownloads/targets/*.json`,
  `patch_*.py`, `select_target.py`), not in Spotium host code. Host code checks response URL paths
  and engine-exported capability flags instead of hard-coding Spotify build numbers.
- Host UI hooks depend on Spotify classes/selectors present in 9.1.90, 9.2.4 and 9.2.8
executables (`SPTDataLoaderService`, `_TtC26Connectivity_HttpClientKit20HttpClientURLSession`,
  `SPTCoreURLSessionDataDelegate`, `_TtC24ContextMenu_InternalImpl25ContextMenuViewController`,
  `spt_pageURI`, plus the settings/side-drawer/player/lyrics hooks checked by the static test).
  These are static-only compatibility claims because no device runtime was run; see
  `spotify-compatibility-matrix.md`.
- Pixie 1.5's 9.2.4 profile is discovered at build time (`d7a6a3ae…`), not checked in. 9.1.90 uses
  the checked-in `fbce22c17e1b…` profile. 9.2.8 has no target profile: `select_target.py` exits 3 and
  `scripts/pipeline.sh` refuses the target (fail-closed). A direct harness `--generic` build of
  9.2.8 is diagnostic only and leaves export/profile diagnostics off; it is not full compatibility.
  No claim is made that Chroma's 9.2.8 compatibility proves Spotium host compatibility.

## 7. Known gaps and remaining work

- **No device/runtime verification** of downloads, export, sharing, offline backup, offline
  lyrics, menus or settings integration. Static build, verifier and unit/source tests only.
- **Export M4A/Ogg and offline device management** are available only when the build applies the
  export/device patches (profile builds). Generic code-shape builds (9.2.8) leave export off, as
  documented upstream.
- **Artist header action button:** Vitrine adds a dedicated header action; Spotium uses the artist
  page context-menu row because its redesign Kit lacks that generic slot. Picker and downloads are
  the engine's; the visual placement differs from Vitrine.
- **Offline Backup on 9.2.8:** upstream documents a hang on the Offline Backup page with generic
  builds; not re-tested here.
- **Licensing:** Pixie engine, ported Vitrine modules and adapted host files are GPL-3.0, while
  Spotium's tracked root `LICENSE` is PolyForm Strict 1.0.0 and untracked `COMMERCIAL-USE.md`
  claims GPL-3.0. Built IPAs now embed `PixieExportLicenses/GPL-3.0.txt` as well as the M4A
  notices, but distribution remains blocked. See `outputs/phase6-licensing-decision.md` and
  `outputs/licensing-redistribution-review.md`; no root licence was edited.
- **Foundation gate:** unchanged; full canonical IPA builds from stock/compiled-only bases remain
  blocked by `verify-foundation.py`. The experimental Pixie build test operates only on a `/tmp`
  copy of the already-built `outputs/Spotium-v4-test.ipa`.
