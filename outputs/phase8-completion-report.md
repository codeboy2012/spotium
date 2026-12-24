# Spotium v4 — Phase 8 Completion Report

Dates: 21 December 2026 (Part A) and 22 December 2026 (Part B). Primary target: **Spotify 9.2.4**.
Pixie 1.5 required/default-on; 9.2.8 unsupported/fail-closed. Evidence: source inspection,
static/host checks, tweak package build, and the delivered Chroma screenshot/video archive for
Part B. **No device, signing, install, runtime, UI or visual verification of Spotium; no
commit/push/tag/release/publish.** Part A records the repository audit and documentation work
when the Chroma ODS folder was still absent; Part B supersedes those statements with the delivered
archive (307 screenshots, 31 official clips), the comparison reports and two source improvements.

## Part A — Repository audit and documentation overhaul (21 December 2026)

## 1. Result

- Deep repository audit completed and written as `outputs/phase8-repository-audit.md` (baseline,
  inspected areas, findings, defects fixed, debt, results, unverified list, limitations, docs gaps,
  Git state, next tasks).
- Complete maintained documentation set created/updated:
  - Root: `README.md` (full rewrite), `CONTRIBUTING.md`, `SECURITY.md`, `CODE_OF_CONDUCT.md`
    (Contributor Covenant 2.1 adapted summary with attribution), `CHANGELOG.md` (unreleased
    working-tree section only; history preserved), `COMMERCIAL-USE.md` (accurate licence status).
  - Index and architecture: `docs/README.md` + 11 pages (`docs/architecture/…`: overview,
    initialization, hooking/runtime resolution, settings/preferences, player/playback, audio
    effects, lyrics, Pixie, networking, Spotify compatibility, packaging/installation).
  - Development: 7 pages (`docs/development/…`: setup, building, testing, debugging,
    adding-a-feature, repository-structure, release-process).
  - User: 7 pages (`docs/user/…`: getting-started, settings-reference, player-looks, audio-effects,
    lyrics, pixie-download-manager, known-issues).
  - Research/compatibility: `docs/research/{feature-matrix,chroma-parity,spotify-9.2.4-compatibility,vitrine-integration,third-party-components,verification-status}.md`;
    feature matrix generated from the authoritative disposition (Phase 7 baseline then; Phase 8
    carries the same 85 statuses plus evidence in `outputs/phase8-chroma-disposition.json`).
  - Records: `docs/research/phase8-progress-log.md`, this report, `outputs/phase8-repository-audit.md`,
    appended `outputs/test-results.md` §13 and `SPOTIUM-IMPLEMENTATION-RECORD.md`.
- Repeatable tooling: `scripts/validate-docs.py` (required files, fences, links/anchors, inline
  paths, make/script commands, README topics, banned claims/stale branding, CH-ID authority,
  matrix freshness, verification wording), `scripts/generate-feature-matrix.py` (with `--check`),
  `harness/phase8/test.sh`; `scripts/branding-audit.py` extended with narrow docs/tooling rules.
- Preserved: existing Git history/branches/remotes, reference IPAs, root `LICENSE`, third-party
  notices, Phase 5–7 research/reports, existing useful docs, and all existing functionality.
- Chroma ODS: directory was still absent during Part A; no evidence was created then. Existing
  intake tool/workflow/status index remained the continuation path; originals read-only and visual
  vs behavioural evidence kept separate. **(Part A state; superseded by Part B.)**
- No feature disposition changed (no new implementation/device evidence); no
  `implemented_verified`; no placeholder features added.

## 2. Consistency fixes

- Rewrote README from current source (removed old claims about shaders, animated covers/logo
  editor/CD, ten languages, working GitHub Actions install path; no fake badges/screenshots or
  stable-release framing).
- Rewrote `COMMERCIAL-USE.md` licensing status; corrected stale paths (`vendor/vitrine-pixie/`,
  `Shared/Pixie/`; no vendor/eevee or extension/Downloads).
