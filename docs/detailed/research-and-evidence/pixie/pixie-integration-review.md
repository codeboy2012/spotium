# Pixie 1.5 integration review (Phase 6)

Date: 21 December 2026
Worktree: `main` @ `031be5df5f3bf26ee40dfbaf43b6d5c4eaed1716` plus uncommitted Phase 5/6 changes.
Review type: source review, host/source tests, static IPA checks and temporary experimental builds.
**No device, signing, install or runtime validation was possible.** No canonical release IPA was
built or distributed.

## 1. Scope reviewed

| Path | Role |
|---|---|
| `vendor/vitrine-pixie/` | GPL-3.0 Pixie 1.5 engine source, target profiles, builder, verifier, upstream tests, integration notes and licence notices. |
| `tweak/Sources/Shared/Pixie/` | Spotium host bridges: symbol resolution, downloads settings, artist menu, player menu row, network/protobuf helpers, offline lyrics bridge. |
| `tweak/Sources/Native/Player/` | Native player menu hooks that share the context-menu hook point with `PlayerDownload.x` and `SpeedPitchMenu.x`. |
| `tweak/Sources/Shared/AdBlock/` | `AdNetwork.x` ad-blocking plus Pixie attribute/remote-config rewriting, caching and response replay. |
| `tweak/Sources/Shared/Lyrics/`, `Shared/LyricsSources/` | Offline fallback and cache hooks that call the Pixie lyrics bridge. |
| `tweak/Makefile` | Layer wiring, Swift/ObjC compilation, `sqlite3` and `CoreText` linkage. |
| `scripts/pipeline.sh`, `scripts/verify-pixie.py`, `scripts/pixie-report.py` | Default-on Pixie build, fail-closed target selection, staging/cleanup, report reproducibility, IPA verification. |
| `harness/pixie/` | 17 host/source tests plus temporary experimental build harness. |
| `vendor/vitrine-pixie/NativeDownloads/tools/export_release_materials.py` | Copies Pixie licence notices into built IPAs. |

## 2. Defects found and fixed in Phase 6

Each item was a real defect or hardening gap in the Phase 5 integration; the fix keeps Pixie
required and default-on.

