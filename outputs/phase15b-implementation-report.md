# Spotium Phase 15B implementation report

## Outcome

Phase 15B finished five independently testable improvements, closed two inconclusive
requirements with source evidence, re-verified the independent Metal shader renderer and kept the
foundation and IPA gates fail-closed.

All work is host-tested, static-tested, simulator-tested or package-built as stated below. No
Phase 15B behavior was run inside Spotify 9.2.4 or on a physical device. No IPA was signed,
installed, deployed, committed or pushed.

## Implemented and improved work

### CH-EI-05 — local problem and crash reports

The Spotium-owned diagnostic store writes JSON reports under the app's Documents directory. It
captures uncaught Objective-C exceptions when the local crash-report switch is on, lists and
deletes reports, and feeds the Mod Info problem-report page and share action.

Phase 15B fixed and hardened it:

- Path standardization uses `URLByStandardizingPath` through a helper, so the store compiles on
  both macOS host and iOS arm64.
- Report timestamps keep fractional seconds, and sorting uses an internal modification-time
  tie-breaker so reports created in the same millisecond order deterministically.
- Report lookup in the page accepts fractional and plain ISO-8601 timestamps.
- The pending-crash flag uses the Spotium-owned key `spotifyglass.pendingCrashReport`.
- Limits are 50 reports and 256 KB per report. Reserved filenames, symlinks, malformed JSON,
  wrong kinds and out-of-directory deletion are rejected.
- `SGProblemReportsPage()` is declared in `Shared/Diagnostics/SGProblemReportStore.h` and defined
  in `App/About/ProblemReports.m`, so the Shared ad-block settings page can open it without
  importing the App layer.

Server upload, account report history and Chroma service-side reporting remain unavailable.
24 host checks pass in `harness/phase15b/diagnostics_main.m`.

### CH-MI-19 — Spotium-owned app language

`Shared/Localization/SGLocalization.{h,m}` provides Automatic plus ten languages in the reference
order: English, Simplified Chinese, Dutch, French, German, Italian, Korean, Brazilian Portuguese,
Spanish and Vietnamese. Automatic resolves the preferred system language and falls back to English.
Every key used by Spotium-owned pages has a translation in all ten languages; unknown keys return
the key. 23 host checks pass, and all 74 unique keys used at 86 `SGLocalized` /
`SGLocalizedFormat` call sites in the shipped source resolve in the table. The new settings-search
and Pronunciation Alphabet labels are localized in all ten languages.

Spotium-owned pages that use the table: the Mod Info and About settings, Problem Reports, the
language picker, the look pages' labels and the ad-block diagnostic rows. Spotify-owned screens
still follow Spotify's locale, so the feature remains partial. A comment with the legacy product
name was removed from the localization header, and an incorrect format attribute was removed from
`SGLocalizedFormat`.

### CH-MI-05 — settings-wide search

New files `Settings/SGSearchIndex.{h,m}` and `App/SettingsSearch.{h,m}` add a settings-wide search
index and page:

- `SGSearchIndex` folds case and diacritics, splits tokens, matches all tokens across title,
  subtitle, page and section, and ranks title-prefix matches first, then title substring and
  word-prefix matches, then other matches. Ties break deterministically.
- `SGSearchIndex` precomputes folded fields per entry. A non-contiguous-match ranking bug found by
  the new simulator cases is fixed and covered by a host regression check.
- `SGModPage` exposes its sections and an optional `searchHandler`. The search page builds from
  the same `modSettingsRootSections` builder as Mod Settings (including the Appearance section),
  walks root rows and nested `SGModPage` sections up to level two, groups results by page path,
  opens the target page for page rows and nested results, and opens the owning root page for root
  switches.
- `App/ModSettings.x` now starts with a localized Search all settings row that opens the search
  page; the search title, hint, no-match text and group labels use `SGLocalized`.
- `App/SettingsSearch.m` and `Settings/SGSearchIndex.m` are compiled into the Phase 14 simulator
  harness, where five fixture cases exercise the real search page.

16 host checks pass in `harness/phase15b/search_main.m`; the five simulator fixture cases
(`settings_search_finds_appearance_row`, `settings_search_opens_page_row`,
`settings_search_opens_root_for_switch`, `settings_search_nested_result_opens_subpage`,
`settings_search_no_match`) pass in `harness/phase14/test_sim.py`. Chroma Hub and Workshop remain
blocked by missing service contracts and authorization. The Vitrine tree contains no reusable
Hub, Workshop or settings-search module; no Vitrine code was integrated.

### CH-LS-04 — pronunciation Alphabet choice (Latin and Hangul)

