# Phase 21 — Implementation report

Date: 2026-12-24. Project: Spotium v4 Phase 21, continuing from verified Phase 20 commit
`e0933a363cc026401115f216bf9467ef66e54e37` on branch `main`. Remotes at baseline: `spotium`
(`https://github.com/codeboy2012/Spotium.git`), `pweevee`
(`https://github.com/codeboy2012/PwEevee.git`), `upstream`
(`https://github.com/skopevoj/spoti.pw.git`). Only the authorized `spotium` remote is used for
publication; `pweevee` and `upstream` are never pushed. The worktree was clean at the Phase 21
baseline.

## Summary

Phase 21 completed four user-facing roadmap targets and added a regression test for a fifth
already-implemented behavior:

1. **Dependent settings rows and long notes** (`SG-RM-0-50-0-F-004`, `SG-RM-0-22-0-X-001`):
   switch-dependent rows stay in place dimmed and disabled instead of vanishing; tapping one
   shakes the controlling switch with a light haptic and a localized VoiceOver hint. Long switch
   notes, slider subtitles, native subtitles and section/page notes wrap to their full measured
   height. Status/action/choice-dependent rows and look/channel-selected rows explicitly keep
   hiding.
2. **Complete Licenses page** (`SG-RM-0-22-0-F-005`): Mod > Licenses now lists Spotium and every
   shipped third-party component and opens each full licence text from embedded strings generated
   verbatim from the tracked licence files, with ten-language descriptions and a dark, selectable,
   non-editable viewer.
3. **Out-of-order synced lyrics hardening** (`SG-RM-0-50-0-X-029`): timed lines are sorted stably
   before caching and page conversion; page start/end times stay monotonic with breaks, overlaps
   and negative times; the lead-line lookup handles unsorted input and returns an index into the
   caller's array.
4. **Failed lyrics-walk regression** (`SG-RM-0-19-0-X-001`): a walk that lost a request to a
   failure is not cached as “no lyrics”, while a completed empty walk is cached. The protection
   already existed in `LyricsSources.m`; Phase 21 adds the missing regression coverage.
5. **Spotify integration hardening**: the licence viewer now subclasses `SGPage` so it conforms to
   `SPTPageController` when pushed on Spotify's navigation stack, and look/channel-selected rows
   that were not switch-dependent now keep hiding instead of becoming dead disabled rows.

No 85-ID feature status and no 77-ID source-foundation requirement changed in Phase 21. Complete
foundation requirements remain **32/77**; unmet **45**. No Spotify 9.2.4 runtime or physical-device
verification was performed. Official Spotium v4 release readiness remains **BLOCKED**.

## 1. Selected targets and rationale

The Phase 20 priority queue contained 46 independent candidates. The five selected entries are
unmapped to the 85-ID inventory (`related_chroma_feature_id: null`) and have
`compatibility_9_2_4: independently_implementable`. Their original version, source URL, queue rank
and acceptance criteria are also in `outputs/phase21-feature-status.json`
(`phase21_roadmap_targets`) and `outputs/phase21-roadmap-progress.md`.

| Roadmap ID | Version | Class / priority | Phase 20 rank (score) | Original source reference | Expected behavior | Acceptance and verification |
|---|---|---|---|---|---|---|
| `SG-RM-0-50-0-X-029` | 0.50.0 | fix / high | 10 (45) | `https://github.com/skopevoj/spoti.pw/releases/tag/v0.50.0` | Synced lyrics whose lines go back in time no longer crash the lyrics page. | Stable chronological sort, monotonic page times, cache/page sanitization and original-index lead lookup; host/static + simulator checks. |
| `SG-RM-0-50-0-F-004` | 0.50.0 | feature / medium | 23 (26) | `https://github.com/skopevoj/spoti.pw/releases/tag/v0.50.0` | A setting that waits on a switch stays greyed out under it instead of vanishing, and a tap nudges the switch. | Disabled rows remain, dimmed and non-interactive; tap shakes controlling switch with haptic/VoiceOver hint; re-enable in place; simulator UI checks. |
| `SG-RM-0-22-0-F-005` | 0.22.0 | feature / medium | 22 (26) | `https://raw.githubusercontent.com/skopevoj/spoti.pw/main/CHANGELOG.md` | Mod > Licenses shows the mod's licence and the full text of the third-party ones. | Six catalogue documents; host byte/SHA-256 checks against tracked licence files; simulator viewer checks; ten-language UI strings. |
| `SG-RM-0-22-0-X-001` | 0.22.0 | fix / medium | 26 (25) | `https://raw.githubusercontent.com/skopevoj/spoti.pw/main/CHANGELOG.md` | A long note under a settings section shows in full instead of ending in an ellipsis. | Measured dynamic heights for card switch notes, slider subtitles, native subtitles and section/page notes; simulator layout checks. |
| `SG-RM-0-19-0-X-001` | 0.19.0 | fix / high | 5 (45) | `https://raw.githubusercontent.com/skopevoj/spoti.pw/main/CHANGELOG.md` | A lyrics walk that lost a request to a failure is not kept as “no lyrics” for the session. | Regression test: failed walk is not cached, next request asks again and gets lines; completed empty walk is cached. Existing behavior; no production change for this entry. |

