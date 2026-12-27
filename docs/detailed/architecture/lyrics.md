# Lyrics

Spotium's lyrics stack feeds the redesigned Apple Music style lyrics view, the native glass lyrics
card/full-screen page, the lock screen, the Live Activity and Pixie's offline lyrics. It is one of
the largest subsystems and is split across `Shared/Lyrics`, `Shared/LyricsSources`,
`Shared/LyricsTranslation`, `Shared/LyricsMeanings`, `Shared/LockScreenLyrics`,
`Shared/LockScreenArtwork`, `Redesigned/Lyrics` and `Native/Lyrics`. Runtime behaviour is
**unverified on a device**; host and simulator harnesses cover pieces (TTML, LRC, romanisation, UI
layouts).

## Sources and merge order

`Shared/LyricsSources/LyricsSources.{h,m}` asks configured providers in the user's order and keeps
the best answer rather than the first (plain text does not shut out a later word-timed source).
A fresh install with no stored order enables every provider in table order; an empty stored order
turns every source off, and a stored order keeps exactly the user's selection. The first complete
timed answer ends the search, so QQ Music and KuGou run only when earlier sources have no complete
timed result. If no source is enabled, Spotium leaves Spotify's own lyrics alone and does not
install the request swap behavior. Offline-lyrics observers install at load even when every source starts off; enabling
a source later starts its checks and refresh handling without a relaunch, while removal still
cleans saved lyrics while sources are off. Provider keys (order stored in
`spotifyglass.lyricsProviders`):

| Provider | Source and shape | Timing | Notes |
|---|---|---|---|
| Imported LRC / local files | `LocalLyrics.{h,m}`, `LocalLyricsPage.m` | Per file (line or word) | Imported files win over network sources; local file keys follow renames |
| Spicy Lyrics | Developer Platform API by Spotify track id (`api.spicylyrics.org`) | Community word/syllable timing when available | Own key in Keychain (`sl_pk_` publishable key); required provider/sync-maker credit shown and linked; adapted from Vitrine (GPL-3.0) |
| BiniLyrics | Apple Music TTML (via BiniLyrics service) | Word/syllable-level when available | TTML reader also carries duet voices, backing vocals, pronunciation and translations |
| AMLL | AMLL TTML DB API by Spotify track id (`api.amll.dev`) | Community word timing | Data CC0; adapted from Vitrine (GPL-3.0); misses remembered |
| Musixmatch | Matched by Spotify track id with an anonymous token | Word timing where richsync exists | No name needed |
| Unison | Apple Music TTML | Word/syllable-level | Second TTML source |
| NetEase | Search | Word timing from `yrc` when available | Needs track name/artist |
| LrcLib | Open, keyless LRC | Line timing | Floor under the other sources; part adapted from Glassify (GPL-3.0) |
| PetitLyrics | Search XML and timing sheet | Line timing | Japanese catalogue; independently implemented from the protocol documented by the MIT-licensed Lyra decoder |
| QQ Music | Search and PlayLyricInfo (decoded LRC) | Line timing | GPL-3.0 Glassify adaptation; fallback after LRCLIB/PetitLyrics |
| KuGou | Search and download (packed KRC, zlib) | Word timing | GPL-3.0 Glassify adaptation; fallback after QQ Music |
| Genius | Search and embed | Untimed | Last-resort fallback; independently implemented; includes annotation clues |

`SGTTML.m` parses Apple Music TTML: timed lines/words, second voice, backing vocals, translation
and pronunciation in the head; `SGLyricsResult` carries page lines (`texts`/`starts`, ♪ over
breaks, empty last line) and karaoke lines. The chain merges answers and notes failed/timed-out
requests instead of caching “no lyrics” (`SGLyricsNoteReply`). `LyricsSourcesPage.m` is the ordered
list page. Additionals: `SGKeyLyricsAllTracks` (offer lyrics card even when Spotify's metadata says
none), `SGKeyLyricsCredit` (show source name in redesign), `SGKeyLyricsSimulateWords`,
`SGKeyLyricsRomanised`, and `SGKeyLyricsKeepAwake` (`spotifyglass.lyrics.keepAwake`, default on;
keeps the screen awake while the lyrics view is open and a song plays, through
`Shared/Lyrics/LyricsAwake.{h,m}`). Spicy Lyrics API terms require naming the provider and
crediting/linking a community sync's maker and uploader; `SpicyLyrics.m` marks that credit as
required so it appears even when Show source is off. The Spicy key lives in the Keychain, not in
exported settings.

### Spotify integration (`LyricsHook.x`, `KaraokeSource.x`)

- `LyricsHook.x` swaps Spotium's lines into Spotify's `color-lyrics` response: Spotify's own 200
  gets our lines; a track Spotify has none for is sent to a donor track that has one (so the reply is
  a real 200); a 404 for an unseen track is held until the chain answers. The per-track card list
  (`scrollsita`) gets a lyrics section added when missing, `has_lyrics` is forced on, the walk is
  prefetched at track change, and the player card-loading timeout flag is forced to 5 s while a
  source is on. Requests sent by Spotium itself carry `SGLyricsOwnRequestKey` so the hook leaves
  them alone.
