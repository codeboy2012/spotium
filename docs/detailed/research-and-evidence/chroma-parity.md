# Chroma parity status

**Spotium does not claim Chroma parity.** This page summarises the honest disposition of all 85
Chroma feature IDs; the authoritative, generated detail is
[the feature matrix](../verification/feature-matrix.md) (from `outputs/phase8-chroma-disposition.json`, which carries
the 85 Phase 7 statuses unchanged plus the Phase 8 evidence, comparison and priority data and the
separate Phase 13 fields for 22 selected targets). The detailed research trail is preserved in
`outputs/phase5-*`, `outputs/phase6-*`, `outputs/phase7-*` and `docs/detailed/research-and-evidence/chroma/`.

## Disposition at Phase 7 (unchanged in Phase 8)

| Status | Count | Meaning |
|---|---:|---|
| `implemented_incomplete_in_spotium` | 37 | Part of the feature exists in Spotium; subfeatures are missing; runtime unverified |
| `implemented_unverified_in_spotium` | 10 | Source and host/static checks exist; no device verification |
| `implemented_in_vitrine_reusable` | 1 | Vitrine has a reusable reference; not yet ported to Spotium (CH-MI-05) |
| `blocked_authorization` | 14 | Needs licensing/authorization, server contract or Plus entitlement |
| `blocked_missing_source` | 10 | Needs source, dependencies or proprietary assets that are unavailable |
| `missing_reconstructable` | 5 | Missing and reconstructable from legitimate sources/behaviour |
| `incompatible_with_current_target` | 3 | Needs Spotify 9.2.8 adapter work; not implementable on the 9.2.4 target |
| `unknown` | 5 | Evidence is insufficient |
| **Total** | **85** | No status means verified on a device |

Origin routes: `already_exists_in_spotium` 47, `exists_in_chroma_1_2_adaptable` 17,
`exists_in_vitrine` 3, `introduced_or_changed_in_chroma_1_3` 18.

## What the phases established

- **Phase 5** audited the Chroma 1.3.0/1.2.0 sources and produced the 85-ID inventory, origin
  routes, evidence register, screenshot index and ODS plan. See
  `outputs/phase5-completion-report.md` and `outputs/phase5-unified-feature-matrix.md`.
- **Phase 6** aligned dispositions with Spotify 9.2.4 evidence, audited licence/provenance and
  ported Vitrine fonts and `SGSpotifyBuild.h` (GPL-3.0, attribution kept). See
  `outputs/phase6-completion-report.md` and `outputs/phase6-licensing-decision.md`.
- **Phase 7** implemented six IDs or parts of IDs with real source work (not placeholders):
  - **CH-DA-07** AI content markers → `implemented_unverified_in_spotium`: two switches
    (`spotifyglass.ai.artistBadge`, `spotifyglass.ai.likelyBadge`) force the six 9.2.4 AI flags
    through a non-overriding forcer; "Include likely AI" requires AI badge on.
  - **CH-DA-04** Listening stats → `implemented_unverified_in_spotium`: Vitrine port with play
    recording, import/merge of Spotify streaming-history exports, top lists and extended-history
    export; log at `Application Support/Spotium/Listening.tsv`, export
    `Streaming_History_Audio_Spotium.json`, marker `spotium_counted`.
  - **CH-EI-09** Hardware keyboard shortcuts → `implemented_unverified_in_spotium`: Space,
    Cmd+Right, Cmd+Left; runtime-resolved `ContainerUI_RootUIInternalImpl.RootViewController`;
    typing guard; both looks.
  - **CH-EI-11** Environment warnings → `implemented_incomplete_in_spotium`: exact-match support
    list, warning rows for unsupported version / injected EeveeSpotify / missing plist keys /
    `UIDesignRequiresCompatibility` with redesign, startup log, `MusicHapticsSupported=true` in
    `plist/liquid-glass.plist`.
  - **CH-LS-06** Lock-screen lyrics → corrected from Phase 6's wrong “missing” to
    `implemented_incomplete_in_spotium`: the existing current-line swap (MPNowPlayingInfoCenter
    hook) is real source; Chroma's lock-screen style picker is still absent.
  - **CH-MP-06** Per-output half → stays `implemented_incomplete_in_spotium`: per-output presets
    (`AudioEffectsOutputs*`, `spotifyglass.audioOutputPresets`, ordered before AutoEq's correction
    in the single route observer) and per-output lyrics delay (`LyricsDelayCore`, keys
    `spotifyglass.lyricsDelayPerOutput` / `spotifyglass.lyrics.output`); per-song
    speed/pitch/reverb memory is still missing.
- **Phase 8 (audit part)** audited the repository, documented the real architecture and fixed
  documentation inconsistencies. See [Phase 8 repository audit](../../../outputs/phase8-repository-audit.md).
