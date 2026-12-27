> **Historical technical record.** This is the detailed known-issues page from before the Phase 22 documentation reorganisation, kept for complete technical evidence. Some phase numbers and status details are historical; current user guidance is in [Troubleshooting](../../troubleshooting.md) and current evidence is in [Verification status](verification-status.md).

# Known issues and limitations

This page lists real blockers and known gaps in the current tree. For per-feature status and
evidence, see [Verification status](verification-status.md) and the
[feature matrix](feature-matrix.md). For exact test failures, see
[outputs/test-results.md](../../../outputs/test-results.md).

## Build and distribution blockers

- **No canonical IPA can be built right now.** A clean Spotify 9.2.4 reference does exist at
  `~/Downloads/SpotifyIPAs/com.spotify.client_v9.2.4_und3fined.ipa` (SHA-256 `0cbca7e6…`), but the
  v4 gate rejects any clean Spotify base by policy (exit 3): stock Spotify plus the Spotium tweak
  is not an accepted foundation. The missing prerequisite is an **authorized, buildable Chroma
  foundation for Spotify 9.2.4** (source or a source-carrying kit); the available Chroma 1.2.0
  (9.2.4) and 1.3.0 (9.2.8) artifacts are compiled-only (exit 5). `outputs/Spotium-v4-test.ipa` is
  an already-compiled artifact and is rejected with exit 4. The full pipeline (including extension
  builds, signing and install) is therefore blocked in Phases 5–10; the tweak package builds, and
  the Pixie engine build/verify path passed on temporary copies of the test IPA. Phase 10 added
  pre-build architecture validation (which passes on the clean 9.2.4 reference) and a unified
  post-build IPA verifier, wired before publish; neither can run the build successfully until the
  foundation gate advances. See `outputs/phase10-pipeline-verification.md` and
  `outputs/phase9-build-pipeline-audit.md`. Phase 11 reproduced the gate exit 3 result and found
  no authorized, buildable Chroma 9.2.4 source or source-carrying kit; see
  `outputs/phase11-completion-report.md`.
- **Distribution is not authorized.** Phase 11 aligned the root `LICENSE` to GPL-3.0 with owner
  approval, so it now matches the GPL-3.0 Pixie/Vitrine components, but provenance questions remain
  open (including Chroma-derived files, the Pixie 1.5 source delta and AutoFLEX). Do not distribute
  binaries. See [COMMERCIAL-USE.md](../../../COMMERCIAL-USE.md).
- **No public release exists**, and no release is authorized. At the time of this historical record `version.txt` was `3.6.2`; Build 158 (26 December 2026) later migrated version and package metadata to `4.0.0` (local dev.3 artifacts remain unpublished and not verified on a device).
- **GitHub Actions IPA build is blocked** by the same foundation gate. A clean base IPA is refused for production (exit 3): a production build needs an authorized, buildable Chroma 9.2.4 foundation. Only the explicit development-preview workflow path is separate and clearly labelled.
- **Signing/install** needs a matching profile and entitlements (including App Groups); no
  installation was performed in Phases 5–10.

## Device verification

- **No feature has been verified on a real device in Phases 5–18.** Source code, host/static tests,
  a compiled `.deb` and simulator harnesses do not prove Spotify 9.2.4 runtime behaviour.
  Phase 14 rendered and compared all 22 targeted settings pages in a standalone iPhone 16e iOS 26.3
  simulator harness and passed 21 simulator interaction cases in the earlier pass and 23 in the full
  reconstruction pass (9/9 static tests); later passes reached 37 simulator cases (Phase 16 rerun),
  40 with the three Phase 18 Library/Labs cases, 42 after the 24 December simulator-to-tweak
  integration added the tab-bar Fade and live mini-player Artist/cover cases, and 43 after the
  audit follow-up added `hooktest` with 27 executable checks over the extracted production
  fade/artist helpers; `harness/sleep-timer/test.sh` also
  passes on that simulator. The later pass reconstructed the look (rose-red default, blue actions,
  mock dock) and supersedes the earlier green accent statements; see the addendum below. CH-MP-13
  (sleep timer) is `verified` **only in that simulator harness**
  (real SleepTimer backend harness + page action/rendering). The other 21 targets are `incomplete`:
  settings-page render and controls are verified, but full Spotify runtime and device behaviour are
  unverified, and Plus/option-set gaps remain (`implemented_incomplete_in_spotium` in Phase 13
  fields). See `outputs/phase14-completion-report.md` and `outputs/phase14-known-limitations.md`.