- Corrected stale `tweak/Sources/Core/SGUIMode.h` comment (behaviour unchanged; tweak rebuilt).
- Updated `docs/tweaks.md` for Phase 5–7 layout/gates/exceptions.
- Corrected docs to real paths: `vendor/vitrine-pixie/NativeDownloads/tools/…`, actual package
  `com.spotipw` (`com.spotipw_3.6.2_iphoneos-arm.deb`), existing cache/build paths and harness
  paths.
- Fixed docs-validator false positives without weakening checks: CHANGELOG historical entries are
  structurally checked only; make-target checks only match command-like spans.
- Fixed regression harness failure caused by README wording (“Discord linking” in an
  unimplemented list) by rewording README to “community chat linking”; the test was not weakened.
- No runtime source logic changed; the only source edit is the SGUIMode comment.

## 3. Checks (details in `outputs/test-results.md` §13)

| Check | Result |
|---|---|
| `sh harness/phase7/test.sh` | 11 tests OK (2.474 s), exit 0 |
| `sh harness/pixie/test.sh` | 18 tests OK (47.328 s), exit 0 |
| `sh harness/vitrine/test.sh` | 5 tests OK (1.393 s), exit 0 |
| `sh scripts/check-layers.sh` | exit 0 |
| Branding self-test / workspace audit | 11 cases passed; PASS, 0 unexpected occurrences |
| `sh harness/regression/test.sh` | initial exit 1 due README word; fixed; final exit 0, 0 failures |
| `sh harness/branding/test.sh` | 0 failures |
| `sh harness/safari/test.sh` | 12 checks, 0 failures |
| Tweak package build | exit 0 (11 s); `tweak/packages/com.spotipw_3.6.2_iphoneos-arm.deb` (2,667,746 B, SHA-256 `aac401c669f8f8521eaf3027308d4ed2af5ae1e4cfdd52d841d686491c2a4683`); dylib SHA-256 `d191f43d2e7bdd7a286fdaf461930953ecf2dc7f7c08d585de24209e08360a31` |
| `python3 scripts/validate-docs.py` | exit 0 — 40 maintained files, 40 required files, 85 feature IDs |
| `python3 scripts/generate-feature-matrix.py --check` | up to date (85 IDs) |
| `sh harness/phase8/test.sh` | exit 0 |
| `bash -n scripts/pipeline.sh`; `py_compile` scripts | exit 0 |
| `python3 scripts/verify-foundation.py outputs/Spotium-v4-test.ipa` | exit 4 (expected; build blocked) |
| ODS intake self-test / missing dir | self-test passed; missing dir exit 2, nothing written |
| Canonical pipeline + Pixie engine build + signing/install + device tests | not run (blocked/absent) |

Known pre-existing harness failures not changed or hidden: `harness/icons` (stale fixture),
`harness/morph` (hard-coded path), `harness/player`/`harness/update` (link errors),
`harness/audio-effects` Mac CLI cannot run on x86_64 host.

## 4. Verification and limitations

- **No feature is verified on a device.** Device checklists `outputs/spotium-v4-test-plan.md` and
  `docs/research/pixie/spotify-924-device-validation.md` remain unexecuted.
- **Canonical IPA blocked:** `verify-foundation.py` rejects available test IPA (exit 4); no clean
  9.2.4 IPA in workspace. Pixie build/verification and extension packaging therefore not run.
- **Distribution blocked:** PolyForm Strict 1.0.0 root vs GPL-3.0 Pixie/Vitrine unresolved.
- **Spotify 9.2.8 unsupported/fail-closed**; 9.1.90 likely only; no 9.2.8 code path added.
- **Chroma parity not claimed:** 37 incomplete, 10 unverified, 14 blocked_authorization, 10
  blocked_missing_source, 5 missing_reconstructable, 5 unknown, 3 incompatible, 1 Vitrine-reusable
  (85 total); none device-verified.
- **Missing evidence (Part A state):** no current Spotium screenshots, no Chroma ODS material and
  no device logs/captures then; legacy WebP files labelled historical/unverified. **(Part B adds the
  Chroma ODS evidence library; there are still no current Spotium device screenshots or logs.)**

## 5. Git state and confirmation

