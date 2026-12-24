# Spotium v4 — Phase 7 Component Inventory

Date: 21 December 2026. Target: Spotify 9.2.4. This inventory lists every component added or changed in
Phase 7, with owner, layer, licence/provenance, feature ID, tests and honest status. Phase 5 and Phase 6
inventories remain unchanged (`outputs/phase5-component-inventory.md`, `outputs/phase6-component-inventory.md`).

## 1. New source components

| Path | Layer | Feature | Origin / licence | Purpose | Tests | Status |
|---|---|---|---|---|---|---|
| `tweak/Sources/Shared/AIContent/AIContentCore.{h,m}` | Shared | CH-DA-07 | Spotium original | Foundation-only mapper for six Spotify AI artist flags and two preference keys (`spotifyglass.ai.artistBadge`, `spotifyglass.ai.likelyBadge`); likely flags require AI badge on | `harness/phase7` host (`phase7_core_main.m`) + wiring test | Implemented, runtime unverified |
| `tweak/Sources/Shared/AIContent/AIContent.{h,m}` | Shared | CH-DA-07 | Spotium original | Registers non-overriding flag forcer; AI content settings page with AI badge / Include likely AI rows (Include likely visible only with AI badge), restart note and summary | static wiring test; compiled in tweak package | Implemented, runtime/UI unverified |
| `tweak/Sources/Shared/Player/KeyCommands.{h,m,x}` | Shared | CH-EI-09 | Adapted from Vitrine `Shared/KeyCommands/KeyCommands.x`, GPL-3.0, `vitrine@25deb9a6c40ed23696f982c8744a3b7daf0757a8` | Space play/pause, Cmd+Right next, Cmd+Left previous; hooks `ContainerUI_RootUIInternalImpl.RootViewController` via `objc_getClass` + `%init`; text-input guard; no duplicate commands; both looks | static wiring + class/`keyCommands` presence in 9.2.4/9.1.90/9.2.8 executables; compiled | Implemented, runtime/UI unverified |
| `tweak/Sources/Core/SGSpotifySupport.h` | Core | CH-EI-11 | Spotium original | Exact-match Spotify support classification: 9.2.4 supported, 9.1.90 likely, anything else unsupported (9.2.8 unsupported), missing/empty unknown; no range fallback | host test (via `phase7_core_main.m` includes) + wiring test | Implemented, runtime unverified |
| `tweak/Sources/App/Onboarding/EnvironmentWarning.{h,m}` | App | CH-EI-11 | Spotium original | Mod Settings warning rows + tap alerts for unsupported Spotify version, injected EeveeSpotify (dylib image name or `_TtC12EeveeSpotify27EeveeSettingsViewController`), missing `NSSupportsLiveActivities` (iOS 17+), missing `MusicHapticsSupported`, `UIDesignRequiresCompatibility=true` while redesign stored; `SGLogEnvironmentState` launch log; no launch alert | static wiring test; compiled | Implemented partially (old IPAs need rebuild for plist), runtime unverified |
| `tweak/Sources/Shared/ListeningStats/ListeningStats.h` | Shared | CH-DA-04 | Adapted from Vitrine, GPL-3.0, commit `25deb9a6…` | Declarations, `SGKeyListeningStats` (`spotifyglass.stats.record`), log/page/summary entry points; Spotium path/export notes | static wiring test | Implemented, runtime unverified |
| `tweak/Sources/Shared/ListeningStats/ListeningStats.m` | Shared | CH-DA-04 | Adapted from Vitrine `ListeningStats.x`, GPL-3.0, commit `25deb9a6…` | `SGListeningLog` at `Application Support/Spotium/Listening.tsv`, background/memory forget observers, `SGPlayRecorder` `SGPlayerStateObserver`, constructor registers observer + terminate flush (no Logos `%ctor`) | compiled; logic covered by `SGPlayLog` host test + static wiring | Implemented, device unverified |
| `tweak/Sources/Shared/ListeningStats/ListeningStatsPage.m` | Shared | CH-DA-04 | Adapted from Vitrine, GPL-3.0, commit `25deb9a6…` | SGModPage page (record switch, 4 periods, import, export, erase); Spotium-local `showNotice`/`shareFile`; export file `Streaming_History_Audio_Spotium.json`; plain strings (no `SGL`) | static wiring test; compiled | Implemented, UI/device unverified |
| `tweak/Sources/Shared/ListeningStats/SGPlayLog.{h,m}` | Shared | CH-DA-04 | Adapted from Vitrine, GPL-3.0, commit `25deb9a6…` | Foundation-only play log, extended/basic export parsers, zip reader, dedupe merge (90 s), extended history JSON export, top lists; marker `spotium_counted` (legacy `vitrine_counted` read) | `harness/phase7/listening_stats_main.m` host test (compiles production file) | Implemented, real exports/device unverified |
| `tweak/Sources/Shared/AudioEffects/AudioEffectsOutputsCore.{h,m}` | Shared | CH-MP-06 | Spotium original | Per-output preset store (`spotifyglass.audioOutputPresets`, outside `dsp.` prefix) with pure normalize/update helpers, sorted remembered list, reset | host test (`phase7_core_main.m`) | Implemented, runtime unverified |
| `tweak/Sources/Shared/AudioEffects/AudioEffectsOutputs.{h,m}` | Shared | CH-MP-06 | Spotium original | Applies remembered preset on route change, keeps master switch state, snapshots/restores manual settings when leaving remembered outputs, explicit choose turns Audio effects on, reset restores; applies before AutoEq correction in `AutoEq.m` | static wiring test + host helper tests; compiled | Implemented partially (per-song absent), runtime unverified |
| `tweak/Sources/Shared/AudioEffects/AudioEffectsOutputsPage.m` | Shared | CH-MP-06 | Spotium original | "Preset per output" page: current output row + preset picker, per-output picker (Off/built-in/yours), remembered outputs list, confirm Reset all outputs | static wiring test; compiled | Implemented partially, UI/device unverified |
| `tweak/Sources/Shared/Lyrics/LyricsDelayCore.{h,m}` | Shared | CH-MP-06 | Spotium original | Keys `spotifyglass.lyricsDelayPerOutput`, `spotifyglass.lyrics.output`; pure delay selection/clamp (0–1000 ms) and map update helper | host test (`phase7_core_main.m`) | Implemented partially (per-song absent), runtime unverified |

