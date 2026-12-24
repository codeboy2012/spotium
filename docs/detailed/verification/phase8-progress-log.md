# Phase 8 progress log — audit, documentation, Chroma evidence and implementations

Dates: 21–22 December 2026. Branch `main`, HEAD `031be5df5f3bf26ee40dfbaf43b6d5c4eaed1716`, no
commits/pushes/tags/releases. Primary target Spotify 9.2.4; Pixie 1.5 required/default-on; 9.2.8
unsupported/fail-closed. Nothing was exercised on a device. §1–§4 cover Part A (21 December 2026,
repository audit and documentation; `~/Desktop/Chroma ODS/` was absent then); §5 covers Part B
(22 December 2026, Chroma visual evidence intake, comparison and implementations).

## 1. Baseline and audit

- Recorded branch/HEAD/remotes, working-tree state, reference artifact hashes (test IPA
  `9a613853…`, 9.1.90 `409601a5…`, 9.2.8 `7d624cbd…`, root `LICENSE` `29885bbe…`), ODS absence and
  the workspace inventory (generated artifacts, vendored dependencies, source modules, scripts,
  harnesses, assets, configuration, documentation).
- Read existing README files, `agents/references/tweaks.md`, Phase 5/6/7 completion reports, component
  inventories, feature matrices, progress logs, research notes and `outputs/test-results.md`.
- Audited source execution paths: Logos constructors/look gates, settings/keys/flag forcers, player
  state/control, audio-effects hook and per-output routing, speed/pitch rebinding, haptics,
  gestures, sleep timer, local files, lyrics sources/merge/lock-screen/offline, lock-screen
  artwork, AI content, listening stats, keyboard shortcuts, environment warnings, fonts, Web Player
  and Quick Tunnel, Live Activity, network hooks/Pixie rewrites, Pixie host bridge and offline
  lyrics, pipeline/foundation/Pixie verification, extensions, icons, plist overrides, install script
  and workflows.
- Existing documentation gaps identified: README described older features/releases (shaders,
  animated covers, logo editor/CD, ten languages, working GitHub Actions install path) and lacked
  status/verification framing; `COMMERCIAL-USE.md` falsely claimed GPL-3.0 and named non-existent
  paths; missing architecture/development/user/research documentation set; stale `SGUIMode.h`
  comment; `agents/references/tweaks.md` missing Phase 5–7 module layout and gate caveat.

## 2. Documentation and tooling work

- Rewrote `README.md` and `COMMERCIAL-USE.md`; updated `CHANGELOG.md` (unreleased working-tree
  section only; history preserved), `agents/references/tweaks.md`, and corrected the stale comment in
  `tweak/Sources/Core/SGUIMode.h` (no runtime code change).
- Created `CONTRIBUTING.md`, `SECURITY.md`, `CODE_OF_CONDUCT.md` (Contributor Covenant 2.1 adapted
  summary with attribution), `docs/README.md`, 11 architecture pages, 7 development pages, 7 user
  pages and 5 research pages (feature matrix is generated separately).
- Created `scripts/generate-feature-matrix.py`: reads `outputs/phase7-chroma-disposition.json`,
  maps explicit source hints for implemented IDs, keeps all 85 IDs and Phase 7 statuses, marks
  device status unverified, supports `--check`, never changes a status. Generated
  `docs/detailed/verification/feature-matrix.md`.
- Created `scripts/validate-docs.py`: required files, balanced fences, relative links and anchors,
  inline repo paths, make/script commands, README topics, banned claims/stale branding, CH-ID
  authority, matrix completeness/freshness and verification status wording. Scopes CHANGELOG to
  structural checks (historical paths/claims preserved) and treats make references as commands
  only in backticks or line-start form.
- Created `harness/phase8/test.sh`: repeatable docs check (validator, matrix `--check`, branding
  self-test, Python compile).
- Extended `scripts/branding-audit.py` with narrow allow-rules for the new docs directories,
  documentation index, CONTRIBUTING/SECURITY, research docs, `harness/phase8`, the new scripts and
  the `docs/detailed/research-and-evidence/chroma-parity.md` filename; no rules for product source changed.
- Prepared Chroma ODS continuation: existing `scripts/chroma-ods-intake.py` and
  `docs/detailed/research-and-evidence/chroma/chroma-ods-intake-workflow.md` remain the intake path; directory absent,
  nothing indexed or fabricated, `outputs/chroma-ods-intake-status.md` still accurate.
- No feature status was changed (no new source/device evidence). No placeholder implementation was
  added.

## 3. Checks and issues fixed

- `sh harness/phase7/test.sh`: 11/11 tests OK (2.474 s).
- `sh harness/pixie/test.sh`: 18/18 tests OK (47.328 s).
- `sh harness/vitrine/test.sh`: 5/5 tests OK (1.393 s).
- `sh scripts/check-layers.sh`: exit 0. Branding self-test: 11 cases; workspace audit: PASS, 0
  unexpected.
