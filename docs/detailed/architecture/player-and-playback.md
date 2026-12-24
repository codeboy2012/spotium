# Player and playback

Spotium's playback features work under both looks. They share one player-state observer and one
set of guarded transport commands, and add audio processing, gestures, haptics, menus and a Live
Activity around Spotify's own player. None of this page's runtime behaviour has been verified on a
device in Phases 5–8.

## Shared player state and control

- **`Shared/Player/PlayerState.x`** hooks Spotify's now-playing platform observer
  (`-[_TtC23NowPlaying_PlatformImpl28StatefulPlayerImplementation player:stateDidChange:]`) and,
  until that reports, observes the first `SPTEsperantoPlayer` that Spotify adds an observer to.
  `SGAddPlayerStateObserver` holds observers weakly and calls them on the main thread when the
  track, context, paused/playing/loading or shuffle changes (not for position). `SGPlayerState()`
  returns the last `SPTPlayerState`; `SGPlayerInstance()` returns the player instance.
- **`Shared/Player/PlayerControl.{h,m}`** sends transport and play commands
  (`SGPlayerPlayURI`, `SGPlayerTogglePlayPause`, `SGPlayerSkipToNext`, `SGPlayerSkipToPrevious`,
  `SGPlayerSeekTo`, `SGPlayerSetShuffle`, `SGPlayerSetRepeatMode`). Every private selector is
  looked up at call time and checked; if absent, the command returns NO and no exception is
  thrown. `SGPlayerControlCapabilities()` reports which remote controls the phone player supports
  to the Web Player UI.
- **`Shared/Player/PlayerEvents.x`** announces the full-screen player opening/closing through the
  shared presentation controller, so both looks' karaoke/player views can pause heavy work during
  the animation.
- **`Shared/Player/SpeedPitch.{h,x}` / `SpeedPitchMenu.x`** exports
  `SGPlayerMenuIsPlayers(menu)` so every feature that adds a row to the player's “more” context menu
  (Speed and pitch, Pixie's Download row, Edit info for local files) agrees on the sheet and does
  not fight over the header/footer slots.

## Speed, pitch and output gain

Spotium does not rely on Spotify's per-track speed setting (unavailable for normal songs). It
processes Spotify's audio:

- `SpeedPitch.x` rebinds the executable's import of `AudioUnitSetProperty` and intercepts the
  `MakeConnection` call connecting Spotify's mixer to its RemoteIO output unit. It replaces that
  connection with a render callback that pulls the mixer through Apple's time-and-pitch audio unit
  (`SGTimePitch`, `AudioUnitSubType_NewTimePitch`) at normal rate when unchanged, or through the
  unit when speed ≠ 1 or pitch ≠ 0.
- It rebinds `AudioOutputUnitStart` to learn the client and hardware audio formats and optionally
  install a render notify. If the connection is never seen, pitch falls back to processing finished
  RemoteIO buffers in place; speed is unavailable in that fallback.
- `SPTPlayerState.playbackSpeed` is hooked so Spotify's position clock advances with the chosen
  speed; scrubber, lyrics and lock screen follow.
- Speed and pitch last until Spotify quits; they are not stored. `SGSetPlayerSpeed`,
  `SGSetPlayerPitch` are driven by the expandable menu rows. Output gain (`SGPlayerSetGain`) is
  used by the sleep timer fade; it is applied in the final output format and works regardless of
  whether the time/pitch chain or fallback is active.

Harnesses: `harness/pitch/` (Mac), `harness/speed/` and `harness/menu/` (simulator). Device audio
behaviour remains unverified; see `outputs/test-results.md` for harness build status.

## Gestures and hardware keys

- **`Shared/Gestures`** — double-tap zones over the player artwork: grid split 2×1, 3×1 or 3×3;
  each cell maps to an action (nothing, seek back/forward by a chosen step, play/pause, next,
  previous, shuffle, repeat). Both looks hook the recognizer onto their player. Settings page:
  Player → Gestures.
- **`Shared/HeadGestures`** — AirPods/head nod and shake detection via Core Motion
  (`SGHeadDetector`). Sensitivity 50–200%; learned thresholds; each gesture maps to an action
  (like, next/previous, seek, play/pause, shuffle, etc.); defaults are Like for nod and Next track
  for shake. Settings page: Player → AirPods gestures.
- **`Shared/Player/KeyCommands.{h,m,x}`** — hardware keyboard shortcuts under both looks: Space
  (play/pause), Cmd+Right (next), Cmd+Left (previous). `KeyCommands.x` hooks
  `ContainerUI_RootUIInternalImpl.RootViewController` (`keyCommands`, `canPerformAction:`),
  refuses actions while the first responder conforms to `UITextInput` or when no player instance
  exists, and skips a command if Spotify already has one with the same input/modifiers. Commands
  call Spotium's guarded `PlayerControl` functions.

## Vibrations and Music Haptics

`Shared/Haptics` works under both looks and applies immediately.

- **Button taps** (row label since Phase 8; key `spotifyglass.haptics.controls`, default on when
  the feature exists; includes `spotifyglass.haptics.controls.strength`, 10–100%):
  `ControlHaptics.x` taps UIKit feedback generators for player and now-playing-bar controls, the
  scrubber (tenths, ends, grab/release), cover swipes, gestures and the redesigned lyrics page's
  tap-to-seek, with the strength chosen for each kind. `SGFeedback.m` centralizes the mapping. The
  row was labelled “Controls”; the key is unchanged. Chroma 1.2.0's “In the background” Music
  Haptics switch is not implemented (no working background haptics, no placeholder row).
- **Music Haptics** (`spotifyglass.haptics.music`, off until enabled; strength 20–200%; Follows:
  Everything / Beat / Bass): `MusicHaptics.x` rebinds `AudioOutputUnitStart`, adds a render notify
  on Spotify's RemoteIO output unit, and passes each finished hardware-format buffer to
  `SGMusicAnalyzer.m` (plain C drum/bass analyzer on the render thread). A separate thread
  schedules Core Haptics taps/rumble aligned to when the sound is heard, at the configured strength
  and subject to `SGMusicFollows`. Nothing plays while Spotify is not the active app.
- Settings live in Player → Vibrations, in expanding cards handling button-tap strength, music
  strength and Follows.

## Sleep timer

- `Shared/Player/SleepTimer.{h,m}` implements Spotium's timer state and modes (at time,
  end of track, end of album) with a gentle fade using `SGPlayerSetGain`; it can pause Spotify
  through guarded player commands. It is exposed in the Live Activity control panel (and via
  `SpotiumSleepTimerIntent` / App Intents where available).
