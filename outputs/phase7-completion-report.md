# Spotium v4 — Phase 7 Completion Report

**Date:** 21 December 2026
**Primary target:** Spotify 9.2.4 (`outputs/Spotium-v4-test.ipa`, build 920402656, executable UUID
`D7A6A3AE-1B3A-3F7C-9F90-29D39340D28E`)
**Scope:** Chroma 1.3.0 reconstruction on 9.2.4, Pixie 1.5 hardening, Vitrine ports, Chroma ODS intake
preparation, expanded tests and updated records.
**Evidence nature:** static source inspection, host tests on macOS, static reference-binary checks and a Theos
tweak package build. **No device, signing, installation, runtime, UI or visual verification was performed.**
**Unsupported:** Spotify 9.2.8 stays unsupported and fail-closed; no generic compatibility fallback was added.

## 1. Result in brief

- Six feature IDs received real Phase 7 source work, not placeholders:
  - CH-DA-07 AI content markers → `implemented_unverified_in_spotium`
  - CH-DA-04 Listening stats (Vitrine port) → `implemented_unverified_in_spotium`
  - CH-EI-09 Hardware keyboard shortcuts (Vitrine-adapted) → `implemented_unverified_in_spotium`
  - CH-EI-11 Environment warnings + missing plist key → `implemented_incomplete_in_spotium` (evidence updated)
  - CH-LS-06 Lock-screen lyrics → corrected Phase 6's wrong "missing" to `implemented_incomplete_in_spotium`
  - CH-MP-06 Per-output audio presets + per-output lyrics delay → stays `implemented_incomplete_in_spotium`
    (per-song speed/pitch/reverb still missing)
- Pixie 1.5 was hardened (single restricted settings factory path, main-thread guard, safe metadata callback
  validation/marshalling, timeout clamp) and the Pixie suite expanded from 17 to 18 tests.
- Chroma 1.2.0 vs 1.3.0 origin analysis was produced for all 85 IDs; disposition/matrix regenerated.
- Chroma ODS screenshot intake is prepared (`scripts/chroma-ods-intake.py`, workflow, status, self-test).
  The `~/Desktop/Chroma ODS/` directory is **not present**; zero screenshots were received, indexed or compared.
- All Phase 7 checks pass: Phase 7 tests 11/11, Pixie 18/18, Vitrine 5/5, layer check, branding audit, syntax
  checks, disposition consistency; tweak package builds; foundation gate remains exit 4 unchanged.

## 2. Preserved baseline and workspace safety

| Item | Value |
|---|---|
| Branch / HEAD | `main` / `031be5df5f3bf26ee40dfbaf43b6d5c4eaed1716` |
| Remotes | `pweevee`, `spotium`, `upstream` — unchanged |
| Git status at end | 154 deleted, 77 modified, 91 untracked path entries (directories collapsed), 0 staged, 0 unmerged |
| Root `LICENSE` | SHA-256 `29885bbe8c73cf6a8775f292f6021e74b6661741e0474e514cd3789c0fc92bf3` (unchanged PolyForm Strict) |
| `outputs/Spotium-v4-test.ipa` | SHA-256 `9a613853649ecd685626bb0ed3ac96bc3f08102559c6a95d4e4f8878fe863c00` (unchanged) |
| 9.1.90 reference IPA | SHA-256 `409601a58953818eea17edb92963d10256ae6fcf00c69954105e5becc08ec296` (unchanged) |
| 9.2.8 reference IPA | SHA-256 `7d624cbd31176e53d5cea3253f56d41c04aaa5279d35d5fafdb59124533fb87b` (unchanged) |
| Phase 5/6 records | Preserved; Phase 7 records are separate files plus append-only sections |
| Commits/pushes/tags/releases | None |
| IPA build/signing/install | None; canonical outputs untouched |

## 3. Implementation detail

### 3.1 CH-DA-07 — AI content markers

- **Files:** `tweak/Sources/Shared/AIContent/AIContentCore.{h,m}`, `AIContent.{h,m}`;
  `tweak/Sources/App/ModSettings.x`; tests in `harness/phase7/`.
