# Phase 18 — Incomplete Feature Completion & Evidence Recovery

Date: 24 December 2026
Baseline: Phase 17 (HEAD `031be5df5f3bf26ee40dfbaf43b6d5c4eaed1716`, branch `main`)
Final foundation score: **31/77** required Chroma 1.2 features complete in Spotium source (46 unmet); verifier exit **3 BLOCKED**.

## 1. Summary

Phase 18 reviewed all 20 remaining incomplete Chroma 1.2 IDs, the two reconstructable
IDs (`CH-DA-06`, `CH-MI-16`) and the three unknown IDs (`CH-MI-17`, `CH-MI-18`,
`CH-MP-07`) against the local Chroma ODS evidence library and the current Spotium
source. Two requirements were completed at source level and moved to
`implemented_unverified_in_spotium`:

- **`CH-MI-10` — Library redesign and settings.** The reconstructed Library settings
  page now uses an on-by-default **Filter chips** switch in a **SHOW IN LIBRARY**
  section, and the Redesigned Library header defaults the chip fallback to on. Evidence:
  CH-ODS-220 and CH-ODS-221.
- **`CH-MP-12` — Local files and Your Files.** Existing Spotium Local Files module and
  the Labs row **Local files from the Files app** were reviewed against the documented
  behavior; Phase 18 extracted the one-time flag seeding into testable
  `SGLocalFilesSeed.m` and added focused static checks, flag-table and seeding-behavior
  simulator checks, and simulator coverage of the Labs toggle. Evidence: CH-ODS-268.

The other 18 incomplete IDs remain `implemented_incomplete_in_spotium`. The two
reconstructable and three unknown IDs were investigated and kept at their existing
statuses because the evidence is insufficient to implement them without guessing.

No feature was verified in Spotify 9.2.4 runtime or on a physical device. The v4
release remains blocked, and no IPA was built, signed or installed.

## 2. Baseline

Recorded before any edit (details in `outputs/phase18-test-results.md`):

- Branch `main`, HEAD `031be5df5f3bf26ee40dfbaf43b6d5c4eaed1716`; remotes `pweevee`,
  `spotium`, `upstream`; 429 dirty-worktree entries (including pre-existing deletions
  and untracked outputs). The worktree was preserved: no reset, clean, stash, checkout,
  revert, commit, push or publish was run.
- `python3 scripts/verify-source-foundation.py --json`: exit **3 BLOCKED**, **29/77**
  required Chroma 1.2 features complete, 48 unmet (20 incomplete, 10 missing source,
  10 authorization, 4 missing_reconstructable, 3 unknown, 1 Vitrine-only). Checks:
  9 PASS, 2 BLOCKED, 0 FAIL; `candidate.ipa` BLOCKED.
- `python3 scripts/verify-foundation.py outputs/Spotium-v4-test.ipa --mode v4 --json`:
  exit **4** — old already-built Spotium output, not a Chroma foundation.
- `python3 scripts/verify-ipa.py outputs/Spotium-v4-test.ipa --json`: exit **1**, FAIL
  (25 PASS, 4 FAIL).
- Read the Phase 17 recovery report, remediation matrix, source evidence index, test
  results and launch readiness documents, plus the relevant Phase 14–17 implementation
  reports and the canonical 85-ID disposition.

## 3. Evidence method

- The Chroma ODS library was located at
  `/Users/codeboy2012/Desktop/Chroma ODS` (307 iPhone screenshots, 31 video clips, 13
  WebP stills; `outputs/chroma-evidence-index.json` has 403 records; contact sheets in
  `outputs/chroma-contact-sheets/`).
- Every target disposition record was read to identify its requirement, existing
  Spotium source and missing pieces. Relevant screenshots, video frames and Chroma
  extension metadata were inspected.
- Screenshots and videos establish documented behavior and UI structure only. They are
  not runtime proof. No Chroma binary code or assets were copied; implementations are
  Spotium-owned clean-room source.
