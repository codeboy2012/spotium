# Pixie 1.5 on Spotify 9.2.4 — Real-Device Validation Checklist

Date: 21 December 2026 (Phase 7). Target: `outputs/Spotium-v4-test.ipa` (Spotify 9.2.4, build 920402656,
executable UUID `D7A6A3AE-1B3A-3F7C-9F90-29D39340D28E`; discovered Pixie profile UUID
`d7a6a3ae1b3a3f7c9f9029d39340d28e`). This checklist is **unexecuted**: no device, signing, install, export,
sharing or offline test has been done. Every row starts **Not run**.

Record for each row: date/time, device model, iOS version, Spotium build/package hash, active look (redesign or
native), Spotify account state (free/Premium; redact personal data), exact steps, observed result, pass/fail,
screenshot/log file (kept outside `outputs/` or in a clearly named evidence folder), and tester initials.
Do not mark a row pass from source inspection, a build report, or a static symbol check.

## 0. Preconditions

- [ ] Signed, installed build includes the Pixie engine (`SpotifyAudioProbe.dylib` in `Frameworks`,
      `SAPCreateDownloadsSettings` exported per `verify-pixie.py` report). Record the report SHA-256 and the
      exact IPA/package hash tested.
- [ ] Device is online and signed in to a Spotify account; note account tier (no credentials recorded).
- [ ] Capture a device log (`idevicesyslog`/Console) filtered for Spotium/Pixie lines before testing; keep the log
      file with the evidence.
- [ ] Confirm the build is **not** Spotify 9.2.8 (unsupported, fail-closed).

## 1. Engine initialization and settings page

| # | Step | Expected (to verify) | Result |
|---|---|---|---|
| 1.1 | Launch Spotify; open Mod Settings | Row "Pixie Download Manager" shows the loaded summary ("Downloads, export & offline lyrics"), not "Not loaded in this build" | Not run |
| 1.2 | Tap the Pixie row | Pixie's own manager page opens (Offline Backup, Export, Lyrics, Troubleshooting, About sections as built), not Spotium's fallback explanation page | Not run |
| 1.3 | Airplane mode, relaunch, open the Pixie page again | Engine still loaded from the mapped `SpotifyAudioProbe.dylib`; page opens; no crash | Not run |
| 1.4 | Open `Mod Settings > All flags` | Remote-download flags show as forced by Spotium; overriding one from All flags still works (forcer does not beat override) | Not run |
| 1.5 | If Offline Backup is patched: turn its switch on/off in Settings > Offline access | Switch appears only when `SAPOfflineBackupPatched()` is true; state persists | Not run |

## 2. Player download menu (`Shared/Pixie/PlayerDownload.x`)