- **Behaviour:** two switches (`spotifyglass.ai.artistBadge`, `spotifyglass.ai.likelyBadge`) force the six AI
  badge flags present in Spotify 9.2.4: four base flags for "AI badge"
  (`ios-creator-impl.is_ai_persona_badge_enabled`, `ios-creator-impl.is_ai_attribution_enabled`,
  `ios-feature-search.ai_persona_badge_enabled`,
  `ios-listuxplatformconsumers-defaultrowslotplugins.ai_persona_badge_enabled`) and two likely flags for
  "Include likely AI" (`ios-creator-impl.is_likely_ai_persona_badge_enabled`,
  `ios-feature-search.likely_ai_persona_badge_enabled`) only while AI badge is on. The forcer does not beat an
  override from All flags. Settings page has both rows, shows "Include likely AI" only with AI badge on, a restart
  note, and a summary; Mod Settings has an "AI content" row with Off / AI only / AI and likely AI.
- **Verification:** host test checks the exact six flags and on/off/likely gating; static test checks page keys,
  forcer and Mod Settings wiring; all six flag strings confirmed present in the 9.2.4 executable (earlier static
  extraction). Tweak package compiled.
- **Unverified:** whether Spotify 9.2.4 renders badges with these flags alone, and the settings page UI.

### 3.2 CH-DA-04 — Listening stats (Vitrine port, GPL-3.0)

- **Files:** `tweak/Sources/Shared/ListeningStats/{ListeningStats.h,ListeningStats.m,ListeningStatsPage.m,SGPlayLog.h,SGPlayLog.m}`;
  `tweak/Sources/App/ModSettings.x`; tests in `harness/phase7/`.
- **Origin/adaptation:** adapted from Vitrine `Shared/ListeningStats` at commit
  `25deb9a6c40ed23696f982c8744a3b7daf0757a8`; every file keeps GPL-3.0 + Vitrine + commit attribution.
  Changes: log at `Application Support/Spotium/Listening.tsv`, export file
  `Streaming_History_Audio_Spotium.json`, export short-play marker `spotium_counted` (legacy `vitrine_counted`
  still parsed), plain strings instead of Vitrine's `SGL(...)`, local alert/share helpers using
  `SGTopController` and `UIActivityViewController` (with iPad popover anchor), Logos `%ctor` replaced by a C
  constructor, Mod Settings row with On/Off summary.
- **Functionality:** records music/local plays (30 s or half a shorter track) via `SGPlayerStateObserver` under
  `spotifyglass.stats.record`; imports Spotify's basic or extended export JSON/zip; dedupes merges within 90 s;
  shows week/month/year/all-time tops; exports and shares extended history; supports erase; forgets cached plays
  on background/memory warning.
- **Verification:** host harness compiles the production `SGPlayLog.m` and passes export shapes and markers (new
  and legacy), skip/podcast/no-timestamp rejection, 2-play/3-play merge rules, record/flush/reload, export
  round-trip, stats sums/tops/caps, play-count rule. Static wiring test passes. Tweak package compiled.
- **Known limits / unverified:** real Spotify exports, the settings UI, background/termination recording and
  share-sheet behaviour are untested on a device. Repeat-one replays are not counted and a play cut off by app
  termination is lost (upstream limitation, documented in source).

### 3.3 CH-EI-09 — Hardware keyboard shortcuts (Vitrine-adapted, GPL-3.0)

- **Files:** `tweak/Sources/Shared/Player/KeyCommands.{h,m,x}`; tests in `harness/phase7/`.
- **Origin:** adapted from Vitrine `Shared/KeyCommands/KeyCommands.x` at commit `25deb9a6…`; attribution in all
  three files.
- **Behaviour:** hooks `ContainerUI_RootUIInternalImpl.RootViewController` (runtime `objc_getClass` + Logos
  `%init`) under both looks; adds Space (play/pause), Cmd+Right (next), Cmd+Left (previous) with titles for the
  system shortcut list, skipping any Spotify command with the same input/modifiers. `canPerformAction:` refuses
  while the window's first responder conforms to `UITextInput` or no player instance exists. Actions call
  Spotium's guarded `SGPlayerTogglePlayPause`/`SGPlayerSkipToNext`/`SGPlayerSkipToPrevious`.
- **Verification:** static wiring test checks all hook/symbol/guard pieces and absence of look gating/direct
  `SPTPlayer` use; reference-IPA check finds the root class string and `keyCommands` selector in 9.2.4, 9.1.90
  and 9.2.8 executables. Tweak package compiled.
- **Unverified:** real hardware-keyboard behaviour, shortcut list presentation and text-field guard on device.

### 3.4 CH-EI-11 — Compatibility and environment warnings

