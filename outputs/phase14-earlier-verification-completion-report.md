# Spotium v4 — Phase 14 completion report

Date: 23 December 2026. Working tree only. No commit, push, tag, release, publish, signing, install
or physical-device operation was performed. Paths are relative to the repository root unless
stated otherwise. This phase audited the 22 Phase 13 Chroma targets, rendered and compared their
settings pages on an iOS simulator harness, fixed concrete visual/functional defects, verified the
sleep-timer gap, reran the suites and re-evaluated the fail-closed foundation gate.

**Scope warning:** the full Spotium app could not be built/launched because the foundation gate is
blocked and no authorized decrypted/buildable foundation IPA exists. Rendered evidence comes from
the standalone iOS 26.3 simulator harness `harness/phase14`, which links real shipped settings
pages/primitives with Spotify/network stubs. No target is verified on a physical device or in full
Spotify 9.2.4. Only **CH-MP-13** (sleep timer) is `verified`, explicitly scoped to the simulator
harness; the other **21** targets are `incomplete`.

## A. Baseline

Recorded before Phase 14 edits:

- **Git:** branch `main`, HEAD `031be5df5f3bf26ee40dfbaf43b6d5c4eaed1716`. Remotes unchanged:
  `pweevee` → `github.com/codeboy2012/PwEevee.git`, `spotium` →
  `github.com/codeboy2012/Spotium.git`, `upstream` → `github.com/skopevoj/spoti.pw.git`.
- **Working tree:** already dirty before Phase 14 with 394 entries (pre-existing deletions under
  `.agents/skills`/`.claude/skills` and modified files); Phase 14 preserved unrelated changes and
  made no commits, resets, cleans, rebases or history edits. Final tree has 395+ entries from
  pre-existing plus Phase 14 changes.
- **History/preservation:** Phase 7/8/13 statuses, historical reports, reference assets, licensing,
  NOTICE and attribution were preserved; no Chroma binaries or compiled Chroma components were
  added.
- **Build environment:** host macOS 26.7.3 (`x86_64`), Xcode 26.3 (17C529), Theos at
  `$HOME/theos`; `gmake clean package` compiles the arm64 tweak and produces
  `packages/com.spotipw_3.6.2_iphoneos-arm.deb` (unsigned package build only).
- **Simulators:** iPhone 16e iOS 26.3, UDID `8DAE7A45-D729-4B0B-8798-F5EF893A55B2` — booted and
  used. iPhone 16e iOS 18.6, UDID `AF90B292-A486-4A33-8A67-E54E18E1CBDC` — available, shutdown, not
  booted. Captures are 390x844 pt (1170x2532 px).
- **Existing evidence/test infrastructure:** `outputs/chroma-evidence-index.json` (307 screenshots,
  31 videos, 13 WebP stills, 403 records), `outputs/phase8-chroma-disposition.json` (22 Phase 13
  targets: 9 `implemented_unverified_in_spotium`, 13 `implemented_incomplete_in_spotium`),
  `docs/research/feature-matrix.md` (85 IDs), `outputs/phase13-completion-report.md`,
  `harness/phase7`–`phase13`, `pixie`, `vitrine`, `compat`, `sleep-timer`, `scripts/*` and the
  existing foundation blockers.
- **Baseline foundation state:** `verify-source-foundation.py` BLOCKED exit 3 (10/77 feature
  completeness, no candidate IPA); `verify-foundation.py outputs/Spotium-v4-test.ipa` exit 4;
  `verify-ipa.py outputs/Spotium-v4-test.ipa --require-pixie` exit 1 with `plist.overlay` and three
  Pixie failures. Phase 13 noted `harness/sleep-timer/test.sh` could not run (exit 148) because no
  simulator was booted.

## B. Feature audit

All 22 targets were audited individually in `outputs/phase14-feature-audit.json` (required fields:
ID, name, Phase 13 status, UI implementation, runtime implementation, persistence, test coverage,
visual evidence, remaining gaps, Phase 14 result, scope, changes, screenshots, tests). The table
below records the original Phase 13 status, implementation condition/changes, and final Phase 14
result. Phase 13 fields were not overwritten.

