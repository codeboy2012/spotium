# Phase 7 Progress Log — 9.2.4 Reconstruction, ODS Preparation & Integration

Date: 21 December 2026. Target: Spotify 9.2.4. Scope: Chroma reconstruction, Pixie hardening, Vitrine ports,
ODS intake preparation, tests and records. This log is append-only history; Phase 6 logs are unchanged.

## Phase A — Workspace and Phase 6 review

- Recorded state before edits: branch `main`; HEAD `031be5df5f3bf26ee40dfbaf43b6d5c4eaed1716`; remotes unchanged
  (`pweevee`/`spotium`/`upstream`); `git status --porcelain`: 154 deleted, 77 modified, 91 untracked path entries
  (untracked directories collapsed), 0 staged, 0 unmerged.
- Reference hashes recorded and re-checked at the end (unchanged):
  - `outputs/Spotium-v4-test.ipa` (Spotify 9.2.4, build 920402656) `9a613853649ecd685626bb0ed3ac96bc3f08102559c6a95d4e4f8878fe863c00`
  - `9.1.90-clean.ipa` `409601a58953818eea17edb92963d10256ae6fcf00c69954105e5becc08ec296`
  - `com.spotify.client_v9.2.8_und3fined.ipa` `7d624cbd31176e53d5cea3253f56d41c04aaa5279d35d5fafdb59124533fb87b`
  - Root `LICENSE` `29885bbe8c73cf6a8775f292f6021e74b6661741e0474e514cd3789c0fc92bf3` (not modified)
- Read Phase 6 completion report, licensing decision, disposition, matrix, component inventory, Pixie integration
  review, Vitrine porting status, Phase 6 progress log and `docs/detailed/historical-development-reports/SPOTIUM-IMPLEMENTATION-RECORD.md`. Preserved all
  existing Phase 6 files; new Phase 7 records are separate files plus append-only sections.
- Confirmed `~/Desktop/Chroma ODS/` does not exist. No screenshot evidence was created or assumed.
- Read Chroma 1.2.0/1.3.0 evidence: `outputs/chroma-research.md`, `outputs/chroma-1.3.0-vs-1.2.0.md`,
  `outputs/chroma-feature-inventory.json`, `docs/detailed/research-and-evidence/chroma/chroma-ui-evidence-analysis.md`, and strings
  from the copied read-only reference dylibs (C12/C13 copies at `/tmp/p7-chroma-ref`, removed at the end).
- Verified in the 9.2.4 executable (static): all six AI flags, `ContainerUI_RootUIInternalImpl.RootViewController`,
  `keyCommands` present. Same class/selector also confirmed in 9.1.90 and 9.2.8 executables by harness.

## Phase B — Spotify 9.2.4 compatibility

- Kept 9.2.4 as the only `SGSpotiumSupportedSpotifyVersions()` entry; 9.1.90 is listed `likely` only; 9.2.8 and
  every other version are `unsupported` with no range fallback (fail-closed).
- `outputs/Spotium-v4-test.ipa` unchanged; foundation gate still exits 4 (`scripts/verify-foundation.py`),
  not bypassed; no IPA built or signed.
- Source plist `plist/liquid-glass.plist` gained `MusicHapticsSupported=true` (the existing test IPA predates it
  and therefore still misses the key; the new environment warning reports it on that old IPA).

## Phase C — Pixie 1.5 hardening

- `tweak/Sources/Shared/Pixie/PixieSettings.m`: single resolution path, now calls `SGPixieCreateDownloadsSettings()`
  from `PixieDownloads.h`; removed its own cached `SGPixieProbeSymbol("SAPCreateDownloadsSettings")` lookup. Only
  `PixieDownloads.m` names the engine symbol, via the image-scoped probe.
- `tweak/Sources/Shared/Pixie/PixieDownloads.m`:
  - `SGPixieCreateDownloadsSettings()` returns nil off the main thread (never builds a UIKit controller there).
  - `SGPixieFetchOfflineLyricsMetadata()` validates engine metadata to `NSDictionary` or nil, answers once under
    `@synchronized`, passes a non-string URI as empty, and always calls `done` on the main thread.
  - `SGPixieReadTrackState()` clamps its timeout to 0–30 s (negative/NaN → immediate `Unknown`, huge → 30 s).
- Added static tests in `harness/pixie/test_pixie.py`:
  `test_host_symbol_lookup_is_restricted` updated for the single symbol path;
  `test_vendor_adaptations_are_minimal` now expects only `Shared/Pixie/PixieDownloads.m` to contain the symbol;
  new `test_pixie_entry_point_hardening` checks the three guards/validation rules.
- Wrote detailed unexecuted device checklist `docs/detailed/spotify-compatibility/spotify-924-device-validation.md` and appended a
  Phase 7 section to `docs/detailed/research-and-evidence/pixie/pixie-integration-review.md` and compatibility matrix.
- Pixie stays required/default-on; no second download engine created; no device/offline/export claims.