The Pronunciations page in `App/LookPages.m` now has an Alphabet row with Latin and Hangul, stored
under `spotifyglass.lyrics.alphabet` (default Latin). `Shared/Lyrics/Lyrics.h` and
`Shared/Lyrics/Romanise.m` add `SGLyricsAlphabet`, `SGLyricsAlphabetShown` and `SGLyricsReading`:

- Latin reading is unchanged from `SGLyricsRomanised`.
- Hangul reading converts the existing Japanese/Latin reading through the ICU `Latin-Hangul`
  transform and accepts the result only when it contains Hangul and no Latin. Pure Hangul lines
  are left alone. The transform is approximate: `天井で光る` reads `tenjou de hikaru` in Latin and
  `텐조우 데 히카루` in Hangul.
- The Pronunciation page preview uses only `SGLyricsReading` with the selected alphabet; it no
  longer contains a hardcoded fallback reading.
- Reading cache keys use fixed-length alphabet and language tags (`L`/`K` plus `J`/`N`), so a
  non-Japanese line cannot collide with a Japanese reading cache entry; a host regression check
  covers the prefix-like case.
- `Redesigned/Lyrics/SGRKaraokeView.m` draws the reading through `SGLyricsReading` with the stored
  alphabet.

24 checks pass in `harness/lyrics/romanise_test.m` on the iOS simulator, including 10 new
Alphabet/Hangul/preference/cache-prefix checks, and the new `pronunciation_alphabet_hangul`
simulator case in `harness/phase14/test_sim.py` passes: it opens the choice page, selects Hangul
and observes the stored value. The transform is
an approximation and is not a full Korean pronunciation dictionary. Right-to-left lyrics and
Spotify runtime remain unverified.

### CH-MI-21 — page transition helper

The navigation-bar start decision moved into the pure helper
`SGPageTransitionShouldTakeBarAtStart` in `Shared/Navigation/SGPageTransition.{h,m}`. 5 host checks
cover every combination of hidden/shown bar state, Liquid Glass availability, page preference and
an already hidden bar. `PageTransition.x` keeps the capability-and-selector check
`SGLiquidGlassAvailable() && [page respondsToSelector:@selector(prefersLiquidGlassNavigationBar)]`
that the compat harness requires, ignores a page's glass preference when Liquid Glass is
unavailable, and no longer uses a non-constant static initializer. The compat static and simulator
harnesses pass. Full Spotify transition parity remains unverified.

### Independent Metal shader renderer (CH-AC-14, CH-AC-16, CH-AC-13)

The clean-room renderer in `Shared/Shader/` has five runtime-compiled Metal Shading Language
templates (Prism, Caustics, Pulse, Aurora, Liquid), artwork input, audio and lyric uniforms,
fallback to Prism when a pipeline fails, validated local JSON manifests, catalog selection and
reset, and a real settings preview. The player hook exists in `Redesigned/Player/PlayerField.x`,
gated by the shader setting and hidden on failure so the normal artwork field remains.

Verification: `sh harness/shader/test.sh` exits 0 with 66 host checks, 130 static checks, 60
simulator self-test checks and 12/12 screenshot files with all pairwise differences. The shader
simulator runs with synthetic artwork, audio and lyrics; it does not run inside Spotify. HDR, the
Visualizer, tab-bar shaders, remote shader stores and lyric shaders are not implemented. Details
are in `outputs/phase15b-shader-architecture.md` and `outputs/phase15b-shader-test-results.md`.

### Vitrine reuse audit

The single `implemented_in_vitrine_reusable` record in the frozen disposition is CH-MI-05. The
vendored tree is Pixie download infrastructure, not a Hub, Workshop or settings-search module.
`NativeDownloads/src/UI/PlaylistPickerController.m` is only a playlist picker. No Vitrine code was
integrated. Details are in `outputs/phase15b-vitrine-reuse-audit.md`.

## Inconclusive requirement resolutions

These resolutions are recorded in `outputs/phase15b-feature-status.json`. The frozen
`outputs/phase8-chroma-disposition.json` and the generated feature matrix were not changed,
because `scripts/validate-docs.py` and `scripts/generate-feature-matrix.py --check` require the
Phase 8 statuses to equal the Phase 7 baseline.