- `sh harness/regression/test.sh`: first run exit 1 — new README mentioned “Discord linking” in an
  unimplemented list, tripping the static no-Discord word check. Fixed README wording to
  “community chat linking” without weakening the test; re-run passed.
- `sh harness/branding/test.sh`: 0 failures. `sh harness/safari/test.sh`: 12 checks, 0 failures.
- Tweak package build: `gmake clean package` exit 0 (11 s), emitting
  `tweak/packages/com.spotipw_3.6.2_iphoneos-arm.deb` (SHA-256 `aac401c6…`, dylib `d191f43d…`).
  Docs corrected to the actual `com.spotipw` package name.
- `python3 scripts/verify-foundation.py outputs/Spotium-v4-test.ipa`: expected exit 4 (blocked; no
  clean 9.2.4 base). Full pipeline/Pixie build/signing/install not run.
- `bash -n scripts/pipeline.sh`, `python3 -m py_compile` on the new/changed scripts: exit 0.
- Feature-matrix `--check`: up to date (85 IDs). ODS intake self-test passed; missing
  `~/Desktop/Chroma ODS` exited 2 and wrote nothing.
- First `validate-docs.py` run surfaced 49 findings (missing reports, stale/braceless paths,
  historical CHANGELOG false positives, make-prose false positives, generator wording, banned
  claim phrases). Corrected docs, generator wording and validator scoping; final result recorded in
  `outputs/test-results.md` §13.

## 4. Open / unverified

- Device runtime, UI, audio output, network captures, Pixie lifecycle, signing/installation and
  visual comparison remain unverified; device checklists are unexecuted.
- Canonical IPA pipeline remains blocked (foundation gate); distribution remains blocked (licence
  conflict). Pre-existing harness failures (`icons`, `morph`, `player`, `update`, audio-effects Mac
  CLI arch mismatch) were not changed. Exact results and final Git state are in
  `outputs/test-results.md` §13, `outputs/phase8-repository-audit.md` and
  `outputs/phase8-completion-report.md`.

## 5. Part B — Chroma visual evidence intake, comparison and implementations (22 December 2026)

### 5.1 Baseline

- Branch `main`, HEAD `031be5df5f3bf26ee40dfbaf43b6d5c4eaed1716`, remotes `pweevee`, `spotium`,
  `upstream`, 0 staged; no commit/push/tag/release/reset/rebase. Reference IPA SHA-256
  `9a613853…` and root `LICENSE` SHA-256 `29885bbe…` unchanged; `version.txt` `3.6.2`.
- `~/Desktop/Chroma ODS/` present and processed strictly read-only: 351 files, 717,067,218 B —
  307 PNG screenshots (`IMG_1063`..`IMG_1372`, 3 gaps, 1320×2868, 684,221,184 B, no duplicate PNGs),
  31 MP4 official website clips (243.875 s total, no audio, byte-identical to the earlier reference
  video inventory so reused by hash) and 13 WebP stills (11 unique, 2 duplicate groups).

### 5.2 Evidence work

- Created `scripts/chroma-evidence-intake.py` (read-only scan, `CH-ODS-001`..`CH-ODS-307`,
  SHA-256, sizes, dimensions, metadata, duplicate groups, 23 category contact sheets, video frames
  and strips, CSV/JSON/MD; `--self-test` passes; missing dir exits 2 and writes nothing) and
  `scripts/validate-chroma-evidence.py` (re-hashes archive, validates IDs, classes, mappings, media).
- Produced `outputs/chroma-evidence-index.json` / `.md` (403 evidence records: 307
  `DEVICE_SCREENSHOT`, 31 `OFFICIAL_WEBSITE_VIDEO`, 29 `SOURCE_CODE`, 16 `BINARY_ANALYSIS`, 20
  `INFERENCE` = 7 notes + 13 unconfirmed-origin stills), `outputs/chroma-screenshot-inventory.csv`
  (307 rows), `outputs/chroma-video-inventory.csv` (31 rows), `outputs/chroma-contact-sheets/`
  (23 JPGs), `outputs/chroma-video-frames/` (750 adaptively sampled frames across all 31 clips,
  11–55 per clip, 70 state-change transitions, 0 missed target timestamps, 31 strips,
  `manifest.json` v2; 4 clips ended with a decoder tail error after all target frames were written),
  reviewed mapping
  `outputs/chroma-ods-mapping.json` (all 307 entries + 31 videos + 13 stills + 29 source records +
  7 inference records + 85 comparisons).