| ID | Defect found | Fix applied | Files | Regression coverage |
|---|---|---|---|---|
| D1 | **Player download row was native-only.** `PlayerDownload.x` lived in `Native/Player/` and was gated to the native look, so the redesigned UI never showed Download/Downloaded/Downloading… in the player context menu. | Moved the file to `Shared/Pixie/PlayerDownload.x`, removed the native-look gate and made it register once for both looks via the existing shared player-menu hook point (no duplicate hook with `SpeedPitchMenu.x`). | `Shared/Pixie/PlayerDownload.x`; old `Native/Player/PlayerDownload.x` removed | `test_host_integration_sources`, host compile, 9.1.90/9.2.4/9.2.8 builds |
| D2 | **Unrestricted symbol lookup.** `PixieSettings.m` and `OfflineLyrics.x` resolved engine symbols with `dlsym(RTLD_DEFAULT, ...)`, which could bind to any image in the process instead of the Pixie engine. | Added `SGPixieProbeSymbol()` plus typed wrappers `SGPixieCreateDownloadsSettings()`, `SGPixieOfflineLyricsPatched()`, `SGPixieFetchOfflineLyricsMetadata()` in `PixieDownloads.{h,m}`. Lookup is restricted to the mapped `SpotifyAudioProbe.dylib` image; removed the bare `dlsym(RTLD_DEFAULT, ...)` calls. | `PixieDownloads.{h,m}`, `PixieSettings.m`, `OfflineLyrics.x` | `test_host_symbol_lookup_is_restricted` |
| D3 | **AdNetwork coupled unrelated Pixie capabilities and installed wrong hooks.** Offline-backup rewriting depended on account-attribute flags; hooks were installed only for ad-blocking; and a general "unconditional Pixie" branch could touch URLs that were not Pixie endpoints. | Set `sg_pixieOfflineBackup = SGPixieOfflineBackupPatched();` independently of attributes; install response hooks when ad-blocking **or** either Pixie capability is active; gate `unconditionalPixie` on `pixiePatchedURL(url)`. | `Shared/AdBlock/AdNetwork.x` | `test_adnetwork_regressions` |
| D4 | **Unbounded response buffering, stale cache and replay errors.** Rewriting buffered whole responses without a size cap; failed rewrites left stale cached data; 304 replay was not pinned to the exact cached rewrite; non-rewritten data could be lost. | Added `kPixieMaxBuffer = 4 * 1024 * 1024` cap with `kPixieBypassKey` pass-through for oversized responses; buffered chunks flush through `deliverBody`; failed rewrites clear cache via `pixieClearCache()`; successful rewritten bodies are pinned under `kPixieReplayKey` and replayed only for matching 304s. | `Shared/AdBlock/AdNetwork.x`, `Shared/Pixie/PixieNetwork.{h,m}` | `test_adnetwork_regressions`, 9.1.90/9.2.4/9.2.8 builds |
| D5 | **Offline lyrics cancellation race.** A late metadata fetch or save callback after cancel/ask-again could overwrite or resurrect lyrics rows. | Added `sg_askGeneration`; increment on every ask and cancel; stale fetch/save callbacks return without saving; `cancelDownloads` detaches the current ask and bumps the generation. | `Shared/Pixie/OfflineLyrics.x` | `test_offline_lyrics_and_sqlite_regressions` |
| D6 | **SQLite lifecycle and error handling.** `OfflineLyricsStore.swift` could leak an open handle on init failure or ignore failed prepare/finalize/bind steps; zero-length data needed correct BLOB binding. | `Database.open` tracks success and closes/rethrows on init failure; checks `sqlite3_busy_timeout`, prepare/finalize/bind return codes; binds empty `Data` as a zero-length BLOB (`sqlite3_bind_zeroblob`); finalize checked in queries. | `Shared/Pixie/OfflineLyricsStore.swift` | `test_offline_lyrics_and_sqlite_regressions`, Swift compile |
| D7 | **Nullability and thread-safety gaps.** Callbacks could be invoked with nil completions; `SGPixieReadTrackState`/`SGPixieDownloadTrack` were not explicitly main-thread marshalled; negative timeouts were passed through. | Added nil completion guards for `SGPixieReadTrackState`, `SGPixieSavedLines` and metadata fetch; marshalled read/download to the main queue; clamped timeout with `MAX(0, timeout)`. | `PixieDownloads.{h,m}`, `OfflineLyrics.x` | `test_host_integration_sources`, `test_host_symbol_lookup_is_restricted` |
| D8 | **Verifier trusted incomplete reports and did not check GPL text.** Report schema was not validated before opening the IPA; profile builds could pass without required patches; only the M4A notice was checked. Pipeline could leave misleading or half-built outputs and generic-patch unsupported targets. | `verify-pixie.py` validates schema/types before opening the IPA, requires boolean `generic`, requires `key_request_mode`, `native_limits`, `offline_lyrics`, `offline_backup` applied on profile builds, and requires both `PixieExportLicenses/M4A-NOTICES.md` and a full-size `PixieExportLicenses/GPL-3.0.txt`. `export_release_materials.py` embeds `vendor/vitrine-pixie/LICENSE`. Pipeline records input SHA-256, checks Pixie source before the foundation gate, fails closed when target selection exits 3, builds in a `mktemp -d` staging directory with `trap cleanup EXIT INT TERM`, and only atomically moves the verified IPA into place. `pixie-report.py` accepts `--input-sha256`, writes sorted deterministic JSON, includes `input_sha256`. `--no-pixie` output is named `*-nopixie-DIAGNOSTIC.ipa` with an explicit warning. | `scripts/verify-pixie.py`, `scripts/pipeline.sh`, `scripts/pixie-report.py`, `vendor/vitrine-pixie/NativeDownloads/tools/export_release_materials.py`, `vendor/vitrine-pixie/SPOTIUM-INTEGRATION.md` | `test_verify_pixie_report_validation`, `test_pixie_report_extraction_and_input_hash`, `test_pipeline_preflight_missing_pixie_source`, `test_pipeline_fails_closed_unsupported_target_and_cleans_stage`, `test_pipeline_no_pixie_is_diagnostic_and_cleans_stage`, `test_verify_pixie_failure_modes`, `test_pipeline_wiring` |
| D9 | **9.2-only network rewrites ran on 9.1.x.** After porting Vitrine's compatibility helper, `pixieAttributesURL` and `pixieRemoteURL` were gated so the 9.2 nebula/remote-config shapes stay off 9.1.90. | Ported `SGSpotifyUses92Architecture()` in `Core/SGSpotifyBuild.h` (GPL-3.0 attribution) and applied it to both URL predicates in `AdNetwork.x`. | `Core/SGSpotifyBuild.h`, `Shared/AdBlock/AdNetwork.x`, `tweak/Makefile` | `harness/vitrine` host tests (9.1.90=false; 9.2.0/4/8/10/9.10/10.0=true; missing=false) |

