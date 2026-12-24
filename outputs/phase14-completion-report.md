# Spotium v4 — Phase 14 completion report (full Chroma reconstruction pass)

Date: 23 December 2026. Working tree only. No commit, push, tag, release, publish, signing,
install or physical-device operation was performed. Paths are relative to the repository root
unless stated otherwise.

This pass responds to the rejection of the earlier Phase 13/14 simulator look ("the current
Spotium tweak looks nothing like Chroma"). It reconstructs the Chroma settings experience from the
reference evidence, audits all 85 Chroma feature IDs, adds an explicit testing/production update
channel boundary and reruns the suites. The earlier verification report is preserved verbatim at
`outputs/phase14-earlier-verification-completion-report.md`; earlier capture artifacts remain in
`outputs/phase14-screenshots/`.

**Scope warning:** the full Spotium app still cannot be built or launched because the foundation
gate is blocked and no authorized decrypted/buildable foundation IPA exists. New visual evidence
comes from the standalone iOS 26.3 simulator harness `harness/phase14`, which links real shipped
settings sources with Spotify/network stubs and a mock live dock. It is **not** a run of the
tweak inside Spotify. No feature is verified on a physical device or in Spotify 9.2.4. No
completion percentage is claimed.

## A. Baseline

Recorded for this pass before its edits:

- **Git:** branch `main`, HEAD `031be5df5f3bf26ee40dfbaf43b6d5c4eaed1716`. Remotes unchanged:
  `pweevee` → `https://github.com/codeboy2012/PwEevee.git`, `spotium` →
  `https://github.com/codeboy2012/Spotium.git`, `upstream` → `https://github.com/skopevoj/spoti.pw.git`.
  No history, remote, license, attribution or reference asset was rewritten or removed.
- **Working tree:** uncommitted changes from the earlier Phase 13/14 passes plus this pass.
  Unrelated pre-existing changes were preserved. All changes remain uncommitted.
- **Environment:** macOS 26.7.3 (`x86_64`), Xcode 26.3 (17C529), Theos at `$HOME/theos`. Booted
  simulator: iPhone 16e, iOS 26.3, UDID `8DAE7A45-D729-4B0B-8798-F5EF893A55B2`, captures
  390x844 pt. iOS 18.6 simulator `AF90B292-A486-4A33-8A67-E54E18E1CBDC` remains shutdown and was
  not rendered. `gh` is unavailable; `git ls-remote` to the temporary repository printed no refs.
- **References inspected:** `outputs/chroma-evidence-index.json` (307 screenshots, 31 videos, 13
  WebP stills, 403 records), `outputs/chroma-contact-sheets/` (all 15 sheets),
  `outputs/phase8-chroma-visual-comparison.md`, `outputs/phase8-chroma-functional-comparison.md`,
  `docs/research/feature-matrix.md` (85 IDs), `outputs/phase8-chroma-disposition.json`,
  `outputs/phase13-completion-report.md`, `outputs/phase14-visual-comparison.md`, the earlier
  `outputs/phase14-screenshots/`, and the rendered simulator pages themselves.
- **Architecture inspected:** `Settings/SGLook.{h,m}`, `Settings/SGModPage.{h,m}`,
  `Settings/SGPageStyle.{h,m}`, `Shared/LookExtras/SGLookPrefs.{h,m}`, `App/LookPages.{h,m}`,
  `Redesigned/Kit/SGRAccent.{h,x}`, `Redesigned/Navbar/TabPicker.m`,
  `Shared/Fonts/FontImport.m`, `Shared/ListeningStats/ListeningStatsPage.m`,
  `Shared/AIContent/AIContent.m`, `App/About/Update.{h,m}`, the update UI and the package/Makefile.
- **Baseline appearance (rejected):** the earlier `outputs/phase14-screenshots/` showed a generic
  dark settings app with a green accent (`#37F200`/`#1ED760`), full green gradient hero cards,
  green switches and a green restart button, white/default chevrons and ticks, a 10-colour
  two-row green-tinted swatch grid, a standard text/chevron Back item, left-aligned accent-washed
  lyric preview, and no live Spotify mini-player/tab-bar context under the page. It did not
  reproduce Chroma's rose-red default accent, blue actions, neutral near-black mock preview
  cards, spaced uppercase headers, circular glass Back button, grey pills, or the live dock and
  restart-banner placement. The reusable settings layer compiled, but its styling primitives and
  page layout did not reproduce Chroma's hierarchy and surface treatment.
- **Baseline foundation state:** `verify-source-foundation.py` BLOCKED exit 3 (10/77 complete, 67
  remain, no candidate IPA); `verify-foundation.py outputs/Spotium-v4-test.ipa` exit 4;
  `verify-ipa.py outputs/Spotium-v4-test.ipa --require-pixie` exit 1 with `plist.overlay` and the
  three Pixie failures. Unchanged.
- **Temporary testing repository audit baseline:** product source had no update endpoint pointing
  at `codeboy2012/spotium`, but `Shared/Pixie/PixieSettings.m` contained a production build-
  instructions link to `https://github.com/codeboy2012/Spotium` (case-insensitively the same
  repository name as the temporary repo), and there was no build-time channel abstraction in
  update code. `.github/workflows` existed from earlier history; no Actions, forking, releases or
  test-IPA distribution was used or enabled.

## B. UI reconstruction

The Chroma experience was reconstructed as reusable look primitives and applied across the
Phase 13 pages. Full reference mapping, before/after findings and remaining discrepancies are in
`outputs/phase14-chroma-visual-comparison.md`; new simulator renders are in
`outputs/phase14-simulator-evidence/` (21 distinct pages + restart-state render + `manifest.json`).

**Screens and surfaces reconstructed (22 Phase 13 targets):** Accent colour / restart state,
Liquid Glass controls, Checkmarks and badges, App-wide font, Listening stats, AI content marker,
Updates / What's New, Backup & reset, Lyrics style, Timing, Translations, Pronunciation, Meanings,
Lock-screen lyrics, Home, Search, Library, Tab bar & mini player, Add a Tab, Sleep timer,
Vibrations & Music Haptics, and the shared Chroma Settings look (evidenced on the Accent, Home and
Glass renders instead of a separate page). New render files:
`outputs/phase14-simulator-evidence/spotium-<page>-reconstruction-ios26.3.png` for `accent`,
`glass`, `checkmarks`, `lyrics-style`, `timing`, `translations`, `pronunciation`, `meanings`,
`lock`, `home`, `search`, `library`, `tabbar`, `updates`, `backup`, `sleep`, `vibrations`, `ai`,
`addtab`, `font`, `stats`, plus `spotium-accent-restart-reconstruction-ios26.3.png`.

**Reference mapping:** every page maps to Chroma contact sheets and evidence IDs in
`outputs/phase14-simulator-evidence/manifest.json` and the visual comparison (for example
`CH-ODS-039..044, 271..273` and `03-appearance-01.jpg` for Accent/Glass, `CH-ODS-056` for Font,
`CH-ODS-088, 098..102, 293..294` for Pronunciation, `05-tab-bar-01.jpg` for Tab bar/Add a Tab,
`07-lyrics-01.jpg` for lyric pages, `12-home-search-library-01.jpg` for Home/Search/Library,
`14-vibrations-lock-screen-01.jpg` for Lock screen/Sleep/Vibrations, `15-privacy-ai-labs-flags-01.jpg`
for AI). These are curated settings-page mappings, not frame-by-frame comparisons of every video.

**Reconstruction changes:**

- **Colour system:** `SGLookAccent()` defaults to rose-red `#FF375F` and reads the stored redesign
  accent; `SGLookBlue()` (`#0A84FF`) drives actions, chevrons, ticks, links and the Restart button;
  `SGRAccent.x` default and picker fallback changed from green to `#FF375F`; accent-washed
  gradient cards were removed. Accent presets are one six-colour row (rose-red default, pink,
  green `#1ED760`/`#37F200`, purple, blue, amber) with white selection ring/check.
- **Cards and typography:** pure-black page backgrounds, near-black `#1C1C1E` inset cards, warm
  orange/rose/violet cover art, 11pt spaced uppercase grey headers and captions, 15pt/12pt body
  text, hairline borders and 14pt mock preview corners.
- **Hero preview:** rebuilt as a compact mock Spotify screen (round back chip, title, warm art,
  title/subtitle, accent badge, inset setting row with accent switch), replacing the large gradient
  card.
- **Lyric preview:** centred near-black sample with bold white active line, short accent
  underline and grey secondary text, replacing the left-aligned accent-washed card.
- **Controls and navigation:** look-mode switches use the rose-red accent (including standard
  `SGSwitchRow` and sliders); segmented pills use a dark track, neutral grey selected pill and
  white text; page chevrons, Font choices/actions and options ticks are blue; the back control is
  a single round white-chevron bar button (glass on iOS 26 via capability-gated system material);
  the restart bar floats above the live mini-player/tab bar using the new `SGBarsHeight()` helper
  and has a blue `Restart` pill.
- **Dock context in harness:** `harness/phase14/main.m` now provides a 46pt mock mini-player
  (`Focus`, warm art, transport controls) plus a five-item tab bar with the real
  `NowPlaying_BarPageImpl` class marker, so `SGBarsHeight()`, `SGInsetForBars()` and restart-bar
  placement match the reference composition. The total bottom inset is 112pt + safe area.
- **Other surfaces:** Listening stats uses rose chart bars and neutral segmented pills; AI badge
  text is white; Add-font and Add a Tab actions are blue.

**Evidence and remaining discrepancies:** rendered screenshots were inspected directly (Accent,
restart state, Glass, Checkmarks, Home, font, stats and others) and show the reconstructed
hierarchy with a clean dark grouped look. Remaining gaps are explicit: the dock is a mock, not
Spotify's live UI; real Spotify Home/Search/Library/player/lyrics/lock-screen surfaces and Liquid
Glass materials are not rendered; typography, tracking, padding and tick glyphs are approximate;
animations/page transitions (CH-MI-21) are absent; functionality behind Plus/server/authorization
is not implemented. **Not pixel-perfect parity is claimed**, and no runtime/device parity is
claimed.

## C. Full feature audit

All 85 Chroma IDs are audited individually in `outputs/phase14-full-feature-audit.json` (generated
by `scripts/generate-phase14-full-audit.py` from the preserved Phase 8 disposition data). Each
record includes ID, name, Chroma evidence, existing Spotium implementation and paths, current
status, required UI/runtime, dependencies, API availability, licensing/provenance constraints,
difficulty, testability, Phase 14 action, final disposition and remaining gaps. The
dependency-ordered continuation plan for every ID is
`outputs/phase14-feature-implementation-plan.md`. Historical Phase 8/13 statuses and the earlier
22-entry `outputs/phase14-feature-audit.json` were preserved.

Final disposition counts (85 IDs, no completion percentage):

| Final disposition | Count | IDs |
|---|---:|---|
| `reconstructed_settings_ui_simulator_verified_spotify_runtime_unverified` | 20 | CH-AC-02, CH-AC-04, CH-AC-05, CH-AC-13, CH-AC-17, CH-DA-04, CH-DA-07, CH-EI-07, CH-LS-01, CH-LS-03, CH-LS-04, CH-LS-05, CH-LS-06, CH-MI-03, CH-MI-06, CH-MI-07, CH-MI-08, CH-MI-09, CH-MI-10, CH-MP-14 |
| `implemented_and_simulator_harness_verified_spotify_runtime_unverified` | 1 | CH-MP-13 |
| `partially_implemented_plus_testing_channel_boundary_spotify_runtime_unverified` | 1 | CH-EI-06 |
| `partially_implemented_settings_search_present_spotify_runtime_unverified` | 1 | CH-MI-05 |
| `partially_implemented_source_host_tested_spotify_runtime_unverified` | 23 | CH-AC-06, CH-AC-07, CH-AS-05, CH-EI-01, CH-EI-02, CH-EI-03, CH-EI-04, CH-EI-10, CH-EI-11, CH-LS-02, CH-LS-07, CH-LS-08, CH-MI-01, CH-MI-11, CH-MI-12, CH-MI-13, CH-MI-15, CH-MI-20, CH-MP-01, CH-MP-03, CH-MP-04, CH-MP-06, CH-MP-12 |
| `implemented_source_host_tested_spotify_runtime_unverified` | 4 | CH-AC-03, CH-EI-09, CH-MI-02, CH-MP-05 |
| `not_implemented_reconstructable` | 5 | CH-DA-06, CH-EI-05, CH-MI-16, CH-MI-19, CH-MI-21 |
| `not_implemented_unknown_evidence` | 3 | CH-MI-17, CH-MI-18, CH-MP-07 |
| `blocked_authorization` | 14 | CH-AC-01, CH-AC-09, CH-AC-10, CH-AC-11, CH-AC-12, CH-AS-01, CH-AS-02, CH-AS-03, CH-AS-04, CH-DA-03, CH-DA-05, CH-EI-08, CH-LS-09, CH-MI-04 |
| `blocked_missing_source` | 10 | CH-AC-08, CH-AC-14, CH-AC-15, CH-AC-16, CH-DA-02, CH-MP-02, CH-MP-08, CH-MP-09, CH-MP-10, CH-MP-11 |
| `blocked_incompatible_with_current_target` | 3 | CH-DA-01, CH-LS-10, CH-MI-14 |
| **Total** | **85** | all IDs audited |

Notable honest findings: 23 existing hooks/pages remain source/host only and need device
verification and option completion; 5 clean-room reconstructable features (profile page, app
language, podcasts/audiobooks, local problem report, transitions/polish) were not built in this
pass; 3 IDs lack sufficient evidence; 14 need authorization/Plus/server contracts; 10 lack
authorized source/assets; 3 target Spotify 9.2.8+ and are incompatible with 9.2.4. No fake
server substitution, invented Spotify API, Chroma binary or proprietary asset was added.

## D. Implementations

Phase 14 source changes in this pass (all uncommitted working-tree edits):

1. **Chroma look primitives** — `tweak/Sources/Settings/SGLook.h/.m`: `SGLookBlue()`, rose-red
   `SGLookAccent()` default `#FF375F`, removed `addCardGradient` washes, new `SGLookArtTile`,
   compact `SGLookHeroPreview`, centred `SGLookLyricPreview`, preview card/caption layout,
   round glass back bar button (`sgLookBackTapped`), styled restart banner/blue Restart pill,
   swatch and pill styling.
2. **Page integration** — `tweak/Sources/Settings/SGModPage.m`: accent switches/slider tracks on
   look pages, blue chevrons/ticks, styled popup/choice rows and restart bar repositioning.
   `tweak/Sources/Settings/SGPageStyle.h/.m`: exposed `SGBarsHeight(UIView *)` and wired
   `SGInsetForBars`.
3. **Feature pages and defaults** — `tweak/Sources/App/LookPages.m`: accent fallback and
   six-colour preset row, green swatch explicit `#1ED760`, Updates page respects channel policy
   and hides Auto check in testing builds. `tweak/Sources/Redesigned/Kit/SGRAccent.x/.h`:
   default/fallback `#FF375F`. `tweak/Sources/Redesigned/Navbar/TabPicker.m`: blue Add Tab action.
   `tweak/Sources/Shared/Fonts/FontImport.m`: blue Add font, ticks and table tint.
   `tweak/Sources/Shared/ListeningStats/ListeningStatsPage.m`: accent chart, neutral segmented
   pills. `tweak/Sources/Shared/AIContent/AIContent.m`: white badge text.
4. **Update/testing channel boundary** — new `tweak/Sources/App/About/UpdateChannel.h/.m`
   (compile-time channel; production owns the PwEevee URL macro, testing disables update checks
   and returns no endpoint, unknown/mistyped channels fail closed; temp raw base compiled only
   with both `SG_UPDATE_CHANNEL=testing` and `SG_ENABLE_TESTING_RESOURCES=1`). `tweak/Sources/App/About/Update.m` honours the boundary and
   fixes the retry flag on failure. `tweak/Sources/App/About/About.h`, `tweak/Makefile`:
   documented flags with production defaults. `tweak/Sources/Shared/Pixie/PixieSettings.m`: build-
   instructions link moved from `codeboy2012/Spotium` to the production `codeboy2012/PwEevee`
   repository so no production UI points at the temporary repository.
5. **Harness and tests** — `harness/phase14/main.m`: mock live mini-player/tab-bar dock and
   `lookAccent`/`dock`/`restartBarAboveDock` log line. `harness/phase14/update_channel_main.m`:
   host tests for four channel configurations. `harness/phase14/{build.sh,test.sh}`: channel
   source compiled into harness/host builds. `harness/phase14/test_phase14.py`: updated
   header/font expectations and added static checks for the reconstruction and channel boundary
   (9 static tests). `harness/phase14/test_sim.py`: added default-accent-red and
   back-button-returns-to-root cases and restart-above-dock/accent/state checks (23 cases).
6. **Audit/evidence tooling** — new `scripts/generate-phase14-full-audit.py`; new
   `outputs/phase14-full-feature-audit.json` (85 records); new 22-capture simulator evidence
   folder with manifest; `scripts/branding-audit.py`: narrow historical-reference allow rules for
   the new Phase 14 generator and harness (existing audit behavior/self-tests unchanged).

No extra 85-ID runtime features were claimed beyond the 22 targets plus the channel boundary;
unimplemented sub-features remain documented in the audit and plan rather than represented by
placeholder rows.

## E. Testing

Exact commands, exit codes and outputs are recorded in `outputs/phase14-test-results.md`. This
pass reran the full regression set; suites affected by post-suite edits (package, Phase 14 full,
branding, regression, docs, matrix validation, layer check) are rerun at the end of the pass.
Summary of the runs on this working tree:

| Check | Exit | Result |
|---|---:|---|
| `cd tweak && THEOS=$HOME/theos env -u MAKELEVEL gmake clean package` | 0 | Built `tweak/packages/com.spotipw_3.6.2_iphoneos-arm.deb` (arm64, unsigned) |
| `sh harness/phase14/test.sh` (full) | 0 | 51 helper checks, 9/9 static tests, 23/23 simulator cases |
| `sh harness/phase14/test.sh` with `PHASE14_SKIP_SIM=1` | 0 | 51 helper checks, 9/9 static tests, channel host checks |
| `sh harness/sleep-timer/test.sh` (booted iOS 26.3 simulator) | 0 | 0 failures |
| `sh harness/phase13/test.sh` | 0 | 78 helper checks, 7/7 tests |
| `sh harness/phase12/test.sh` | 0 | 12/12 tests |
| `sh harness/phase10/test.sh` | 0 | 26/26 tests |
| `sh harness/phase11/test.sh` | 0 | 9/9 tests |
| `sh harness/phase9/test.sh` | 0 | Phase 9 checks OK (12 checks) |
| `sh harness/phase8/test.sh` | 0 | Passed (41 docs at the time, matrix up to date, branding self-test 11/11) |
| `sh harness/phase7/test.sh` | 0 | 13/13 tests |
| `sh harness/pixie/test.sh` | 0 | 20/20 tests |
| `sh harness/vitrine/test.sh` | 0 | 5/5 tests |
| `sh harness/compat/test.sh` | 0 | 38 host checks, 0 failed; static OK; sim binary built |
| `sh harness/safari/test.sh` | 0 | 0 failures |
| `sh harness/regression/test.sh` | 0 | 7,544 checks, 0 failures |
| `python3 scripts/branding-audit.py --self-test` / `--quiet` | 0 / 0 | 11 cases passed / passed after narrow allow rules |
| `sh scripts/check-layers.sh` | 0 | Pass |
| `python3 scripts/validate-docs.py` | 0 | Pass (maintained docs updated; run again after new docs) |
| `python3 scripts/generate-feature-matrix.py --check` | 0 | Up to date (85 IDs) |
| `python3 scripts/validate-chroma-evidence.py` | 0 | OK (307 screenshots, 31 clips, 403 records, 85 IDs) |
| `python3 scripts/verify-source-foundation.py` | 3 | BLOCKED (expected, fail-closed) |
| `python3 scripts/verify-foundation.py outputs/Spotium-v4-test.ipa` | 4 | Rejected already-built artifact (expected) |
| `python3 scripts/verify-ipa.py outputs/Spotium-v4-test.ipa --require-pixie` | 1 | 25 PASS / 4 FAIL (`plist.overlay`, `pixie.engine`, `pixie.injection`, `pixie.notices`) |

Failures encountered during this pass and resolution: the branding audit initially exited 1 on
37 Chroma/PwEevee mentions in the new generator/harness files; fixed with narrow allow rules
(mirroring earlier Phase harness rules), then self-test and audit passed. The sleep-timer suite
passed on the booted simulator; no product fix was needed. **Not run / unavailable:** full
Spotium simulator or device run (foundation blocked), physical-device tests (not permitted),
iOS 18.6 boot/render, optional `harness/pixie/test-build.sh`, compat simulator runtime scripts.

## F. Testing repository

`outputs/phase14-testing-repository-audit.md` contains the complete source/script/API/update/docs
audit, production-isolation results, manual GitHub settings checklist and the exact seven-step
migration. Key results:

- **Integration point:** one compile-time-gated testing resource base in
  `tweak/Sources/App/About/UpdateChannel.m` (`https://raw.githubusercontent.com/codeboy2012/spotium/main/`),
  compiled only when `SG_UPDATE_CHANNEL=testing` and `SG_ENABLE_TESTING_RESOURCES=1`; otherwise the
  literal is absent from the binary and the function returns `nil`.
- **Production isolation:** production defaults to PwEevee releases; testing builds disable update
  checks and return `nil` endpoint/status `"disabled in testing build"`; unknown/mistyped channels
  fail closed with update checks disabled and no endpoint. Host verification passed for production,
  testing, testing+resources and unknown configurations. `PixieSettings.m` was changed from a `codeboy2012/Spotium` link to the
  production PwEevee repository so no production UI points at the temporary repo.
- **Restrictions honoured:** no GitHub Actions enabled or added, no workflow depends on Actions,
  no forking enabled or used, no release/test IPA published, no automatic test-build install, no
  repository content created/pushed/renamed/deleted, no remote changed. Existing
  `.github/workflows/` files remain untouched and require Actions to stay disabled in repository
  settings.
- **Verification limits:** `gh` is unavailable; `git ls-remote` printed no refs (exit 0), which
  does not prove repository visibility or settings. GitHub web UI must confirm public visibility,
  Actions disabled, forking disabled and no releases.
- **Migration:** establish the official repository; transfer source/history without rewriting
  history; update production repository identifiers; update update manifests/endpoints; remove
  temporary repository references from production code; verify isolation again (all channel
  tests, branding, docs, matrix, regression, source/product grep); remove the temporary repo only
  when explicitly authorized.
- **Open risk:** the existing local remote `spotium` points to `codeboy2012/Spotium.git`, which is
  case-insensitively the temporary repo name; left unchanged for preservation. Resolve explicitly
  during migration and do not push to it during controlled testing.

## G. Foundation

Gate re-evaluated without modification or bypass:

- `python3 scripts/verify-source-foundation.py` → **exit 3 BLOCKED**: Chroma 1.2 foundation
  completeness 10/77 (67 remain), no candidate IPA. `verify-foundation.py
  outputs/Spotium-v4-test.ipa` → **exit 4**: already-built Spotium output, not a Chroma
  foundation. `verify-ipa.py outputs/Spotium-v4-test.ipa --require-pixie` → **exit 1** with
  25 PASS / 4 FAIL: `plist.overlay`, `pixie.engine`, `pixie.injection`, `pixie.notices`.
- **Root blockers:** no authorized, source-carrying Chroma foundation for Spotify 9.2.4 (or
  documented equivalent); existing test IPA lacks the MusicHapticsSupported plist overlay and
  Pixie engine/injection/notices. The clean Spotify 9.2.4 reference and compiled Chroma
  artifacts are refused by v4 policy. Expected versions were not changed, the gate was not
  weakened, and no misleading candidate IPA was generated.
- Phase 14 changes do not affect the gate. Full Spotium build, simulator launch, Spotify runtime
  testing and physical-device testing remain blocked until Wave 0 of the implementation plan is
  resolved.

## H. Documentation

Created in this pass:

- `outputs/phase14-completion-report.md` (this A–I report)
- `outputs/phase14-full-feature-audit.json` (85 IDs, required fields, summary counts)
- `outputs/phase14-feature-implementation-plan.md` (dependency-ordered plan + all 85 IDs)
- `outputs/phase14-chroma-visual-comparison.md` (new reconstruction comparison, 22 targets)
- `outputs/phase14-simulator-evidence/` (22 PNG captures + `manifest.json`)
- `outputs/phase14-test-results.md` (this pass's exact commands/results, earlier results preserved)
- `outputs/phase14-known-limitations.md` (this pass's limitations appended to preserved earlier list)
- `outputs/phase14-testing-repository-audit.md` (repository audit, isolation, migration)
- `outputs/phase14-earlier-verification-completion-report.md` and
  `outputs/phase14-earlier-verification-test-results.md` (verbatim preserved earlier-pass records)
- `scripts/generate-phase14-full-audit.py`, `harness/phase14/update_channel_main.m`

Updated: `scripts/branding-audit.py` (narrow allow rules); `outputs/test-results.md` and
maintained docs/matrix/README sections listed in the test-results/verification-status updates;
`tweak/Sources/...` and harness files listed in section D. Preserved unchanged: all Chroma
references, `outputs/chroma-contact-sheets/`, `outputs/chroma-evidence-index.*`,
`outputs/phase8-*`, `outputs/phase13-completion-report.md`, the earlier
`outputs/phase14-feature-audit.json`, `outputs/phase14-visual-comparison.md`,
`outputs/phase14-screenshots/`, LICENSE/NOTICE/attribution and Git history.

## I. Remaining work

Prioritized continuation (full detail in `outputs/phase14-feature-implementation-plan.md`):

1. **P0 — Foundation and device loop (blocked):** obtain authorized source foundation/Spotify
   9.2.4 candidate evidence; resolve `plist.overlay` and Pixie artifacts; build through the
   unmodified fail-closed pipeline; launch Spotium in the simulator; then run the device checklist
   for all 22 reconstructed settings pages and every hook-based feature. No runtime/device claims
   until this passes.
2. **P0 — Full-app simulator/device verification:** verify reconstructed look inside real Spotify
   (live mini-player/tab bar, glass materials, navigation, animations, lock screen, Home/Search/
   Library/player/lyrics surfaces), accent switching, fonts, karaoke, stats, AI flags, updates,
   backup/reset, tab routing, sleep timer/audio fade, haptics.
3. **P1 — Finish feasible gaps in existing features:** Alphabet Latin/Hangul picker and conversion
   (CH-LS-04); tab-bar Fade and artist-under-title hooks (CH-MI-06); Home/Search/Library extra
   options with verified hooks (CH-MI-08/09/10); Add a Tab browser/presets (CH-MI-07); fuller
   checkmark/badge marking (CH-AC-17); Vitrine settings search integration (CH-MI-05); update
   timeline only with authorized metadata (CH-EI-06); background haptics only if safe (CH-MP-14).
4. **P1 — Reconstructable local features:** CH-MI-21 transitions/polish, CH-MI-16 profile page,
   CH-MI-19 app language, CH-DA-06 podcasts/audiobooks, CH-EI-05 local problem report — capture
   first-hand reference, clean-room implementation, tests.
5. **P2 — Existing partials:** close recorded residual gaps for the 23 partial + 4 implemented
   IDs after device verification; fix iOS 18 rendering evidence.
6. **P2 — Blocked/unavailable:** 14 authorization/Plus/server IDs, 10 missing-source IDs, 3
   target-incompatible IDs and 3 unknown-evidence IDs stay documented, not fabricated.
7. **P2 — Migration/infra:** confirm GitHub repo settings (public, Actions off, forking off, no
   releases); keep testing and production channels isolated; complete the seven-step migration
   only when Spotium v4 officially launches and the owner explicitly authorizes repo removal.

**Verification levels (distinct, not collapsed into a percentage):**

- **Source implemented:** Chroma look reconstruction + channel boundary + updated tests are in
  source; 22 targets have source paths, 65 other IDs have recorded baseline/partial/blocked state.
- **Host/static verified:** all suites above passed (Phase 14: 51 helper checks, 9 static tests,
  7,544 regression checks, 0 failures, plus Phase 7–13, Pixie, Vitrine, compat, Safari, sleep
  timer, branding, docs, matrix, layers, evidence). Channel boundary verified in 4 host builds.
- **Simulator verified:** 22 new settings-page captures on iPhone 16e iOS 26.3; 23/23 harness
  interaction cases; sleep-timer backend 0 failures. **Not** a full Spotium run; iOS 18.6 not
  rendered.
- **Spotify runtime verified:** none (blocked by foundation gate).
- **Physical-device verified:** none (not permitted in this pass).
- **Visually compared:** reconstructed settings pages compared against mapped Chroma reference
  evidence; remaining discrepancies listed; **not pixel-perfect**.

**Bottom line:** Phase 14 now reproduces the Chroma settings design language and page composition
much more closely (rose-red accent, blue actions, neutral mock previews, round glass back button,
live dock composition, restart banner above the dock), audits all 85 IDs honestly, adds a
fail-closed testing/production channel boundary, and keeps the foundation gate strict. The full
Spotium tweak still cannot be built or run inside Spotify here, so runtime/device parity remains
unverified; the implementation plan prioritizes that unblock first.
