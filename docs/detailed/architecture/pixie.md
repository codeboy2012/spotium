# Pixie Download Manager 1.5

Pixie Download Manager is the only download engine in Spotium v4. It is **required and on by
default**, supplied by the GPL-3.0 upstream tree under `vendor/vitrine-pixie/` (documented in
`outputs/phase7-component-inventory.md` and `docs/detailed/research-and-evidence/pixie/`). The `--no-pixie` /
`PIXIE=0` path exists only as a diagnostic escape hatch; it produces a differently named IPA and
must not be presented as a supported build.

## Build and load

```mermaid
flowchart LR
    A["scripts/pipeline.sh"] --> B["verify-foundation.py (9.2.4 IPA, mode v4)"]
    B -->|exit 0| C["Pixie preflight: vendor/vitrine-pixie files, scripts, tools"]
    C --> D["tools/select_target.py --profile 9.2.4"]
    D -->|profile d7a6a3ae1b3a3f7c9f9029d39340d28e| E["build Pixie engine → SpotifyAudioProbe.dylib (arm64)"]
    E --> F["scripts/verify-pixie.py (exports + linked UUID)"]
    F --> G["Inject tweak + SpotifyAudioProbe.dylib into Spotify IPA"]
```

- The pipeline defaults to `PIXIE=${PIXIE:-1}`; `--no-pixie` or `PIXIE=0` skips Pixie and names
  the output `out/Spotium-$MOD_VERSION-nopixie-DIAGNOSTIC.ipa`. `--pixie` is accepted explicitly.
- Preflight checks the vendored engine's licence file, sources and target list, the target
  selector, the 9.1.90 engine builder and `scripts/pixie-report.py`/`scripts/verify-pixie.py`.
  Missing files stop the pipeline before any build.
- `vendor/vitrine-pixie/NativeDownloads/tools/select_target.py` picks a Spotify profile. The 9.2.4 profile
  `d7a6a3ae1b3a3f7c9f9029d39340d28e` is discovered by the tool; 9.1.90 uses the checked-in profile
  `fbce22c17e1b3e0d9be866ff9291943e`. Spotify 9.2.8 makes `select_target.py` exit 3 (unsupported)
  and the pipeline refuses it.
- The engine builds into `SpotifyAudioProbe.dylib` (arm64, roughly 2.2 MB) and exports nine
  symbols that `scripts/verify-pixie.py` checks before injection. It is linked into Spotify's
  executable so both share one UUID.
- The canonical pipeline **cannot reach this stage** because `scripts/verify-foundation.py` refuses the clean 9.2.4 reference by policy (exit 3) and compiled-only Chroma (exit 5), and rejects `outputs/Spotium-v4-test.ipa` (exit 4). In Phase 9 the target selection, engine build, injection and `verify-pixie.py` were exercised by `harness/pixie/test-build.sh` on a temporary `/tmp` copy of the 9.2.4 test IPA and passed (profile `d7a6a3ae1b3a3f7c9f9029d39340d28e`, 9 exports, arm64, UUID match). That is build evidence only; no canonical IPA and no device run exist.

Host integration is deliberately thin: Spotium never links the engine and loads it only through
`SGPixieProbeSymbol` from the mapped `SpotifyAudioProbe.dylib` image
(`Shared/Pixie/PixieDownloads.m`). Wrapper signatures are declared in `PixieDownloads.h` using
plain C types so the tweak compiles and runs without the engine. If the engine or a symbol is
missing, wrappers return nil/false/no-op and download UI stays out. Foundation-only host rules
(URI shapes, offline-state code mapping, timeout clamp, one-shot callback gate) live in
`Shared/Pixie/PixieCore.{h,m}` so `harness/pixie` can host-test them.

## Lifecycle

### 1. Download initiation