## 3. Review findings that did not require further code changes

- **Hook registration / ordering:** `PlayerDownload.x`, `PixieArtistMenu.x`, `PixieDownloads.m`,
  `OfflineLyrics.x` and `AdNetwork.x` each have one `%ctor`/registration path. `PlayerDownload.x`
  and `SpeedPitchMenu.x` hook the same context-menu controller; Phase 5 already split player menu
  decisions through `SGPlayerMenuIsPlayers()` so the two rows coexist without double insertion.
  Static source tests assert the shared player-row gate and absence of `SGNativeUI` in
  `PlayerDownload.x`.
- **Host symbol lookup:** all engine calls now go through `PixieDownloads.{h,m}`'s image-scoped
  lookup/wrappers; no `dlsym(RTLD_DEFAULT, ...)` remains in the touched host files.
  `scripts/check-layers.sh` passes after moving `PlayerDownload.x` to Shared.
- **Capability decoupling:** `SGPixieOfflineBackupPatched()` and
  `SGPixieOfflineLyricsPatched()` are read once at hook/setup time and are independent of ad-block
  and account-attribute settings. Without the engine, `SGPixieLoaded()` is false and all Pixie host
  paths no-op.
- **Stock Spotify behaviour:** network changes are restricted to `/nebula/v1/configuration/attributes`
  and `/remote-config-resolver/v3/configuration` on Spotify/spclient hosts, only when the relevant
  capability is active and (for 9.2 shapes) when `SGSpotifyUses92Architecture()` is true. Oversized
  responses bypass rewriting and deliver original chunks. 304s without a cache pass through.
- **This review did not find additional duplicate hooks, direct engine-symbol calls, or unbounded
  buffers in the touched files beyond D1–D9.** This is a source-level finding, not a runtime proof.

## 4. Remaining Pixie limitations and gaps

- **No runtime/device verification:** downloads, offline backup, offline lyrics, export, share,
  artist picker, player row, settings page and network interception were not exercised on a device.
- **Spotify 9.2.8:** no upstream target profile exists. `select_target.py` exits 3 and the pipeline
  now refuses the target. Direct builder/harness generic is diagnostic-only, with export and
  profile diagnostics off. Upstream documents an Offline Backup page hang for generic builds.
- **ArtistSkip fallback:** 9.2.4 and 9.2.8 lack `SPTNowPlayingPlaybackControllerImplementation` in
  the main executable (verified statically); the ArtistSkip controller hook is inactive there and
  the `SPTEsperantoPlayer skipToNextTrack` fallback is unverified at runtime. 9.1.90 needs runtime
  confirmation of the same path.
- **Large responses:** responses above 4 MiB are deliberately not rewritten, so account attributes
  or remote config larger than that will pass through unchanged.
- **Offline lyrics conflict policy:** cancellation avoids stale callbacks, but multi-device or
  concurrent Spotify-native lyric edits are only protected by the existing row ownership table; no
  new conflict test exists beyond sqlite error handling.
- **Provenance:** `SOURCE.md` still describes Pixie v1.4/Vitrine beta.16 while profiles/builders
  declare 1.5; the named patch/manifest files are absent. This is a licensing/provenance gap.
