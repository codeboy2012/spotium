# Phase 14 — Known limitations and unavailable capabilities

Date: 23 December 2026. Scope: the 22 Phase 13 Chroma targets after the Phase 14 audit, rendered
simulator comparison, interaction tests and sleep-timer verification.

> **Superseded in part:** sections 1–6 below describe the **earlier** verification pass (green
> accent, 21 simulator cases). The later full Chroma reconstruction pass rebuilt the look and
> update-channel boundary; its current limitations are in the "Full Chroma reconstruction pass
> update" section at the end, which supersedes the accent/preset/count statements here. Earlier
> reports and captures are preserved for history.

## 1. Verification scope is not full-app or device verification

- **No full Spotium simulator or device run.** The foundation gate is still blocked and there is no
  authorized decrypted/buildable foundation IPA in `ipa/`. The full Spotium app cannot be built or
  launched. Phase 14 verification uses the standalone `harness/phase14` simulator app, which links
  the real shipped settings pages/primitives (`SGLook`, `SGModPage`, `LookPages`, `FontImport`,
  `TabPicker`, `AIContent`, `ListeningStatsPage`) but stubs Spotify, Haptics, network and engine
  services.
- **No physical-device tests were performed.** No signing, install or deploy happened. All 22
  targets remain unverified on a physical iPhone and inside Spotify 9.2.4. The updated device
  checklist is in `docs/development/testing.md` ("Phase 14 device verification checklist
  (unexecuted)").
- **Interaction coverage is partial per page.** 21 simulator cases exercise 14 distinct settings pages; lyrics style, meanings, pronunciation, translations, listening stats, search and library were rendered and statically checked but not individually interacted with in the harness.
- **Rendered comparison is settings-page only.** `outputs/phase14-screenshots/` shows the settings
  pages on an iPhone 16e iOS 26.3 simulator (390x844 pt), not the in-Spotify player, Home,
  Search, Library, lock screen, Dynamic Island, Control Center, CarPlay or system tab bar. It is
  **not pixel-perfect parity**: Spotium uses its green accent, system fonts and stub sample content
  where Chroma references use its own assets and live Spotify data.
- **iOS 18 rendering was not captured.** The iPhone 16e iOS 18.6 simulator
  (`AF90B292-A486-4A33-8A67-E54E18E1CBDC`) was available but not booted. iOS 18 fallback relies on
  compile-time capability guards, the compat host/simulator harnesses and the package build, not a
  rendered Phase 14 screenshot.
- **CH-MP-13 is the only `verified` result, and only in simulator scope.** It is supported by the
  real `harness/sleep-timer` backend test on the booted iOS 26.3 simulator (0 failures) plus the
  page's quick-timer action in the look harness. Countdown accuracy, fade curve audibility, pause
  and lock-screen behaviour still need device/audio-output verification. The other 21 targets are
  `incomplete`.

## 2. Foundation gate blockers (fail-closed, unchanged)

- `python3 scripts/verify-source-foundation.py` exits **3 BLOCKED**: Chroma 1.2 foundation
  completeness is 10/77 features with 67 remaining and no source-built candidate IPA.
- `python3 scripts/verify-foundation.py outputs/Spotium-v4-test.ipa` exits **4** (already-built
  artifact is rejected by policy).
- `python3 scripts/verify-ipa.py outputs/Spotium-v4-test.ipa --require-pixie` exits **1** with
  failures in `plist.overlay` (MusicHapticsSupported plist overlay) and the three Pixie checks
  (`pixie.engine`, `pixie.injection`, `pixie.notices`).
- The clean Spotify 9.2.4 reference under `~/Downloads/SpotifyIPAs/` is refused by v4 policy; the
  Chroma 1.2.0/1.3.0 artifacts are compiled-only. The required dependency is an authorized,
  source-carrying Chroma foundation for Spotify 9.2.4 (or equivalent documented authorization).
- No Phase 13/14 work resolves these blockers. The gate was not weakened, bypassed, or fed a
  misleading candidate IPA. Full IPA verification and all Spotium runtime/device evidence remain
  blocked.

## 3. Reference capabilities not implemented (Plus / server / proprietary)

These capabilities are visible in Chroma evidence but are unavailable or depend on services/assets
not in this repository; they were not fabricated:

- **Lyrics shaders / shader store** (CH-AC-13): Browse/Search/My shaders and Plus font/shader store,
  Fine-tune (Highlighted/Subtitles/Neon), Hide controls automatically, Keep title and cover.
- **Font store** (CH-AC-05): Plus font catalogue and extra built-in families; only built-in/family
  lists plus local file import exist.
- **Translation** (CH-LS-03): Gemini translation, API key/model settings, Genius terms; existing
  on-device/translation modules and rows are used, but server translation is unverified.
- **Line meanings** (CH-LS-05): Genius network fetch/error handling and exact annotation bubbles.
- **Sleep timer** (CH-MP-13): Ambient-sound players and their timer integration are unavailable;
  only quick timers, end-of-track/album, Cancel, fade options and live timer row exist.
- **Listening stats** (CH-DA-04): time-range editor, shareable recap cards, weekly recap Plus
  items and ambient integration.
- **Home** (CH-MI-08): Colour behind Top picks and extra option toggles (song suggestions, video
  previews, episodes/podcasts/audiobooks toggles, etc.).
- **Search** (CH-MI-09): Suggestions (Chips/Rows/Off), Top result card (Big/Compact), Completion in
  the search field, Add button on rows, Related/recent options.
- **Library** (CH-MI-10): additional reference grid/layout options beyond filter chips, round
  artwork and row hairlines.
- **Tab bar / mini player / Add a Tab** (CH-MI-06, CH-MI-07): the `SGKeyTabBarFade`
  (`spotifyglass.redesign.tabBar.fade`) and `SGKeyMiniArtist`
  (`spotifyglass.redesign.miniPlayer.artistUnderTitle`) keys exist but have **no controls and no
  runtime hooks** — Fade under the tab bar and Artist under the title are not implemented. Add a
  Tab has no separate Spotify / SF Symbols icon-source picker.
- **Liquid Glass** (CH-AC-04): only top-edge and touch controls exist; broader per-control glass
  rows and Plus glass options are unavailable.
- **Checkmarks/badges** (CH-AC-17): reference exposes four independent switches; Spotium maps them
  to four mutually exclusive glyph styles. Prettier icons and broader advisory badge options are
  not implemented.
- **Lyrics Pronunciation** (CH-LS-04): the Alphabet choice (Latin / Hangul) and picker are **not
  implemented**.
- **Lyrics Timing** (CH-LS-01): the backend Delay slider range is `0..1000 ms` (step 25), not the
  reference's `-1 s..+1 s`; negative lead adjustment is not implemented. Automatic timing and
  Sync/Share are unavailable.
- **AI content** (CH-DA-07): real badge rendering depends on Spotify 9.2.4 remote flags and
  regional artist data; the preview badge shape/region wording is Spotium's approximation.
- **Vibrations** (CH-MP-14): the "In the background" Music Haptics switch is intentionally omitted
  because Spotium has no verified **background** Music Haptics implementation (Phase 9 guard).
- **Lock-screen lyrics** (CH-LS-06): only the current-line artist swap is implemented; artwork
  source ordering and full lock-screen styles are outside this target and remain unimplemented.

## 4. Concrete remaining implementation and runtime gaps

- **Restart count** (CH-MI-03): the bar tracks distinct changed identifiers for the session and
  does not decrement if a row is changed back before restart. That matches Chroma's practical
  behavior only approximately; restart does clear the state.
- **Font preview subtitle** does not refresh immediately after a row selection; selection persists
  and requires restart.
- **Mini-player styling rows** (square cover, controls) require restart because no live refresh
  hook was added; tab-bar rows do refresh live via `SGRRefreshTabBar()`.
- **Restart button colour** is Spotium green, not the reference's blue; swatch count is ten presets
  (including the `0x37F200` default) vs the reference's five plus multicolour row.
- **Settings search** was not exercised in the simulator harness (covered only by Phase 13
  source/behavior checks).
- **Actions tested only with stubs:** backup export/import/reset callbacks, update check network
  request, AI flag forcing, Add a Tab layout persistence/routing, automatic accent cover sampling,
  lyrics delay application to audio output, Genius/translation network, and all haptics output.
- **Duplicate lyric-key drift fixed:** `SGKeyLyricsTranslationOn` and
  `SGKeyLyricsPronunciationOn` now alias the live redesign keys; no migration was needed because the
  old strings were unused duplicates.
- **Simulator-only UI verification:** layout was inspected at the 390x844 pt iPhone 16e size only;
  iPad, landscape, Dynamic Type extremes, Reduce Motion and VoiceOver rotor behavior were not
  exhaustively tested. Accessibility labels were added to the swatch grid and Add a Tab icon grid.

## 5. Suite/environment notes

- `harness/sleep-timer/test.sh` fails with exit 148 when no simulator is booted; with the iPhone
  16e iOS 26.3 simulator booted it builds and passes (`Sleep timer tests: 0 failures`). This was an
  environmental blocker, not a product defect.
- `harness/phase14/test_sim.py` requires a booted simulator and takes several minutes because each
  case launches the harness through `simctl` and reads unified logs. `PHASE14_SKIP_SIM=1 sh
  harness/phase14/test.sh` runs only the helper/static/audit layers.
- No Chroma binaries, proprietary shaders/fonts or compiled Chroma components were introduced.
  Reference assets under `outputs/` and `docs/` remain historical/unmodified; new captures are in
  `outputs/phase14-screenshots/`.


---

# Full Chroma reconstruction pass update (23 December 2026)

This section records the limitations of the later full-reconstruction pass. The earlier-pass list
above is preserved verbatim for history; where it says "21 simulator cases", "green accent" or
"ten presets", those describe the earlier pass, not this one.

## Updated verification scope

- **No full Spotium simulator or device run.** The fail-closed foundation gate is still blocked
  (no authorized decrypted/buildable Spotify 9.2.4 foundation IPA). New renders use
  `harness/phase14` with real shipped settings sources and Spotify/network stubs; 22 new captures
  are in `outputs/phase14-simulator-evidence/` (21 distinct pages + restart state).
- **Mock live context, not Spotify's UI.** The harness adds a mock mini-player and five-item tab
  bar (`NowPlaying_BarPageImpl`) so `SGBarsHeight()` and restart-bar placement can be exercised.
  Real Spotify bar classes, glass materials, live artwork and runtime hooks remain unverified.
- **No physical-device tests.** No signing, install or device operation happened. Every feature
  is unverified in real Spotify 9.2.4 on hardware.
- **Interaction coverage:** 23/23 simulator cases pass over the booted iOS 26.3 simulator; the
  sleep-timer backend harness passes with 0 failures. This is still settings-page interaction
  coverage, not player/Home/Search/Library/lock-screen runtime coverage.
- **iOS 18 rendering not captured.** iOS 18.6 simulator was available but shutdown; compatibility
  relies on capability guards and host/package checks.
- **Not pixel-perfect.** Typography, tracking, padding, tick glyphs, cover art and animations are
  approximated from screenshots. Page transitions/interface polish (CH-MI-21) were not
  reconstructed in this pass.
- **The full 85-ID audit is honest, not complete implementation.** 20 target IDs have
  reconstructed settings UI simulator-verified (Spotify runtime unverified), CH-EI-06 has the
  testing channel boundary, CH-MP-13 is simulator-harness verified, CH-MI-05 has settings search
  partially present, 27 others are implemented/partial at source+host level only, 5 are
  reconstructable but not built, 3 have unknown evidence, 3 are target-incompatible (Spotify
  9.2.8+), 14 need authorization/Plus/server contracts, and 10 need missing authorized
  source/assets. No completion percentage is claimed.

## Updated feature gaps (still missing)

- **Tab bar / mini player / Add a Tab:** fade under tab bar (`SGKeyTabBarFade`) and artist under
  the mini-player title (`SGKeyMiniArtist`) keys still have no controls or runtime hooks; Add a
  Tab has no separate icon-source picker/browser presets.
- **Lyrics pronunciation:** Alphabet (Latin/Hangul) picker and conversion remain unimplemented.
- **Home / Search / Library:** extra option sets (colour behind Top picks, song suggestions,
  video previews, episode/podcast/audiobook toggles, search suggestions/top result/completion,
  extra library grid/layout options) remain missing pending verified Spotify 9.2.4 hooks.
- **Shaders, font store, translation Plus/Gemini, ambient sounds, recap cards, cloud backup,
  hub/workshop/account timelines, Plus glass options, Genius bubbles:** unavailable server,
  license, asset or authorization dependencies; not fabricated.
- **Background Music Haptics:** intentionally omitted; device/hardware behavior unverified.
- **Existing partial features:** residual gaps are recorded per ID in
  `outputs/phase14-full-feature-audit.json` and prioritized in
  `outputs/phase14-feature-implementation-plan.md`.

## Testing repository boundary limitations

- GitHub repository settings could not be verified from this environment (`gh` unavailable;
  `git ls-remote` printed no refs). Confirm manually that `codeboy2012/spotium` is public, Actions
  are disabled, forking is disabled and no releases/test IPAs exist.
- The testing resource base remains in source behind compile-time flags
  (`SG_UPDATE_CHANNEL=testing` and `SG_ENABLE_TESTING_RESOURCES=1`) and is absent from
  default/production binaries; remove that branch during the documented release migration.
- No repository content was pushed, created, renamed or deleted; no Actions, forking or releases
  were enabled.