Baseline: branch `main`, HEAD `031be5df5f3bf26ee40dfbaf43b6d5c4eaed1716`, remotes `pweevee`,
`spotium`, `upstream`; 154 deleted, 77 modified, 91 untracked (collapsed), 0 staged. Final: same
branch/HEAD/remotes, 0 staged, 154 deleted, 78 modified, 101 untracked path entries (directories
collapsed, includes the new docs, scripts, harness and reports); reference IPA hashes (`9a613853…`) and root `LICENSE` hash
(`29885bbe…`) unchanged; `version.txt` unchanged (`3.6.2`). **No commit, push, tag, release,
publish, reset, rebase, squash or force-push was performed.** No signing/install; no files created
outside the project folder (temporary `/tmp` files removed).

## 6. Most valuable next engineering tasks

1. Resolve licensing and obtain a clean Spotify 9.2.4 IPA; run the full pipeline and record
   hashes/`verify-pixie.py` output.
2. Run both device checklists on a signed 9.2.4 build (settings injection, audio rebinding,
   lyrics/color-lyrics swap first) and record evidence; update statuses only from real results.
3. Fix pre-existing harness failures and make `harness/regression` less brittle.
4. Device-verify all ten Pixie lifecycle stages and fix real failures.
5. Advance the highest-value incomplete/unverified CH-IDs with legitimate sources; keep blocked
   IDs blocked and avoid parity claims.
6. Capture and validate 9.2.4 network response shapes with safe pass-through fixtures.
7. When Chroma ODS arrives, run read-only intake, map screenshots to CH-IDs and record visual gaps
   separately from behaviour.
8. If distribution is authorized, prepare the complete GPL/third-party notice and source bundle.

## Part B — Chroma visual evidence intake, comparison and implementations (22 December 2026)

Part B supersedes Part A's statements that the Chroma ODS archive was absent. No commit, push, tag,
release, publish, reset or history rewrite was done; nothing was verified on a device.

### B.1 Archive verification (read-only)

- Source: `~/Desktop/Chroma ODS/` — **351 files, 717,067,218 B**, 0 other/hidden files. Originals
  were never modified, renamed, compressed, deleted or reorganised; the validator re-hashed all 351
  files after processing.
- **Screenshots: 307 PNG, 684,221,184 B** (1320×2868, Display P3, mostly 16-bit; filenames
  `IMG_1063.PNG`..`IMG_1372.PNG`, with 1077/1092/1370 missing from the sequence; XMP
  `photoshop:DateCreated` from 2026-12-21T22:51 onward; no duplicate PNGs). Stable IDs
  `CH-ODS-001`..`CH-ODS-307`; 306 `chroma_on_device`, 1 `other_reference` (`CH-ODS-236`); confidence
  302 High, 4 Medium, 1 Low.
- **Official website videos: 31 MP4, total duration 243.875 s** (no audio, ~30 fps). The 31 MP4
  and 13 WebP files are byte-identical (SHA-256) to the corresponding items in the earlier Phase
  3/5 reference inventory `CH-VR-001`..`CH-VR-044`, so they were reused as `CH-VID-001`..`CH-VID-031`
  and `CH-IMG-001`..`CH-IMG-013` instead of downloading duplicates. The 13 WebP stills are 11
  unique files (2 duplicate groups) with unconfirmed origin and are classed `INFERENCE`.
- Reference version observed: **Chroma 1.2.0 on Spotify 9.2.4** (`CH-ODS-009`, `CH-ODS-014`);
  1.3.0 rows warn “Made for Spotify 9.2.8 • yours is 9.2.4” (`CH-ODS-011`, `CH-ODS-012`,
  `CH-ODS-022`).

### B.2 Evidence processing results

- All 307 screenshots were inventoried, OCR-checked, mapped and reviewed (originals at full
  resolution; 16 category contact sheets, 23 JPG files in `outputs/chroma-contact-sheets/`, used for
  cross-checking); every entry records evidence ID, filename, path, SHA-256, size, resolution,
  format, metadata/timestamp, screen, feature IDs, confidence and observations.