## 2. Modified source components

| Path | Change | Feature | Tests / notes |
|---|---|---|---|
| `tweak/Sources/App/ModSettings.x` | Adds environment-warning section after signing warning; adds "AI content" and "Listening stats" rows with summaries; calls `SGLogEnvironmentState()` in constructor | CH-DA-07, CH-DA-04, CH-EI-11 | static wiring tests; compiled |
| `tweak/Sources/App/Pages.m` | Adds `SGLyricsDelayPerOutputRow()` under the redesigned lyrics Delay slider (Lyrics page already contains `SGLockScreenLyricsRow()`) | CH-MP-06, CH-LS-06 | static wiring tests; compiled |
| `tweak/Sources/Shared/AudioEffects/AudioEffectsPresets.{h,m}` | Adds `SGDSPValuesSnapshot()` / `SGDSPRestoreValues(_:)` over existing setters/reset for per-output preset state restore | CH-MP-06 | static + host helper tests; compiled |
| `tweak/Sources/Shared/AudioEffects/AudioEffectsPage.{h,m}` | Section 0 now 4 rows; adds "Preset per output" row ("For this output only, while Audio effects are on") with value summary and push to `SGDSPOutputPresetsPage`; declares helpers | CH-MP-06 | static wiring test; compiled |
| `tweak/Sources/Shared/AudioEffects/AutoEq.m` | Calls `SGDSPOutputChanged(uid, sg_outputName)` from the single route observer before AutoEq's per-output correction logic | CH-MP-06 | static ordering test; compiled |
| `tweak/Sources/Shared/Lyrics/Lyrics.h` | Declares `SGLyricsDelayPerOutputRow()`, `SGKaraokeSetDelayMs()`; updates delay comment | CH-MP-06 | static wiring test; compiled |
| `tweak/Sources/Shared/Lyrics/LyricsSettings.m` | Delay slider writes via `SGKaraokeSetDelayMs`; adds "Delay per output" option row | CH-MP-06 | static wiring test; compiled |
| `tweak/Sources/Shared/Lyrics/KaraokeSource.x` | `SGKaraokeDelayMs` reads per-output delay for current output when enabled; `SGKaraokeSetDelayMs` writes per-output map or global | CH-MP-06 | static wiring + host core test; compiled |
| `tweak/Sources/Shared/Pixie/PixieSettings.m` | Uses `SGPixieCreateDownloadsSettings()` instead of its own `SGPixieProbeSymbol("SAPCreateDownloadsSettings")` lookup; only `PixieDownloads.m` names the symbol | Pixie | `harness/pixie` 18 tests pass |
| `tweak/Sources/Shared/Pixie/PixieDownloads.m` | Main-thread guard on settings factory; offline metadata wrapper validates dictionary, answers once under lock, marshals main thread; track-state timeout clamped 0–30 s | Pixie | `harness/pixie` static hardening test + compiled |
| `plist/liquid-glass.plist` | Adds `MusicHapticsSupported=true` (matches `scripts/verify-reconstruction.py` expectation and Chroma baseline); existing 9.2.4 test IPA predates this | CH-EI-11 / haptics | static plist test; no IPA built in Phase 7 |

