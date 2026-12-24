# Lyrics

**Status: Experimental.** Spotium can show timed, translated and word-highlighted lyrics in
Spotify, on the lock screen, in the Dynamic Island/Live Activity and offline with Pixie. None of
the lyrics runtime paths have been verified inside Spotify 9.2.4 on a physical device. The
simulator player recording in the repository gallery shows the real karaoke view with fixture
lyrics, not a live Spotify run.

## Enabling lyrics sources

**Mod Settings → Player → Lyrics → Sources**. Turn on and order the sources you want, top to
bottom:

| Source | What it provides | Notes |
|---|---|---|
| BiniLyrics | Apple Music TTML (word/syllable timing, duet voices, backing vocals, pronunciation, translations) | Apple Music lyrics through the BiniLyrics service |
| Unison | Apple Music TTML | Second TTML source |
| Musixmatch | Richsync word timing where available | Matched by Spotify track ID; no account needed |
| NetEase | Word timing where available | Uses track name/artist |
| LrcLib | Line-timed LRC | Open and keyless; useful as a floor |
| Imported LRC files | Your own `.lrc` files | Imported files take priority; for local files, matching follows renames |

If no source is enabled, Spotium does not touch Spotify's own lyrics. The chain tries sources in
your order and keeps the best answer (so a plain-text answer does not block a later word-timed
source). A timed-out or failed source does not mark a track as having no lyrics and is not cached
as an empty result.

## Display options

- **Lyrics for every track** (`spotifyglass.lyricsAllTracks`): try to show lyrics even when
  Spotify says a track has none.
- **Show source** (`spotifyglass.lyricsCredit`): show the provider name in the redesigned lyrics
  view.
- **Simulate word timing** (`spotifyglass.lyricsSimulateWords`): estimate word positions inside
  line-timed lyrics. It is not the same as source word timing.
- **Romanised lyrics** (`spotifyglass.lyricsRomanised`): show romanisation for non-Latin lines.
- **Delay** (`spotifyglass.lyricsDelay`, 0–1000 ms): shifts lyric highlighting if your output
  lags. **Delay per output** (`spotifyglass.lyricsDelayPerOutput`) remembers a delay for the
  current audio output and falls back to the global delay when unset.
- **Text sizes / ordering** (redesign): choose which of lyrics, pronunciation or translation is
  shown largest; **Lyrics style** offers Default, Pillars and Neon.
- **Translation language** (`spotifyglass.lyricsTranslationLanguage`), **Meanings**
  (`spotifyglass.lyricsMeanings`), pronunciation alphabet (Latin or Hangul) and landscape lyrics
  options.
- **Lock screen lyrics** (`spotifyglass.lockScreenLyrics`): replaces the artist line on the lock
  screen with the current lyric line (long lines can be split in two). This is only the
  current-line swap; Chroma's lock-screen styles and full-screen lock-screen lyrics are **Not
  currently available**.
- **Glass lyrics card** (`spotifyglass.lyricsCard`): Native look only.
- **Animated lock-screen artwork** (`spotifyglass.lockscreen.animatedartwork`, on by default on
  iOS 26+; source order `spotifyglass.lockscreen.artworksources`): uses Spotify Canvas or Apple
  Music animated cover art, with a 120 MB cache. Requires iOS 26+.

## Where lyrics appear

- **Redesigned look (iOS 18+):** Apple Music-style view embedded in the player — words light as
  they are sung, duet voices lead/trail on their sides with overlapping lines lit together,
  instrumental breaks of 7 s or more show three breathing dots, pronunciation under words and
  translation under lines, tap-to-seek and landscape layout. Page splitting and malformed or
  overlapping timing entries are handled defensively.
- **Native look:** full-screen glass lyrics page and a glass lyrics card in the player (when
  enabled). Hide switches in Player settings control inline/card/player lyrics.
- **Lock screen:** current line replaces the artist line while playing (4 s after a line ends
  with the next still far away the artist returns).
- **Live Activity (iOS 17+):** the Lyrics view shows the current line and the next in the Dynamic
  Island/lock screen.
- **Offline:** saved lyrics render when Spotify plays a Pixie offline track without a live source
  (see [Pixie Download Manager](../guides/pixie-download-manager.md)).

## Translation and meanings

The Translation section offers Apple's on-device translation where available and a configurable
cloud provider (`spotifyglass.lyrics.translator`, `spotifyglass.lyrics.cloud.provider`,
`spotifyglass.lyrics.translateEverySong`). Enabling every-song translation sends lyric text to
the selected provider. Translations supplied by TTML sources display without a separate request.
Meanings data comes from Spotium's local meanings data path; the Chroma Genius-backed server
feature is **Not currently available** and recorded as unknown in the feature matrix.

## Imported LRC and local files

- Import `.lrc` files to override a track's lyrics. For local files, line/link handling follows
  renamed files. The Local Files page has an entry for imported lyric files and an LRC-links
  switch (`spotifyglass.localFiles.lrcLinks`).

## Troubleshooting

| Problem | Things to check |
|---|---|
| No lyrics at all | Is at least one source enabled? Did the source respond? Does Spotify's own card show lyrics for the track? |
| Wrong timing | Try a word-timed source higher in the order, adjust the delay, and check per-output delay mode |
| Lyrics stop after a source fails | Failures are not cached as “no lyrics”; retry the track or switch source order |
| Lock screen still shows the artist | Lock screen lyrics off, no lines yet, or Spotify's now-playing hook shape differs; unverified on a device |
| No animated artwork | iOS below 26, switch off, Spotify Canvas/Apple Music unavailable, or the track has no animated art |
| Offline tracks have no lyrics | No source enabled when lyrics were fetched; enable Pixie offline lyrics and refresh saved lyrics on the Pixie page |
| Duplicate/broken lines | Imported LRC may be malformed; remove the imported file and retry |

## Limitations

- Runtime integration with Spotify 9.2.4's color-lyrics/spclient/card data is reverse-engineered
  and **unverified on a device**.
- Lock-screen current-line splitting is approximate; it only replaces the artist field.
- Cloud translation and meanings depend on external services and network availability.
- Plain-text lyrics cannot highlight word by word; estimated word timing is approximate.
- Syncing with speed/pitch changes is not device-tested.

## Related documents

- [Architecture: lyrics](../detailed/architecture/lyrics.md)
- [Pixie Download Manager](../guides/pixie-download-manager.md)
- [Troubleshooting](../troubleshooting.md)
- [Feature matrix](../detailed/verification/feature-matrix.md) (CH-LS-* IDs)