- The device checklists are unexecuted: `outputs/spotium-v4-test-plan.md` and
  `docs/detailed/spotify-compatibility/spotify-924-device-validation.md`.
- Features most at risk are the reverse-engineered Spotify integration points: settings page
  injection, player/lyrics/color-lyrics hooks, network response rewriting, flag forcing, audio
  import-slot rebinding, lock-screen now-playing rewriting, Live Activity intents and Pixie's
  host bridges.

## Spotify and iOS compatibility

- **Spotify 9.2.4 is the only supported target.** 9.2.8 is unsupported and fail-closed in the
  pipeline and Pixie target selection; if the tweak were loaded manually into 9.2.8, Mod Settings
  and logs would warn but there is no global runtime kill switch. No 9.2.8 adapter work exists.
- **Gesture zones are inert on 9.2.4; `ArtistSkip.x` and `HeadGestures.x` are partly active.**
  `SPTNowPlayingPlaybackControllerImplementation`, `SPTCollectionPlatformImplementation` and
  `CollectionPlatformMigration` are absent from the clean 9.2.4 executable. Since Phase 10, hooks
  for absent classes are in Logos `%group` blocks initialised only when `NSClassFromString` finds
  the class, so those hooks are not registered (`SGRequireClasses` logs the missing class). Gesture
  zones cannot run until a real 9.2.4 host class is found from device evidence. `ArtistSkip.x`
  retains a guarded `SPTEsperantoPlayer.skipToNextTrack` fallback when the player is captured
  (statically present, unverified), and `HeadGestures.x` hooks the present
  `CollectionPlatformImpl`/`ACUCollectionPlatform` classes while skipping the absent two.
- **Redesigned look requires iOS 18+.** On iOS 17 and older only the native look runs (the tweak
  deployment target is iOS 16). Liquid Glass is optional: iOS 18 uses dark system-material and
  solid fallbacks, and iOS 26+ uses Liquid Glass where appropriate. Live Activity needs iOS 17+;
  animated lock-screen artwork needs iOS 26+. The iOS 18 redesign is covered by host/static checks
  and iOS 18.6 simulator runs, but not verified on a physical device with Spotify 9.2.4. No iOS 27
  runtime was available for testing; iOS 27 relies on the capability checks and iOS 26 simulator
  coverage and remains runtime-unverified.
- Environment warnings can appear on an older IPA that was built before
  `MusicHapticsSupported=true` was added to `plist/liquid-glass.plist`. Rebuild to clear them.
- If Spotify changes or renames a hooked class/selector, the affected hook stays inactive (logged
  by `SGRequireClasses` or guarded calls); this can make a feature silently missing.

## Feature gaps (not implemented or incomplete)

- Chroma 1.3.0 features overlap only partially. After Phase 18 the matrix has **18 incomplete**,
  **32 implemented-but-unverified** (31 of the 77 required Chroma 1.2 IDs), **14 blocked by
  authorization**, **10 blocked by missing source**, **4 missing/reconstructable**, **3 unknown**,
  **3 incompatible with 9.2.4** and **1 reusable from Vitrine**. No feature is marked verified on a
  device. Phase 18 moved `CH-MI-10` (Library settings / Filter chips) and `CH-MP-12` (Local Files /
  Labs toggle) to source-complete and runtime-unverified; see `outputs/phase18-implementation-report.md`.
