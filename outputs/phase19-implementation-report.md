# Phase 19 — Chroma Roadmap Implementation, Development IPA & Temporary GitHub Repository

Date: 2026-12-24. This is a **development preview** milestone, not an official Spotium v4 release.
The official v4 source-foundation gate remains blocked.

## 1. Baseline preserved

- Branch `main`, HEAD `031be5df5f3bf26ee40dfbaf43b6d5c4eaed1716` before Phase 19 work; the existing
  dirty worktree (tracked changes, untracked source, tracked deletions) is retained, not reset.
- Phase 18 baseline: **31/77** Chroma 1.2 source-foundation requirements complete, 46 unmet
  (18 incomplete, 10 missing source, 10 authorization-blocked, 4 reconstructable, 3 unknown,
  1 Vitrine-only). The 85-ID disposition includes non-required and incompatible records.
- Original verifier results are preserved: clean input exits 3 BLOCKED in `verify-foundation.py`;
  `outputs/Spotium-v4-test.ipa` still fails its original foundation/IPA checks and is untouched.

## 2. Implemented in Phase 19

### 2.1 Per-song speed/pitch/reverb memory — CH-MP-06 (now implemented, unverified)

- Source: `tweak/Sources/Shared/AudioEffects/PerSongAudio.{h,m,x}`,
  `tweak/Sources/Shared/AudioEffects/AudioEffects.{h,m}`,
  `tweak/Sources/Shared/AudioEffects/AudioEffectsSettings.m`,
  `tweak/Sources/Shared/AudioEffects/AudioEffectsPage.m`.
- Saves and restores speed, pitch, reverb on/off and reverb amount for each track URI when the
  "Remember per song" switch is enabled (default on), max 500 entries, values clamped
  (speed 0.5–2.0, pitch ±12 semitones, reverb 0–100).
- Pruning uses a persisted monotonic insertion sequence, not URI sort order; updating a track
  refreshes recency.
- Reverb restore uses `SGDSPSetReverbRestore(on, amount)` so restoring a saved reverb setting does
  not turn the reverb master switch on for tracks saved with reverb off (audit High fix).
- Status: `implemented_unverified_in_spotium` — source plus host/simulator tests only. No Spotify
  9.2.4 runtime or physical-device test. The reverb **room** parameter is not part of the snapshot.
- Phase 19 requirement count is **32/77 complete, 45 unmet** (17 incomplete, 10 missing source,
  10 authorization-blocked, 4 reconstructable, 3 unknown, 1 Vitrine-only). Frozen Phase 8 fields
  are preserved in `outputs/phase8-chroma-disposition.json`.

### 2.2 Mandatory development warning (compile-gated, default off)

- Gate: `SG_DEVELOPMENT_PREVIEW=1` (default 0 in the Makefile and source). Normal builds never
  include the banner, development About metadata or temporary-repository update endpoint.
- Banner: `tweak/Sources/App/Banner/DevelopmentBanner.{h,m}` shown persistently at the top of Mod
  Settings by `SGModSettingsController`; amber card, dark readable text, no dismiss control,
  survives restarts because it is rendered from the compile flag every time.
- Exact English warning template, with the version from `SG_VERSION` (`3.6.2`, same source as
  `version.txt`/build flags):
  `Spotium %@ is not released to the public yet. This build is marked as unstable and should not be used for daily use.`
- Localized in all 10 existing languages (`en`, `zh-Hans`, `nl`, `de`, `fr`, `es`, `it`, `pt-BR`,
  `ja`, `ko`) under `devpreview.*` keys in `SGLocalization.m`.
- Layout uses `UIFontMetrics`/`adjustsFontForContentSizeCategory`, wraps the title, and sizes the
  card dynamically; fixed-height overlap and missing Dynamic Type support were corrected after
  audit. Verified by a simulator layout test at default and Accessibility XXXL sizes.
- About row and metadata: `SpotiumDevelopmentPreview=true`,
  `SpotiumBuildDesignation=Spotium 3.6.2 — Development Preview (unstable)`; About shows
  `devpreview.about_*` only in preview builds. Update page subtitle is neutral (does not describe
  the temporary repository as a permanent/official channel).
- IPA filename: `Spotium-3.6.2-dev.1-unstable.ipa` (actual app version `9.2.4` / `920402656` is
  preserved; Spotium tweak version is `3.6.2`).

### 2.3 Temporary-repository update checks

- `UpdateChannel.{h,m}` is the single owner of endpoint selection. Default production builds keep
  `https://api.github.com/repos/codeboy2012/PwEevee/releases?per_page=20`.
  `SG_DEVELOPMENT_PREVIEW=1` selects
  `https://api.github.com/repos/codeboy2012/spotium/releases?per_page=20`.
