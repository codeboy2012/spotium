# Pixie Download Manager

**Status: Experimental.** Spotium v4 uses **Pixie Download Manager 1.5** for all downloads. It is
required and included by default in every normal pipeline build; `--no-pixie` / `PIXIE=0` exists
only as a diagnostic escape hatch and its IPA is named `*-nopixie-DIAGNOSTIC.ipa`. Do not use that
diagnostic build as a normal app.

**Current build status:** no Spotium v4 IPA is published; the predecessor PwEevee repository keeps
historical public releases with IPA/.deb assets, not Spotium v4. The canonical pipeline is blocked by the
fail-closed v4 foundation gate (32/77 requirements complete; an authorized, buildable Chroma 9.2.4
foundation is missing). The explicit `--development-preview` path can produce an unsigned
development-preview (alpha) artifact in an authorized environment with a clean Spotify 9.2.4 input, but
it has not been run in Spotify or on a device. Pixie engine build verification and host tests
pass on temporary copies; no download lifecycle step has been verified on a device. What follows
describes the implemented host behaviour and the engine's documented lifecycle.

## What it does

- **Download or take offline the playing track:** in the player's “more” (…) sheet, a
  Download / Offline row appears as a footer row when Pixie is loaded. State is read from Pixie
  (with a short timeout, showing Unknown if the engine is busy).
- **Download an artist's tracks:** in an artist's context menu, a Download row opens Pixie's artist
  download picker. The row appears only for a valid `spotify:artist:` URI and only when Pixie has a
  downloader.
- **Spotify's own download buttons:** when Pixie's engine supports it, Spotify's normal
  downloads/offline buttons are routed to Pixie through non-overriding flag forcers, and offline
  account attributes are rewritten so Spotify reads Pixie's files. You can still switch those
  flags off in All flags if needed.
- **Downloads settings page:** **Mod Settings → Pixie Download Manager** → first row opens
  Pixie's own settings page (download quality/format/page and engine options are provided by the
  engine). If Pixie is not loaded in the current build, the row explains that instead.
- **Offline Backup:** Pixie's native offline service keeps downloaded audio available offline
  through Pixie's patch of Spotify's offline reading path. Spotium does not store a second copy or
  a separate index.
- **Offline lyrics:** Spotium can save fetched lyrics for Pixie-downloaded tracks into Spotify's
  `lyrics_offline.sqlite3`, so they appear when the track plays offline without a live source.
  This works only when Pixie's offline-lyrics patch is present (`SAPOfflineLyricsPatched`).

## Offline lyrics in detail

- Turn saving on/off with **Offline lyrics** on the Pixie Download Manager page
  (`spotifyglass.pixieOfflineLyrics`). Saving is incremental after a track's lines load, and the
  “Saved lyrics” page can scan your library and save/refresh in batches. Refreshes can be
  cancelled; changing source order, timing options or imported LRC triggers a saved-lyrics
  refresh.
- Replaced rows from Spotify's own database are backed up in a table called
  `spotium_lyrics_projection_v1`, so disabling the feature or deleting a saved song restores
  Spotify's original row. Lyrics are read/written through Spotify's own data types; a Spotify
  schema change can break this, and the code then fails safely without writing.
- The SQLite file lives in Spotify's `Application Support/lyrics_offline.sqlite3`. Do not edit it
  manually.

## Storage and exports

- Downloaded audio, engine caches and Pixie's internal files are managed by Pixie inside Spotify's
  container. Spotium does not add a file browser or edit engine storage.
- Export/share actions for downloaded tracks are provided by Pixie's own UI; Spotium adds no extra
  share path. Exports and shared URLs may contain personal listening data — review before sharing.
- Clearing app data or deleting Spotify removes these files; uninstalling also removes the engine.

## Security and privacy

- Pixie is GPL-3.0 upstream code (`vendor/vitrine-pixie/`). The root project licence is GPL-3.0;
  remaining provenance questions mean **distribution of compiled builds is still not authorized**
  — see [COMMERCIAL-USE.md](../../COMMERCIAL-USE.md).
- The engine patches Spotify's executable and reads/writes its offline data. It has the same
  access as Spotify. Only install builds you trust, and do not share exported files containing
  account data.
- Chroma account/Plus server features (cloud Workshop, cloud playlists) are **Not currently
  available** and are not part of Pixie.

## Troubleshooting

| Symptom | Meaning |
|---|---|
| No Download row in the player/artist menu | Pixie not loaded (diagnostic build or an old IPA), engine symbol missing, or the artist URI/menu selector was not valid |
| Settings page says Pixie is not loaded | `SpotifyAudioProbe.dylib` is absent or failed verification/load |
| Menu row shows “Unknown” | The engine did not answer the track state within the short timeout; try again |
| Offline button still uses Spotify's own download | Pixie's remote-download capability is not active or its flag was turned off in All flags |
| Saved lyrics not appearing offline | Offline-lyrics patch missing, saving off, lyrics never saved for that track, or the SQLite schema changed |
| Batch refresh stops | It was cancelled or the app went to background; reopen the Saved lyrics page and run it again |
| Build fails at “Pixie preflight” | `vendor/vitrine-pixie/` is incomplete. Restore it; do not use `--no-pixie` for normal builds |

## Verification status

- Host/static suites cover pipeline default-on and escape hatch, preflight, 9.2.4/9.1.90
  profiles and 9.2.8 refusal, symbol lookup, host wiring and offline-lyrics store rules. The Pixie
  engine build and verifier passed on temporary copies of the 9.2.4 test IPA.
- **Unverified on a device:** every download lifecycle stage — initiation, progress/completion,
  export, Offline Backup playback, offline-lyrics rendering, cache and cleanup, and interactions
  with real Spotify accounts. The unexecuted checklist is
  [Pixie 9.2.4 device validation](../detailed/spotify-compatibility/spotify-924-device-validation.md).

## Related documents

- [Architecture: Pixie](../detailed/architecture/pixie.md)
- [Networking](../detailed/architecture/networking.md)
- [Lyrics](../features/lyrics.md)
- [Troubleshooting](../troubleshooting.md)