- Provenance levels are recorded in `outputs/phase18-evidence-index.json`:
  standalone helper, integrated source, simulator-tested, Spotify 9.2.4 runtime-tested,
  physical-device-tested. Only integrated source and simulator/static testing apply in
  Phase 18.

## 4. Completed requirements

### 4.1 `CH-MI-10` — Library redesign and settings

**Documented behavior (evidence):**

- CH-ODS-220 (`IMG_1284.PNG`, High, `12-home-search-library-02.jpg` contact sheet,
  SHA-256 `b85ae9c49295c8be8e2fe40210b814e8ffe2fb122b9eff02bf464295461bd289`):
  Library settings page preview with a **SHOW IN LIBRARY** section and a Filter chips
  switch.
- CH-ODS-221 (`IMG_1285.PNG`, High, same contact sheet, SHA-256
  `2fbfc4e89e51766a314d1164c90aef027e93c35efda617e4d73204770439205d`): another
  Library settings preview showing **Your Library**, filter chips **Playlists /
  Podcasts / Albums / Artists**, Liked Songs and the **Filter chips** switch on.
- Both records are settings-page previews. Neither shows the live Library header, and the
  switch state in a screenshot does not prove Chroma's default. Default-on is Spotium's
  chosen behavior, aligned with the observed switch state.

**Source implementation:**

- `tweak/Sources/App/LookPages.m`: `SGLookLibrarySettingsPage` now presents
  **Filter chips** as an on-by-default `SGSwitchRow` (previously an off-by-default
  `SGHideRow`) under the **SHOW IN LIBRARY** section, with the existing **Round
  artwork** and **Row hairlines** rows and a preview built from `SGLookPreviewCard` /
  `SGLookHeroPreview` ("Your Library", "Liked Songs", "Rows and cards").
- `tweak/Sources/Redesigned/Library/LibraryHeader.x`: `applyChips` fallback changed
  from `NO` to `YES`, so the saved setting `spotifyglass.redesign.library.filterChips`
  is treated as on by default; when off, Spotify's own filter-chip view
  (`YourLibraryHeaderContentFiltersView`) stays hidden. `LibraryRows.x` applies round
  artwork and row hairlines from the same settings. This wiring is statically checked;
  the live header is not exercised by the simulator tests.
- No duplicate settings store was added; the existing shared flags/redesign defaults
  remain the single source of truth.

**Tests:** `harness/phase18/test.sh` static checks; two Phase 14 simulator cases:
`library_filter_chips_default_on_toggle` (the cleared-defaults launch shows Filter chips
on and one toggle stores `...filterChips = 0` without a restart) and
`library_filter_chips_relaunch_keeps_off` (a `keep` relaunch still reports 0); full
`harness/phase14/test.sh` (40/40 simulator cases, 0 failures).

**Limitations:** Screenshots are settings-page previews, not the live Library header,
and do not prove the Chroma default. Not exercised inside Spotify 9.2.4 or on a physical
device; rendering parity of the full Library screen beyond the filter-chip setting is
not claimed.

### 4.2 `CH-MP-12` — Local files and Your Files

**Documented behavior (evidence):**

- CH-ODS-268 (`IMG_1332.PNG`, Medium, `15-privacy-ai-labs-flags-01.jpg` contact sheet,
  SHA-256 `f2950d9a76592dbf88e3c0615d52b1109c786b3fb4f33a2ba7fb07ddb694434b`):
  Mod Settings → Labs row **Local files from the Files app**, shown switched off. The
  screenshot does not prove the default or seeding behavior.

**Source implementation and integration:**

- Existing Spotium Local Files module was reviewed in full:
  `tweak/Sources/Shared/LocalFiles/LocalFiles.{h,m}` and `LocalFilesPages.m` (Your Files
  browser, scan/import/play, tag and cover editing, imported LRC, Local Files settings
  page), the Labs row in `tweak/Sources/Shared/Flags/FlagPages.m` and
  `tweak/Sources/App/ModSettings.x`, the 9.2.4 flag entry
  `ios-feature-localfiles.documents_enabled` in `SGFlagList.m`, and the one-time
  seeding (unless settings were reset to stock; the Labs row can turn it off). No
  missing local-file parity was found in this archive.