- **Track context menu:** `Shared/Pixie/PlayerDownload.x` adds a footer row (Download / Offline)
  to the player's “more” sheet for the playing track when Pixie is loaded. State comes from
  `SGPixieReadTrackState`, which dispatches to the main thread, clamps its timeout to 0–30 s and
  answers `Unknown` on timeout. The row toggles offline state via the engine's downloader.
- **Artist context menu:** `Shared/Pixie/PixieArtistMenu.x` adds a Download row when the menu's
  `spt_pageURI` returns a validated 22-character `spotify:artist:` URI and the engine has a
  downloader; `SAPShowArtistDownloads` opens the artist picker. If the selector or symbol is
  missing, the row is omitted.
- **Remote downloads:** Spotify's normal downloads are routed to Pixie's remote engine when the
  engine reports those capabilities. `forceRemoteDownloads()` in `PixieDownloads.m` registers
  non-overriding flag forcers for the remote-download flags at launch (and the offline-listening
  toggle when `SAPOfflineBackupPatched()` is YES), so the user can still turn them off.
- **Settings:** Mod Settings → Pixie Download Manager (`Shared/Pixie/PixieSettings.m`) first row
  opens Pixie's own downloads settings page from `SAPCreateDownloadsSettings()`; without the
  engine the page explains that Pixie is not loaded in this build. The remaining host rows are the
  offline-lyrics toggle, saved-lyrics batch page and status rows.

### 2. URL and metadata handling

Spotify's own URLs, track URIs and metadata are handled by Pixie's engine; the host does not
parse download URLs or metadata. Host-side validation is limited to:

- Rejecting malformed artist URIs before showing the artist download row.
- Checking `SAPOfflineBackupPatched` / `SAPOfflineLyricsPatched` before enabling host UI that
  relies on Pixie's patches.
- Validating track URIs with `SGPixieIsTrackURI`/`SGPixieTrackIDFromURI` and artist URIs with
  `SGPixieIsArtistURI`/`SGPixieArtistURIString` (exact 22-character IDs only).
- Main-thread-only UI state reads with the 0–30 s timeout clamp (`SGPixieClampTimeout`), duplicate
  engine callbacks collapsed by `SGPixieOnce`, and offline-state codes mapped by
  `SGPixieTrackStateForCode`.
- Menu/action handlers run only when the engine symbol and validated inputs exist.

The engine's URL policy, metadata validation and account handling are upstream behaviour, not
documented here beyond `docs/detailed/research-and-evidence/pixie/`. No device trace has validated them in Spotium.

### 3. Network interception

Pixie needs Spotify's network stack to behave as if it were a Chroma-patched client with
download/offline capabilities. `Shared/Pixie/PixieNetwork.m` provides rewrite helpers and is called
from `Shared/AdBlock/AdNetwork.x`. The AdNetwork hooks install when ads **or** Pixie capability are
active; the 9.2-only URL shapes are gated by `SGSpotifyUses92Architecture()`, with the conservative
9.1 side otherwise. Responses over 4 MiB bypass rewrites; pinned 304 replays return the previous
body; rewritten response bodies are re-framed with corrected lengths. See
[Networking](networking.md) for the exact hook split between host privacy/filtering and Pixie's
own attribute rewriting.

### 4. Progress and completion