- All 307 screenshots were OCR'd and reviewed (originals plus category contact sheets); mapping
  entries carry screen, feature IDs, confidence and observations. `CH-ODS-236` is a glass Now
  Playing display outside the feature map (`other_reference`, category `unclassified`);
  `CH-ODS-006`, `CH-ODS-267`, `CH-ODS-269` have no confident feature ID.
- Reference is **Chroma 1.2.0 on Spotify 9.2.4** (`CH-ODS-009`, `CH-ODS-014`); 1.3.0 rows warn
  “Made for Spotify 9.2.8 • yours is 9.2.4” (`CH-ODS-011`, `CH-ODS-012`, `CH-ODS-022`).
- Wrote `outputs/phase8-chroma-disposition.json` (Phase 7 statuses copied unchanged; adds Phase 8
  evidence, comparison class, priority, next action, change notes) and regenerated the 85-ID
  `docs/detailed/verification/feature-matrix.md` via the updated `scripts/generate-feature-matrix.py`
  (14 columns incl. comparison, screenshot/video evidence, Phase 8 changes; priority summary).
- Wrote `outputs/phase8-chroma-visual-comparison.md` and
  `outputs/phase8-chroma-functional-comparison.md`.

### 5.3 Key discoveries

- Colour backgrounds ship in Chroma 1.2.0 (`CH-ODS-276..281`) so `CH-AC-01` moved to `MISSING` /
  `later_ui`; player Background Visualizer and shader options follow a missing clip
  (`CH-ODS-079..087`) so `CH-AC-14` is `MISSING`; the “Chroma on Discord” card appears in
  `CH-ODS-015` so `CH-EI-08` is `MISSING` with evidence; haptics include an “In the background”
  Music Haptics switch (`CH-ODS-306..307`) that Spotium does not fake.
- Stats: period summaries, “When you listen” plot, Today/Mostly/streaks, top lists, History with
  recaps (Plus-locked), Import Spotify data / Export history (`CH-ODS-023..038`, clip `CH-VID-029`).
- Comparison totals (85): `PARTIAL_MATCH` 34, `INSUFFICIENT_EVIDENCE` 27, `MISSING` 16,
  `VISUAL_DIFFERENCE` 5, `UNVERIFIED` 3, `MATCH` 0; 58 features with screenshot evidence, 35 with
  video evidence, 20 with none. Priority buckets: `verify_existing` 20, `next_small` 21,
  `later_ui` 13, `blocked` 24, `keep_spotium_design` 3, `needs_evidence` 4.
- Pixie: no Chroma track-download manager/queue/export/Offline Backup UI in the archive; only
  ambient-sound downloads (sign-in/Plus gated) and the lock-screen “Download in Low Data Mode”
  row. No Pixie integration change was justified; Pixie stays required/default-on.

### 5.4 Implementations (source-level; not device-tested)

- **CH-DA-04 Listening stats** (`implemented_unverified_in_spotium` unchanged):
  `tweak/Sources/Shared/ListeningStats/SGPlayLog.h` and `SGPlayLog.m` gained `SGStats.topArtist`,
  `SGStatsBetween` (`until 0` = open), local-calendar `SGDayStart`/`SGWeekStart`/`SGMonthStart`/
  `SGYearStart`, `SGPlayStreaks`, `SGHourCounts`, `SGBusiestHour`; `ListeningStatsPage.m` gained the
  “When you listen” 24-bar chart banner, Today/Mostly/Current streak/Best streak rows and
  This week / This month / This year / All time period pages with date ranges, Mostly and top
  lists. Record plays, import, export (`Streaming_History_Audio_Spotium.json`), erase and Vitrine
  GPL attribution preserved.
- **CH-MP-14 Vibrations** (`implemented_unverified_in_spotium` unchanged):
  `tweak/Sources/Shared/Haptics/HapticsSettings.m` row “Controls” → “Button taps”
  (`SGSwitchRow(@"Button taps", nil, SGKeyControlHaptics)`); key unchanged; no background switch
  added.
- **Tests:** new `harness/phase8/listening_stats_main.m` (25 checks against production
  `SGPlayLog.m`, all pass); `harness/phase8/test.sh` extended with docs validation, matrix check,
  branding audit, Python compile, intake self-test, evidence validation, the host test and static
  source checks for both changes.

### 5.5 Docs updated

`outputs/phase8-completion-report.md` (Part B), `outputs/test-results.md` §14,
`outputs/chroma-ods-intake-status.md`, `outputs/chroma-screenshot-index.md`,
`docs/detailed/research-and-evidence/chroma/chroma-ods-intake-workflow.md`, `docs/detailed/research-and-evidence/chroma-parity.md`,
`docs/detailed/verification/verification-status.md`, `docs/detailed/verification/phase8-progress-log.md`,
`docs/troubleshooting.md`, `docs/guides/settings-reference.md`,
`docs/detailed/architecture/player-and-playback.md`, `docs/detailed/architecture/settings-and-preferences.md`,
`docs/detailed/development/repository-structure.md`, `docs/detailed/development/adding-a-feature.md`,
`docs/detailed/development/testing.md`, `docs/detailed/architecture/packaging-and-installation.md`, `README.md`,
`docs/README.md`, `CHANGELOG.md`, `docs/detailed/historical-development-reports/SPOTIUM-IMPLEMENTATION-RECORD.md`. Narrow branding allow rules
added for the new tooling scripts, the Phase 8 disposition and the two comparison report
filenames; product-source rules unchanged.