| Feature ID | Feature | Phase 13 status | Condition found and Phase 14 work | Phase 14 result |
|---|---|---|---|---|
| CH-AC-02 | Accent colour | `implemented_unverified_in_spotium` | Preset grid lacked the default `0x37F200`; callbacks reloaded a detached holder; restart bar hidden behind the table. Added default swatch, responsive grid, hero preview, live reload, distinct restart count/bar and verified stored values + relaunch persistence. | `incomplete` |
| CH-AC-04 | Liquid Glass appearance controls | `implemented_incomplete_in_spotium` | Footer note was squeezed in a row; generic preview; restart bar hidden. Moved note to footer, added pills card/hero preview, counted restart bar; top-edge/touch values persist. Glass material itself stubbed in harness. | `incomplete` |
| CH-AC-05 | App-wide font | `implemented_unverified_in_spotium` | Rendered black/appeared hung due to unconditional header/footer reassignment. Fixed width-gated header fitting and text-gated footer, inset preview, accent tint, Dots checkmark; selection stores `spotifyglass.font=2`. | `incomplete` |
| CH-AC-13 | Lyrics looks, text styles and shaders | `implemented_incomplete_in_spotium` | Detached page reload and generic preview. Added lyric preview, responsive choice cards, live reload; shader store/fine-tune extras remain unavailable. | `incomplete` |
| CH-AC-17 | Small appearance options / checkmarks and badges | `implemented_incomplete_in_spotium` | Duplicate pill row; no Dots style. Consolidated into four-card picker (Checkmark/Dots/X/Icon), propagated style to choice lists and Font page, counted restart; independent reference switches/prettier icons remain unimplemented. | `incomplete` |
| CH-DA-04 | Listening stats | `implemented_unverified_in_spotium` | Render inspected on iPhone 16e iOS 26.3 with sample logs; period pills, charts, streaks and lists fit; no code change needed. Recap/time-range editor missing; live Spotify logging unverified. | `incomplete` |
| CH-DA-07 | AI content marker | `implemented_unverified_in_spotium` | Generic preview and duplicate toggle; detached holder prevented live likely row. Added AI/Likely AI search-result preview, Off/On pills, info button, live Include likely AI row; verified Off and On renders and stored values. | `incomplete` |
| CH-EI-06 | In-app updates and What's New | `implemented_unverified_in_spotium` | Generic preview duplicated status; Auto check counted a restart. Added status hero + caption, marked auto-check live, release cards; check-updates action invokes stub service. Live network unverified. | `incomplete` |
| CH-EI-07 | Settings backup, export, import and reset | `implemented_incomplete_in_spotium` | Privacy caption clipped. Added hero preview and dynamic caption height; simulator actions reach export/import/reset callbacks. File picker and destructive reset round-trip unverified. | `incomplete` |
| CH-LS-01 | Word-by-word lyrics and karaoke | `implemented_unverified_in_spotium` | Timing page lacked the real Delay slider; mode selection refreshed detached page. Added `SGLyricsDelayRow` section with footer, lyric preview, live reload and card slider; delay 500 ms and mode stored without restart. Backend range remains 0..1000 ms. | `incomplete` |
| CH-LS-03 | Lyrics translation | `implemented_incomplete_in_spotium` | Show translation wrongly restart-required; Largest line reloaded detached page; duplicate legacy keys existed. Made live/noRestart, added translated preview, fixed reload, aliased legacy keys to live redesign keys. Plus Gemini flow unavailable. | `incomplete` |
| CH-LS-04 | Pronunciation, romanisation and RTL lyrics | `implemented_incomplete_in_spotium` | Switches wrongly restart-required; generic preview; duplicate keys. Made live, added Japanese/romanised preview, key aliases; Alphabet (Latin/Hangul) picker remains unimplemented. | `incomplete` |
| CH-LS-05 | Line meanings (Genius) | `implemented_unverified_in_spotium` | Source section left dangling heading/footer when off; detached reload. Added empty-section hiding and annotation preview, fixed live notification/reload. Genius network/runtime unverified. | `incomplete` |
| CH-LS-06 | Lock-screen lyrics | `implemented_unverified_in_spotium` | Misleading restart intro; generic preview. Removed intro, marked live, added lock-screen lyric preview; master exposes Split/Gap rows live. Real lock screen/Dynamic Island/CarPlay unverified. | `incomplete` |
| CH-MI-03 | Chroma Settings grouped/searchable/live-preview look | `implemented_incomplete_in_spotium` | 320pt frames clipped on 390pt; bar hidden; detached reloads; false restart counts; clipped captions; empty sections. Rebuilt responsive primitives, nav-hosted counted bar with real restart callback, info switch rows, hero/lyric previews, empty-section hiding, live/noRestart fixes and reload fixes. Search not exercised in simulator. | `incomplete` |
| CH-MI-06 | Tab bar and mini player | `implemented_incomplete_in_spotium` | Tab-bar rows triggered restarts and did not refresh; generic preview. Made tab-bar rows live with `SGRRefreshTabBar()`, added hero preview/footers; mini-player styling remains restart-required. Fade (`SGKeyTabBarFade`) and Artist under title (`SGKeyMiniArtist`) keys have no controls/hooks — incomplete. | `incomplete` |
| CH-MI-07 | Add a tab and tab icons | `implemented_unverified_in_spotium` | Icon grid clipped text labels; caption cut; no hero preview. Rebuilt responsive icon-only 5-column grid with accessibility labels, hero preview; verified Choose a Link → Home → Add Tab (`spotify:home`). No icon-source picker; real routing unverified. | `incomplete` |
| CH-MI-08 | Home redesign and settings | `implemented_incomplete_in_spotium` | Switches triggered false restarts; generic preview. Marked live/noRestart, added Home hero preview; shortcuts store 0 without restart. Colour behind Top picks and extra option toggles missing. | `incomplete` |
| CH-MI-09 | Search redesign and settings | `implemented_incomplete_in_spotium` | Switches triggered false restarts; generic preview. Marked live/noRestart, added Search hero preview. Suggestions/Top result/Completion/Add button options missing. | `incomplete` |
| CH-MI-10 | Library redesign and settings | `implemented_incomplete_in_spotium` | Switches triggered false restarts; generic preview. Marked all live/noRestart, added Library hero preview. Further grid/layout options missing. | `incomplete` |
| CH-MP-13 | Sleep timer | `implemented_incomplete_in_spotium` | Phase 13 harness test was blocked by no booted simulator. Booted iOS 26.3 simulator; unmodified `harness/sleep-timer/test.sh` passes with 0 failures; page quick-timer action reaches backend with mode=1/900s; added hero preview. Ambient integration and device audio/fade unverified. | `verified` (simulator harness scope only) |
| CH-MP-14 | Vibrations and Music Haptics | `implemented_incomplete_in_spotium` | Switches falsely restart-required; no info explanations; generic preview. Marked live/noRestart, added info buttons and hero preview; Button taps/Music Haptics store values and invoke `SGSetMusicHapticsEnabled`; rows toggle live. Background Music Haptics intentionally omitted; hardware feel unverified. | `incomplete` |