Progress, per-track state and completion events are owned and drawn by the engine's banner and
pages (`SAPShowBanner`, `SAPShowArtistDownloads`, the engine's downloads settings page). The host
only supplies the hook points and requests an on-demand state string for menu rows. There is no
Spotium-hosted download queue, progress model or completion notification to duplicate Pixie.

### 5. File storage

Downloaded audio and Pixie's internal files are stored by the engine inside Spotify's container
and Pixie's directories; the host does not write download files. The one host-managed SQLite file
is Spotify's own `lyrics_offline.sqlite3` in `Application Support`, written only when Pixie's
offline-lyrics patch is present (see stage 8). Export diagnostics and cleanup paths are Pixie's.

### 6. Export, sharing and cache behaviour

Export and sharing of downloaded tracks are handled entirely by Pixie's UI and engine. Spotium adds
no share sheet or export path for downloads. Cache behaviour relevant to the host:

| Point | Behaviour |
|---|---|
| Offline-lyrics SQLite | Spotify's table is written through Spotify's own Codable entity types; replaced rows are backed up in `spotium_lyrics_projection_v1` and restored on disable/removal. |
| Saved lyric lookups | `SGPixieSavedLines` is an in-memory read used as a playback fallback when live sources have no lines. |
| Offline track state | Not cached by the host; each menu read asks the engine (short timeout, `Unknown` on failure). |
| Network responses | Rewrites larger than 4 MiB pass through; 304 replays are pinned so a rewritten body is not lost. |
| Cancellation | Offline-lyrics refreshes carry `sg_askGeneration`; stale async completions are dropped instead of writing old lyrics. |

### 7. Offline backup

Offline backup is Pixie's native offline service (its patch makes Spotify's offline paths read the
engine's files; `SAPOfflineBackupPatched` reports whether the patch is active). The host's role:

- Registers the remote-download and offline-listening flag forcers when the patch is present, so
  Spotify's offline download buttons route to Pixie instead of its own downloader.
- Rewrites the offline account attributes needed by Pixie through the AdNetwork rewrite helpers
  (`SAPRewriteOfflineAccountAttributes`).
- Implements the offline-lyrics half of the data model (stage 8). Audio file backup, eviction and
  repair remain engine concerns; no host-side index exists and none is claimed.

### 8. Offline lyrics

`Shared/Pixie/OfflineLyrics.x` + `OfflineLyricsStore.swift` (Swift bridge `SGPixieLyricsBridge`) +
`OfflineLyricsDatabase.swift` (SQLite and statistics; counts only rows whose `entity_data` is
`injected`, never Spotify's own rows):

- The hook installs only when a lyrics source is enabled and Pixie's offline-lyrics patch symbol
  is present. If either is missing it is a no-op; Spotify's lyrics database is never created or
  migrated by Spotium without the patch.
- The store opens `Application Support/lyrics_offline.sqlite3`, reads Spotify's own lyrics table
  using Spotify's Codable entity classes when available, and writes rows keyed by track URI. A
  replaced existing row is saved in `spotium_lyrics_projection_v1` first so disabling the feature
  or deleting a saved song can restore it.
- Saving is incremental at the hook boundary (after a track's lines resolve) and by batch from the
  Lyrics page. The batch walk skips tracks already saved with the same source/timing fingerprint,
  saves a library-wide pass through `SGPixieLyricsBridge`, can be cancelled through its generation
  counter, and re-runs when the source order, timing or imported LRC changes (keys
  `spotifyglass.pixieOfflineLyricsRefresh`, `spotifyglass.pixieOfflineLyricsSources`).
- Saving can be turned off with `spotifyglass.pixieOfflineLyrics`. Deleting a saved song restores
  Spotify's prior row when one existed, or removes the row. Playback falls back to
  `SGPixieSavedLines` only when live sources returned nothing.
- All observer state (`SAPOfflineLyricsRequested`/`Removed`, imported-LRC change, defaults change)
  is marshalled to the main queue; malformed metadata is rejected, duplicate or empty removals are
  ignored. Re-enabling saved lyrics runs the saved-song source check and resumes any queued refresh
  once statistics are loaded; it does not queue the currently playing track or notifications that
  arrived while saving was off.
- The SQLite schema is Spotify's, read/written through Spotify's types. A Spotify schema change
  (especially in 9.2.8, which is unsupported) can break it; the store fails safe (no write) and
  logs.

### 9. Cache behaviour

See the table in stage 6. Additional notes: the host keeps per-track lyric lines in memory for the
session; Pixie's own cache is managed by the engine. There is no host-side purge hook for Pixie's
caches.

### 10. Error handling and cleanup

| Failure | Behaviour |
|---|---|
| Pixie not in build (`--no-pixie` diagnostic or old IPA) | `SGPixieLoaded()` false; download UI omitted; Pixie settings page shows an explanation; offline-lyrics hooks no-op |
| Engine present, symbol missing | That wrapper returns nil/false; artist picker skipped; state reads `Unknown` |
| Offline track read times out / engine busy | Menu row uses `Unknown`, does not block the sheet (timeout clamped 0–30 s) |
| Engine answers a completion twice or from two threads | `SGPixieOnce` lets one callback through; later claims are dropped |
| Malformed/empty track or artist URI, or bad offline-lyrics metadata | Validation rejects it; no engine call or database write |
| Feature re-enabled after being off | `checkSources()` resumes a queued refresh and refreshes already-saved songs if the source signature changed; the playing track or requests dropped while off are not queued retroactively |
| Offline-lyrics patch missing | No SQLite access at all |
| SQLite open/schema failure | Save/restore calls fail without throwing into Spotify; logged; live lyrics still work |
| Save cancelled or stale | Generation counter drops stale blocks; backup table keeps original row |
| Network rewrite > 4 MiB or unexpected shape | Pass through untouched; not counted as success |
| Pipeline without target profile or with 9.2.8 | Pipeline refuses before building/injecting |
| `verify-pixie.py` failure | Pipeline stops; no IPA is produced |
| Diagnostic cleanup | `trees/` and `ipa/` staging directories are created on demand; pipeline uses a `mktemp -d` staging dir with `trap` cleanup |

## Upstream dependency and gaps

- Everything in `vendor/vitrine-pixie/` is GPL-3.0. Phase 11 aligned the root `LICENSE` to GPL-3.0
  with owner approval, so the root and engine licences now agree; attribution and notices are
  preserved. Remaining provenance questions still mean distribution is not authorized. See
  [COMMERCIAL-USE.md](../../../COMMERCIAL-USE.md) and `outputs/phase11-completion-report.md`.
- The engine source, target profiles and builder come from Vitrine; Spotium ports the host glue
  (`Shared/Pixie/*`) and the offline-lyrics bridge, not the engine. Keep upstream headers and
  licence notices intact.
- **Known gaps / unverified items:** no on-device run of download initiation, progress, export,
  offline backup, offline lyrics or cleanup in Phases 5–10; engine internals are not duplicated in
  Spotium docs; the unexecuted device checklist is
  `docs/detailed/spotify-compatibility/spotify-924-device-validation.md`; Chroma's server-side/authorization
  features (Hub downloads, Offline Workshop, cloud playlists) remain blocked and are not part of
  Pixie.
- **Tests:** `harness/pixie/test.sh` (20 tests in Phase 9: pipeline default-on and escape hatch,
  preflight, target profiles/9.2.8 refusal, probe scoping, host source wiring, `PixieCore` and
  engine-boundary C host tests, offline-lyrics Swift+SQLite database test, `verify-pixie.py` and
  `pixie-report.py` failure modes), `harness/vitrine/test.sh` (5 tests for attribution/GPL and
  host wiring), and `harness/pixie/test-build.sh` (temporary 9.2.4 engine build + `verify-pixie.py`,
  passed in Phase 9 on a `/tmp` copy; not a canonical build). Device status: unverified.

## Related documents

- [Networking](networking.md)
- [Lyrics](lyrics.md)
- [User guide: Pixie Download Manager](../../guides/pixie-download-manager.md)
- [Pixie integration architecture (research)](../research-and-evidence/pixie/pixie-integration-architecture.md)
- [Pixie integration review](../research-and-evidence/pixie/pixie-integration-review.md)
- [Pixie implementation and provenance](../licensing-and-provenance/pixie-implementation-and-provenance.md)
- [Spotify 9.2.4 device checklist](../spotify-compatibility/spotify-924-device-validation.md)