## 3. Tests and tools

| Path | Purpose | Result |
|---|---|---|
| `harness/phase7/test.sh` | Runs the Phase 7 unittest suite | 11 tests OK (2.379 s) |
| `harness/phase7/test_phase7.py` | Host compile/run for AI/version/preset/delay helpers and `SGPlayLog`; static wiring for all Phase 7 features; reference binary class/selector checks; ODS tool self-test | Passes |
| `harness/phase7/phase7_core_main.m` | Host assertions for AI flags (6 flags, gating), version classification (9.2.4/9.1.90/9.2.8/nil), preset table rules, lyrics delay selection/clamping | Passes |
| `harness/phase7/listening_stats_main.m` | Host assertions for production `SGPlayLog.m`: export shapes, markers, merge dedupe, persistence, export round-trip, stats | Passes |
| `harness/pixie/test_pixie.py` | Phase 7 hardening assertions added; now 18 tests | 18 tests OK (47.156 s) |
| `harness/vitrine/test_vitrine_ports.py` | Existing Fonts/SGSpotifyBuild tests (unchanged) | 5 tests OK (1.391 s) |
| `scripts/chroma-ods-intake.py` | Read-only screenshot inventory/indexer with mapping support and temp-fixture self-test | `--self-test` passes; missing dir exits 2, writes nothing |
| `scripts/phase7-chroma-disposition.py` | Generates `outputs/phase7-chroma-disposition.json`, `outputs/phase7-unified-feature-matrix.md`, `docs/research/chroma/chroma-1.2.0-vs-1.3.0-origin-analysis.md` | 85 IDs preserved; consistency checks pass |

## 4. Generated records

- `outputs/phase7-chroma-disposition.json` — 85-ID disposition with Phase 7 status/evidence and `phase7_origin` route fields.
- `outputs/phase7-unified-feature-matrix.md` — human-readable Phase 7 matrix.
- `docs/research/chroma/chroma-1.2.0-vs-1.3.0-origin-analysis.md` — 1.2.0 vs 1.3.0 origin analysis for all 85 IDs.
- `outputs/phase7-component-inventory.md` — this file.
- `outputs/phase7-completion-report.md` — Phase 7 report.
- `docs/research/phase7-progress-log.md` — phase-by-phase log.
- `outputs/chroma-ods-intake-status.md` — not-received status (no evidence fabricated).
- `docs/research/chroma/chroma-ods-intake-workflow.md` — intake workflow.
- `docs/research/pixie/spotify-924-device-validation.md` — detailed unexecuted device checklist.
- Appended sections: `outputs/test-results.md` §12, `SPOTIUM-IMPLEMENTATION-RECORD.md`, `outputs/chroma-screenshot-index.md`, `docs/research/vitrine/vitrine-porting-status.md`, `docs/research/pixie/pixie-integration-review.md`, `docs/research/pixie/spotify-compatibility-matrix.md`.
- `scripts/branding-audit.py` — narrow Phase 7 historical-reference/attribution rules for the new generator, intake script, harness and environment-warning file naming EeveeSpotify.

## 5. Not added (explicit)

- No placeholder screens for podcasts/audiobooks (CH-DA-06), problem reports (CH-EI-05), app language,
  settings search or Profile.
- No Chroma compiled binary, no second download engine, no root licence/notice changes, no new signing
  credentials or secrets, no IPA built, no commits/pushes/tags.
- No screenshot evidence or `outputs/chroma-ods-evidence-index.*` generated (folder absent).