- `Update.m` uses scoped cache keys via `SGUpdateCacheKey` (`spotifyglass.update.preview.*` for
  preview builds, legacy keys for production), so preview responses cannot overwrite production
  update state and vice versa (audit High fix). Removed unused `SGUpdateURL` helper.
- `UpdateParser.{h,m}` keeps the existing stable-release filtering: drafts, prereleases,
  prerelease tags, missing/invalid assets, non-`.ipa` assets and non-GitHub download hosts are
  rejected; notes/changelog and download URL are parsed. Error/rate-limit messages distinguish
  HTTP 403 rate limiting from other failures (`SGUpdateFailureMessage`).
- Automated tests: parser 48/48 production + 48/48 preview builds; failure helper; per-song,
  banner and live tests (live 8/8 after the temporary prerelease; real C parser filtered it out).

### 2.4 Development IPA pipeline

- `scripts/pipeline.sh <clean-9.2.4.ipa> --development-preview` sets
  `SG_DEVELOPMENT_PREVIEW=1` and skips **only** the blocked source-foundation build gate. All
  other checks remain: publishable input, metadata/version, Pixie verification and final IPA
  verification.
- `scripts/pixie-build.py` wraps the vendored Pixie runner to select
  `@rpath/SpotifyAudioProbe.dylib`; vendored Pixie source and its verifier are unchanged.
- Final artifact: `outputs/Spotium-3.6.2-dev.1-unstable.ipa` (157,016,132 bytes, SHA-256
  `aded27266fe19e1a23f3858ae4ae45b7dc673d49e547e47917436cb4dc46f064`). See
  [IPA build report](phase19-ipa-build-report.md).

### 2.5 Roadmap inventory and compatibility

- `docs/research/chroma/changelog-through-1.4.0-beta.1.json` and
  `scripts/phase19-roadmap-inventory.py` produce `outputs/phase19-roadmap-inventory.{json,md}`:
  30 requested versions, 20 with public release records, 10 documented source gaps (the supplied
  full changelog artifact was not present in the workspace), 425 catalogued entries
  (273 features, 144 fixes, 7 performance, 1 chore). The public release records are expanded
  into individual entries with stable Spotium roadmap IDs; no release notes are fabricated.
- `outputs/phase19-spotify-compatibility.md` screens all entries against the unchanged Spotify
  9.2.4 foundation: 338 independently implementable, 55 external-service-dependent, 25
  authorized-source-dependent, 5 incompatible, 2 newer-Spotify-dependent (screening only).
- `outputs/phase19-feature-status.json` records the 85-ID disposition and the 32/77 result.

## 3. Files created or modified (principal)

- New: `tweak/Sources/App/Banner/DevelopmentBanner.{h,m}`,
  `tweak/Sources/App/About/UpdateChannel.{h,m}`, `UpdateParser.{h,m}`,
  `tweak/Sources/Shared/AudioEffects/PerSongAudio.{h,m,x}`,
  `scripts/pixie-build.py`, `scripts/phase19-roadmap-inventory.py`,
  `docs/research/chroma/changelog-through-1.4.0-beta.1.json`, `harness/phase19/*`,
  `outputs/phase19-*`, this report and the other Phase 19 reports.
- Modified: `Makefile` (compile flags), `tweak/Sources/App/About/Update.m`, `About.h`,
  `UpdatePage.m`, `AboutSettings.m`, `ModSettings.x`, `tweak/Sources/Shared/Localization/SGLocalization.m`,
  `AudioEffects.{h,m}`, `AudioEffectsSettings.m`, `AudioEffectsPage.m`, `SGLocalization.m`,
  `scripts/pipeline.sh`, `scripts/branding-audit.py`, `scripts/verify-*` allowlists where needed,
  `harness/phase7/test_phase7.py`, `harness/phase14/test_phase14.py`,
  `harness/audio-effects-page/build.sh`, `harness/regression/test.sh`,
  `harness/phase12/test_phase12.py`, `outputs/phase8-chroma-disposition.json` (CH-MP-06 label),
  `README.md`, `docs/research/verification-status.md`, `.gitignore`.
- Compatibility test updates (not weakening): Phase 7 expects the per-song row (5 rows in section
  0); Phase 14 checks the production endpoint constant in its new owner `UpdateChannel.m`.

## 4. Remaining limitations

- No Spotify 9.2.4 runtime test, no physical-device install/test, no signed release profile; the
  IPA is ad-hoc signed for testing only.
- All implemented features are source-level / host / simulator tested only; none is
  Spotify-runtime verified.
- Official v4 gate remains BLOCKED at 32/77 complete; the 10 source-gap roadmap versions and
  authorization/external-service blockers remain. See
  [remaining blockers](phase19-remaining-blockers.md) and
  [launch readiness](phase19-launch-readiness.md).