## Phase D — Chroma reconstruction (Spotify 9.2.4)

Selected six IDs with real source work; no Chroma binary used as source.

- **CH-DA-07 AI content marker** (was `missing_reconstructable` → `implemented_unverified_in_spotium`):
  new `Shared/AIContent/AIContentCore.{h,m}` maps two switches to six 9.2.4 flags; `AIContent.{h,m}` registers a
  non-overriding forcer, adds the AI content settings page ("AI badge", "Include likely AI", restart note,
  summary); `App/ModSettings.x` adds the row. Flags: `ios-creator-impl.is_ai_persona_badge_enabled`,
  `ios-creator-impl.is_ai_attribution_enabled`, `ios-feature-search.ai_persona_badge_enabled`,
  `ios-listuxplatformconsumers-defaultrowslotplugins.ai_persona_badge_enabled`,
  `ios-creator-impl.is_likely_ai_persona_badge_enabled`, `ios-feature-search.likely_ai_persona_badge_enabled`.
  Keys: `spotifyglass.ai.artistBadge`, `spotifyglass.ai.likelyBadge`.
- **CH-DA-04 Listening stats** (was `unknown` → `implemented_unverified_in_spotium`): ported Vitrine
  `Shared/ListeningStats` (GPL-3.0, `25deb9a6…`, five files with attribution kept): log under
  `Application Support/Spotium/Listening.tsv`, export `Streaming_History_Audio_Spotium.json`, marker
  `spotium_counted` (legacy `vitrine_counted` read), Spotium alert/share helpers, plain strings (no `SGL`),
  constructor instead of Logos `%ctor`; `App/ModSettings.x` row + On/Off summary.
- **CH-EI-09 Hardware keyboard shortcuts** (was `unknown` → `implemented_unverified_in_spotium`): adapted
  Vitrine's `KeyCommands.x` approach (GPL-3.0 attribution) into `Shared/Player/KeyCommands.{h,m,x}`; hooks
  `ContainerUI_RootUIInternalImpl.RootViewController` via `objc_getClass` + `%init`; Space/Cmd+Right/Cmd+Left;
  Spotium guarded player commands; typing guard; duplicate-command check; both looks.
- **CH-EI-11 Environment checks** (stays `implemented_incomplete_in_spotium`; Phase 6 gap closed):
  `Core/SGSpotifySupport.h` exact-match version support; `App/Onboarding/EnvironmentWarning.{h,m}` warning rows
  and tap alerts for unsupported Spotify version, injected EeveeSpotify, missing `NSSupportsLiveActivities`
  (iOS 17+), missing `MusicHapticsSupported`, `UIDesignRequiresCompatibility=true` with redesign stored; launch
  log `SGLogEnvironmentState()` from ModSettings constructor; plist key added.
- **CH-LS-06 Lock-screen lyrics** (Phase 6 `missing_reconstructable` was wrong → `implemented_incomplete_in_spotium`):
  existing `Shared/LockScreenLyrics/LockScreenLyrics.{h,x}` and row wiring confirmed with a new static regression
  test; current-line artist swap only (no Chroma full-screen style picker), so partial.
- **CH-MP-06 Per-song/per-output settings** (stays `implemented_incomplete_in_spotium`; Phase 7 adds per-output
  half):
  - Per-output audio presets: `AudioEffectsOutputsCore.{h,m}`, `AudioEffectsOutputs.{h,m}`,
    `AudioEffectsOutputsPage.m`; key `spotifyglass.audioOutputPresets` outside `dsp.` prefix; applied from
    `AutoEq.m`'s existing single route observer before its AutoEq correction; master switch preserved on route
    change; manual snapshot restored when an output has no preset; `SGDSPValuesSnapshot`/`SGDSPRestoreValues`
    added to `AudioEffectsPresets`; Audio effects page row 4 "Preset per output" + picker page "Reset all outputs".
  - Per-output lyrics delay: `LyricsDelayCore.{h,m}` with `spotifyglass.lyricsDelayPerOutput` and
    `spotifyglass.lyrics.output`; `SGKaraokeDelayMs`/`SGKaraokeSetDelayMs`; Lyrics page "Delay per output" row.
  - Per-song speed/pitch/reverb not implemented; device route behavior unverified.
- Reviewed CH-DA-06 (podcasts/audiobooks) and CH-EI-05 (problem/crash reports): documented concrete blockers and
  next actions; no placeholder UI.

## Phase E — Vitrine integration