### 5.6 Checks (final verification-pass details in `outputs/test-results.md` §15; §14 is the first run)

- Final pass: `sh harness/phase7/test.sh` 11 tests OK; `sh harness/pixie/test.sh` 18 tests OK
  (47.284 s); `sh harness/vitrine/test.sh` 5 tests OK (1.389 s); `sh harness/phase8/test.sh` pass
  (incl. 25 host checks, evidence validator OK 307/31/403/85 with 750 frames, docs validator OK
  40/40/85, matrix up to date, branding pass); layer check, regression (0 failures), branding
  harness (0 failures), Safari (12 checks, 0 failures), `validate-docs.py`,
  `validate-chroma-evidence.py` all exit 0.
- Tweak build `gmake clean package`: exit 0;
  `tweak/packages/com.spotipw_3.6.2_iphoneos-arm.deb` 2,670,912 B SHA-256 `690e2f07…`; packaged
  dylib SHA-256 `5ffc547f…`. Foundation gate unchanged: exit 4 on the test IPA; full pipeline,
  Pixie engine build, extensions and signing/install not run.
- History: the first full run (2.438 s phase 7, 49.579 s pixie, 1.392 s vitrine, .deb 2,671,080 B
  `b2cb074c…`, dylib `aaab24b1…`) was recorded in §14. The verification pass replaced those
  numbers; both runs passed, and the corrections are listed in §5.7.

### 5.7 Verification-pass corrections

- **Video frames** were regenerated with the new read-only extractor `scripts/chroma-video-frames.swift`
  (sequential `AVAssetReader`, adaptive sampling: coarse grid plus 0.2 s steps around detected
  state changes and clip ends, per-clip retries). The earlier uniform sampling (203 frames, 79
  failed timestamps) was replaced by 750 frames (11–55 per clip; 70 transitions; 0 missed target
  timestamps; 4 clips — `autoeq`, `cd`, `effects`, `glass` — ended with a decoder tail error after
  all target frames were written). The video inventory now records `format: MP4`, real dimensions,
  base interval and sampling mode; the manifest schema is `spotium.chroma-video-frames/v2`.
- **Evidence consistency:** mapping feature lists and Phase 8 narrative citations were reconciled;
  58 features now have screenshot evidence, 35 video evidence, 20 no visual evidence (previously
  55 / 35 / 18 because some citations were missing from mapping lists and some ranges overreached).
  The intake Markdown now includes the official-clips table and per-feature evidence index; the
  validator checks video dimensions/frame files, disposition-vs-index consistency and every evidence
  citation in Phase 8 narrative fields.
- **Reports** are generated by `scripts/phase8-chroma-reports.py` with counts derived from the
  disposition and frame manifest; corrected lyrics source names (Spicy Lyrics, Bini Lyrics,
  Musixmatch, Unison, NetEase, KuGou, QQ Music, LrcLib), haptics wording (“Button taps” plus
  “In the background”; Spotium's old label was “Controls”), the Sleep Timer menu (Off / 15 / 30 /
  60 minutes) and the removal of unsupported “8 deep grouped pages”, podcast sleep-timer placement
  and Labs “One minute option” claims from `CH-MP-13`.
- **Ownership:** `scripts/validate-docs.py` and the matrix generator now read
  `outputs/phase8-chroma-disposition.json` as authoritative and require its statuses to match the
  Phase 7 baseline; docs that named `outputs/phase7-chroma-disposition.json` as the source of truth
  were updated.
- **Stats page cleanup:** removed the duplicate `busiestOf` helper and NSArray copy of hour counts;
  `SGListeningChartView` now stores `int64_t _counts[24]` and calls the shared `SGBusiestHour`.
  The file-static period cache became a pure `periodMs` helper with page-owned cache variables.
  `harness/phase8/test.sh` asserts both changes.

### 5.8 Open

- Device runtime/UI/visual verification of every feature is still missing, including the new stats
  page/chart and “Button taps” label. Canonical IPA pipeline blocked (no clean 9.2.4 IPA);
  distribution blocked (licence conflict). Remaining feature gaps and next priorities are in
  `outputs/phase8-chroma-functional-comparison.md` and `outputs/phase8-chroma-disposition.json`.