Totals: **22 audited; 1 `verified` (simulator harness only, CH-MP-13); 21 `incomplete`; 0 `blocked` /
`not_verifiable` in the 22-target result field.** Phase 13 counts remain 9 unverified + 13
incomplete; Phase 7/8 baseline counts unchanged. No physical-device verification.

## C. Visual parity

- **Captures:** 21 distinct pre-fix page renders and 21 distinct fixed page renders plus 2 state
  renders (`spotium-glass-restart-ios26.3-fixed.png`, `spotium-ai-on-ios26.3-fixed.png`) and the
  simulator home capture, stored in `outputs/phase14-screenshots/` (45 files total). The 22 targets
  map onto 21 distinct pages because CH-MI-03 (shared settings look) is evidenced by the Accent,
  Glass, Checkmarks and Timing renders rather than a separate page. Device: iPhone 16e iOS 26.3 simulator;
  build: `harness/phase14/build.sh` debug harness; capture: `xcrun simctl io screenshot` after
  clearing preferences and launching each page.
- **Mapping:** `outputs/phase14-visual-comparison.md` maps every feature to Chroma reference IDs
  (screenshot/video filenames, descriptions and contact sheets from
  `outputs/chroma-evidence-index.json`), Spotium screenshot(s), comparison notes, identified
  discrepancy, fix and remaining differences. Every target has at least one fixed render; there are
  no unreachable **settings pages**.