- Video analysis: the read-only extractor `scripts/chroma-video-frames.swift` (sequential
  `AVAssetReader`, adaptive sampling: coarse grid plus 0.2 s steps around detected state changes
  and clip ends, per-clip retries) produced **750 JPG frames** across all 31 clips (11–55 per clip;
  70 state-change transitions; 0 missed target timestamps), 31 clip strips in
  `outputs/chroma-video-frames/_sheets/` and `manifest.json` (schema
  `spotium.chroma-video-frames/v2`). Four clips (`autoeq`, `cd`, `effects`, `glass`) ended with a
  decoder tail error after all target frames were written. Official clips are
  `OFFICIAL_WEBSITE_VIDEO` promotional demonstrations, **not device recordings**.
- Unified evidence index `outputs/chroma-evidence-index.json` / `.md`: **403 evidence records** —
  307 `DEVICE_SCREENSHOT`, 31 `OFFICIAL_WEBSITE_VIDEO`, 29 `SOURCE_CODE` (`CH-SRC-001`..`CH-SRC-029`),
  16 `BINARY_ANALYSIS` (`CH-IPC-001`..`CH-IPC-016`, earlier Chroma IPA forensics) and 20 `INFERENCE`
  (`CH-INF-001`..`CH-INF-007` plus the 13 reference stills `CH-IMG-001`..`CH-IMG-013`).
- CSV inventories: `outputs/chroma-screenshot-inventory.csv` (307 rows) and
  `outputs/chroma-video-inventory.csv` (31 rows). Reviewed mapping `outputs/chroma-ods-mapping.json`:
  307 screenshot entries, 31 videos, 13 stills, 29 source records, 7 inference records, 85 feature
  comparisons. `CH-ODS-236` is a glass Now Playing display (ambient/Focus active), not a Chroma
  settings screen, and stays outside the feature map as `other_reference` / `unclassified`;
  `CH-ODS-006`, `CH-ODS-267` and `CH-ODS-269` have no confident feature ID.
- Coverage: **58 of 85 features** have screenshot evidence, **35** have official-video evidence,
  **20** have no visual evidence (28 have both screenshot and video evidence). Comparison classes: `PARTIAL_MATCH` 34, `INSUFFICIENT_EVIDENCE`
  27, `MISSING` 16, `VISUAL_DIFFERENCE` 5, `UNVERIFIED` 3, `MATCH` 0, `FUNCTIONAL_DIFFERENCE` 0.
  Priority buckets (partition of 85): `verify_existing` 20, `next_small` 21, `later_ui` 13,
  `blocked` 24, `keep_spotium_design` 3, `needs_evidence` 4. Phase 7 statuses are unchanged; 0
  features are marked verified on a device.
- Tooling: new `scripts/chroma-evidence-intake.py` (self-test passes; missing dir exits 2 and writes
  nothing; video rows carry MP4 format and real dimensions; Markdown index adds the official-clips
  and per-feature evidence tables), `scripts/chroma-video-frames.swift` (adaptive read-only frame
  extractor), `scripts/validate-chroma-evidence.py` (`Chroma evidence validation: OK (307
  screenshots, 31 clips, 403 evidence records, 85 feature IDs)`; also checks video dimensions/frame
  files, disposition-vs-index equality, summary counts and narrative citations) and
  `scripts/phase8-chroma-reports.py` (regenerates both reports with counts derived from data);
  updated `scripts/generate-feature-matrix.py` (Phase 8 columns, priority summary, screenshot/video
  compact IDs, Phase 7 status-consistency check), `scripts/validate-docs.py` (Phase 8 disposition
  authoritative, statuses equal to Phase 7) and `scripts/branding-audit.py` (narrow rules for the
  new tooling, disposition and report filenames); extended `harness/phase8/test.sh`.
- Reports: `outputs/phase8-chroma-visual-comparison.md` and
  `outputs/phase8-chroma-functional-comparison.md`; updated 85-feature disposition and priorities:
  `outputs/phase8-chroma-disposition.json` and the regenerated 85-ID
  `docs/research/feature-matrix.md`.

### B.3 Most important visual discoveries