| # | Step | Expected (to verify) | Result |
|---|---|---|---|
| 2.1 | Play a normal track (`spotify:track:`); open the track's context menu | "Download" row appears (shared across both looks) | Not run |
| 2.2 | Tap Download on an undownloaded track | Pixie banner shows the start/progress/failure message; no duplicate engine use; menu state changes to "Downloading…"/"Downloaded" on reopen | Not run |
| 2.3 | Open the menu on a downloaded track | Shows "Downloaded" (or the app's current state); no second download starts | Not run |
| 2.4 | Open the menu on an episode, local file, DJ track or ad | No download row offered (`SGPixieCanDownloadTrack` rejects non-track URIs) | Not run |
| 2.5 | Start a download with no network / cancel it | Failure banner or "Downloading…"/"Unknown" state is accurate; no crash; retry works | Not run |
| 2.6 | Check state read timeout under a stalled engine (>30 s) | Menu falls back to "Download" after at most 30 s, never hangs the sheet | Not run |
| 2.7 | Mini player, album page, playlist page, search result menus | Download row appears wherever `SGPlayerMenuIsPlayers` matches the player menu, and nowhere else unexpectedly | Not run |

## 3. Artist download menu (`Shared/Pixie/PixieArtistMenu.x`)

| # | Step | Expected (to verify) | Result |
|---|---|---|---|
| 3.1 | Open an artist page context menu | "Download artist…" appears when the engine exports `SAPShowArtistDownloads` | Not run |
| 3.2 | Tap "Download artist…" | Pixie artist picker opens over the presenter; selecting items downloads them through Pixie | Not run |
| 3.3 | Cancel the picker | Returns to the artist page; no download started | Not run |
| 3.4 | Try a page that only has a `spt_pageURI` string (if encountered) | Exact `spotify:artist:` 22-char id check decides; non-artist pages do not show the row | Not run |

## 4. Network rewrites and Offline Backup (`Shared/AdBlock/AdNetwork.x`, `PixieNetwork.m`)

| # | Step | Expected (to verify) | Result |
|---|---|---|---|
| 4.1 | Launch and open Home/Search/Library online | No visible breakage from attribute/remote-config rewrites; ads handled per ad-block settings | Not run |
| 4.2 | Inspect nebula attributes response in device proxy/log (if available) | `nebula/v1/configuration/attributes` rewritten only when the Pixie attribute rewriter is available; failure clears cache and passes through unrewritten | Not run |
| 4.3 | Inspect remote-config response | `remote-config-resolver/v3/configuration` forces `core-offline.offline_playable_cache` only when Offline Backup is patched; other fields unchanged | Not run |
| 4.4 | Responses larger than 4 MiB | Pass through unrewritten (documented limit); verify no truncation/corruption | Not run |
| 4.5 | Turn Offline Backup on, open a downloaded playlist/album in airplane mode | Offline content list/playback behaves as Pixie intends; no hang on the Offline Backup page (9.2.8 hang is not a 9.2.4 claim) | Not run |
| 4.6 | 304/validator requests on patched paths | Runs answer correctly with `If-None-Match`/`If-Modified-Since` stripped only for Spotify/spclient + patched paths; ad block off but attribute rewriter on still rewrites | Not run |
| 4.7 | 9.1.90 build (optional regression) | 9.2-only endpoints are not rewritten (`SGSpotifyUses92Architecture()` false) | Not run |

## 5. Offline lyrics and SQLite storage (`Shared/Pixie/OfflineLyrics.x`, `OfflineLyricsStore.swift`)

| # | Step | Expected (to verify) | Result |
|---|---|---|---|
| 5.1 | Open Pixie > Lyrics | Saved count/size shows; reason line explains when no lyrics source is enabled or the build cannot show saved lyrics offline | Not run |
| 5.2 | Enable a lyrics source, download offline lyrics for a library with a missing song | Song is fetched, saved to `lyrics_offline.sqlite3`, count/size updates | Not run |
| 5.3 | Airplane mode; open the track's lyrics | Spotify's lyrics page shows the saved lines without a network connection (`Lyrics_Offline` patch active) | Not run |
| 5.4 | Cancel a running batch and start another | Stale metadata/fetch/save callbacks do not overwrite the new batch (generation counter); no crash | Not run |
| 5.5 | Remove a saved song / remove all | Original Spotify row restored or our row deleted while still ours; Spotify-changed rows are left alone | Not run |
| 5.6 | Engine metadata callback returns nil/dictionary twice/off main thread (simulated or real) | `SGPixieFetchOfflineLyricsMetadata` passes dict-or-nil once on main; no crash | Not run |
| 5.7 | Re-launch and re-open Pixie > Lyrics | Saved rows persisted; store reopens the SQLite DB with busy timeout; no DB corruption | Not run |
| 5.8 | Concurrent Spotify lyric display while saving | WAL mode prevents read blocking; no missing-lyrics flash | Not run |

## 6. Export, sharing, offline backup and cleanup

| # | Step | Expected (to verify) | Result |
|---|---|---|---|
| 6.1 | Pixie > Export: export a playlist/album | Export flow completes; output/share sheet works; export license files (`PixieExportLicenses/GPL-3.0.txt`, `M4A-NOTICES.md`) are present in the built app | Not run |
| 6.2 | Share exported file via Files/AirDrop | Share sheet presents and completes; file readable by the recipient app | Not run |
| 6.3 | Pixie > Offline Backup: back up and restore/clear | Backup list updates; no duplicate download engine starts; cancel/cleanup leaves no stuck state | Not run |
| 6.4 | Delete a download, then check storage/cleanup | Files and state cleaned as Pixie intends; re-download works | Not run |
| 6.5 | Kill and relaunch Spotify mid-download | No crash loop; state reads Unknown/NotDownloaded and offers Download again | Not run |
| 6.6 | Battery/background: start download, background the app, return | Banner/state remains consistent; no main-thread hang | Not run |

## 7. Phase 7 host hardening checks (source-level; device confirmation optional)

These were verified by static/host checks only (`harness/pixie/test.sh`, 18 tests):

- `PixieSettings.m` creates the engine page only through `SGPixieCreateDownloadsSettings()`; only
  `PixieDownloads.m` names `SAPCreateDownloadsSettings` and resolves it via the restricted
  `SpotifyAudioProbe.dylib` image probe.
- `SGPixieCreateDownloadsSettings()` returns nil off the main thread instead of creating UIKit objects there.
- `SGPixieFetchOfflineLyricsMetadata()` validates the engine callback as an `NSDictionary` (else nil), answers once
  under a lock, and always calls `done` on the main thread.
- `SGPixieReadTrackState()` clamps its timeout to 0–30 s (negative/NaN → immediate Unknown, huge → 30 s).

## 8. Sign-off gate for claiming Pixie 9.2.4 parity

Do not claim Pixie works on-device until §1–§6 rows needed for a capability are exercised and recorded, the
device log is attached, and the same IPA hash prefix/suffix is recorded. Known limits to keep documented even
after tests: responses >4 MiB pass through unrewritten; multi-device/concurrent Spotify lyric edits rely on row
ownership only; 9.2.8 remains unsupported/fail-closed; distribution remains blocked pending licensing resolution
(`outputs/phase6-licensing-decision.md`).
