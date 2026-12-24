# Audio effects

Spotium's audio-effects engine processes Spotify's sound in place before it reaches the speaker.
It works under both looks and has a detailed settings page in Mod Settings. It is **unverified on a
device**; host tests cover core filtering/parsing helpers, and simulator harnesses cover the
preferences page and the hook shape.

## Signal path and hook

Spotify plays through Core Audio units (`AudioUnitDriver2` in the binary: converter, EQ, mixer,
RemoteIO output), started with `AudioOutputUnitStart`. `Shared/AudioEffects/AudioEffects.x`:

1. Rebinds Spotify's import of `AudioOutputUnitStart` via `SGRebindImport` (chaining to what the
   slot held, including Music Haptics'/Speed and pitch's replacements).
2. For each RemoteIO unit Spotify starts, reads the **output-side (hardware) stream format** and
   adds an `AudioUnitAddRenderNotify`. After each render (post-render, bus 0), the notify converts
   the buffer into float lanes, calls `SGDSPEngineProcess`, and writes it back in place.
3. Handles interleaved/non-interleaved, 16/32-bit integer and float PCM, mono/stereo/multichannel
   as far as the engine's two-lane design allows (mono is duplicated and averaged back; channels
   past two are left alone by the engine). Buffers whose layout does not match the cached format
   are skipped and counted.
4. With the master switch off the notify returns immediately and Spotify's sound is untouched.
   Silence still passes through the engine so reverb/convolver tails ring out.
5. A serial queue (`SGDSPApply`) applies settings ~30 ms after a change, creates/updates the engine
   at the output sample rate, follows sample-rate/route changes, and periodically frees replaced
   resources. `SGDSPEngine` is created on first output start with the master switch on and lives
   for the process lifetime.

Threading: the render notify runs on the render thread and touches only atomics, scratch lanes and
engine render state; Spotify starts its unit on its own thread; settings changes and pages are
main-thread; `SGDSPStatus`/`SGDSPError` are callable from any thread. Format changes install a
property listener on the output stream format and restart the engine stream.

Engine source: `tweak/Sources/Shared/AudioEffects/SGDSP*.{h,m}` plus third-party static libraries
from `vendor/audio/` (`libbs2b` for crossfeed, WDL EEL2 for Liveprog). The vendor Makefile builds
`vendor/audio/build/ios/libsgaudio.a`; `tweak/Makefile` links it and only the relevant effect files
see its headers. The host harness cannot run the arm64 Mac CLI on this x86_64 host (see
`outputs/test-results.md`).

## Effects and keys

Master switch: `spotifyglass.dsp` (off until enabled; all effect settings apply only while on).

| Effect | Switch key | Value keys / notes |
|---|---|---|
| Output gain + limiter | — (always applied while master on) | `postGain` (dB), `limiterThreshold` (dB), `limiterRelease` (ms) under `spotifyglass.dsp.` |
| Multiband compander | `spotifyglass.dsp.compander` | `...compander.time` (s), `...compander.gains` (7 values, "a;a;..." at 95–7500 Hz, limit ±1.2) |
| Dynamic bass boost | `spotifyglass.dsp.bass` | `...bass.gain` (dB) |
| 15-band equalizer | `spotifyglass.dsp.eq` | `...eq.gains` (15 dB values at 25 Hz–16 kHz, limit ±12 dB); built-in preset list |
| Graphic EQ | `spotifyglass.dsp.geq` | `...geq.nodes` (AutoEq `GraphicEQ:` line), `...geq.path` (AutoEq headphone folder, empty for a user curve) |
| Convolver | `spotifyglass.dsp.convolver` | `...convolver.file` (name in library), `...convolver.mode` |
| ViPER DDC | `spotifyglass.dsp.ddc` | `...ddc.file` (`.vdc` in library) |
| Liveprog | `spotifyglass.dsp.liveprog` | `...liveprog.file` (`.eel` in library, EEL2 portable bytecode, no JIT) |
| Reverb | `spotifyglass.dsp.reverb` | `...reverb.preset` (preset index), `...reverb.amount` (0–100% of preset mix; zero turns switch off) |
| Stereo widening | `spotifyglass.dsp.wide` | `...wide.level` (percent, 50 = unchanged) |
| Balance | `spotifyglass.dsp.balance` | `...balance.value` (-100 left to 100 right) |
| Crossfeed | `spotifyglass.dsp.crossfeed` | `...crossfeed.mode` (libbs2b mode index) |
| Analog modelling (tube) | `spotifyglass.dsp.tube` | `...tube.drive` (dB) |

`SGDSPRangeFor(key)` defines min/max/fallback/step; setters clamp numbers and apply the effect.
`SGDSPResetAll()` resets every effect key except the master switch. `SGDSPStatus()` returns a
one-line status (off / waiting for output / running with sample rate and load); `SGDSPError(key)`
and `SGDSPErrorRevision(key)` expose why a file/script effect failed to apply.

## Files and libraries

`AudioEffects.h` and `AudioEffectsFiles.m` define three file libraries under
`Documents/spoti.pw/Audio effects/`:

- `Convolver` — `.wav`, `.flac`, `.irs` impulse responses
- `DDC` — `.vdc` ViPER DDC files
- `Liveprog` — `.eel` EEL2 scripts

`SGDSPImportFile` validates/copies a picked file, replacing same-named files; `SGDSPDeleteFile`
removes one; `SGDSPLibraryFiles` lists names; keys store the file **name** (the app container path
moves on reinstall). Settings pages: `AudioEffectsPage.m` (main page, curve views via
`SGDSPCurveView.m`, file libraries and Graphic EQ editor via `AudioEffectsLibraryPage.m`).

## Presets, AutoEq and per-output settings