- **Phase 8 (visual evidence part)** indexed the delivered Chroma ODS archive read-only: 307
  on-device screenshots (`CH-ODS-001`..`CH-ODS-307`), 31 official website clips
  (`CH-VID-001`..`CH-VID-031`, reused by hash from the earlier inventory, not device recordings;
  750 adaptively sampled frames, 70 state-change transitions, 0 missed target timestamps) and
  13 reference stills, plus source and inference records in the
  [unified evidence index](../../../outputs/chroma-evidence-index.md). The reference device runs
  **Chroma 1.2.0 on Spotify 9.2.4** (`CH-ODS-009`, `CH-ODS-014`). All 85 features were re-compared in
  [visual](../../../outputs/phase8-chroma-visual-comparison.md) and
  [functional](../../../outputs/phase8-chroma-functional-comparison.md) reports and in
  `outputs/phase8-chroma-disposition.json`; the generated [feature matrix](../verification/feature-matrix.md) now
  includes comparison class, screenshot/video evidence, priority and Phase 8 change notes.
- **Phase 13** selected exactly 22 targets and implemented them in Spotium-owned source: nine are
  `implemented_unverified_in_spotium` and thirteen remain `implemented_incomplete_in_spotium`
  where Chroma sub-features are unavailable (Plus shaders/cloud/Gemini, wider option sets, ambient
  sound integration, background Music Haptics). The Phase 7/8 baseline statuses are unchanged; the
  matrix carries a separate Phase 13 status column. `harness/phase13/test.sh` passes (78 helper
  checks, 7/7 tests) and the tweak package builds, but no rendered visual comparison and no device
  verification were performed. Details: [Phase 13 completion report](../../../outputs/phase13-completion-report.md).
- **Phase 14** individually audited all 22 Phase 13 targets, captured and compared rendered settings
  pages from the shipped look layer in a standalone iPhone 16e iOS 26.3 simulator harness (Spotify
  and network stubbed), fixed concrete visual/functional defects (responsive look primitives,
  counted nav-hosted restart bar with real callback, live vs restart bookkeeping, detached page
  reloads, Font layout loop, timing Delay row, Dots checkmark style, AI preview/live likely row,
  icon-only Add a Tab grid, duplicate lyric-key aliases), and reran the required suites. Results in
  the separate `phase14_result` field: 1 `verified` (CH-MP-13 sleep timer, simulator harness scope
  only — real SleepTimer backend harness + page action) and 21 `incomplete` (settings page rendered
  and interacted with, full Spotify runtime/device unverified). the earlier `harness/phase14/test.sh` pass reported
  (51 helper checks, 8/8 static/audit tests, 19/21 simulator cases); the later full reconstruction
  pass below supersedes it with 9/9 static tests and 23/23 simulator cases in that pass (29/29 after Phase 15B additions), and `harness/sleep-timer/test.sh`
  passes on the booted simulator (0 failures; the Phase 13 exit 148 was an environmental no-booted-
  simulator failure). No target is verified on a physical device; Phase 7/8/13 statuses are unchanged. See
  [Phase 14 completion report](../../../outputs/phase14-completion-report.md) and
  [rendered visual comparison](../../../outputs/phase14-visual-comparison.md).
- **Phase 8 statuses did not change:** no feature was verified on a device. Two features received
  small, tested source improvements that keep `implemented_unverified_in_spotium`:
  - **CH-DA-04** Listening stats: `SGPlayLog.h/.m` gained ranged totals, `topArtist` (“Mostly”),
    local-calendar period starts, current/best streaks, 24-hour buckets and `SGBusiestHour`; the page
    gained a “When you listen” 24-bar chart banner, Today/Mostly/streak rows and week/month/year/all
    time period pages. Record plays, import, export and erase are unchanged. Recaps and the time
    range editor remain missing (recaps are Plus-locked).
  - **CH-MP-14** Vibrations: the “Controls” row is renamed **“Button taps”** (key
    `spotifyglass.haptics.controls` unchanged). Chroma 1.2.0's “In the background” Music Haptics
    switch was not added because there is no working background implementation.
- **Evidence corrections:** colour backgrounds ship in Chroma 1.2.0 (`CH-ODS-276..281`), so
  `CH-AC-01` is `MISSING` (priority `later_ui`), not 1.3-only; player Background Visualizer and
  “When a song has no clip: Shaders” appear in 1.2.0 (`CH-ODS-079..087`), so `CH-AC-14` is `MISSING`;
  the “Chroma on Discord” card appears in `CH-ODS-015`, so `CH-EI-08` is `MISSING` with evidence.
- **Phase 8 comparison totals (no `MATCH`):** `PARTIAL_MATCH` 34, `INSUFFICIENT_EVIDENCE` 27,
  `MISSING` 16, `VISUAL_DIFFERENCE` 5, `UNVERIFIED` 3. Priority buckets: `verify_existing` 20,
  `next_small` 21, `later_ui` 13, `blocked` 24, `keep_spotium_design` 3, `needs_evidence` 4.