- **Files:** `tweak/Sources/Core/SGSpotifySupport.h`, `tweak/Sources/App/Onboarding/EnvironmentWarning.{h,m}`,
  `tweak/Sources/App/ModSettings.x`, `plist/liquid-glass.plist`; tests in `harness/phase7/`.
- **Behaviour:** Mod Settings shows red warning rows (tap → alert; no launch alert) for:
  - unsupported Spotify version (exact-match logic: 9.2.4 supported, 9.1.90 likely, anything else unsupported
    including 9.2.8; unknown/missing version silent);
  - injected EeveeSpotify (loaded image name contains `EeveeSpotify` or class
    `_TtC12EeveeSpotify27EeveeSettingsViewController` exists);
  - `NSSupportsLiveActivities` not true on iOS 17+;
  - `MusicHapticsSupported` not true;
  - `UIDesignRequiresCompatibility` true while the redesign is stored.
  `SGLogEnvironmentState()` logs version support, EeveeSpotify presence and Live Activities plist state once at
  launch from Mod Settings' constructor. `plist/liquid-glass.plist` now sets `MusicHapticsSupported=true`.
- **Verification:** host test covers version kinds (9.2.4 supported, 9.1.90 likely, 9.2.8/9.1.78/9.2.40
  unsupported, nil/empty unknown); static test checks warning wiring, no launch alert, plist keys. Package
  compiled.
- **Incomplete/unverified:** the existing 9.2.4 test IPA predates the plist key and will itself show the haptics
  warning until rebuilt; alerts and plist outcomes are untested on device.

### 3.5 CH-LS-06 — Lock-screen lyrics (existing implementation confirmed)

- **Finding:** Phase 6's "missing" disposition was incorrect. Spotium already has
  `tweak/Sources/Shared/LockScreenLyrics/LockScreenLyrics.{h,x}` (flag `spotifyglass.lockScreenLyrics`), the
  "Lock screen lyrics" row in `Shared/Lyrics/LyricsSettings.m`, inclusion in `App/Pages.m`, an
  `MPNowPlayingInfoCenter` hook, and use of `SGKaraokeDelayMs()`.
- **Phase 7:** added static regression coverage; status corrected to `implemented_incomplete_in_spotium`
  (current-line artist swap only; no Chroma lock-screen style picker/full-screen styles).
- **Unverified:** locked-screen rendering on a device.

### 3.6 CH-MP-06 — Per-output presets and per-output lyrics delay (partial)

- **Per-output audio presets:**
  - `Shared/AudioEffects/AudioEffectsOutputsCore.{h,m}` — table under `spotifyglass.audioOutputPresets` (outside
    the `dsp.` prefix so user presets never capture it), normalize/update/list/reset helpers.
  - `AudioEffectsOutputs.{h,m}` — `SGDSPOutputChanged(uid, name)` called from `AutoEq.m`'s single
    `AVAudioSessionRouteChangeNotification` observer before AutoEq's per-output correction; applies the output's
    built-in or user preset, keeps Audio effects' master state on route changes, snapshots settings before the
    first remembered output takes over and restores them (via new `SGDSPValuesSnapshot`/`SGDSPRestoreValues` in
    `AudioEffectsPresets.{h,m}`) when an output without a preset connects. Explicitly choosing a preset for the
    current output turns Audio effects on; choosing Off or Reset restores the snapshot.
  - `AudioEffectsOutputsPage.m` — "Preset per output" page: current output, preset picker (Off/built-in/user),
    remembered outputs, confirm "Reset all outputs"; `AudioEffectsPage.m` section 0 gains a fourth row
    ("Preset per output", subtitle "For this output only, while Audio effects are on") with value summary.
- **Per-output lyrics delay:**
  - `Shared/Lyrics/LyricsDelayCore.{h,m}` — keys `spotifyglass.lyricsDelayPerOutput` and
    `spotifyglass.lyrics.output`; pure selection/clamp (0–1000 ms) and map-set helpers.
  - `KaraokeSource.x` — `SGKaraokeDelayMs` reads the current output's delay when the option is on and a value is
    stored, else the global delay; `SGKaraokeSetDelayMs` writes per-output when on and an output is known.
  - `LyricsSettings.m` slider writes via `SGKaraokeSetDelayMs`; new "Delay per output" option row added under
    Delay in `App/Pages.m`'s redesigned Lyrics page.
- **Verification:** host tests for preset-table normalization/update/no-input-mutation and delay
  selection/fallback/clamping; static tests for observer call ordering, row count 4, page wiring, key
  ownership/single definition. Tweak package compiled.
