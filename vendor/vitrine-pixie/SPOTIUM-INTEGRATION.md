# Spotium integration of the Pixie engine

This directory is a vendored copy of the Pixie 1.5 companion engine from Vitrine
(`vendor/vitrine-pixie`), integrated into Spotium as a required part of the v4 build. It is not a
separate app and not an optional add-on: `scripts/pipeline.sh` applies it to every build unless
`--no-pixie` is passed, and `scripts/verify-pixie.py` checks the result.

## Upstream and license

- Upstream: Vitrine (`https://github.com/codeboy2012/vitrine` in this workspace; original
  `https://github.com/My-Name-Is-Jeff/vitrine`), audited at commit
  `25deb9a6c40ed23696f982c8744a3b7daf0757a8` (Vitrine `1.0.0-beta.24`), and the bundled
  `Glongq/Vitrine-Pixie` companion tree.
- Pixie engine: Pixie Manager **1.5** (`SAP_PIXIE_BUILD` reports `v1.5`), evolved from Glongq's
  EeveeSpotifyReincarnated downloads extension.
- License: **GNU GPL-3.0** for this engine and the Vitrine/Pixie host adaptations. The full license
  text is in `LICENSE` in this directory. `NativeDownloads/vendor/M4A-NOTICES.md` carries the
  third-party M4A/AAC/stb_vorbis notices and is embedded in the IPA by the builder at
  `PixieExportLicenses/M4A-NOTICES.md`; the same builder embeds this directory's GPL-3.0 license
  text at `PixieExportLicenses/GPL-3.0.txt`.
- Spotium's tracked root `LICENSE` was aligned to GPL-3.0 in Phase 11 (owner-approved, with upstream
  PwEevee's license text). The Pixie engine and the adapted host files remain GPL-3.0; their
  attribution and notices are preserved. Remaining provenance questions are recorded in
  `outputs/licensing-redistribution-review.md` (Phase 5 and Phase 11 addendum) and
  `outputs/phase11-completion-report.md`.
- `SOURCE.md`, `NativeDownloads/`, `NativeDownloads/targets/`, `NativeDownloads/tests/` and all
  other upstream files are preserved as received. `NativeDownloads/source-manifest.json` is the
  upstream manifest and was not regenerated for the Spotium edits below.

## Changes made for Spotium

Only these files inside this vendor tree differ from the audited Vitrine copy:

1. `NativeDownloads/tools/build_vitrine_9190.py` — `build_identity()` writes
   `SAP_BUILD_REVISION "spotium-<version>-spotify-<build>"` and adds
   `SAP_SPOTIUM_SOURCE_COMMIT` beside the upstream `SAP_VITRINE_SOURCE_COMMIT`. No patch logic,
   profile selection, target data or source manifest changed.
2. `NativeDownloads/src/UI/PixieManagerSettings.m` — the About footer reads
   `Spotium Pixie (Vitrine-Pixie v1.5)` instead of `Vitrine-Pixie v1.5`. The upstream GitHub and
   Telegram links in the About page are kept for attribution.
3. `NativeDownloads/tools/export_release_materials.py` — `notices()` also embeds the companion's
   `vendor/vitrine-pixie/LICENSE` as `PixieExportLicenses/GPL-3.0.txt` beside
   `M4A-NOTICES.md`. No patch logic, source or notice text changed.

`SPOTIUM-INTEGRATION.md` (this file) is new.

## Spotium host integration (outside this directory)

The engine is a companion Mach-O dylib, `SpotifyAudioProbe.dylib`, embedded in
`Payload/Spotify.app/Frameworks/` by the builder. It exports C entry points that Spotium's tweak
looks up with `dlsym`; Spotium does not link against it at compile time.

- `tweak/Sources/Shared/Pixie/PixieDownloads.{h,m}` — symbol lookup limited to the mapped
  `SpotifyAudioProbe.dylib` image; forces Spotify's remote-downloads flags while Pixie is loaded;
  bridges track download/state, artist picker, account-attribute rewriting and the offline capability
  flags.
- `tweak/Sources/Shared/Pixie/PixieSettings.m` — `SGPixieSettingsPage()` returns
  `SAPCreateDownloadsSettings()`, so the Mod Settings row opens the engine's own manager page
  (Offline Backup, Export, Lyrics, Troubleshooting, About) and shares its state. Without the engine
  it returns an explanatory page instead of a fake settings screen.
- `tweak/Sources/App/ModSettings.x` — adds the "Pixie Download Manager" row to Spotium's Mod
  Settings, with the engine status as its value.
- `tweak/Sources/Shared/AdBlock/AdNetwork.x` — routes `nebula/v1/configuration/attributes` through
  `SAPRewriteOfflineAccountAttributes`, forces `core-offline.offline_playable_cache` through
  `PixieNetwork.m` when `SAPOfflineBackupPatched()` is true, strips cache validators on those
  requests and replays the cached rewritten body on a 304. This runs even when Spotium's own ad
  blocking is off.
- `tweak/Sources/Shared/Pixie/PixieNetwork.{h,m}` — `SGPixieForceOfflineBackup()` protobuf rewrite
  (adapted from Vitrine's `SGForceRemoteBool`).
- `tweak/Sources/Shared/Pixie/OfflineLyrics.x` and `OfflineLyricsStore.swift` — Pixie's offline
  lyrics queue and `SGPixieLyricsBridge`, adapted to Spotium's lyrics sources, cache, imported LRC
  files and `SGPixieLyricsSimulateWords` key. Saved lines are written to Spotify's own
  `lyrics_offline.sqlite3`; Spotium's ownership table is `spotium_lyrics_projection_v1`.
- `tweak/Sources/Shared/Lyrics/KaraokeSource.x` and `Shared/LyricsSources/LyricsSources.{h,m}` —
  saved-line fallback for offline playback, plus `SGLyricsNoteTrackNames` and
  `SGLyricsForgetTrack` needed by the offline lyrics queue.
- `tweak/Sources/Shared/Pixie/PlayerDownload.x` — "Download" / "Downloaded" / "Downloading…" row in
  Spotify's player context menu. It lives in `Shared/` so it runs under either Spotium look without a
  Native-only `%ctor`.
- `tweak/Sources/Shared/Pixie/PixieArtistMenu.x` — "Download artist…" row in an artist page's
  context menu that opens Pixie's artist download picker. (Spotium's redesign Kit has no generic
  artist-header action slot, so the entry point is the context menu; the picker and flow are Pixie's.)
- `tweak/Makefile` — links `sqlite3` for the offline lyrics store.

## Build and test

```sh
# Target profile selection (no output profile: check only)
python3 vendor/vitrine-pixie/NativeDownloads/tools/select_target.py /path/to/decrypted.ipa

# Full Spotium pipeline: Pixie is applied and verified by default
scripts/pipeline.sh /path/to/decrypted.ipa -o out/Spotium.ipa

# Verify an output IPA
python3 scripts/verify-pixie.py out/Spotium.ipa

# Pixie source/integration tests
sh harness/pixie/test.sh
```

Known limits preserved from upstream: with a profile build, export, Offline Backup, native trace,
restriction guard and diagnostics are enabled; with `--generic` (no matching target profile),
export and profile diagnostics are skipped and only code-shape patches are applied. The 9.2.8
profile discovery failure (`select_target.py` exit 3) and the 9.2.8 Offline Backup page hang are
documented in `docs/detailed/licensing-and-provenance/pixie-implementation-and-provenance.md` and
`docs/detailed/spotify-compatibility/spotify-compatibility-matrix.md`.