Priority rationale:

- `X-029` is a high-priority crash-class fix in an existing Spotium module area, fully
  implementable with current 9.2.4-independent logic and testable at simulator level.
- `F-004` and `X-001` improve the shared settings framework used across almost every Spotium page
  and directly affect ordinary users; both reuse existing `SGModPage`/`SGLook`/`SGPageStyle`
  architecture rather than adding one-off UI.
- `F-005` is a complete, self-contained, offline-usable legal/attribution page backed by tracked
  licence files, testable byte-for-byte on the host and in the simulator.
- `X-001` (0.19.0) was already protected in `LyricsSources.m`; adding the missing regression test
  proves the current behavior without inventing a new implementation.
- At least one related 85-ID feature exists for each area (`CH-MI-03`, `CH-AC-17`, `CH-LS-01`,
  `CH-LS-02`) but none is marked complete by this work because the roadmap bullets are unmapped
  and the evidence is host/static/simulator only.

### Exclusions

Phase 21 did not implement entries that cannot be established honestly against Spotify 9.2.4 or
that need unavailable permissions/assets:

- **Spotify 9.2.8 contracts:** `SG-RM-1-3-0-beta-4-F-001` and `SG-RM-1-3-0-F-001` explicitly depend
  on Spotify 9.2.8; the target remains Spotify 9.2.4.
- **Unavailable 9.2.4 view-tree contracts:** high-ranked `SG-RM-0-50-0-F-003` (scroll through
  player lyrics hides controls under either look) and `SG-RM-0-50-0-F-056` (Switch to video hidden
  from the player) need recorded Spotify 9.2.4 player/lyrics view trees and contracts that are not
  available; implementing them would require guessing Spotify hooks.
- **Authorized-source / proprietary Chroma material:** 90 roadmap entries are
  `Requires authorized source`; Chroma binaries/ODS are reference-only and private Workshop content
  is unauthorized. No Chroma code or assets were copied.
- **External services:** 3 entries require external services without a supported integration
  (`dependent_on_external_service` applies to 55 entries in screening); no new service dependency
  was added.
- **Incompatible/unknown/branding:** 5 entries are incompatible with the current foundation, 12 are
  unknown, and the 31 phase-20 excluded/deferred entries include 12 generic “many smaller fixes”
  bullets, 7 build/release meta, 4 Spotify-target meta, 1 branding/donation (Ko-fi), 1 release
  chore, 1 needs definition and 5 already implemented/internal review.
- **Security/validation:** no candidate that required weakening verifiers, hooks or security was
  selected.

## 2. Actual implementation changes

### 2.1 Licenses page (`SG-RM-0-22-0-F-005`)

- Added `scripts/generate-license-texts.py` to build or check verbatim Objective-C string
  constants from the tracked licence files: `LICENSE`, `vendor/audio/libbs2b/COPYING`,
  `vendor/audio/wdl/LICENSE`, `vendor/vitrine-pixie/NativeDownloads/vendor/M4A-NOTICES.md`,
  `vendor/cloudflare-tunnel/upstream/LICENSE-MIT` and
  `vendor/cloudflare-tunnel/upstream/LICENSE-APACHE`. The script fails if the generated file
  differs from the tracked sources.
- Added generated `tweak/Sources/Shared/Legal/SGLicenseTexts.h` and
  `tweak/Sources/Shared/Legal/SGLicenseTexts.m` (verbatim text, generated-file marker).
- Added Foundation-only `SGLicenseCatalog.{h,m}` with six documents: Spotium (GPL-3.0), Pixie
  Download Manager 1.5 / Vitrine-Pixie (GPL-3.0), libbs2b (MIT), WDL EEL2 / Liveprog (Zlib),
  stb_vorbis (MIT), and Cloudflare Quick Tunnel (MIT OR Apache-2.0 combined with both full texts).
  Lookup by identifier is safe for nil/empty/unknown input.