- **Incomplete/unverified:** per-song speed/pitch/reverb memory is not implemented; route-change application,
  snapshot restore, deleted user preset fallback and the page UI are untested on device.

## 4. Pixie Download Manager 1.5 — Phase 7 hardening

Pixie remains required and default-on; no second download engine was created.

- `PixieSettings.m` now opens the engine page through `SGPixieCreateDownloadsSettings()` instead of its own
  cached `SGPixieProbeSymbol("SAPCreateDownloadsSettings")`; only `PixieDownloads.m` names the engine symbol,
  resolved through the image-scoped `SpotifyAudioProbe.dylib` probe. This keeps one resolution path and one
  failure mode for the settings UI and download operations.
- `SGPixieCreateDownloadsSettings()` returns nil off the main thread instead of creating UIKit objects there.
- `SGPixieFetchOfflineLyricsMetadata()` now guarantees: non-string URI becomes `""`; engine callback is
  normalized to `NSDictionary` or nil; callback answers at most once (lock-protected); `done` always runs on the
  main thread. This matches `OfflineLyrics.x`'s dictionary subscripting and main-thread batch state.
- `SGPixieReadTrackState()` clamps its timeout to 0–30 s (negative/NaN → immediate `Unknown`; huge → 30 s), so a
  menu cannot stay open indefinitely on a bad caller.
- Tests: `harness/pixie/test_pixie.py` now 18 tests; updated symbol-location assertions and added
  `test_pixie_entry_point_hardening` covering the main-thread guard, metadata validation/lock/main dispatch, and
  timeout clamp. No duplicate engine, no vendored-engine modifications this phase.
- Device validation: new detailed, unexecuted checklist `docs/research/pixie/spotify-924-device-validation.md`
  covering engine init/settings, player and artist download menus, network rewrites/Offline Backup, offline
  lyrics/SQLite, export/sharing/cleanup and sign-off gate. Appended Phase 7 notes to
  `docs/research/pixie/pixie-integration-review.md` and `docs/research/pixie/spotify-compatibility-matrix.md`.
- **Not claimed:** download, export, sharing, Offline Backup, network rewrite or offline lyrics behaviour on a
  device remains unverified.

## 5. Vitrine porting

| Module | Outcome | Attribution | Tests |
|---|---|---|---|
| Listening stats (CH-DA-04) | Ported and adapted for Spotium paths/helpers | GPL-3.0, Vitrine `25deb9a6…`, headers on all 5 files | Host + static in `harness/phase7` |
| Hardware key commands (CH-EI-09) | Vitrine approach adapted to Spotium's guarded player API | GPL-3.0, Vitrine `25deb9a6…`, headers on all 3 files | Static + reference binary check |
| Environment warnings (CH-EI-11) | Vitrine concept implemented Spotium-native | Spotium original | Host version test + static |
| Fonts (CH-AC-05) and `SGSpotifyBuild.h` | Phase 6 ports unchanged | GPL-3.0 preserved | `harness/vitrine` 5/5 |

Held/not ported: app language tables and settings search, SponsorBlock, extra lyrics providers, sponsor/AppGroups
extension changes, Redesigned Kit upgrades, Sing/spatial voice, lossless, DJ queue, AutoMix/AlbumQueue; Profile
depends on Vitrine Kit not present in Spotium. Updated `docs/research/vitrine/vitrine-porting-status.md` with the
Phase 7 section. No bulk copying, no Vitrine branding, no licence/notice changes.

## 6. Chroma 1.2.0 vs 1.3.0 origin analysis and disposition

- `docs/research/chroma/chroma-1.2.0-vs-1.3.0-origin-analysis.md` classifies all 85 IDs:
  - Chroma 1.2.0 is the Spotify 9.2.4 baseline/reference (C12, 906 classes); Chroma 1.3.0-beta.4 (C13, +164
    classes) targets Spotify 9.2.8 and adds Themes/light theme, Hub + Shared by You, Playlist games, ShazamKit
    Music Recognition, Stage, Sing/stem model choices, word timing/Sync and Share, rhyme highlighting, Looks,
    HDR shaders, Safari extension and 9.2.8-side changes.
  - 11 IDs introduced in 1.3.0; 19 existing IDs changed/extended in 1.3.0; CH-AC-10 logo effects unresolved
    (U-13). 1.3.0-only/server-backed/Plus-gated items remain blocked or documented, not simulated.
  - The Phase 7 implemented IDs have evidence in both C12 and C13, so the 1.2.0/9.2.4 reference applies.