- **Key corrections from rendered inspection:** Font black-screen/layout loop; hidden restart bar
  now floats on the navigation controller and shows distinct-identifier counts; detached-holder page
  callbacks fixed across pages; missing `0x37F200` default swatch and missing Timing Delay row;
  Dots checkmark style and duplicate pill row; AI preview/live likely row; live vs restart
  bookkeeping across lock/Home/Search/Library/tab bar/vibrations/AI; clipped captions on Backup and
  Add a Tab; truncated Add a Tab icon labels replaced by an icon-only grid; empty-section hiding
  for Meanings and Lock-screen dependent rows.
- **Discrepancies not fixed / remaining:** Spotium green accent and system fonts vs Chroma assets;
  ten accent presets vs five-plus-multicolour; only top-edge/touch glass controls; four mutually
  exclusive checkmark styles vs independent switches; wider option sets in Home/Search/Library/
  Tab bar/Add a Tab; no Fade / Artist under title controls; missing Alphabet picker; negative
  lyrics delay not supported; Plus shader/font/translation/ambient/recap items unavailable.
- **Unavailable screens:** full Spotify player, Home feed, Search, Library, lock screen, Dynamic
  Island/Control Center/CarPlay, live tab bar/mini-player and all Plus/server screens are not
  reachable without a usable Spotium IPA. Chroma references showing those in-Spotify surfaces were
  therefore not compared against rendered Spotium captures. iOS 18.6 was not booted/captured.
- **No pixel-perfect parity is claimed.** Comparisons cover rendered settings-page layout,
  hierarchy, surfaces, typography, controls, previews and restart indication with stub sample data.

## D. Functional improvements

Concrete shipped-source changes (all compiled into the tweak package and rendered by the harness):

1. **Responsive look layer** (`Settings/SGLook.{h,m}`, `Settings/SGModPage.{h,m}`): bounds-based
   `layoutSubviews` for pills, swatches, choices, switch cards, icon grid, preview cards and
   restart bar; removed hardcoded 320pt/inset-20 frames; card-coloured hosts; wrapped captions;
   added `SGLookHeroPreview`, `SGLookLyricPreview`, `SGLookSwitchRowInfo`.
2. **Restart correctness** (`SGLook.{h,m}`, `SGModPage.{h,m}`, `LookPages.m`): `SGModRow.noRestart`;
   distinct per-row identifier tracking via `SGLookNoteRestartNeededFor`; count-sensitive titles
   ("1 change needs a restart" / "N changes need a restart"); bar hosted on the navigation
   controller's view; `viewWillAppear` restores the bar when returning from a pushed child page;
   real `SGRestartSpotify()` callback; pending identifiers cleared on launch.
3. **Live behavior corrections:** tab bar rows call `SGRRefreshTabBar()`; Home/Search/Library,
   lock-screen lyrics, timing, translation/pronunciation/furigana/meanings, AI likely row,
   vibrations and updates marked live/noRestart where the runtime already consumes them; info
   explanations added for vibrations/AI.
4. **Page refresh bug:** replaced detached `SGModPage *holder`/`__weak weakPage = holder` pattern
   with `__block __weak SGModPage *weakPage` assigned to the live page (`page`/`built`) across
   Accent, Glass, Checkmarks, Lyrics Style/Timing/Translations/Meanings and AI pages, so controls
   actually update the visible UI.
5. **Font page** (`Shared/Fonts/FontImport.m`): fixed black-screen/layout loop by fitting header
   only on width change, rebuilding footer only on text change; accent tint; dot checkmark style;
   `<math.h>`; inset preview card.
6. **Feature completion within available evidence:** accent default `0x37F200` preset; checkmark
   Dots style propagated to `SGModPage`/Font page; real `SGLyricsDelayRow` on Timing page; tab bar
   refresh callback; empty-section hiding for dependent rows; icon-only responsive Add a Tab icon
   grid with accessibility labels and hero preview; AI two-row preview with Off/On pills and live
   Include likely AI row; lock-screen restart intro removed; backup/AI/updates previews rebuilt.