- `KaraokeSource.x` reads lines from the color-lyrics body (protobuf or JSON, via
  `Protobuf.{h,m}`) and the player clock from `PlayerState.x`. It keeps lines per track, supports
  explicit spclient requests and Spotify JSON timing improvements, and exposes the Spotify
  authorization header only for Spotify's own `spotify.canvaz.cache` request (never sent to lyrics
  sources). `SGKaraokePlayingTrack`, `SGKaraokePositionMs`, `SGKaraokeSeek`, `SGKaraokePlayer` feed
  the views.
- `KaraokeTiming.m` estimates word times inside line-timed lines (used for estimated word timing /
  lock-screen splitting). `KaraokeSource.x` and `Lyrics.h` define `SGKaraokeDelayMs` /
  `SGKaraokeSetDelayMs` for the global delay (`spotifyglass.lyricsDelay`, 0–1000 ms) and, when
  `spotifyglass.lyricsDelayPerOutput` is on and an output delay exists in
  `spotifyglass.lyrics.output`, the current audio output's delay (`LyricsDelayCore.{h,m}`, pure
  clamp/selection helpers).

## Display and text features

- **Timing levels:** `SGKaraokeTimingWords` (source-timed words), `SGKaraokeTimingLine` (line start,
  estimated words), `SGKaraokeTimingNone` (static). `SGKaraokeChronologicalLines` sorts timed lines
  stably by start time (untimed lines keep their source order); `SGLyricsPageLines` emits monotonic
  start/end times with breaks, `KaraokeSource.x`/`LyricsHook.x` sanitize lines before caching, and
  `SGLyricsNormalizeTextsAndStarts` sorts aligned synced `starts`/`texts` pairs during the source
  merge and before Pixie's offline cache save. Malformed non-line entries are filtered without
  sending timing selectors; `SGKaraokeLeadLine` accepts unsorted lines but returns an index into the
  caller's array. This prevents synced lyrics whose lines go back in time from breaking the page
  or being stored out of order. `SGKaraokeLeadLine` picks the line to name when two voices overlap
  (earliest line still being sung), used by lock screen and Live Activity.
- **Voices/alignment:** `SGKaraokeAlignVoices` puts the first-heard voice leading and the next
  trailing; `SGKaraokeCompare`/view logic lays duet sides apart.
- **Translations:** `Shared/LyricsTranslation` (`LyricsTranslation.{h,m}`, `CloudTranslation.{h,m}`,
  `SavedTranslations.m`): source-provided translations (TTML) and cloud translation options
  (`spotifyglass.lyrics.translator`, `spotifyglass.lyrics.cloud.provider`,
  `spotifyglass.lyrics.translateEverySong`, language choice
  `spotifyglass.lyricsTranslationLanguage`). Displayed in the redesign, where the user can choose
  which of lyrics, pronunciation or translation is set largest and the translation language.
- **Pronunciation + romanisation:** TTML pronunciation (words timed with the line) and
  `Romanise.m` (`spotifyglass.lyricsRomanised`) for lines in other scripts; Japanese detection
  selects the romanisation path. Right-to-left text follows natural direction.
- **Meanings:** `Shared/LyricsMeanings/Meanings.{h,m}` plus `Redesigned/Lyrics/MeaningSheet.m`
  provide a line-meaning sheet when data is available; the Chroma `CH-LS-05` Genius-backed status
  is `unknown` and no server parity is claimed. Key `spotifyglass.lyricsMeanings`.
- **Lyrics views:**
  - `Redesigned/Lyrics/SGRKaraokeView.{h,m}` + `LyricsPage.x` + `KaraokePage.x` — Apple Music style
    view on glass: words light as sung, overlapping voices lit together, stack advances when the
    first is finished, instrumental breaks ≥ 7 s show three breathing dots on a Core Animation
    timeline, pronunciation under words and translation under lines, display size ordering
    (`LyricsText.{h,m}` / `LyricsTextSettings.m`), corner button shown only when data exists.
  - `Redesigned/Player/PlayerLyrics.x` embeds the karaoke view in the redesigned player; landscape
    layout in `PlayerLandscape.m`; `SGRPlayerLyricsOrientationChanged` in `App/Pages.m`.
  - `Native/Lyrics/LyricsPage.x` — full-screen lyrics on glass; `Native/Player/LyricsCard.x` —
    glass lyrics card; declutter switches hide inline/card/player lyrics (`spotifyglass.hide.*`).