- One production source change was made for testability and clarity: the seeding logic
  was moved unchanged from `Flags.x` into `tweak/Sources/Shared/Flags/SGLocalFilesSeed.m`
  with `SGLocalFilesSeed.h` (`SGSeedLocalFilesFlagOnce`, `SGLocalFilesFlagKey`,
  `SGLocalFilesSeededKey`); `Flags.x` calls it from `%ctor`. The Theos Makefile compiles
  all files under `Sources/`.
- `Your Files` import uses `UIDocumentPickerViewController` directly
  (`LocalFilesPages.m`) and does not read the flag; the flag and Labs row control
  Spotify's own local-files document flag. Spotium seeds that override on once at first
  launch, whereas CH-ODS-268 shows the row off; the difference is Spotium integration
  behavior, not evidence of Chroma default parity.
- Phase 18 added integration checks: `harness/phase18/test.sh`, new
  `harness/phase18/flag_table_main.m`, new `harness/phase18/seed_main.m` and Phase 14
  simulator case `labs_local_files_flag_toggle`.

**Tests:** Flag-table simulator check (3 checks, 0 failures: one matching entry in a
single scan, `SGFlagBool` type, default 0); seeding behavior simulator check against
real `SGLocalFilesSeed.m` (8 checks, 0 failures: first-run seeding, turn-off persistence
across a second call, an existing off override kept, reset-to-stock skips override and
marker, seeding works again after clearing stock); `harness/local-files/test.sh` (real
`LocalFiles.m` on the simulator: 105 `ok:` checks, 0 failures); Phase 14 Labs toggle
case passes and stores
`spotifyglass.flag.ios-feature-localfiles.documents_enabled = 1`.

**Limitations:** CH-ODS-268 shows the Labs row off while Spotium seeds the flag override
on once at first launch; that seeding is Spotium integration behavior, not proof of
Chroma default parity. Your Files import uses `UIDocumentPickerViewController` directly
and works independently of the flag. The Spotify 9.2.4 target has no
`LocalFilesShareExtension` appex; Chroma 1.3.0's 9.2.8 share extension is out of target
and was not ported. Not verified in Spotify 9.2.4 runtime or on a physical device.

## 5. Other incomplete targets (kept `implemented_incomplete_in_spotium`)

Each target was inspected against its disposition, Chroma evidence and current source.
The precise gap recorded in `outputs/phase18-feature-status.json` and
`outputs/phase18-remaining-blockers.md` is summarised here:

| ID | Remaining gap |
| --- | --- |
| `CH-AC-04` | Liquid Glass page lacks Glass sheets, page-title-when-scrolled, Song colours (Home/Library), movement speed, pulse to beat, top-result colour, zoom into pages, checks-and-badges row; only top edge and glass-touch toggles are wired. |
| `CH-AC-07` | Switch-to-video row, picture backgrounds, cover gesture options and motion presets are missing. |
| `CH-AC-13` | Chroma WGSL lyric shaders and server/Plus shader store are unavailable; only clean-room Default/Pillars/Neon styles exist. |
| `CH-AC-17` | Chroma checkmark/badge model (plain, dots, prettier icons, explicit mark, side/zoom, popovers) and cross-Spotify badge application are missing; Spotium has four exclusive choice styles. |
| `CH-EI-03` | Five App Intents exist; Recognize Song (blocked `CH-DA-01`), Sing (blocked `CH-MP-09`) and Control Center controls (`like`, `sing`, `sleepTimer`) from the extension metadata are missing. |
| `CH-EI-04` | Chroma Live is a chroma.pw account/server-backed web player; Spotium's LAN tunnel Web Player is a different feature and no Chroma Live contract/evidence exists. |
| `CH-LS-02` | Spicy Lyrics + key, KuGou and QQ Music providers are absent from Spotium and vendored source. |
| `CH-LS-07` | Landscape split view, auto-hide and tap work, but the full control set and landscape styling shown in video CH-VID-017 (shuffle, repeat, progress, queue, device, wand, more, back) are not matched. |
| `CH-MI-06` | Missing tab-bar fade, Chroma's own tab bar toggle, artist options (None/Main/All), artist under title and two control choices; existing page is partial. |
| `CH-MI-08` | Home settings has only Shortcuts, Shelves and DJ; Top picks, colour behind Top picks, song suggestions, video/playlist previews, Podcasts/audiobooks and Hide Friday shelves are missing. |
| `CH-MI-09` | Search settings has only Category cards and Glass cards; redesigned results, suggestions style, top-result card size, in-field completion, Add button, recent searches, short-video carousels and Podcasts/audiobooks toggles are missing. |
| `CH-MI-11` | Playlist settings page and preview/layout options are missing. |
| `CH-MI-12` | Album settings page (CD print, animated covers, logo sources, Under the tracks toggles) is missing. |
| `CH-MI-13` | Artist settings page (logo effects/sources, section toggles) is missing. |
| `CH-MI-15` | No Queue/Up Next screen exists in the Chroma ODS archive and no Chroma-specific devices-button change is established; Spotium relies on Spotify Queue/Devices. |
| `CH-MP-03` | Store catalogue and account-backed presets are missing (Plus/server dependency); local and per-output presets exist. |
| `CH-MP-06` | Per-song speed/pitch/reverb memory is missing; per-output presets and AutoEq correction exist. No archive capture defines the per-song UX. |
| `CH-MP-13` | Ambient-sound sleep integration is blocked on missing-source `CH-DA-02`; podcast-player timer placement is missing; countdown accuracy and fade remain device-unverified. |

Partial functionality in these rows must not be described as complete.

## 6. Reconstructable and unknown investigations

Statuses were left unchanged; findings are recorded in
`outputs/phase18-evidence-index.json` and `outputs/phase18-remaining-blockers.md`.

- **`CH-DA-06` — Podcasts and audiobooks (missing_reconstructable).** 21 evidence
  records (CH-ODS-178..195, CH-ODS-300..302) show only the Podcasts-page settings panel
  and live preview (cover size, controls in Liquid Glass, accent play colour, EPISODES
  tabs/pictures/description lines/played episodes/sections, PODCAST PLAYER speed/sleep
  timer/chapters/transcript, Sections toggles). No capture shows the redesigned episode
  page or player, and no Spotify 9.2.4 page/player class contract or server-backed data
  exists. Implementing would require invented contracts.
- **`CH-MI-16` — Profile page (missing_reconstructable).** 0 Chroma ODS evidence records;
  no profile page capture or contract exists.
- **`CH-MI-17` — iPad layout (unknown).** 0 evidence records; no layout capture or
  compatibility requirement exists.
- **`CH-MI-18` — iPhone Duo compatibility (unknown).** 0 evidence records; no capture or
  requirement exists.
- **`CH-MP-07` — Volume and output controls (unknown).** Its two records (CH-VID-010,
  CH-IMG-003) are the Audio effects page, not a Chroma volume slider or output-control
  surface. No evidence establishes a Chroma-specific change; Spotium continues to use
  Spotify volume/Connect controls.

## 7. Separate blocker categories (unchanged)

- **Missing source (10):** `CH-AC-08`, `CH-AC-14`, `CH-AC-15`, `CH-AC-16`, `CH-DA-02`,
  `CH-MP-02`, `CH-MP-08`, `CH-MP-09`, `CH-MP-10`, `CH-MP-11`.
- **Authorization (10):** `CH-AC-09`, `CH-AC-10`, `CH-AC-12`, `CH-AS-01`, `CH-AS-02`,
  `CH-AS-03`, `CH-AS-04`, `CH-DA-03`, `CH-EI-08`, `CH-MI-04`.
- **Vitrine-only (1):** `CH-MI-05` (no usable Hub/Workshop/search module in
  `vendor/vitrine-pixie`).