1. Reference is Chroma 1.2.0 on Spotify 9.2.4 (`CH-ODS-009`, `CH-ODS-014`); 1.3.0 needs 9.2.8.
2. Colour backgrounds ship in 1.2.0: song colours on Home/Library, Movement speed, Pulse to the
   beat, Top result colour in Search (`CH-ODS-276..281`); `CH-AC-01` is `MISSING` / `later_ui`.
3. Player settings expose Background Visualizer and “When a song has no clip: Shaders”
   (`CH-ODS-079..087`); `CH-AC-14` is `MISSING`.
4. Vibrations uses “Button taps” and an “In the background” Music Haptics switch
   (`CH-ODS-251..254`, `CH-ODS-306..307`); Spotium's old row label “Controls” was renamed to
   “Button taps” and it does not add a non-working background switch.
5. Stats are a full sub-app: period summary, circular “When you listen” plot (“Nights, most around
   10PM”), Today/Mostly/streaks, top lists, History with “Play as recap”, “Import Spotify data”,
   “Export history”, Plus-locked recaps (`CH-ODS-023..038`, clip `CH-VID-029`).
6. Lyrics lists eight sources — Spicy Lyrics (key field), Bini Lyrics, Musixmatch, Unison, NetEase,
   KuGou, QQ Music and LrcLib (`CH-ODS-290..292`). Settings are grouped and preview-rich, with a
   font list (`CH-ODS-056`), a Sleep Timer menu (Off / 15 / 30 / 60 minutes; `CH-ODS-242`), a CD
   page (`CH-ODS-114..119`), logo-source pages (`CH-ODS-127`, `CH-ODS-149`) and “All icons 41”
   (`CH-ODS-045`).
7. A “Chroma on Discord” card appears in `CH-ODS-015`; `CH-EI-08` is `MISSING` with evidence.

### B.4 Most important functional discoveries

- Chroma’s stats do real period aggregation, top lists, streaks and history/recap management; its
  recaps need Plus. Spotium had local recording/import/export; Phase 8 adds the local period
  summaries, “Mostly”, streaks and an hour chart. Recaps, the time-range editor and the segmented
  period control remain missing.
- The 8-source lyrics picker, colour backgrounds, player shader options and Discord card are present
  in 1.2.0, so they are real gaps rather than 1.3-only or unknown items.
- Chroma's Vibrations page uses “Button taps” (no separate “Controls” row) and adds an “In the
  background” Music Haptics switch. Spotium's row was previously labelled “Controls” and is now
  “Button taps” (key unchanged); no background switch was added.
- Chroma’s visible download-related surfaces are ambient-sound content downloads (“Sounds not
  downloaded yet: Sign in required / Download sounds”, sign-in/Plus gated) and the lock-screen
  “Download in Low Data Mode” row. No track-download manager, queue, export/share sheet, Offline
  Backup or offline-lyrics screen appears in the archive, so no Pixie change was justified. Pixie
  1.5 stays required/default-on; `harness/pixie/test.sh` still passes.
- 24 features are `blocked` (account/Plus/server, proprietary assets, 9.2.8-only work); 21 are
  `next_small` local improvements; 20 need device verification of existing source rather than new
  code; 4 need more evidence.

### B.5 Implementations completed (source-level; not device-tested)

- **CH-DA-04 Listening stats** (status stays `implemented_unverified_in_spotium`):
  - `tweak/Sources/Shared/ListeningStats/SGPlayLog.h/.m`: `SGStats.topArtist`, `SGStatsBetween`
    (`until 0` = open-ended; `SGStatsSince` wraps it), local-calendar `SGDayStart`/`SGWeekStart`/
    `SGMonthStart`/`SGYearStart` (week follows `firstWeekday`), `SGPlayStreaks` (current run ending
    today or yesterday; best), `SGHourCounts` (24 local-hour buckets by play end time) and
    `SGBusiestHour` (earliest hour on ties; -1 if empty). GPL-3.0/Vitrine attribution unchanged.
  - `tweak/Sources/Shared/ListeningStats/ListeningStatsPage.m`: “When you listen” 24-bar chart
    banner (200 pt card, 12 AM/6 AM/12 PM/6 PM labels, busiest bar full accent, daypart summary,
    accessibility label), Overview (Today, Mostly, Current streak, Best streak), period rows This
    week / This month / This year / All time with local-calendar starts and date ranges, and period
    pages “This week/month/year so far” / “All time” with Listening time, Plays, Mostly and top
    tracks/artists/albums. Record plays, import/export (`Streaming_History_Audio_Spotium.json`),
    erase and attribution preserved. The chart view stores its own `int64_t _counts[24]` and calls
    the shared `SGBusiestHour`; period totals use the pure `periodMs` helper with page-owned cache
    variables (no duplicate helper or file-static cache).
  - Missing still: Time range editor, History/recaps list, “Play as recap” / All recaps (Plus),
    “Announce recaps”, period segmented control, shareable recap cards.