## Why most IDs are not “done”

- **Blocked by authorization (14)** and **missing source (10)** cannot be fixed by UI code: they
  need the Chroma rights holder's permission/server contract/Plus entitlement, proprietary assets
  or unavailable dependencies.
- **Incompatible (3)** require Spotify 9.2.8, which is unsupported and fail-closed here.
- **Incomplete/unverified (47)** have real but partial Spotium implementations; bundling them as
  “parity” would overstate what existed or was tested. Device verification is missing for every
  one.
- **Missing/reconstructable (5)** and **unknown (5)** need new source work or evidence (for
  example podcast/audiobook placeholders CH-DA-06 and crash/problem reporting CH-EI-05 remain
  missing; no fake screens were added).
- **Phase 8 evidence limits:** screenshots show Chroma, not Spotium; 58 features have screenshot
  evidence, 35 have official-video evidence and 20 have no visual evidence; `CH-ODS-236` is a glass
  Now Playing display kept outside the feature map as `other_reference`. No Chroma track-download
  manager screen appears, so Pixie has no direct Chroma counterpart in this archive.

## Similar names are not parity

A similarly named setting is not evidence of Chroma parity. For example, Spotium's lock-screen
lyrics (current-line swap) is not Chroma's lock-screen styles; Spotium's per-output presets are not
Chroma's full per-song audio memory; Spotium's AI switches force Spotify's own flags and do not
reproduce Chroma's complete AI content UI; Spotium's redesigned lyrics are Spotium code, not
Chroma's shaders/look system. Always check the exact “Current Spotium implementation”,
“Remaining work” and test/device columns in the matrix.

## Chroma 1.2.0 vs 1.3.0

Chroma 1.2.0 is the Spotify 9.2.4 baseline; 1.3.0-beta.4 targets Spotify 9.2.8 and adds 11
features/changes 19. The full origin analysis is
`docs/detailed/research-and-evidence/chroma/chroma-1.2.0-vs-1.3.0-origin-analysis.md`. Only the 9.2.4-compatible subset
can be implemented on this target.

## Updating a status

Change status data only with real source/test/device evidence. The matrix reads
`outputs/phase8-chroma-disposition.json`; its Phase 7/8 baseline statuses must stay equal to the
Phase 7 baseline in `outputs/phase7-chroma-disposition.json` (the validators check this). Phase 13
statuses live in separate `phase13_status` fields and Phase 14 audit results in separate
`phase14_*` fields; neither overwrites that baseline. Then regenerate and validate:

```sh
python3 scripts/generate-feature-matrix.py
python3 scripts/validate-chroma-evidence.py
python3 scripts/validate-docs.py
```

Valid statuses include the verified, unverified, incomplete, partial, reconstructable, blocked,
unsupported and unknown values described in the matrix/Phase 7 schema. Do not mark a feature as
verified on a device without a recorded device test (device, iOS version, Spotify 9.2.4, build
hash, steps, result, log); no such record exists.

## Related documents

- [Feature matrix](../verification/feature-matrix.md)
- [Verification status](../verification/verification-status.md)
- [Spotify 9.2.4 compatibility](../spotify-compatibility/spotify-9.2.4-compatibility.md)
- [Chroma ODS intake status](../../../outputs/chroma-ods-intake-status.md)
- [Unified Chroma evidence index](../../../outputs/chroma-evidence-index.md)
- [Phase 13 completion report](../../../outputs/phase13-completion-report.md)
- [Phase 14 completion report](../../../outputs/phase14-completion-report.md)
- [Phase 14 rendered visual comparison](../../../outputs/phase14-visual-comparison.md)
- [Phase 8 visual comparison](../../../outputs/phase8-chroma-visual-comparison.md)
- [Phase 8 functional comparison](../../../outputs/phase8-chroma-functional-comparison.md)
- [docs/README.md](../README.md)


## Full Chroma reconstruction pass (23 December 2026)

The earlier rendered settings look was rejected as unlike Chroma. The follow-up pass reconstructed
the shared look layer: rose-red default accent `#FF375F`, blue actions/chevrons/ticks/Restart
`#0A84FF`, neutral near-black mock Spotify preview cards, centred dark lyric preview, six-colour
swatch row, grey selected pills, circular glass back button and a restart bar floating above a mock
live mini-player/tab bar. New simulator evidence is in `outputs/phase14-simulator-evidence/`
(21 distinct pages + restart state + manifest) and the mapping is
`outputs/phase14-chroma-visual-comparison.md`.