- **Running totals:** 31 required complete, 46 unmet = 18 incomplete + 10 missing source
  + 10 authorization + 4 missing_reconstructable + 3 unknown + 1 Vitrine-only. Across
  all 85 IDs: 32 `implemented_unverified_in_spotium` (including non-required
  `CH-EI-01`), 18 incomplete, 14 blocked authorization (4 non-required), 10
  blocked missing source, 4 missing_reconstructable, 3 unknown, 3 incompatible with
  current target, 1 Vitrine-only.

## 8. Source, disposition and documentation changes

**Source and test files added:**

- `tweak/Sources/Shared/Flags/SGLocalFilesSeed.h` and `SGLocalFilesSeed.m` — testable
  one-time Local Files flag seeding extracted unchanged from `Flags.x`.
- `harness/phase18/test.sh` — focused static wiring checks (92 checks, 2 features,
  0 failures), flag-table and seeding-behavior simulator checks and Local Files harness
  run.
- `harness/phase18/flag_table_main.m` — single-scan simulator check for the Local Files
  flag.
- `harness/phase18/seed_main.m` — simulator behavior check for `SGLocalFilesSeed.m`.

**Source and test files modified:**

- `tweak/Sources/App/LookPages.m` — Library settings: on-by-default Filter chips
  switch, SHOW IN LIBRARY section.
- `tweak/Sources/Redesigned/Library/LibraryHeader.x` — chips fallback on by default.
- `tweak/Sources/Shared/Flags/Flags.x` — calls `SGSeedLocalFilesFlagOnce()` from the
  shared seeding source.
- `harness/phase14/main.m` — Flags import and `page=labs` simulator entry.
- `harness/phase14/build.sh` — compiles `FlagPages.m` into the harness.
- `harness/phase14/test_sim.py` — three new simulator cases (40 total).
- `harness/regression/test.sh` — the Local Files seeding regression assertion now checks
  that `Flags.x` calls `SGSeedLocalFilesFlagOnce()` and that `SGLocalFilesSeed.m` sets the
  flag (previously it checked the inline literal in `Flags.x`).

**Disposition and tooling:**

- `outputs/phase8-chroma-disposition.json` — `CH-MI-10` and `CH-MP-12` set to
  `implemented_unverified_in_spotium`, labelled with `phase18_*` fields, summary counts
  updated (32 complete, 18 incomplete; 31/77 required; 46 unmet). Frozen
  `phase8_status` and Phase 8 fields were not changed.
- `scripts/generate-feature-matrix.py` — renders `phase18_*` fields; regenerated
  `docs/research/feature-matrix.md` (85 IDs).

**Documentation updated:** `README.md`, `docs/user/settings-reference.md`,
`docs/user/known-issues.md`, `docs/research/chroma-parity.md`,
`docs/research/verification-status.md` and `docs/research/feature-matrix.md`.

**Phase 18 deliverables:** `outputs/phase18-implementation-report.md`,
`outputs/phase18-feature-status.json`, `outputs/phase18-test-results.md`,
`outputs/phase18-evidence-index.json`, `outputs/phase18-remaining-blockers.md`,
`outputs/phase18-independent-audit.md`.

## 9. Build, tests and verifiers

- Theos build (`env -u MAKELEVEL THEOS=/Users/codeboy2012/theos gmake -C tweak clean
  package`): exit **0**; `tweak/packages/com.spotipw_3.6.2_iphoneos-arm.deb`,
  **2,816,510 bytes**, SHA-256
  `3b00990a8961de5e52a8222cf6fd7294fd1d33a8df5b51afa5da4713fd9a6471`. The built
  `spotifyglass.dylib` contains 0 matches of the legacy `SpotifyGlassLiveActivity.appex`
  literal and contains the `spotifyglass.flags.localFilesSeeded` key. Only linker
  warning: `-multiply_defined is obsolete`.