| ID | Phase 15B classification | Evidence and limit |
| --- | --- | --- |
| CH-LS-05 | resolved: implemented source, host-tested, Spotify runtime unverified | `Shared/LyricsMeanings/Meanings.{h,m}`, `Redesigned/Lyrics/MeaningSheet.m`, `App/LookPages.m`, `SGRKaraokeView.m`; Phase 13 already carries `phase13_status: implemented_unverified_in_spotium`. Live Genius network behavior is unverified. |
| CH-EI-06 | resolved as Spotium update flow; Chroma installer unavailable | `App/About/Update.m`, `UpdatePage.m`, `UpdateNotice.m`, `UpdateChannel.m`, `App/LookPages.m`; updates page and update harness pass. Chroma's compiled multi-version installer and timeline are not reproduced. |
| CH-DA-06 | not implemented (reconstructable) | No Spotify 9.2.4 podcast, episode or audiobook page/data contract was observed; only raw feature flags exist in `SGFlagList.m`. |
| CH-MI-16 | not implemented (reconstructable) | No Spotify 9.2.4 profile class or data contract was observed. |
| CH-MI-17 | unknown evidence, not implemented | No iPad layout reference or contract was available. |
| CH-MI-18 | unknown evidence, not implemented | No iPhone Duo reference or target evidence was available. |
| CH-MP-07 | unknown evidence, not implemented | Frozen disposition route is `introduced_or_changed_in_chroma_1_3`; no source evidence. |

## Build and layer fixes

- Removed the Shared-to-App import in `Shared/AdBlock/AdBlockSettings.m`; the report page
  function is declared low and defined high.
- Fixed compile errors in `App/About/ProblemReports.m` (file-existence call and date parsing) and
  the non-constant static initializer in `PageTransition.x`.
- Updated test stubs so Phase 14, shader and player harnesses build with the new lyrics and shader
  symbols (`harness/phase14/stubs.m`, `harness/player/stubs.m`).
- Added `SGLocalization.m` to `harness/phase14/build.sh` and `harness/shader/build.sh`.
- Fixed the pending-crash key prefix after the branding audit failed on `spotipw`.

## Main files changed or added

- `tweak/Sources/Shared/Diagnostics/SGProblemReportStore.{h,m}`
- `tweak/Sources/App/About/ProblemReports.m`, `tweak/Sources/Shared/AdBlock/AdBlockSettings.m`
- `tweak/Sources/Shared/Localization/SGLocalization.{h,m}`
- `tweak/Sources/Settings/SGModPage.{h,m}`, `tweak/Sources/Settings/SGSearchIndex.{h,m}`
- `tweak/Sources/App/SettingsSearch.{h,m}`, `tweak/Sources/App/ModSettings.x`
- `tweak/Sources/Shared/Lyrics/Lyrics.h`, `tweak/Sources/Shared/Lyrics/Romanise.m`
- `tweak/Sources/Redesigned/Lyrics/SGRKaraokeView.m`, `tweak/Sources/App/LookPages.m`
- `tweak/Sources/Shared/Navigation/SGPageTransition.{h,m}`, `tweak/Sources/Shared/Navigation/PageTransition.x`
- `harness/phase15b/{test.sh,diagnostics_main.m,localization_main.m,search_main.m,transition_main.m}`
- `harness/phase14/{build.sh,main.m,stubs.m,test_sim.py}`, `harness/player/stubs.m`
- `harness/lyrics/romanise_test.m`
- `docs/user/{settings-reference.md,known-issues.md}`, `docs/development/testing.md`,
  `docs/research/{verification-status.md,chroma-parity.md}`, `README.md`
- `outputs/phase15b-*` deliverables

## Verification summary

| Check | Exit | Result |
| --- | ---: | --- |
| `sh harness/phase15b/test.sh` | 0 | diagnostics 24, localization 23, search 16, transition 5, source wiring 35/35 |
| `sh harness/phase14/test.sh` | 0 | 51 helper checks, 9 static tests, 29/29 simulator cases |
| `sh harness/shader/test.sh` | 0 | 66 host, 130 static, 60 simulator checks, 12/12 screenshots |
| `sh harness/phase13/test.sh` | 0 | 78 helper checks, 7 tests |
| `sh harness/phase8/test.sh` | 0 | docs, matrix, branding audit, evidence and host tests |
| `sh harness/phase9/test.sh` | 0 | all 12 build/check items, including player harness build |
| `env -u MAKELEVEL THEOS=/Users/codeboy2012/theos gmake -C tweak clean package` | 0 | arm64 tweak and DEB package built |
| `sh scripts/check-layers.sh tweak/Sources` | 0 | layer rules pass |
| `python3 scripts/verify-source-foundation.py --json` | 3 | BLOCKED: 10/77 features, no candidate IPA |

The full command list, regression sweep and gate results are in
`outputs/phase15b-build-and-regression-results.md`. Remaining limits are in
`outputs/phase15b-remaining-blockers.md`. The 85-record status file is
`outputs/phase15b-feature-status.json`.