- Ported/adapted modules this phase: Listening stats (CH-DA-04), Key commands (CH-EI-09; from Vitrine's
  approach, using Spotium's player API), and Vitrine's environment-warning idea adapted as Spotium-native
  (CH-EI-11). Phase 6 Fonts and `SGSpotifyBuild.h` remain unchanged.
- Preserved GPL-3.0 + Vitrine + audited-commit attribution in every derived file; no Vitrine branding or
  directories introduced; no bulk copying; no root licence/notice change.
- Other candidates remain held (documented in `docs/detailed/research-and-evidence/vitrine/vitrine-porting-status.md`): extra lyrics
  providers, SponsorBlock, language tables/settings search, Redesigned Kit UI upgrades, Sing/spatial voice,
  lossless, DJ queue, AppGroups/extension changes, AutoMix/AlbumQueue.

## Phase F — Chroma ODS screenshot intake preparation

- Added `scripts/chroma-ods-intake.py`: read-only inventory (names, format by magic bytes, dimensions where
  parseable, bytes, SHA-256, duplicates kept, filename hints), optional reviewed mapping JSON to
  `CH-SCR-*`/`CH-*`, JSON + Markdown index output, exit 2 with no writes if directory missing, `--self-test`
  on temporary synthetic fixtures only.
- Added `docs/detailed/research-and-evidence/chroma/chroma-ods-intake-workflow.md` (11-step workflow, provenance classes, not-inferred
  rules, mapping format, self-test) and `outputs/chroma-ods-intake-status.md` (not received).
- Confirmed `~/Desktop/Chroma ODS/` absent; running the script on it exits 2 and writes nothing; no
  `outputs/chroma-ods-evidence-index.*` generated; `outputs/chroma-screenshot-index.md` rows stay pending.

## Phase G — Testing, documentation and cleanup

- Ran:
  - `sh harness/phase7/test.sh` → 11 tests, OK (2.379 s)
  - `sh harness/pixie/test.sh` → 18 tests, OK (47.156 s)
  - `sh harness/vitrine/test.sh` → 5 tests, OK (1.391 s)
  - `sh scripts/check-layers.sh` → exit 0
  - `python3 scripts/branding-audit.py --self-test` → 11 cases passed; `--quiet` → exit 0
  - `bash -n scripts/pipeline.sh`; `python3 -m py_compile scripts/chroma-ods-intake.py scripts/phase7-chroma-disposition.py scripts/verify-pixie.py scripts/pixie-report.py scripts/branding-audit.py` → exit 0
  - `python3 scripts/verify-foundation.py outputs/Spotium-v4-test.ipa` → exit 4 (expected, unchanged gate)
  - Tweak package: `cd tweak && THEOS=$HOME/theos env -u MAKELEVEL gmake package` → exit 0:
    `tweak/packages/com.spotipw_3.6.2_iphoneos-arm.deb` 2,668,126 B,
    SHA-256 `5eb4df51d64857b7cc5893f373b840d6e382981018bbbd05781d5c0ebe3ff5c0`;
    built dylib SHA-256 `d8337557e213bde94163166ed87375f1b8563e430313542c2e546ee12af0709e`.
  - Disposition regeneration `python3 scripts/phase7-chroma-disposition.py` → exit 0, 85 IDs, counts sum 85,
    IDs match Phase 5; consistency script OK; ODS script missing-dir exit 2, no file written.
- Generated records: `outputs/phase7-chroma-disposition.json`, `outputs/phase7-unified-feature-matrix.md`,
  `docs/detailed/research-and-evidence/chroma/chroma-1.2.0-vs-1.3.0-origin-analysis.md`, `outputs/phase7-component-inventory.md`,
  `outputs/phase7-completion-report.md`, this log; appended sections to `outputs/test-results.md` §12,
  `docs/detailed/historical-development-reports/SPOTIUM-IMPLEMENTATION-RECORD.md`, `outputs/chroma-screenshot-index.md`,
  `docs/detailed/research-and-evidence/vitrine/vitrine-porting-status.md`, `docs/detailed/research-and-evidence/pixie/pixie-integration-review.md`,
  `docs/detailed/spotify-compatibility/spotify-compatibility-matrix.md`; extended `scripts/branding-audit.py` narrow rules.
- Cleanup: `/tmp/p7-chroma-ref` reference copies and temporary test/build logs removed; no project reference
  artifact, original screenshot or Phase 5/6 file deleted or modified.

## Resume checkpoints and blockers

- **Resume point if disconnected:** all Phase 7 source edits and builds are complete; only documentation
  appends, cleanup and the final report remain. Re-run `python3 scripts/phase7-chroma-disposition.py` if any
  status text changes, then re-run `sh harness/phase7/test.sh`, `sh harness/pixie/test.sh`,
  `sh harness/vitrine/test.sh`, `sh scripts/check-layers.sh`, `python3 scripts/branding-audit.py --quiet`, and
  rebuild the tweak package if source changes.
- **Not verified:** any device/runtime behaviour, UI rendering, screenshot visual comparison, ODS screenshots.
- **Blocked/held:** CH-DA-06 podcasts, CH-EI-05 reports, app language, settings search, Profile (Vitrine Kit
  absent), per-song speed/pitch/reverb, Chroma 1.3-only/Plus/server features, 9.2.8 (unsupported/fail-closed),
  licensing/distribution (Phase 6 decision unchanged).