- **CH-MP-14 Vibrations** (status stays `implemented_unverified_in_spotium`):
  `tweak/Sources/Shared/Haptics/HapticsSettings.m` row label “Controls” → **“Button taps”**
  (`SGSwitchRow(@"Button taps", nil, SGKeyControlHaptics)`); key and behaviour unchanged. No
  “In the background” switch was added because there is no working implementation.
- **Regression tests:** new `harness/phase8/listening_stats_main.m` compiles and runs production
  `SGPlayLog.m` on macOS: 25 checks (local day/week/month/year starts, ranged totals, today/Mostly,
  `SGStatsSince`, all-time Mostly, empty plays, streaks ending today/yesterday/past/no plays/old
  single play, hour buckets, range filter, tie-break, empty busiest hour) — all pass.
  `harness/phase8/test.sh` runs it plus static source checks for the new stats page strings/symbols,
  shared-helper use, absence of duplicate/static-cache helpers and the “Button taps” label. These
  are source/host checks, **not** device verification.

### B.6 Tests executed and results (details in `outputs/test-results.md` §14; final verification pass in §15)

| Check | Result |
|---|---|
| `sh harness/phase7/test.sh` | 11 tests OK, exit 0 |
| `sh harness/pixie/test.sh` | Ran 18 tests in 47.284 s, OK |
| `sh harness/vitrine/test.sh` | Ran 5 tests in 1.389 s, OK |
| `sh harness/phase8/test.sh` | Pass: docs validator OK (40/40/85), matrix up to date, branding self-test 11 + workspace audit pass, Python compile OK, intake self-test passes, evidence validation OK (307/31/403/85; 750 frames), stats host test 25 checks pass, static source checks OK (shared chart helper, `periodMs`, no duplicate/static-cache helpers, “Button taps” label) |
| `python3 scripts/validate-docs.py` | exit 0 — 40 maintained files, 40 required, 85 IDs, no broken links/unsupported claims |
| `python3 scripts/validate-chroma-evidence.py` | exit 0 — OK; all 351 archive hashes re-validated unchanged |
| `python3 scripts/generate-feature-matrix.py --check` | exit 0 — up to date (85 IDs) |
| `sh scripts/check-layers.sh` | exit 0 |
| `python3 scripts/branding-audit.py --self-test` / `--quiet` | 11 cases passed; workspace audit pass (0 unexpected) |
| `sh harness/regression/test.sh` | `Regression checks: 0 failures` |
| `sh harness/branding/test.sh` | `Branding tests: 0 failures` |
| `sh harness/safari/test.sh` | 12 checks, 0 failures |
| Tweak build (`cd tweak && THEOS=$HOME/theos env -u MAKELEVEL gmake clean package`) | exit 0; `tweak/packages/com.spotipw_3.6.2_iphoneos-arm.deb` 2,670,912 B SHA-256 `690e2f07c3986a20dee35e7706600203a5ce5aaa257a6750c19f8f2a0c6d53f9`; packaged dylib SHA-256 `5ffc547fbef1d0a9a6e7dabfcce3b93d5ed186c5671dab4a6a40ee9e6aa6c239` |
| `python3 scripts/verify-foundation.py outputs/Spotium-v4-test.ipa` | exit 4 (expected; no clean 9.2.4 IPA; not bypassed) |
| Canonical pipeline, Pixie engine build + `verify-pixie.py`, extensions, signing/install, device tests | Not run (foundation gate blocks; no signing/install; checklists unexecuted) |