7. **Preference hygiene** (`Shared/LookExtras/SGLookPrefs.h`): removed duplicate unused lyric key
   strings; `SGKeyLyricsTranslationOn` / `SGKeyLyricsPronunciationOn` now alias the live redesign
   keys (`spotifyglass.redesign.lyricsTranslation` / `...lyricsPronunciation`), preventing silent
   preference drift; all keys remain `spotifyglass.*` so backup/reset sweep them.
8. **Harness/product-facing evidence:** added `harness/phase14` real-source simulator harness,
   51 host helper checks, 21 simulator interaction cases and static/audit tests; updated the
   eventual device checklist with 22-target steps.

Preserved safeguards: Core reads of glass keys remain string literals (`Core` cannot import
`Settings`); Liquid Glass APIs remain capability-gated with iOS 18 fallback; no expensive work was
added to the main thread; no private Spotify API assumptions were added to the look layer.

## E. Test results

Exact commands, exit codes and counts are recorded in `outputs/phase14-test-results.md`.

| Check | Exit | Result |
|---|---:|---|
| `cd tweak && THEOS=$HOME/theos env -u MAKELEVEL gmake clean package` | 0 | Package built (arm64 package) |
| `sh harness/phase14/test.sh` (helper + static + 19 sim cases) | 0 | 51 helper checks, 8/8 static tests, 21/21 simulator cases |
| `sh harness/sleep-timer/test.sh` | 0 | 0 failures on booted iOS 26.3 simulator |
| `sh harness/phase13/test.sh` | 0 | 78 checks, 7/7 tests |
| `sh harness/phase12/test.sh` | 0 | 12/12 tests |
| `sh harness/phase10/test.sh` | 0 | 26/26 tests |
| `sh harness/phase11/test.sh` | 0 | 9/9 tests |
| `sh harness/phase7/test.sh` | 0 | 13/13 tests |
| `sh harness/phase8/test.sh` | 0 | Passed after matrix regeneration (first run failed on stale matrix) |
| `sh harness/phase9/test.sh` | 0 | 12 checks OK |
| `sh harness/pixie/test.sh` | 0 | 20/20 tests |
| `sh harness/vitrine/test.sh` | 0 | 5/5 tests |
| `sh harness/compat/test.sh` | 0 | 38 host checks, 0 failed; static OK; sim binary built |
| `python3 scripts/branding-audit.py --self-test` / `--quiet` | 0 / 0 | 11 cases passed / passed after resolving two harness path literals |
| `sh harness/safari/test.sh` | 0 | 0 failures |
| `sh harness/regression/test.sh` | 0 | 7,506 checks, 0 failures |
| `sh scripts/check-layers.sh` | 0 | Pass |
| `python3 scripts/validate-docs.py` | 0 | Pass |
| `python3 scripts/generate-feature-matrix.py --check` | 0 | Up to date (85 IDs) |
| `python3 scripts/validate-chroma-evidence.py` | 0 | OK (307 screenshots, 31 clips, 403 records, 85 IDs) |
| `python3 scripts/verify-source-foundation.py` | 3 | BLOCKED (expected, fail-closed) |
| `python3 scripts/verify-foundation.py outputs/Spotium-v4-test.ipa` | 4 | Rejected already-built artifact (expected) |
| `python3 scripts/verify-ipa.py outputs/Spotium-v4-test.ipa --require-pixie` | 1 | 25 PASS / 4 FAIL (`plist.overlay`, `pixie.engine`, `pixie.injection`, `pixie.notices`) |

**Skipped/not run:** optional `harness/pixie/test-build.sh`; compat simulator runtime scripts
(`run_sim.sh`/`tabbar_sim.sh`); iOS 18.6 boot/render; full Spotium simulator/device run (blocked);
physical-device tests (not permitted).

**Sleep-timer gap:** resolved as environmental. The harness requires a booted simulator
(`xcrun simctl spawn booted`); after booting iPhone 16e iOS 26.3 the unmodified harness passed with
0 failures. No product/harness fix was needed for exit 148; the distinction between Phase 13's
environmental failure and product behavior is preserved.