`AudioEffectsPresets.{h,m}` and `AudioEffectsPresetsPage.m`:

- **Built-in presets** load a set of effects over a reset while keeping the Graphic EQ/headphone
  correction and turning the master switch on. Grouped lists and a random picker exist.
- **User presets** are stored as a dictionary under `spotifyglass.audioPresets` (outside the
  `dsp.` prefix so presets never contain presets): every `spotifyglass.dsp.*` key except the master
  switch, Graphic EQ included. Save/load/delete by name; `SGDSPValuesSnapshot()` and
  `SGDSPRestoreValues()` support snapshot/restore and now include the master switch (`SGKeyDSP`),
  so restoring a snapshot returns the on/off state as well as the effect values.
- **AutoEq headphones:** `AutoEq.m` parses AutoEq's `INDEX.md` (cached under Caches for a month or
  fetched from GitHub and jsDelivr), searches headphones, and downloads a headphone's GraphicEQ
  (applied into the Graphic EQ + master switch) or ParametricEQ file for EeveeSpotify's equalizer
  reader. It reads `AVAudioSessionRouteChangeNotification` as the single route observer.
- **Correction per output:** `spotifyglass.audioOutputs` remembers `{uid: {name, path, nodes}}`;
  `spotifyglass.audioOutputs.followed` records which output's correction is currently playing.
  `SGAutoEqOutputChanged` is called at launch and on route change.
- **Per-output presets (Phase 7, CH-MP-06 partial):**
  - `AudioEffectsOutputsCore.{h,m}` stores `spotifyglass.audioOutputPresets` as
    `uid -> {name, preset}` (outside the `dsp.` prefix so presets never copy per-output choices),
    with pure normalize/update/list/reset helpers.
  - `AudioEffectsOutputs.{h,m}` is called from `AutoEq.m`'s route observer **before** AutoEq's
    per-output correction. It applies the output's remembered built-in/user preset while the
    master switch state is respected (route changes do not turn effects on), snapshots manual
    settings before the first remembered output takes over, and restores them when moving to an
    output with no preset. Explicitly choosing a preset for the current output turns Audio effects
    on; choosing Off or Reset all outputs restores the snapshot.
  - `AudioEffectsOutputsPage.m` provides the “Preset per output” page (current output, preset
    picker, remembered outputs, confirm Reset all outputs); the main Audio effects page has the
    fourth row “Preset per output”.
- **Per-output lyrics delay:** `Shared/Lyrics/LyricsDelayCore.{h,m}` + `KaraokeSource.x` implement
  `spotifyglass.lyricsDelayPerOutput` and `spotifyglass.lyrics.output` (selection clamps 0–1000 ms,
  falls back to the global delay when unset/malformed). See [Lyrics](lyrics.md).
- **Per-song memory (Phase 19, reverb room added in Phase 20; CH-MP-06):**
  `PerSongAudio.{h,m,x}` stores `spotifyglass.audio.perSong` as
  `uri -> {speed, pitch, reverbOn, reverbAmount, reverbPreset, sequence}` behind the
  “Remember per song” switch (`spotifyglass.audio.perSong.enabled`). The watcher observes player
  track changes and background/termination notifications, captures the current values and
  restores a saved track when it plays again, retrying until speed, pitch and reverb have applied.
  `reverbPreset` is the 0–8 reverb room parameter (`SGKeyDSPReverbPreset`), clamped on write and
  re-read; legacy entries without it stay valid and leave the current room untouched, while a
  malformed preset is ignored. Restore uses `SGDSPSetReverbRestore(on, amount)` and
  `SGDSPSetReverbPresetRestore(preset)`, which never touch the Effects master switch
  (`SGKeyDSP`) or the Reverb on/off switch (`SGKeyDSPReverb`). The store caps at 500 entries and
  prunes the lowest persisted monotonic `sequence`; updating an entry refreshes its sequence, and
  an all-keys renumber guards against sequence wrap. Host tests: `harness/phase19/per_song_main.m`
  (48 checks); simulator helper test: `harness/phase19/reverb_restore_main.m` (20 checks). No
  Spotify-runtime or physical-device verification.
- **Not implemented:** Chroma's audio-file library assets (DDC/IR/scripts) are not bundled.

## Settings page and summaries

`AudioEffectsPage.m` builds Mod Settings → Audio effects: master switch with `SGDSPSummary()` under
it, then a section 0 with Presets, Headphones, Graphic EQ/headphone row and “Preset per output”,
then one expanding card per effect (controls visible while its switch is on). Every change goes
through the `AudioEffects.h` setters and applies while dragging. `SGDSPStatus()`, `SGDSPError()` and
error revisions feed the status line and refusal messages.

## Testing and verification

- `harness/phase7/test.sh` host tests (`audio_outputs_main.m`) cover preset snapshots/restore
  (including the master switch), per-output preset normalization/update/no-mutation and per-output
  lyrics delay selection/fallback/clamp; static tests check the route-observer ordering in `AutoEq.m`,
  the fourth Audio effects row, page wiring and single preference definitions.
- `harness/audio-effects/build.sh` builds a host-architecture Mac CLI and `harness/phase9/test.sh`
  runs it on a generated 12 s stereo 48 kHz WAV (`all passed: 0 failed`); `build-sim.sh` builds the
  simulator harness and `harness/audio-effects-page/build.sh` the settings page harness (built, not
  launched).
- **No audio output, effect quality, route-change or device UI verification has been done.**

## Related documents

- [Player and playback](player-and-playback.md)
- [Settings and preferences](settings-and-preferences.md)
- [User guide: audio effects](../../features/audio-effects.md)
- [Third-party components](../licensing-and-provenance/third-party-components.md)