- **Phase 13/14 look status:** the historical Phase 13 fields remain 9
  `implemented_unverified_in_spotium` and 13 `implemented_incomplete_in_spotium`; the frozen
  `phase8_status` fields stay unchanged while Phase 17 and Phase 18 updated `phase7_status` for
  22 features (20 in Phase 17 including non-required `CH-EI-01`; 2 in Phase 18), leaving 31/77
  required IDs complete. Phase 14's separate result field records 1
  `verified` (CH-MP-13, simulator harness only) and 21 `incomplete` after rendered settings-page
  comparison; no target is verified on a physical device. Missing or unverified pieces include Plus-only
  shader/cloud/Gemini flows, Chroma's wider settings and option trees, artist-name variants and
  additional mini-player control sets, checkmarks across Spotify's own lists, negative lyrics delay,
  ambient-sound sleep integration, background Music Haptics, real Spotify runtime integration and
  all device checks. Tab-bar Fade and mini-player Artist under the title left the missing list on
  24 December 2026 (implemented and simulator-checked; Spotify runtime still unverified).
  See `outputs/phase13-completion-report.md`, `outputs/phase14-completion-report.md`,
  `outputs/phase18-implementation-report.md`, `outputs/phase14-known-limitations.md` and
  `outputs/simulator-tweak-integration/remaining-gaps.md`.
- **Phase 8 visual evidence (307 Chroma 1.2.0 screenshots on Spotify 9.2.4, 31 official website
  clips, 13 stills):** comparison classes are 34 `PARTIAL_MATCH`, 27 `INSUFFICIENT_EVIDENCE`, 16
  `MISSING`, 5 `VISUAL_DIFFERENCE`, 3 `UNVERIFIED`, 0 `MATCH`. Priorities are 20 `verify_existing`,
  21 `next_small`, 13 `later_ui`, 24 `blocked`, 4 `needs_evidence`, 3 `keep_spotium_design`. See
  [visual comparison](../../../outputs/phase8-chroma-visual-comparison.md) and
  [functional comparison](../../../outputs/phase8-chroma-functional-comparison.md).
- Not implemented: Chroma account/Hub/Plus, Workshop/server-backed features, themes/colour
  backgrounds (present in Chroma 1.2.0, confirmed by `CH-ODS-276..281`), player background visualizer
  and shaders, lock-screen styles beyond the current-line swap, audio-file library assets (DDC/IR/
  scripts are user-imported only), per-song speed/pitch/reverb memory, full Chroma settings parity
  (one control vs two, no settings search or preview cards), listening-stats recaps and time-range
  editor, AI-content full parity, Canvas/styles, and the Chroma community chat-linking card.
- **Audio effects:** no device verification of audible output, quality, latency, route switching or
  per-output presets. The Mac DSP CLI now builds for the host architecture and passes its synthetic
  48 kHz WAV engine check (`all passed: 0 failed`, run by `harness/phase9/test.sh`); preset snapshots
  now include the master switch. Channels beyond stereo are untouched.
- **Lyrics:** lock-screen lyrics only swap the artist line; no full-screen lock-screen styles.
  Meaning data and cloud translation depend on external data/services. Estimated word timing and
  the donor/color-lyrics request swap are unverified on a device.
- **Offline lyrics:** depends on Pixie's SQLite patch and Spotify's 9.2.4 schema; a schema change
  disables writes safely.
- **Pixie:** engine internals (download policy, URL handling, export, cache eviction) are upstream
  and not reimplemented by Spotium; all lifecycle stages await device verification. Chroma
  server-side downloads are blocked and not part of Pixie.