## F. Foundation gate

Re-evaluated without modifying `scripts/verify-foundation.py`, `verify-source-foundation.py`,
`verify-ipa.py`, `verify-preflight.py` or `pipeline.sh`:

- **`verify-source-foundation.py`: BLOCKED, exit 3.** Chroma 1.2 foundation completeness is
  10/77 features complete (67 remain) and there is no source-built candidate IPA.
- **`verify-foundation.py outputs/Spotium-v4-test.ipa`: exit 4.** The existing test IPA is an
  already-built Spotium output (not a Chroma foundation); policy rejects it.
- **`verify-ipa.py outputs/Spotium-v4-test.ipa --require-pixie`: exit 1.** 25 PASS / 4 FAIL:
  `plist.overlay` (MusicHapticsSupported missing), `pixie.engine` (missing
  `SpotifyAudioProbe.dylib`), `pixie.injection` (missing load command), `pixie.notices` (missing
  notices). `entitlements.main` passes.
- **Root cause/required dependency:** an authorized, source-carrying Chroma foundation for Spotify
  9.2.4 (or equivalent documented authorization/source), plus the listed Pixie/overlay artifacts for
  the existing test IPA. The clean Spotify 9.2.4 reference is refused by v4 policy; Chroma 1.2.0/
  1.3.0 artifacts are compiled-only. Phase 13/14 changes do not affect or weaken the gate; no
  candidate IPA was generated and no version expectations were altered.

## G. Documentation and evidence

Created:

- `outputs/phase14-completion-report.md` (this A–I report)
- `outputs/phase14-feature-audit.json` (22 individual audits + summary)
- `outputs/phase14-visual-comparison.md` (22 reference-to-screenshot mappings and comparisons)
- `outputs/phase14-test-results.md` (exact commands, exits, counts, skipped tests)
- `outputs/phase14-known-limitations.md` (scope, blockers, missing capabilities, gaps)
- `outputs/phase14-screenshots/` (new clearly named simulator captures: pre-fix and fixed renders,
  state captures, simulator home)
- `harness/phase14/{build.sh,main.m,stubs.m,phase14_prefs_main.m,test_sim.py,test_phase14.py,test.sh}`

Updated:

- `outputs/phase8-chroma-disposition.json` — added separate `phase14_*` fields and summary; all
  Phase 7/8/13 fields preserved.
- `scripts/generate-feature-matrix.py` and regenerated `docs/research/feature-matrix.md` — added a
  separate "Phase 14 targets (22) — rendered audit results" section and Phase 14 reading note;
  Phase 13 section/history retained.
- `docs/development/testing.md` — Phase 14 checks, harness table row, 5–14 device-verification
  wording, and the unexecuted Phase 14 device verification checklist.
- `docs/research/verification-status.md` — Phase 14 evidence levels/results and Phase 14 section.
- `docs/user/known-issues.md` — simulator-vs-device status, Phase 14 results and evidence wording.
- `docs/user/settings-reference.md` — checkmark Dot style, accent default/presets, lyric key names,
  live/restart behavior, named look-bar text, remaining gaps.
- `docs/research/chroma-parity.md` — Phase 14 summary and separate status-field note.
- `docs/architecture/settings-and-preferences.md` — Phase 14 look-layer architecture fixes.
- `README.md` — simulator screenshot scope and Phase 14 report/suite links.

Preserved: historical Phase 7/8/13 reports, baseline statuses, Chroma reference material and
licensing/NOTICE files.

## H. Remaining work (prioritized)

1. **Foundation authorization (P0, blocked):** obtain an authorized buildable Chroma 9.2.4
   foundation/source or documented equivalent; resolve the `plist.overlay` and Pixie artifacts.
   Then rebuild through the fail-closed pipeline and sign for device testing.
2. **Full-app simulator/device verification (P0):** run all 22 targets inside Spotify 9.2.4 on a
   physical device using the new checklist; verify real runtime hooks (accent sampling, glass
   materials, fonts, karaoke, lock-screen swap, stats logging, AI flags, update network, backup file
   pickers/reset, tab routing, Home/Search/Library relayouts, sleep timer/pause/audio fade, haptics).