- `Shared/Player/SpotifySleepTimer.m` works alongside Spotify's own sleep timer (forces its options
  sheet in the redesign and hooks the fade).
- Key: `spotifyglass.sleepTimer.fade`. Harness: `harness/sleep-timer` (simulator, recorded passing
  in `outputs/test-results.md`; device unverified).

## Local Files

`Shared/LocalFiles` implements an in-app local audio library under both looks:

- Scans Spotify's `Documents` folder recursively for formats `mp3, m4a, flac, wav, aac, alac, ogg`,
  skipping hidden files and the `spoti.pw` folder; reads tags, duration and embedded artwork with
  AVFoundation; caches the library.
- Builds `spotify:local:<artist>:<album>:<title>:<seconds>` URIs with form-encoded parts, and plays
  them through Spotify's player via `PlayerControl`.
- Presents a “Your Files” browser with search, import, play, metadata edit and cover pick; edits
  are stored by URI (`spotifyglass.localFiles.edits`) and never modify the audio file. Covers live
  in `Application Support/spoti.pw/Local file covers` and reach Spotify's image loader through
  `spotify:localfileimage:` addresses.
- Lyrics for local files follow rename keys (`#<number>` suffix after a rename); imported LRC files
  and LRC links are handled in `Shared/LyricsSources/LocalLyrics*`.
- Settings page: Local Files (Open Your Files, Imported lyrics files, Clear Downloaded Covers).

Harness: `harness/local-files` builds and runs on the simulator with real generated WAV/AAC files
(recorded passing in `outputs/test-results.md`). Device behaviour remains unverified.

## Live Activity

`Shared/LiveActivity` (iOS 17+) provides a Live Activity on the lock screen and Dynamic Island in
three views: **Lyrics** (current line plus next), **Queue** (up next; tap a track to skip to it),
and **Control menu** (tabs for Controls, Queue and a sleep timer). The activity polls the shared
player state and sends updates only when displayed content changes; all updates are local (no push).
Taps run App Intents inside Spotify and may take a second or two to show. The switch and view apply
immediately; iOS only allows starting an activity while Spotify is in front.

Build integration: the widget is `extension/LiveActivity` (built by `scripts/build-extension.sh`);
App Intents metadata is merged by `scripts/merge-appintents.py`. Settings page: Mod Settings → Live
Activity. Default-off (`spotifyglass.liveActivity`); view stored in `spotifyglass.liveActivity.view`.

## Look-specific player code

- **Native look:** `Native/Player/Player.x` (full-screen player), `PlayerDeclutter.x` (hide cards
  and buttons), `LyricsCard.x` (glass lyrics card), `PlayerGestures.x`, `LyricsPage.x`,
  `NowPlayingBar.x` and settings sections in `Native/Player/PlayerSettings.m`. Switches hide
  artwork background, glass header buttons, Canvas, player sheet/header/slider/sticky-header
  flags, cards, lyrics preview/buttons, etc.
- **Redesigned look:** `Redesigned/Player/*` (header, artwork, cards, controls, footer, field,
  gestures, lyrics, morph, scroll, landscape), `Redesigned/Lyrics/*`, `Redesigned/Navbar/*` and
  `Redesigned/NowPlayingBar/*`. The redesigned player forces its glass/new-player flags through
  `SGRedesignForceFlags` and uses the shared Speed and pitch and Pixie menu rows.
- **Lock screen widget page:** `SGLockScreenWidgetPage` (shared) hosts controls and animated
  artwork rows; animated artwork requires iOS 26.

## Lock-screen artwork

`Shared/LockScreenArtwork` puts an `MPMediaItemAnimatedArtwork` into `MPNowPlayingInfoCenter`'s
animated-artwork key on iOS 26+, sourced from the track's Canvas (`SGCanvas`) or an Apple Music
animated cover (`SGAppleArtwork`), in the user's source order. Clips are downloaded into Caches,
cropped once to the required shape and kept under a 120 MB cap. Settings: Player → Lock screen
widget → Artwork → Animated lock screen (key `spotifyglass.lockscreen.animatedartwork`, default
on; sources key `spotifyglass.lockscreen.artworksources`). The lock-screen lyrics timer re-applies
the artwork key whenever it rewrites now-playing info.

## Related documents

- [Audio effects](audio-effects.md)
- [Lyrics](lyrics.md)
- [Initialization](initialization.md)
- [Networking](networking.md) for the Web Player
- [Feature matrix](../verification/feature-matrix.md) for Chroma status