- **Listening stats:** repeat-one plays can be lost, and the last play is lost if Spotify is
  terminated before its termination notification is flushed. Export is a local JSON share-sheet action.
  Phase 8 added a local “When you listen” 24-hour chart, Today/Mostly/current and best streaks and
  week/month/year/all-time pages; the page, chart and VoiceOver behaviour are unverified on a device.
  Chroma's recaps (Plus), time-range editor, period segmented control and recap sharing remain missing.
- **Vibrations:** the row is labelled “Button taps” since Phase 8 (key unchanged). Chroma's
  “In the background” Music Haptics switch is not implemented; Music Haptics does nothing while
  Spotify is in the background.
- **Blocked artists / network filtering:** depends on reverse-engineered response shapes; no
  device verification.
- **Local files:** scanning/tag/cover/LRC support is limited to Spotify's Documents folder and its
  local-URI format; device playback is unverified.
- **Live Activity:** updates are local only (no push), start only while Spotify is in front, taps
  may take a second or two, and something must keep updating it. Unverified on a device.

## Harness status after Phase 10

The five harness problems reported in Phase 8 are resolved or explained; details are in
`outputs/phase9-test-results.md` and `outputs/phase9-completion-report.md`:

- `harness/icons`: already passing; the Phase 8 "stale fixture" note was outdated (82 PNGs, 73
  added, 9 skipped verified).
- `harness/morph`, `harness/player`, `harness/update`: build again (repo-relative paths; harness-only
  stubs for newer player modules; real `Shared/About/Usage.m` compiled by the update harness).
- `harness/audio-effects`: host-arch Mac CLI builds and runs the synthetic WAV engine check with
  `all passed: 0 failed`; simulator/page harnesses build but were not launched.
- `harness/regression`: rewritten with whitespace-normalized matches and labelled failures while
  keeping all prior checks (7372 checks, 0 failures in Phase 10).
- `harness/foundation`, `harness/phase9` (12 combined checks), `harness/phase10` (25 tests for
  verifier/preflight/pipeline guards/compatibility/regression fixes), `harness/phase7` (13 tests),
  `harness/pixie` (20 tests), `harness/vitrine` (5 tests), `harness/phase8`, the layer check, branding
  audit, docs validation, evidence validation and the Phase 10 tweak package build
  (`com.spotipw_3.6.2_iphoneos-arm.deb`, SHA-256 `73ec9543…`) all pass. The temporary Pixie engine
  build test (`harness/pixie/test-build.sh`) passes on a `/tmp` copy. The canonical pipeline,
  signing and device tests remain blocked as described above; exact results are in
  `outputs/phase10-test-results.md`.

## Documentation and evidence gaps

- Chroma ODS screenshots and official website clips are now indexed (307 screenshots, 31 clips, 13
  stills; originals read-only in `~/Desktop/Chroma ODS/`), with visual and functional comparisons in
  `outputs/phase8-chroma-visual-comparison.md` and `outputs/phase8-chroma-functional-comparison.md`.
  The evidence shows Chroma 1.2.0, not Spotium, and does not verify Spotium behaviour. Pixie's
  interface has no comparable Chroma download-manager screens in the archive.
- Spotium device-verification evidence and device screenshots do not exist. Phase 14 adds rendered
  **simulator harness** settings-page screenshots under `outputs/phase14-screenshots/` (with
  Spotify/network stubbed), and a reference-to-screenshot comparison in
  `outputs/phase14-visual-comparison.md`; they are not full-app or device screenshots. README's
  screenshot section identifies this explicitly; legacy WebP files under `docs/media/` and
  `docs/screenshots/` are historical and unverified.
- Pixie engine internals and some reverse-engineered network response shapes are not documented in
  full; see the upstream/Phase 7 research notes linked from [docs/README.md](../../../README.md).

## Related documents

- [Getting started](../../getting-started.md)
- [Troubleshooting in Debugging](../development/debugging.md)
- [Verification status](verification-status.md)
- [README](../../../README.md)


## Full Chroma reconstruction pass update (23 December 2026)