First full Part B run failed branding in `harness/phase8/test.sh`, `branding-audit.py --quiet` and
`harness/branding/test.sh` because the two new report filenames were flagged; one narrow filename
rule was added and all three re-ran green. A later verification pass regenerated the video frames
adaptively (new extractor), reconciled mapping links and narrative citations (58/35/20 coverage),
corrected report wording, made the Phase 8 disposition authoritative for the matrix/validators,
refactored the stats page helpers, fixed CSV `observed_interactions` character-spacing, added
checks to the validator/self-test, and re-ran every check in the table above: all exit 0
(evidence details in `outputs/test-results.md` §15, which supersedes earlier numbers where they
differ). Pre-existing harness failures (`icons`, `morph`, `player`, `update`, audio-effects Mac
CLI arm64-on-x86_64) were not changed.

### B.7 Remaining gaps and next priorities

1. **Device-verify the Phase 8 changes** first (`CH-DA-04` stats page/chart, `CH-MP-14` “Button taps”)
   and then the 20 `verify_existing` features; no UI was viewed.
2. **Next small local work (`next_small`, 21):** lyrics sources/translation/romanisation/meanings
   (`CH-LS-02`..`CH-LS-05`), settings export/import presentation (`CH-EI-07`), in-app update page
   (`CH-EI-06`), environment checks (`CH-EI-11`), sleep timer options (`CH-MP-13`), audio preset and
   AutoEq presentation (`CH-MP-03`, `CH-MP-04`), small appearance options (`CH-AC-17`), settings
   organization/search (`CH-MI-03`, `CH-MI-05`), tab bar/mini player/add-tab (`CH-MI-06`, `CH-MI-07`),
   welcome tour (`CH-MI-20`), Liquid Glass controls (`CH-AC-04`), lyrics looks/lock-screen lyrics/
   imported lyrics (`CH-AC-13`, `CH-LS-06`, `CH-LS-08`), privacy controls (`CH-AS-05`).
3. **Larger local UI (`later_ui`, 13):** includes colour backgrounds (`CH-AC-01`, confirmed in 1.2.0),
   player background/cover presentation (`CH-AC-07`), Home/Search/Library/playlist/album/artist
   redesigns, lock-screen styles, app language and podcasts/audiobooks (`CH-DA-06`).
4. **Blocked (24):** account/Plus/Hub/Workshop, shaders/assets, recaps, ambient sounds, games,
   Discord linking, AutoMix/Sing/Stem/Stage, logo editing and 9.2.8-only work; do not bypass.
5. **Needs evidence (4):** `CH-MI-15` queue/devices, `CH-MI-17` iPad, `CH-MI-18` iPhone Duo,
   `CH-MP-07` volume/output controls.
6. **Infrastructure:** resolve licence conflict; obtain a clean Spotify 9.2.4 IPA for the full
   pipeline/Pixie engine build; run both device checklists; fix pre-existing harness failures.

### B.8 Device testing still required

No feature is verified on a device. Specifically unverified: the new stats page, chart drawing,
period totals on live data, VoiceOver labels, and the “Button taps” row label; settings injection;
both player looks; audio effects/rebinding and per-output presets; lyrics/word timing/color-lyrics
swap/translation/meanings; lock-screen lyrics and artwork; AI content markers; keyboard shortcuts;
environment warnings; Live Activity; Web Player; Local Files; Pixie download policy, URL handling,
export/sharing, Offline Backup, offline lyrics and cache eviction; extensions; and all 9.2.4 hooks.
The device checklists `outputs/spotium-v4-test-plan.md` and
`docs/research/pixie/spotify-924-device-validation.md` remain unexecuted.

### B.9 Exact files created and modified

**Created in Part B:**