- Rewrote `tweak/Sources/App/About/Licenses.m`: sections for Spotium and third-party components,
  localized row subtitles/labels, a `SGPage`-based full-text viewer with adaptive Dynamic Type
  sizing, dark background, selectable/non-editable `UITextView`, and no data detectors or network
  requirement.
- Added `licenses.*` keys (nine) plus `settings.dependent_hint` to
  `tweak/Sources/Shared/Localization/SGLocalization.m` in all ten languages (`en`, `zh-Hans`,
  `nl`, `fr`, `de`, `it`, `ko`, `pt-BR`, `es`, `vi`).

### 2.2 Dependent settings rows and nudges (`SG-RM-0-50-0-F-004`)

- `SGModRow` gained `hidesWhenUnavailable`, weak `controllingRow` and `isSwitch` metadata.
- `SGModPage` now computes parallel disabled flags for shown rows. A row whose `visible` block is
  false stays in its section unless `hidesWhenUnavailable` is YES, is dimmed (`alpha 0.42`) with
  its controls disabled, and keeps default selection style so a tap is received.
- Tapping a disabled row deselects it and calls `nudgeParentForRow:`. The controlling row is the
  declared `controllingRow` if shown, otherwise the nearest preceding enabled switch row in the
  same section (skipping disabled dependent switches). The nudge scrolls the parent row into view
  if needed, runs a `CAKeyframeAnimation` translation shake under key `sg.dependent.nudge`, plays a
  light impact haptic, and posts the localized hint as a VoiceOver announcement. No dependent
  action runs.
- `SGLookSwitchRowInfo` cards set `isSwitch = YES`, so card switches work as controlling rows and
  as disabled dependents. The controller instance now also exposes a localized hint on the cell
  and control; disabled custom cards expose a single disabled button accessibility element.
- Cross-section dependents declare `controllingRow`: Lyrics meanings source → master switch,
  haptics “Tap to feel” actions → Button taps, AirPods gesture rows → head-gestures switch.
- Transient/status/choice rows and look/channel-selected rows set `hidesWhenUnavailable = YES` to
  preserve old hiding: Problem Reports share/clear, Web Player tunnel status/public actions,
  Head Gestures teach/try/forget, Cloud Translation translator-choice rows, and (fixed during the
  targeted review) the Look accent automatic-accent row and Updates auto-check row.
- `Settings` stays below `Shared` in the layer graph: the App layer installs the localized hint
  formatter through `SGModPageSetDependentHintProvider` in `LookPages.m`; an English fallback
  exists only when no provider is installed.

### 2.3 Full-length settings notes (`SG-RM-0-22-0-X-001`)

- Added `SGLookSwitchRowHeight(NSString *subtitle, BOOL hasInfo, CGFloat width)` and wired
  `SGModPage` height calculation for card switches (`row.isSwitch`), sliders (width-aware
  `sliderSubtitleHeight`), and native rows (`UITableViewAutomaticDimension`).
- Card switch note labels have unlimited lines and word wrapping; `SGModPage` gives the card its
  measured height. Slider subtitles wrap and layout below the measured height.
- `SGFillCell` sets `secondaryTextProperties.numberOfLines = 0` and word wrapping for native-styled
  subtitles. Existing section/page notes already wrapped without a line limit and remain guarded
  by static checks.

### 2.4 Out-of-order lyrics hardening (`SG-RM-0-50-0-X-029`)

- Added `SGKaraokeChronologicalLines` in `KaraokeTiming.m` (declared in `Lyrics.h`): returns
  untimed lines unchanged, preserves already-sorted arrays without copying, and otherwise performs
  a stable sort by start time (`NSSortStable`).
- `SGKaraokeLeadLine` now orders input before lookup and maps the chosen line back to the caller's
  original array index with `indexOfObjectIdenticalTo:`; callers that index the same array keep
  working for both sorted and unsorted input.
- `SGLyricsPageLines` sorts stably first, clamps negative times to zero, inserts breaks on gaps,
  and tracks `lastEnd`/`lastTime`/`finalEnd` so emitted starts and final end are monotonic even for
  overlapping lines or lines whose end precedes the next start.
- `KaraokeSource.x` sanitizes lines before caching; `LyricsHook.x` sanitizes lines before
  `SGKaraokeKeepLines` and rebuilds synced page bodies from sorted karaoke lines (also covering
  routes that construct page lines outside `SGLyricsPageLines`, such as richsync).