All 85 IDs were audited in `outputs/phase14-full-feature-audit.json` with the dependency-ordered
continuation plan in `outputs/phase14-feature-implementation-plan.md`; the feature matrix now also
summarizes the 85-ID Phase 14 dispositions without changing baseline statuses. Counts are recorded
as dispositions, not a completion percentage: 19 targets reconstructed-settings-UI simulator-
verified, 3 clean-room shader partials (CH-AC-13, CH-AC-14, CH-AC-16) simulator verified,
CH-EI-06 partial with testing-channel boundary, CH-MP-13 simulator-harness verified, CH-MI-05
settings search present, 23 partial + 4 implemented source/host only, 5 reconstructable not built,
3 unknown evidence, 3 target-incompatible, 14 authorization-blocked and 8 source/asset-blocked.
Spotify runtime and physical-device verification remain 0; full Spotium launch is still blocked by
the foundation gate; renders are simulator harness only and not pixel-perfect. The temporary
`codeboy2012/spotium` testing repository remains isolated from production update checks (see
`outputs/phase14-testing-repository-audit.md`).

### Clean-room shader workstream (23 December 2026)

Spotium added its own runtime-compiled Metal shader background for the redesigned player: five
clean-room templates (`prism`, `caustics`, `pulse`, `aurora`, `liquid`), audio analysis from the
existing RemoteIO render-notify hook, lyric progress from the existing karaoke pipeline, artwork
texture sampling, a Shaders settings page with live preview, per-shader sliders, favourites,
shuffle-on-track-change and local JSON manifest import/export, plus safe hide/show fallback to the
existing artwork field. A 30 fps run-loop timer is used instead of a low-rate `CADisplayLink` so
the player's 120 Hz transitions are not capped.

This is **not** Chroma WGSL or `manifest.json` compatibility: Chroma's server compiler, Hub,
Workshop, lyric-shader store, Visualizer backgrounds and HDR remain unavailable or unimplemented,
and CH-AC-15 (tab-bar shaders/HDR) remains blocked on missing source. Verification is limited to
host/static checks and the iOS 26.3 simulator harness (60 checks, 12 captures including a mock
player overlay), with the shader deliverables in `outputs/phase14-shader-audit.md`,
`outputs/phase14-shader-architecture.md`, `outputs/phase14-shader-compatibility.json`,
`outputs/phase14-shader-test-results.md` and `outputs/phase14-shader-visual-comparison.md`.
Spotify runtime and physical-device shader behaviour remain unverified; the simulator comparison
shows thematic similarity only, not pixel or shape parity.

## Phase 17–18 evidence recovery update (24 December 2026)

- **Phase 17** moved 20 IDs to `implemented_unverified_in_spotium` (19 of them required Chroma 1.2
  IDs), giving 29/77 required IDs complete; `phase8_status` and all Phase 8 fields stayed frozen.
- **Phase 18** reviewed the 20 remaining incomplete IDs against the local Chroma ODS evidence
  library and resolved two of them at source level: `CH-MI-10` (Library settings page with preview,
  `SHOW IN LIBRARY` section and Filter chips on by default; Spotium's default choice, with
  CH-ODS-220/221 showing the settings preview and switch on, not a live header or proof of Chroma's
  default) and `CH-MP-12` (Local Files module with the Labs row `Local files from the Files app`
  bound to `ios-feature-localfiles.documents_enabled`, plus extracted, simulator-tested one-time
  seeding and flag-table checks; evidence CH-ODS-268 shows the row off). The final source-foundation
  result is **31/77** required Chroma 1.2 IDs complete and **46 unmet**, still BLOCKED (exit 3)
  with no candidate IPA.
- **Remaining required IDs:** 18 incomplete (`CH-AC-04`, `CH-AC-07`, `CH-AC-13`, `CH-AC-17`,
  `CH-EI-03`, `CH-EI-04`, `CH-LS-02`, `CH-LS-07`, `CH-MI-06`, `CH-MI-08`, `CH-MI-09`, `CH-MI-11`,
  `CH-MI-12`, `CH-MI-13`, `CH-MI-15`, `CH-MP-03`, `CH-MP-06`, `CH-MP-13`), 10 blocked by missing
  source, 10 blocked by authorization, 4 missing/reconstructable, 3 unknown and 1 Vitrine-only.
  The reconstructable `CH-DA-06`/`CH-MI-16` and unknown `CH-MI-17`/`CH-MI-18`/`CH-MP-07`
  investigations found no sufficient new evidence and kept their statuses.
- Details, evidence provenance, tests and blockers are in
  `outputs/phase18-implementation-report.md`, `outputs/phase18-feature-status.json`,
  `outputs/phase18-test-results.md`, `outputs/phase18-evidence-index.json`,
  `outputs/phase18-remaining-blockers.md` and `outputs/phase18-independent-audit.md`.
  No feature has Spotify 9.2.4 runtime or physical-device verification.