- Tests passed: Phase 18 focused suite (92 static checks, flag table 3, seeding 8, Local
  Files 105); Phase 14 (51 helper checks, 9 static tests, 40/40 simulator cases); Phase 17
  regression suite; Phase 16 Workshop suite (118 Workshop, 42 diagnostics, 773 static);
  Phase 15B (24 diagnostics, 23 localization, 16 search, 5 transition, 35/35 source);
  lyrics romanise (24 checks); shader harness (66 host, 130 static, 61 simulator selftest,
  12/12 screenshot checks); sleep timer (30 checks); layer check; branding audit; docs
  validation; Phase 8 and Phase 9 checks. Phase 9 initially failed after the seeding move
  because `harness/regression/test.sh` asserted the old inline literal in `Flags.x`; the
  regression check was updated to assert the call and the seeding source, and Phase 9 then
  passed. Exact commands and results are in `outputs/phase18-test-results.md`.
- Final source-foundation verifier: exit **3 BLOCKED**, **31/77** required complete,
  46 unmet, 9 PASS / 2 BLOCKED, candidate IPA BLOCKED.
- Old `outputs/Spotium-v4-test.ipa` (SHA-256
  `9a613853649ecd685626bb0ed3ac96bc3f08102559c6a95d4e4f8878fe863c00`) still fails
  `verify-foundation.py --mode v4` (exit 4, already-built Spotium output) and
  `verify-ipa.py` (exit 1, 25 PASS / 4 FAIL). It is not evidence for Phase 18 source
  changes.
- Not tested: Spotify 9.2.4 runtime, physical device, signed IPA, release channel.

## 10. Independent audit

The independent audit found no Critical or High code defects. It raised three Medium and
two Low findings, which were fixed before the final rebuild:

- **M1 — evidence wording and symbol name:** corrected CH-ODS-221 to a Library settings
  preview (not a live header or proof of default), removed the nonexistent
  `SGLibraryHeader` reference in favour of `SGLookPreviewCard` / `SGLookHeroPreview`, and
  updated the disposition, matrix and settings reference.
- **M2 — test-scope accuracy:** added a `keep` relaunch persistence case for Filter chips
  and corrected test wording; removed the incorrect claim that `harness/phase9/test.sh`
  runs an accessibility check and listed its actual checks.
- **M3 — CH-MP-12 proof:** extracted the real seeding logic into `SGLocalFilesSeed.m`
  and added an 8-check simulator behavior test (first-run seed, turn-off persistence,
  existing override kept, stock-reset skip, re-seed after clearing stock); documented
  that Your Files import uses `UIDocumentPickerViewController` independent of the flag,
  and that CH-ODS-268 shows the row off while Spotium seeds on at first launch.
- **L1 — simulator attribution:** shut down the second simulator before rerunning Phase 18
  and Phase 14 with explicit UDID environment variables on iPhone 16e iOS 26.3 only.
- **L2 — harness cleanup:** the flag-table test now scans the table once with no arbitrary
  size threshold; the seed logic is tested behaviorally rather than only by substring.

The full auditor report and final fixes are recorded in
`outputs/phase18-independent-audit.md`.

## 11. Remaining launch blockers

- 46 of 77 required Chroma 1.2 features remain unmet (18 incomplete, 10 missing source,
  10 authorization, 4 missing_reconstructable, 3 unknown, 1 Vitrine-only).
- No Spotify 9.2.4 runtime verification and no physical-device verification for any
  Phase 18 feature.
- No source-maintained Chroma 9.2.4 foundation and no candidate arm64 IPA;
  `candidate.ipa` is BLOCKED and the old test IPA fails both verifiers.
- Authorization-gated account/Plus/Hub/lock-screen features and missing-source
  audio/effect/recognition features have no legitimate path in this phase.
- Full details: `outputs/phase18-remaining-blockers.md`.

## 12. Is the v4 launch technically defensible?

**No.** The source-foundation gate remains BLOCKED (31/77, exit 3), no valid v4
candidate IPA exists, 46 required requirements are unmet, and Phase 18 added no
Spotify 9.2.4 runtime or physical-device verification. The package built in this phase
is a Theos tweak package for source-level integration testing, not a release artifact.
A v4 launch must wait until the required foundation and IPA gates pass and the remaining
blockers are resolved or explicitly re-scoped by the project owner.