3. **Implement remaining reference options where APIs/evidence allow (P1):** Tab bar Fade and
   mini-player Artist under title controls/hooks; Lyrics Alphabet picker; negative lyrics delay
   (-1s..+1s); higher-fidelity option sets for Home/Search/Library/Tab bar/Add a Tab; richer
   checkmark/badge options; iOS 18 rendered verification.
4. **UI/behavior polish (P2):** decrement/clear restart count when a setting is changed back before
   restart (or document exact reference behavior); live Font preview subtitle; live mini-player
   style refresh; reference styling accents/icon-source picker; settings search simulator test.
5. **Unavailable capabilities (P2, not fabricated):** Plus shader/font store, Gemini translation,
   ambient sounds/recaps, Colour behind Top picks, background Music Haptics, wider Plus glass.
6. **Test maintenance (P2):** optionally rerun compat simulator scripts on iOS 18.6/26.3 and the
   temporary Pixie build; fold `harness/phase14` into routine regression runs.

## I. Overall assessment

The levels below are distinct and are not collapsed into a single completion percentage:

- **Source implemented:** 22/22 targets have real Spotium source entry points, persistence and
  runtime wiring or documented pure logic. Phase 14 fixed concrete defects in the shared look layer
  and 14 feature pages, and removed duplicate lyric preference keys. Source presence alone is not
  counted as success.
- **Host tested:** 22/22 are covered by host/static checks (`harness/phase14`: 51 helper checks,
  8/8 static/audit tests; plus Phase 7–13, Pixie, Vitrine, compat and regression suites all
  passing, including 7,506 regression checks).
- **Simulator tested:** all 22 targets have rendered settings pages on iPhone 16e iOS 26.3 across
  21 distinct pages; 21/21 interaction cases pass over 14 distinct pages (controls, stored values,
  restart bookkeeping/bar, live rows, Add a Tab flow, action callbacks, relaunch persistence). The
  other 7 pages (lyrics style, meanings, pronunciation, translations, stats, search, library) were
  rendered/static-checked but were not individually interacted with in `test_sim.py`. **CH-MP-13** additionally passes the real backend sleep-timer
  harness on the same simulator with 0 failures. **SDK-only iOS 18.6 was not booted/rendered.**
- **Physically device tested:** **0/22.** No signed build, install or device operation happened.
- **Visually compared:** 22/22 targets had rendered **settings pages** compared against curated
  Chroma reference records (2–3 mapped reference IDs per target; the audit's broader matching
  `visual_evidence` list is a candidate evidence set, not all individually compared), with
  discrepancies and fixes documented; comparisons are not pixel-perfect and exclude
  in-Spotify/player/lock-screen/tab-bar surfaces.
- **Verified (Phase 14 result):** **1/22 — CH-MP-13 sleep timer, simulator-harness scope only.**
  **21/22 `incomplete`** (settings UI and controls verified in the harness; full Spotify runtime and
  device unverified; specific reference sub-features missing).
- **Blocked:** full Spotium build/simulator/device execution and IPA verification remain blocked by
  the fail-closed foundation gate (authorized Chroma 9.2.4 foundation absent; existing test IPA
  fails `plist.overlay` and three Pixie checks). No gate was weakened and no substitute IPA was
  produced.
- **Not verifiable in this environment:** Chroma Plus/server/proprietary shaders/fonts/ambient/
  Gemini/recaps, background Music Haptics, real Spotify 9.2.4 runtime behavior, audio/haptic output,
  lock screen/Dynamic Island/Control Plane surfaces, physical iOS 18 hardware, and all device-only
  behavior.

**Bottom line:** Phase 14 turned the Phase 13 settings look and feature pages from source-only
claims into actually rendered, interactively exercised simulator UI with real fixes and expanded
regression evidence, resolved the sleep-timer verification gap honestly, and preserved the
fail-closed foundation gate. It did **not** achieve full Chroma parity or full Spotium runtime/device
verification; those remain blocked or incomplete as detailed above.