- Origin routes (`outputs/phase7-chroma-disposition.json`): already in Spotium 47, exists in Chroma 1.2.0 and
  adaptable 17, introduced/changed in Chroma 1.3.0 18, exists in Vitrine 3; 38 IDs are flagged as needing
  independent Spotium work.
- Disposition counts after Phase 7 (85 total): `implemented_incomplete_in_spotium` 37,
  `implemented_unverified_in_spotium` 10, `blocked_authorization` 14, `blocked_missing_source` 10,
  `missing_reconstructable` 5, `unknown` 5, `incompatible_with_current_target` 3,
  `implemented_in_vitrine_reusable` 1.
- Changed in Phase 7: CH-DA-04, CH-DA-06, CH-DA-07, CH-EI-05, CH-EI-09, CH-EI-11, CH-LS-06, CH-MP-06.
  Status moved: CH-DA-04, CH-DA-07, CH-EI-09, CH-LS-06, CH-MP-06. CH-DA-06 and CH-EI-05 remain missing with
  concrete blockers (no placeholder UI). Script: `scripts/phase7-chroma-disposition.py`; consistency check
  confirms 85 unique IDs matching Phase 5 and counts summing to 85.

## 7. Chroma ODS screenshot intake

- Directory `~/Desktop/Chroma ODS/` checked 21 December 2026: **absent**. No screenshots fabricated, received,
  indexed or marked visually verified.
- Added `scripts/chroma-ods-intake.py` (read-only inventory: names, formats by magic bytes, dimensions where
  parseable without dependencies, sizes, SHA-256, duplicates kept, filename hints; optional reviewed mapping to
  `CH-SCR-*`/`CH-*`; JSON + Markdown output; exit 2 and no writes when directory missing; temp-fixture
  self-test), `docs/research/chroma/chroma-ods-intake-workflow.md` (11-step workflow and provenance rules) and
  `outputs/chroma-ods-intake-status.md`.
- Self-test passes; running on the missing directory exits 2 and writes nothing; no
  `outputs/chroma-ods-evidence-index.*` exists. `outputs/chroma-screenshot-index.md` rows remain
  `PENDING_SCREENSHOT` / `NOT_STARTED`, with a Phase 7 status section appended.

## 8. Testing and validation (exact results)

Environment: macOS host, 21 December 2026; no device, signing, install or runtime test. Reference IPAs read-only.

| Check | Command | Exit | Result |
|---|---|---:|---|
| Phase 7 suite | `sh harness/phase7/test.sh` | 0 | 11 tests in 2.379 s, OK (host compiles/runs AI, version, preset table, lyrics delay and production `SGPlayLog.m`; static wiring; reference class/selector checks; ODS self-test) |
| Pixie suite | `sh harness/pixie/test.sh` | 0 | 18 tests in 47.156 s, OK |
| Vitrine suite | `sh harness/vitrine/test.sh` | 0 | 5 tests in 1.391 s, OK |
| Tweak compile + package | `cd tweak && THEOS=$HOME/theos env -u MAKELEVEL gmake package` | 0 | `tweak/packages/com.spotipw_3.6.2_iphoneos-arm.deb` 2,668,126 B SHA-256 `5eb4df51d64857b7cc5893f373b840d6e382981018bbbd05781d5c0ebe3ff5c0`; built dylib SHA-256 `d8337557e213bde94163166ed87375f1b8563e430313542c2e546ee12af0709e` |
| Layer rules | `sh scripts/check-layers.sh` | 0 | Pass |
| Branding audit self-test | `python3 scripts/branding-audit.py --self-test` | 0 | 11 cases passed |
| Branding audit | `python3 scripts/branding-audit.py --quiet` | 0 | Pass (narrow Phase 7 rules added for disposition/intake/harness/environment warning) |
| Script syntax | `bash -n scripts/pipeline.sh`; `python3 -m py_compile scripts/chroma-ods-intake.py scripts/phase7-chroma-disposition.py scripts/verify-pixie.py scripts/pixie-report.py scripts/branding-audit.py` | 0 | OK |
| Disposition regeneration | `python3 scripts/phase7-chroma-disposition.py` | 0 | 85 IDs preserved; counts sum 85; consistency check OK |
| ODS missing directory | `python3 scripts/chroma-ods-intake.py --dir "$HOME/Desktop/Chroma ODS" --out-json /tmp/should-not-exist-ods.json` | 2 (expected) | "Chroma ODS directory not found"; no file written |
| Foundation gate | `python3 scripts/verify-foundation.py outputs/Spotium-v4-test.ipa` | 4 (expected) | Fail-closed: already-built Spotium output, not a Chroma foundation; no IPA built/built gate not bypassed |
| Reference hashes | `shasum -a 256` on test IPA, 9.1.90, 9.2.8, root `LICENSE` | 0 | Unchanged (see §2) |