- **Licensing:** see `outputs/phase6-licensing-decision.md`. The GPL notice embed is a partial
  compliance step; distribution of the combined work is blocked until the PolyForm/GPL conflict is
  resolved. No source archive/source offer is produced by the pipeline yet.
- **Foundation gate:** unchanged and not bypassed; full canonical builds from stock/IPA bases are
  blocked by `verify-foundation.py` (exit 4).

## 5. Verification recorded for this review

- `sh harness/pixie/test.sh`: 17 tests pass (see `outputs/test-results.md` §11 for exact command,
  time and results).
- `sh harness/pixie/test-build.sh` on temporary `/tmp` copies of the 9.2.4, 9.1.90 and 9.2.8 bases:
  builds and verification pass; 9.1.90 and 9.2.4 use target profiles, 9.2.8 uses a diagnostic
  generic build through the direct harness only. Pipeline rejects 9.2.8.
- `cd tweak && THEOS=$HOME/theos env -u MAKELEVEL gmake package`: exit 0 (only the existing
  `ld: warning: -multiply_defined is obsolete`).
- `python3 scripts/verify-foundation.py outputs/Spotium-v4-test.ipa`: exit 4 (unchanged gate).
- Static host-class/selector test: required Pixie host classes/selectors exist in 9.1.90, 9.2.4 and
  9.2.8 executables. This does not establish runtime ABI compatibility.

## 6. Phase 7 hardening (21 December 2026)

Pixie stays required and default-on; no second download engine was created and the vendored
`SpotifyAudioProbe.dylib` source was not modified this phase. Changes are host-side:

- **Single symbol path for the settings controller:** `PixieSettings.m` no longer caches its own
  `SGPixieProbeSymbol("SAPCreateDownloadsSettings")` lookup; it calls
  `SGPixieCreateDownloadsSettings()` from `PixieDownloads.h`. Only `PixieDownloads.m` names the
  engine symbol (static test updated), so the settings page cannot diverge from the download
  entry points in which symbols/failure state it uses.
- **Main-thread guard:** `SGPixieCreateDownloadsSettings()` returns nil off the main thread instead
  of constructing a UIKit controller there; UI callers already run on main.
- **Offline lyrics metadata callback safety:** `SGPixieFetchOfflineLyricsMetadata()` now turns a
  non-string URI into `""`, normalizes the engine's callback to an `NSDictionary` or nil, answers
  at most once under `@synchronized`, and always calls `done` on the main thread. This matches
  `OfflineLyrics.x`'s dictionary subscripting and main-thread batch state, even if the engine
  answers late, twice, off-main or with an unexpected type.
- **Timeout clamp:** `SGPixieReadTrackState()` clamps its timeout to 0–30 s (negative/NaN → immediate
  `SGPixieTrackUnknown`; huge → 30 s), so a bad caller cannot hold a player-menu row open.
- **Tests:** `harness/pixie/test.sh` now runs **18 tests** (was 17); the new
  `test_pixie_entry_point_hardening` checks the three guards and callback validation, and the
  symbol-location assertions reflect the single `PixieDownloads.m` path. Re-run on 21 December
  2026: exit 0, 18 tests in 47.156 s.
- **Device validation checklist:** `docs/detailed/spotify-compatibility/spotify-924-device-validation.md` (sections
  0–8: preconditions, engine init/settings, player menu, artist menu, network rewrites/Offline
  Backup, offline lyrics/SQLite, export/sharing/cleanup, Phase 7 host checks, sign-off gate).
  **Unexecuted:** no download, export, sharing, Offline Backup, network rewrite or offline lyrics
  behaviour has been verified on a device; every row starts "Not run".
- **Still open from prior reviews:** >4 MiB responses pass through unrewritten; multi-device lyric
  edit conflict handling remains ownership-table only; `SOURCE.md` version/provenance gap;
  licensing/distribution blocked pending `outputs/phase6-licensing-decision.md`; foundation gate
  unchanged (exit 4). 9.2.8 remains unsupported/fail-closed.