- Verified the existing failed-walk cache guard in `LyricsSources.m` (`everyoneAsked && !failed`,
  atomic `sg_failures` increments in `SGLyricsNoteReply`) and added regression coverage.

### 2.5 Targeted correctness review and integration fixes

Reviewed the requested existing subsystems and their integration with the Phase 21 changes:
Web Player/live lyrics synchronization, Local Files, Workshop catalog/preset application, Shader
renderer/artwork invalidation, audio effects/per-song memory, listening statistics, settings-wide
search, App Language, development warning banner, preview/production update channels and Live
Activity. Full subsystem harnesses were run in the regression batch.

### 2.6 Independent audit fixes

One `freebuff-auditor` review found and the worktree fixed three must-fix gaps before the final
rebuild (no re-audit):

- Disabled dependent sliders set `userInteractionEnabled = NO` and carry the localized dependent
  hint, so taps reach the row for the nudge; the UI harness now checks UIKit hit-testing, not just
  direct delegate calls. `SGLook.m` shares card-switch layout constants between layout and height.
- `SGLyricsNormalizeTextsAndStarts` sorts aligned synced `starts`/`texts` pairs stably during the
  source merge and again before `OfflineLyrics.x` saves them, closing the out-of-order offline
  cache path. Non-line entries are filtered before timing/sorting in the chronological helpers.
- `NOTICE.md` and the licensing docs now match the complete tracked-licence page, clarify the
  Cloudflare wrapper MIT attribution (no separate tracked wrapper licence file) and list
  deliberate exclusions. Unused `SGLicenseDocument.urlString` state was removed; it had also leaked
  the temporary preview repository URL into the first production scan, now clean.

A tautological static assertion was replaced with a real layer-import check, and the audit-doc
wording and a typo were corrected. Design-only notes (implicit fallback ordering, controller size)
were reviewed and left unchanged; see `outputs/phase21-independent-audit.md`.

One integration defect introduced by the new dependent-row default was found and fixed:
`App/LookPages.m` had two `.visible` blocks not controlled by a switch (automatic accent colour
depends on the stored redesign look; auto check updates depends on the build/update channel).
Without `hidesWhenUnavailable = YES` they would have stayed on screen as dead disabled rows with
no controlling switch. Both now explicitly set `hidesWhenUnavailable = YES`, with a static guard
and a simulator fixture check for the hide path. The licence viewer's `UIViewController` subclass
was also changed to `SGPage` so Spotify's navigation stack keeps `SPTPageController` conformance.
No other reproducible defects were found; existing subsystem production code and verifiers were
left unchanged.

## 3. New and modified files

### New source and tooling files

| Path | Purpose |
|---|---|
| `scripts/generate-license-texts.py` | Generates/checks verbatim licence text constants from tracked licence files. |
| `tweak/Sources/Shared/Legal/SGLicenseTexts.h` | Generated declarations for embedded licence texts. |
| `tweak/Sources/Shared/Legal/SGLicenseTexts.m` | Generated verbatim licence text constants. |
| `tweak/Sources/Shared/Legal/SGLicenseCatalog.h` | Foundation-only licence document model and catalogue API. |
| `tweak/Sources/Shared/Legal/SGLicenseCatalog.m` | Six licence documents and safe identifier lookup. |
| `harness/phase21/test.sh` | Runs generator check, layer check, static, host licence, simulator lyrics and simulator UI suites. |
| `harness/phase21/test_static.py` | Source wiring, localisation, preview/channel/README guards and Phase 21 accounting checks. |
| `harness/phase21/licenses_main.m` | Host checks: exact embedded bytes/SHA-256, catalogue and ten-language strings. |
| `harness/phase21/lyrics_test.m` | Simulator checks: chronological sort, lead-line original indexes, page monotonicity, failed/cached walks. |
| `harness/phase21/ui_main.m` | Simulator UI checks: dependent rows/nudge/hints, hide path, wrapping heights, all six licence pages, Chinese language rendering. |
| `harness/phase21/build_ui.sh` | Builds the simulator UI harness app with real SGLook/SGModPage/SGPageStyle/Licenses/Localization sources. |
| `harness/phase21/run_ui.py` | Installs and runs the simulator UI harness, extracts its result log. |

### Modified source files