Full commands/results are also in `outputs/test-results.md` §12.

## 9. Remaining runtime requirements and blockers

1. **Device runtime/UI verification of every Phase 7 feature** on a signed 9.2.4 build:
   - AI flags: badges appear/disappear in Search and artist pages; likely-only gating.
   - Listening stats: recording, exports (JSON/zip, both shapes), share sheet, erase, relaunch persistence.
   - Key commands: Space/Cmd+arrow behavior, shortcut list, typing guard on hardware keyboard.
   - Environment warnings: clean 9.2.4 shows none after rebuild; 9.2.8 and EeveeSpotify injection show rows and
     alerts; `MusicHapticsSupported` and Live Activities checks; no launch alert.
   - Per-output presets: AirPods/CarPlay/speaker route changes with Audio effects on/off, snapshot restore,
     deleted user preset; per-output lyrics delay; page UI.
   - Lock-screen lyrics current-line swap while locked.
2. **Chroma ODS screenshots:** deliver `~/Desktop/Chroma ODS/`; run intake, review/map, compare with Chroma
   research and Spotium, produce visual gap report; no screenshot-based status changes before review.
3. **Pixie real-device validation:** execute `docs/research/pixie/spotify-924-device-validation.md`; export,
   sharing, Offline Backup, network rewrites, offline lyrics/SQLite, download state and cleanup remain unverified
   on device.
4. **Partial features:** CH-MP-06 per-song speed/pitch/reverb memory; CH-LS-06 Chroma lock-screen style/full-screen
   presentation; CH-EI-11 old-IPA rebuild and device checks.
5. **Held features with concrete blockers:** CH-DA-06 podcasts/audiobooks (private 9.2.4 podcast page/player
   hooks; no server contract needed for hide switches; redesign episode player large); CH-EI-05 problem/crash
   reports (server contract/account reporting; Vitrine candidate not yet inspected); app language/localization;
   settings search; Profile (depends on Vitrine Kit absent from Spotium).
6. **Chroma 1.3.0-only, Plus/server and unavailable-source features** stay blocked (14 authorization, 10 missing
   source, 3 incompatible with 9.2.4 target groups in the disposition).
7. **Spotify 9.2.8:** unsupported and fail-closed; no compatibility work in Phase 7; no generic fallback added.
8. **Licensing/distribution:** Phase 6 decision unchanged (`outputs/phase6-licensing-decision.md`); distribution of
   the combined work remains blocked pending owner/legal resolution. No licence, notice or attribution changed;
   new GPL-3.0 Vitrine-derived files keep their attribution headers. Not researched further this phase.

## 10. Suggested next milestone

1. Rebuild a signed 9.2.4 IPA from the pipeline (when licensing allows) to pick up `MusicHapticsSupported` and
   run the device checklists for Phase 7 features and Pixie.
2. Run Chroma ODS intake when screenshots arrive, review/map and build the visual gap report.
3. Implement per-song speed/pitch/reverb memory (finish CH-MP-06 source), then map 9.2.4 podcast page classes for
   CH-DA-06 (starting with hide switches).
4. Inspect Vitrine's problem-report module for a local-only draft/export path (CH-EI-05) that does not need
   Chroma's server; keep server-backed reporting blocked.
5. Keep 9.2.8 fail-closed and avoid Chroma-only/server/Plus behavior without authorization.

## 11. Honest limits and non-claims

- No feature in this report is claimed to work on a device. "Implemented, unverified" means source exists, host
  or static tests pass, and the tweak package compiled; it does not mean UI rendering, private Spotify runtime
  behavior, audio output, lock-screen rendering, hardware keyboard input or route-change application was observed.
- No screenshot evidence exists for Chroma ODS; no visual comparison is complete.
- Static symbol/flag/class presence in an executable is not proof of runtime availability or ABI compatibility.
- No Chroma compiled binary was injected or used as source; no reference IPA, screenshot or original artifact was
  modified; no release, commit, push, tag, signing or installation was performed.