- **Lyrics page settings** (`App/Pages.m`, `Shared/Lyrics/LyricsSettings.m`): Sources, Imported LRC
  files, Spicy Lyrics key row (when available), Lyrics for every track, Show source (redesign), Lock
  screen lyrics, Glass lyrics (native), Display (Keep screen on, Simulate word timing, Romanized
  lyrics, Delay, Delay per output, text sizes, translation language, meanings, landscape lyrics,
  auto-hide landscape controls), translation section, and the Lock screen widget page for animated
  artwork.

## Lock screen, artwork and Live Activity

- **`Shared/LockScreenLyrics/LockScreenLyrics.x`** hooks `MPNowPlayingInfoCenter`
  `setNowPlayingInfo:`/`nowPlayingInfo`. When `spotifyglass.lockScreenLyrics` is on, it stores
  Spotify's dictionary, runs a 0.25 s timer only while playback rate indicates playing, computes
  the current line using the player clock minus the lyrics delay, splits long lines into balanced
  pieces (≤ ~30 chars), and resends the info with the artist replaced by the current line. Between
  lines (4 s past sung end with next far off) it restores the artist. It requests lyrics through
  `SGKaraokeRequestLyrics` if none are kept. Only Spotify's own dictionary goes back to Spotify.
  **This is the current-line swap only; no Chroma lock-screen style picker/full-screen styles.**
- **`Shared/LockScreenArtwork/LockScreenArtwork.{h,m,x}`** places an `MPMediaItemAnimatedArtwork`
  under an iOS 26 animated-artwork key (checking available keys/aspect via
  `SGAnimatedArtworkAvailable`/`SGAnimatedArtworkKey`) and re-applies it on lock-screen lyrics
  rewrites. Sources: track Canvas from metadata (`SGCanvas`) or the album's Apple Music animated
  cover (`SGAppleArtwork`), in the order in `spotifyglass.lockscreen.artworksources` (default
  Spotify then Apple Music). `SGArtworkFile` downloads/crops and caches clips (Caches, 120 MB cap).
  Rows live on the Lock screen widget page; below iOS 26 a row explains what is missing.
- **Live Activity** shows the current line plus next line, or the queue, or controls/timer. See
  [Player and playback](player-and-playback.md).

## Pixie offline lyrics integration

`Shared/Pixie/OfflineLyrics.x` and `OfflineLyricsStore.swift` save lyrics for Pixie-downloaded
tracks into Spotify's `lyrics_offline.sqlite3` when Pixie's offline-lyrics patch is present
(`SAPOfflineLyricsPatched`), using Spotify's own Codable entity types and keeping replaced rows in
`spotium_lyrics_projection_v1` for restoration. `SGPixieLyricsBridge` serves Pixie's Lyrics page
(snapshot, enable/disable, cancel, library scan, batch fetch, delete). Playback falls back to
`SGPixieSavedLines` when no source answered; source-order/timing/imported-LRC changes trigger a
refresh of saved songs (`spotifyglass.pixieOfflineLyricsRefresh`,
`spotifyglass.pixieOfflineLyricsSources`); saving can be turned off with
`spotifyglass.pixieOfflineLyrics`. Cancellation uses an `sg_askGeneration` counter so stale
callback answers are not saved. See [Pixie](pixie.md) and
[docs/detailed/research-and-evidence/pixie/pixie-integration-architecture.md](../research-and-evidence/pixie/pixie-integration-architecture.md).

## Failure behavior and limits

- Sources answer asynchronously; timeouts/HTTP failures do not poison the missing-track cache. A
  walk that ends with no lyrics is cached only when every source was asked and no request failed.
- No lyrics source on: Spotium leaves Spotify's lyrics untouched and does not create the offline
  lyrics table.
- Missing lyrics for a track: the card is not forced; lock screen keeps the artist.
- Pixie absent or not patched: offline lyrics hooks no-op; the player uses live sources/fallback.
- Plain-text lyrics do not light word by word; estimated word timing is off by default.
- **Unverified on a device:** color-lyrics/donor request swap, spclient timing requests, cloud
  translations, meanings data, lock-screen swap, animated lock-screen artwork, live lyric sync with
  speed/pitch, and offline SQLite rendering.

## Tests

- `harness/lyrics` (LRC parser and romanisation via simulator scripts `test-lrc.sh`,
  `test-romanise.sh`; builds `LyricsHarness.app`; build warning recorded).
- `harness/phase21` (simulator checks for stable out-of-order sorting, monotonic page lines and
  failed-walk cache protection; host licence-text checks and simulator settings UI checks).
- `harness/phase7` checks lock-screen lyrics wiring as a static regression.
- `harness/vitrine` checks the GPL/attribution of ported modules only (not lyrics itself).
- `outputs/test-results.md` records simulator results; there is no current device result.

## Related documents

- [User guide: lyrics](../../features/lyrics.md)
- [Pixie](pixie.md)
- [Player and playback](player-and-playback.md)
- [Feature matrix](../verification/feature-matrix.md) (CH-LS-01 … CH-LS-10)