- The earlier simulator settings look was rejected as unlike Chroma. A later Phase 14 pass rebuilt
  the shared look: rose-red default accent (`#FF375F`), blue actions/ticks/chevrons/Restart
  (`#0A84FF`), neutral near-black mock preview cards, centred dark lyric preview, six-colour swatch
  row, grey selected pills, circular glass back button and a restart bar above a mock mini-player/
  tab bar dock. New simulator captures are in `outputs/phase14-simulator-evidence/`; comparison is
  `outputs/phase14-chroma-visual-comparison.md`. These are still **simulator harness** renders with
  stubs, not in-Spotify or device screenshots.
- **Still unverified on device / in Spotify:** all settings runtime hooks, real mini-player/tab
  bar, Liquid Glass materials, player/Home/Search/Library/lock-screen surfaces, accents inside
  Spotify, fonts, lyrics, stats, AI flags, updates, backup/reset, tab routing, sleep timer/audio
  fade and haptics. The foundation gate remains blocked; no physical-device tests were performed.
- **Known missing options from that pass (24 Dec 2026 update):** tab-bar Fade and mini-player
  Artist under the title were implemented later that day with live refresh (simulator/build
  checked only; not viewed in Spotify). Still missing: artist-name variants, additional
  mini-player control sets, extra Home/Search/Library/Add-a-Tab options, fuller checkmark/badge
  marking across Spotify lists, transitions/interface polish, and Plus/server/proprietary
  shader/font/translation/ambient/recap/backup items. See `outputs/phase14-known-limitations.md`,
  `outputs/simulator-tweak-integration/remaining-gaps.md` and
  `outputs/phase14-full-feature-audit.json` (85 IDs).
- **Phase 15B additions (partial, not checked on a device):** the Pronunciation page has an Alphabet row
  (Latin or Hangul, `spotifyglass.lyrics.alphabet`); Mod Settings has a Search all settings row over
  the root sections (including Appearance) and nested settings pages; Spotium-owned pages use a
  ten-language table with Automatic (`spotifyglass.appLanguage`); and Problem Reports stores local
  crash and problem JSON reports without upload. Search, App Language, Problem Reports and Label
  text are host/simulator checked only; Spotify runtime, right-to-left lyrics and full lyric
  pronunciation parity remain unverified.
- **Temporary `codeboy2012/spotium` repository:** production update checks remain on PwEevee;
  testing channel is compile-time gated and disabled by default; production UI no longer links to
  `codeboy2012/Spotium`. Repository Actions and forking remain disabled by policy and were not
  enabled; no releases or test IPAs were published. See
  `outputs/phase14-testing-repository-audit.md`.

### Shader workstream caveats (23 December 2026)

- The redesigned player now has an optional clean-room Metal shader background (five templates)
  with a Shaders settings page, audio/lyrics reactivity, local manifest import/export and fallback
  to the existing artwork field. It is verified only at source, host/static and iOS 26.3 simulator
  harness level (with synthetic audio/original lyric stubs and a mock player overlay).
- **Not Chroma compatible:** Chroma's WGSL shaders, `manifest.json` packages, server compiler,
  Hub/Workshop and lyric-shader store are private/unavailable. Spotium uses its own `spotium.shader`
  v1 format and does not parse WGSL. Player Visualizer backgrounds, HDR and tab-bar shaders remain
  unimplemented.
- **Unverified inside Spotify:** real player integration, RemoteIO audio timing in the app,
  lyrics timing in the app, GPU load, thermal behaviour and battery use on physical hardware. The
  full app cannot be built until the foundation gate is unblocked; no device tests were run.
- Beat detection is a conservative low-band onset approximation, not Spotify beat metadata. Lyrics
  progress reads the existing karaoke pipeline and does not invent timing. See
  `outputs/phase14-shader-audit.md` and `outputs/phase14-shader-test-results.md`.