```text
scripts/chroma-evidence-intake.py
scripts/chroma-video-frames.swift
scripts/validate-chroma-evidence.py
scripts/phase8-chroma-reports.py
harness/phase8/listening_stats_main.m
outputs/chroma-ods-mapping.json
outputs/chroma-evidence-index.json
outputs/chroma-evidence-index.md
outputs/chroma-screenshot-inventory.csv
outputs/chroma-video-inventory.csv
outputs/chroma-contact-sheets/01-setup-account-licenses-updates-01.jpg .. 16-unclassified-01.jpg (23 JPGs:
  01-setup-account-licenses-updates-01/02, 02-listening-stats-01, 03-appearance-01/02, 04-app-icon-01,
  05-tab-bar-01, 06-player-01, 07-lyrics-01/02, 08-albums-01/02, 09-artists-01, 10-playlists-01,
  11-podcasts-01/02, 12-home-search-library-01/02, 13-ambient-sounds-01/02,
  14-vibrations-lock-screen-01, 15-privacy-ai-labs-flags-01, 16-unclassified-01)
outputs/chroma-video-frames/<clip>/frame-t<sec>s.jpg (750 JPGs), outputs/chroma-video-frames/_sheets/*.jpg (31 strips),
  outputs/chroma-video-frames/manifest.json — 782 files total
outputs/phase8-chroma-disposition.json
outputs/phase8-chroma-visual-comparison.md
outputs/phase8-chroma-functional-comparison.md
```

**Modified in Part B:**

```text
harness/phase8/test.sh
scripts/generate-feature-matrix.py
scripts/validate-docs.py
scripts/branding-audit.py
tweak/Sources/Shared/ListeningStats/SGPlayLog.h
tweak/Sources/Shared/ListeningStats/SGPlayLog.m
tweak/Sources/Shared/ListeningStats/ListeningStatsPage.m
tweak/Sources/Shared/Haptics/HapticsSettings.m
docs/research/feature-matrix.md
README.md
CHANGELOG.md
docs/README.md
docs/architecture/packaging-and-installation.md
docs/architecture/player-and-playback.md
docs/architecture/settings-and-preferences.md
docs/development/adding-a-feature.md
docs/development/repository-structure.md
docs/development/testing.md
docs/research/chroma-parity.md
docs/research/chroma/chroma-ods-intake-workflow.md
docs/research/phase8-progress-log.md
docs/research/verification-status.md
docs/user/known-issues.md
docs/user/settings-reference.md
outputs/phase8-completion-report.md
outputs/test-results.md
outputs/chroma-ods-intake-status.md
outputs/chroma-screenshot-index.md
SPOTIUM-IMPLEMENTATION-RECORD.md
```

Part A files (README/docs/research/development/user/architecture pages, `scripts/validate-docs.py`,
`scripts/generate-feature-matrix.py`, `harness/phase8/test.sh`, `outputs/phase8-repository-audit.md`,
`outputs/phase8-completion-report.md`, `docs/research/phase8-progress-log.md`, plus the comment-only
edit to `tweak/Sources/Core/SGUIMode.h`) are listed in Part A §1. Earlier Phase 5–7 uncommitted
changes remain uncommitted. Temporary working files under `/tmp/spotium-chroma-ods/` and the
frame-sampling scratch folders were removed after the artifacts and generators were moved to
`scripts/`.

### B.10 Git state before and after

- **Before Phase 8 (audit baseline):** branch `main`, HEAD `031be5df5f3bf26ee40dfbaf43b6d5c4eaed1716`,
  remotes `pweevee`, `spotium`, `upstream`; 0 staged; 154 deleted, 77 modified, 91 untracked path
  entries (collapsed).
- **After Part A:** same branch/HEAD/remotes, 0 staged; 154 deleted, 78 modified, 101 untracked path
  entries (collapsed).
- **Final, after Part B:** same branch `main`, HEAD `031be5df5f3bf26ee40dfbaf43b6d5c4eaed1716`,
  remotes `pweevee`, `spotium`, `upstream`; 0 staged; **154 deleted, 79 modified, 105 untracked path
  entries** (Git collapses new directories; with `--untracked-files=all` there are 6,539 untracked
  files, 782 of them under `outputs/chroma-video-frames/` and 23 under
  `outputs/chroma-contact-sheets/`). Reference IPA SHA-256 `9a613853…` and root `LICENSE` SHA-256
  `29885bbe…` unchanged; `version.txt` remains `3.6.2`. **No commit, push, tag, publish, release,
  reset, rebase, squash or force-push was performed.**