| Path | Change |
|---|---|
| `tweak/Sources/Settings/SGModPage.h/.m` | Row metadata, disabled/hidden handling, nudge animation/haptic/VoiceOver, hint provider hook, slider wrapping, dynamic heights, hide-row refresh. |
| `tweak/Sources/Settings/SGLook.h/.m` | Switch card metadata, measurable wrapped note height, unlimited note lines. |
| `tweak/Sources/Settings/SGPageStyle.m` | Native subtitle unlimited lines and word wrap. |
| `tweak/Sources/App/About/Licenses.m` | Complete six-document Licenses UI and `SGPage` text viewer. |
| `tweak/Sources/App/LookPages.m` | Installs localized hint provider; marks cross-section controlling rows; hides look/channel-only rows explicitly. |
| `tweak/Sources/App/About/ProblemReports.m` | Marks status/action rows with `hidesWhenUnavailable`. |
| `tweak/Sources/Shared/WebPlayer/WebPlayerSettingsPage.m` | Marks tunnel status/action rows with `hidesWhenUnavailable`. |
| `tweak/Sources/Shared/HeadGestures/HeadGesturesSettings.m` | Marks settings rows with controlling switch, transient/action rows hide. |
| `tweak/Sources/Shared/LyricsTranslation/CloudTranslation.m` | Marks translator-choice rows hide when unavailable. |
| `tweak/Sources/Shared/Localization/SGLocalization.m` | Adds nine licence keys and dependent hint key in ten languages. |
| `tweak/Sources/Shared/Lyrics/Lyrics.h` | Declares `SGKaraokeChronologicalLines`. |
| `tweak/Sources/Shared/Lyrics/KaraokeTiming.m` | Stable chronological sorting, malformed non-line filtering and unsorted-input lead lookup. |
| `tweak/Sources/Shared/Lyrics/KaraokeSource.x` | Sanitizes cached lines. |
| `tweak/Sources/Shared/LyricsSources/LyricsSources.h/.m` | Sorted monotonic page lines; `SGLyricsNormalizeTextsAndStarts` sorts aligned synced starts/texts during merge. |
| `tweak/Sources/Shared/LyricsSources/LyricsHook.x` | Sorted cache/page body rebuild. |
| `tweak/Sources/Shared/Pixie/OfflineLyrics.x` | Normalizes synced starts/texts before saving to Pixie's offline lyrics table. |

### Tests, accounting and documentation updated

- `harness/phase14/test_sim.py`: updated the expected AI card height from 72pt to the new measured
  76pt (two-line wrapped note); no assertion was removed or relaxed.
- `scripts/generate-feature-matrix.py`, `docs/research/feature-matrix.md`: render `phase21_*`
  evidence/source/test fields without changing statuses.
- `outputs/phase8-chroma-disposition.json`: adds `phase21_note` and separate `phase21_*` fields for
  `CH-MI-03`, `CH-AC-17`, `CH-LS-01` and `CH-LS-02`; Phase 7/8/13/14/17/20 fields and statuses are
  unchanged.
- `outputs/phase21-feature-status.json`: 85-feature Phase 21 status record, roadmap target record
  and unchanged 32/77 summary.
- `docs/architecture/settings-and-preferences.md`, `docs/architecture/lyrics.md`,
  `docs/user/settings-reference.md`, `docs/research/third-party-components.md`: document the
  verified Phase 21 behavior and paths; README temporary repository notice untouched.

## 4. Verification and status honesty

| Level | What Phase 21 ran | What it proves |
|---|---|---|
| Host | Licence text byte/SHA-256 and catalogue checks (**242 `ok:`**, 0 failures), localisation checks, regression hosts | Embedded licence contents and deterministic helpers match their sources |
| Static | Phase 21 static checks (**181/181**), layer check, docs validator, matrix check, branding audit, roadmap audit | Wiring, localisation keys, documentation/accounting consistency, channel isolation and README notice |
| Simulator | Phase 21 lyrics **46/46**, UI **103/103**, Phase 14 settings suite 40/40, full regression batch | Compiled timing/source logic, starts/texts normalization, UIKit hit-testing/settings/licence screens behave in harnesses with stubs |
| Build | Development preview pipeline rebuild and clean production tweak build | Arm64 package, linkage, metadata and preview/production string separation (see build report) |
| Spotify runtime / physical device | **Not run** | Nothing in this phase proves hook ABI, real lyrics payloads, in-Spotify layout or device behavior |

**Status changes:** no 85-ID feature status changed and no 77-ID requirement was resolved. Related
features gained Phase 21 evidence only; the 32/77 complete and 45 unmet counts are unchanged.
Official Spotium v4 release readiness remains BLOCKED.
