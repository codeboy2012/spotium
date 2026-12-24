# Audio effects

**Status: Experimental.** Spotium can process Spotify's sound on the phone before it reaches your
headphones or speaker. Everything runs locally in the Spotify process; no audio is uploaded.
Audible output, latency, CPU use and effect quality have **not** been verified on a physical
device, so start at low volume and treat this page as a guide to what the source implements.

## Where to find it

**Mod Settings → Audio effects.** The master switch is off until you turn it on; while it is off,
Spotify's sound passes through untouched. Under the switch, a status line shows whether the engine
is off, waiting for audio output, or running (with sample rate). Every effect has its own switch
and controls; changes apply while you drag.

## Effects

| Effect | What it does | Notes |
|---|---|---|
| Output gain + limiter | Level control and a peak limiter before output | Always active while the master switch is on |
| Multiband compander | Time-based gain riding across 7 bands | Time in seconds; 7 gain values in dB |
| Dynamic bass boost | Low-end boost | dB amount |
| 15-band equalizer | Graphic EQ at 15 fixed frequencies (25 Hz–16 kHz) | ±12 dB; built-in presets |
| Graphic EQ | AutoEq-style `GraphicEQ:` curve / parametric curve | Shared with the Headphones page; also stores a per-output curve |
| Convolver | Impulse-response reverb/room simulation | Import WAV/FLAC/IRS files into the Convolver library |
| ViPER DDC | ViPER dynamic device correction | Import `.vdc` files into the DDC library |
| Liveprog | EEL2 scripts (portable bytecode, no JIT) | Import `.eel` scripts into the Liveprog library |
| Reverb | Preset reverb with wet amount | Amount 0 turns the switch off |
| Stereo widening | Stereo width adjustment | 50% = unchanged |
| Balance | Left/right balance | -100 left to 100 right |
| Crossfeed | Headphone crossfeed (libbs2b) | Mode selector |
| Analog modelling (tube) | Valve-style saturation | Drive in dB |

The DSP runs on the output of Spotify's RemoteIO audio unit. It handles float and 16/32-bit
integer PCM, interleaved or planar, mono or stereo; channels beyond two are left untouched. When
the audio format or route changes, Spotium updates the engine for the new output.

## Presets, headphones and per-output settings

- **Presets:** built-in presets load a bundle of effects (Graphic EQ/headphone correction is kept);
  you can save your own named presets, load or delete them. A randomiser picks a preset for you.
- **Headphones (AutoEq):** search AutoEq's headphone database and download a headphone's
  correction curve. AutoEq's `GraphicEQ` curve loads into the Graphic EQ; the parametric file can
  be used by Spotify/EeveeSpotify's own equalizer if present. The AutoEq index is cached for a
  month.
- **Correction per output:** Spotium remembers the AutoEq curve per audio output (speaker,
  headphones, Bluetooth devices), so switching headphones restores that output's correction.
- **Preset per output:** open **Audio effects → Preset per output**. While a preset is playing for
  the current output, route changes apply that output's remembered preset; manual settings are
  snapshotted first and restored when you go to an output with no preset or choose Off. Choosing a
  preset here turns Audio effects on; Reset all outputs restores the snapshot. Per-output presets
  are stored outside the `spotifyglass.dsp.` prefix so presets never contain them.
- **Remember per song:** the switch in the first section of Audio effects keeps each track's own
  speed, pitch, reverb on/off, reverb amount and reverb room preset (0–8, matching the Reverb room
  choice row). The watcher saves the current track's values when the track changes and when
  Spotify goes to the background or terminates, then restores a saved track's values when it
  plays again. A track seen for the first time keeps the current settings; saved entries without
  a room preset still restore speed, pitch and reverb and leave the current room unchanged.
  Restoring a song never changes the Effects master switch or the Reverb on/off switch. Up to 500
  tracks are kept, clamped to slider ranges, with oldest-used entries pruned deterministically;
  Reset all settings clears them. Stored under `spotifyglass.audio.perSong` and
  `spotifyglass.audio.perSong.enabled`. Host-tested and simulator-tested; not verified in Spotify
  runtime or on a device.

## File libraries

Convolver, DDC and Liveprog files are imported through the Audio effects page with the system
Files picker and stored under Spotify's Documents folder in `spoti.pw/Audio effects/<type>/`.
A same-named import replaces the old file. The settings store the file's name, not its path.
Malformed files fail safely; the status/error line shows why a file or script did not apply.

## Practical advice and troubleshooting

- **Start with the master switch and one effect.** Turn off other effect switches when testing a
  new one.
- **Convolver, DDC and Liveprog** require a valid file; if a file is rejected, check the error
  line or re-import it.
- **Hearing safety:** high gain, bass boost, tube drive and widening can clip or become loud. Keep
  the output gain low and use the limiter.
- **No sound change at all:** confirm the master switch is on and the status is not “waiting for
  output”. Check whether another audio hook (Speed and pitch, Music Haptics) is active and see
  [Debugging](../detailed/development/debugging.md).
- **Preset not applying on a new device:** open Preset per output and choose a preset for that
  output; AutoEq headphone correction and presets are separate per-output features.
- **Spotify restarts or route changes:** the engine rebuilds for the new output format. If output
  stays silent, turn the master switch off and back on, or restart Spotify.

## Verification status

- Host tests cover the DSP maths, parses, presets and per-output storage/normalisation; the host
  DSP CLI builds for the host architecture and passes a synthetic 48 kHz WAV engine check.
- Simulator harnesses cover the settings page and parts of the DSP helper logic; per-song
  reverb-restore checks pass.
- **Unverified on a device:** audible output, audio quality, latency, CPU/memory load,
  route-change behavior, hardware formats and device UI. Do not rely on this feature in a
  critical listening situation.

## Related documents

- [Architecture: audio effects](../detailed/architecture/audio-effects.md)
- [Settings reference](../guides/settings-reference.md)
- [Troubleshooting](../troubleshooting.md)
- [Verification status](../detailed/verification/verification-status.md)
