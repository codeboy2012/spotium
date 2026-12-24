# Procedure: simulator screenshots and recordings

Public media must show the **real current source** honestly. Follow this procedure for any new
public capture, and update [assets/README.md](../../assets/README.md) with each new file.

## Rules

- Capture only from the current source tree or a clearly identified commit. Never fabricate or
  retouch UI, never insert a mockup, never use Chroma screenshots or legacy promotional WebPs as
  Spotium proof.
- Label every public item **simulator** and state which parts are real sources and which are
  fixtures/stubs. A harness-rendered settings page or player is not a Spotify runtime or
  physical-device capture.
- Do not capture or commit raw Chroma ODS media, contact sheets or 665 MB reference archives.
- Raw simulator captures stay in a temporary folder (for example `/tmp/spotium-phase22-media/`)
  and must be removed when done. Only optimized, reviewed files go to `assets/screenshots/` or
  `assets/recordings/`.
- Do not copy Spotify artwork, lyrics or other copyrighted content into public fixtures unless it
  is already an authorized test fixture. Use the harness's existing fixtures.

## Prerequisites

- macOS with Xcode and an iOS Simulator runtime. The existing captures used an **iPhone 16e
  simulator, iOS 26.3** (UDID not published; use your own booted simulator and keep local
  identifiers out of the repository).
- `THEOS` set for `harness/player/build.sh` (it invokes `$THEOS/bin/logos.pl`).
- `xcrun simctl`, `sips`, `avconvert`. `ffmpeg` is not installed on the owner's machine; do not
  add it as a dependency.
- Check the simulator state: `xcrun simctl list devices booted`.

## Build and install the harnesses

The harnesses compile **real Spotium sources** plus explicit stubs in `stubs.m`. Read the build
script before using it and check that the source list still matches the feature you want to show.

```sh
sh harness/player/build.sh        # PlayerHarness.app, bundle com.vojta.playerharness
sh harness/phase14/build.sh       # Phase14LookHarness.app, bundle com.vojta.phase14lookharness
xcrun simctl install <udid> harness/player/build/PlayerHarness.app
xcrun simctl install <udid> harness/phase14/build/Phase14LookHarness.app
```

`harness/player/build.sh` uses `ARCH=$(uname -m)` so the app matches the host simulator slice.
If you change a harness for capture, keep it a harness-only change and do not alter product
behaviour.

## PlayerHarness scenes

- Default scenario `lyrics`: opens the redesigned player, then switches to the real karaoke lyrics
  view (`SGRKaraokeView`) about two seconds after launch. This is the source of
  `player-look-simulator.jpg`, `player-lyrics-simulator.jpg` and
  `recordings/player-lyrics-simulator.mp4`.
- Other scenarios are documented at the top of `harness/player/main.m` (for example `look`).
- Launch:
  ```sh
  SIMCTL_CHILD_HARNESS_SCENARIO=lyrics xcrun simctl launch <udid> com.vojta.playerharness
  ```
- Real sources: `Redesigned/Player/*`, `Redesigned/Kit/*`, `Core/SG*`, `SGRKaraokeView` and its
  model; fixtures/stubs: Spotify view-tree skeleton, artwork, lyrics and track metadata.

## Phase14LookHarness scenes

Arguments follow the bundle id (see `harness/phase14/main.m` header and `test_sim.py`):

```sh
xcrun simctl launch <udid> com.vojta.phase14lookharness page=home
xcrun simctl launch <udid> com.vojta.phase14lookharness page=lyrics-style
xcrun simctl launch <udid> com.vojta.phase14lookharness page=lyrics-style card=1.0:1
xcrun simctl launch <udid> com.vojta.phase14lookharness page=vibrations
xcrun simctl launch <udid> com.vojta.phase14lookharness page=workshop
```

- Pages are built from real `Settings/SGLook.m`, `Settings/SGModPage.m`, `App/LookPages.m`,
  `App/WorkshopPages.m`, `Shared/Workshop/*`, `Shared/LookExtras/*` and related model code.
- Stubs stand in for Spotify, network and engine dependencies; the mini-player/tab-bar dock is a
  harness fixture, not a live Spotify player.
- `page=lyrics-style card=1.0:1` selects the Pillars card for a recording. Verify the frame after
  recording: an earlier launch can leave a `◀ PlayerHarness` status-bar breadcrumb. Run
  `xcrun simctl ui <udid> home`, terminate the harness, wait briefly and relaunch from SpringBoard
  state until the status bar is clean; if a breadcrumb remains, discard that capture.

## Capture workflow

Use a fresh temporary directory for this capture set:

```sh
OUT="$(mktemp -d /tmp/spotium-media.XXXXXX)"
UDID="<booted-udid>"

# Clean foreground state.
xcrun simctl terminate "$UDID" com.vojta.playerharness 2>/dev/null || true
xcrun simctl terminate "$UDID" com.vojta.phase14lookharness 2>/dev/null || true
xcrun simctl ui "$UDID" home
sleep 1

# Launch the scene, wait for it to render, then screenshot.
xcrun simctl launch "$UDID" com.vojta.phase14lookharness page=home
sleep 3
xcrun simctl io "$UDID" screenshot "$OUT/settings-home-raw.png"
```

- Screenshots: `xcrun simctl io <udid> screenshot <file.png>`. Resize for GitHub with
  `sips --resampleWidth 780 <raw.png> --out assets/screenshots/<name>.jpg -s format jpeg -s formatOptions 86`.
  Review the result at full size. Public files should stay roughly 100–200 KB each.
- Screen recordings: start `xcrun simctl io <udid> recordVideo --codec=h264 "$OUT/<name>.mov"`
  in the background, launch the scene, wait the needed seconds, then stop recording cleanly
  (SIGINT) and wait for the file to finalize. Trim and convert to H.264 MP4 without audio:
  `avconvert --source "$IN" --preset Preset960x540 --output "$OUT/clip.mp4" --replace --metadata-filter on --start <s> --duration <s>`
  (check `avconvert --help` for the installed flag syntax). Keep clips short (about 2–6 s) and
  under about 1 MB. **Check the real dimensions** with `avmediainfo` (or another metadata tool):
  despite the preset name, simulator capture on this setup produced portrait **444×960** H.264
  files. Record the measured size, not the preset name. Verify key frames by extracting them with
  a small Swift/AVFoundation script into the temp folder and viewing them. Do not commit the MOV
  or raw PNGs.
- Confirm the first and last frames are clean (no SpringBoard, breadcrumb, debug overlay or
  cut-off transition) and that the content shows what the caption claims.

## Publishing and provenance

1. Put images in `assets/screenshots/` and videos in `assets/recordings/` with descriptive
   `-simulator` names.
2. Update [assets/README.md](../../assets/README.md): date, simulator/runtime/UDID, every file,
   the exact real sources, every stub/fixture, and how it was captured.
3. Reference the images in the README gallery using relative links; label simulator captures in
   the caption and list both recordings with links.
4. Run `python3 scripts/validate-docs.py` and inspect the rendered Markdown links.
5. Delete the temporary capture directory when finished.
