# Phase 21 — Spotify integration audit

Date: 2026-12-24. Target: Spotify **9.2.4** (build `920402656`). This is a static/host/simulator
contract review. **No Spotify 9.2.4 runtime test and no physical-device test was performed**, so
no statement below claims in-Spotify compatibility or behavior.

## 1. Highest-risk integration points in the selected work

| Area | Assumption / contract | Runtime class or selector | Failure behavior | Verification and residual risk |
|---|---|---|---|---|
| Licenses page and text viewer | Settings pages are pushed on Spotium's `SGPage`-based navigation stack; Spotify asserts pages conform to `SPTPageController`. | No Spotify class or selector is added. `SGLicenseTextViewController` now subclasses `SGPage`, whose protocol conformance is registered by `SGRegisterPages` via `class_addProtocol` for `_TtP19Tome_PageAttributes17SPTPageController_` or `SPTPageController`. | If the protocol is missing, `SGRegisterPages` logs and existing `SGShowPage` presents instead of pushing; direct `SGModPage` pushes rely on the same registration as every other settings page. Unknown licence identifiers return nil; nil/empty text is inert. | Static guard checks the `SGPage` subclass and import; simulator harness opens all six viewer pages. Not opened inside Spotify; if `SGRegisterPages` is not called before a licence page is pushed, conformance fails exactly as it would for other Spotium pages. This risk was reduced by the `SGPage` fix. |
| Dependent rows and nudges | UIKit table delegate runs on the main thread; controlling switch is an `isSwitch` row on the same page or an explicit `controllingRow`; hint provider installed by App constructor. | UIKit only (`UITableView`, `CAKeyframeAnimation`, `UIImpactFeedbackGenerator`, `UIAccessibilityPostNotification`). No Spotify selectors. | Unknown/absent controlling row: no nudge or hint; missing provider: English fallback only; disabled controls have interaction disabled; VoiceOver gets a single disabled button element for custom cards. | Simulator UI checks cover switch/card/slider parents, cross-section lookup, hints, nudge animation and re-enable. Main-thread contract holds because table selection and constructor registration use the main queue. Residual risk: real touch delivery on disabled accessory controls and VoiceOver focus order were not exercised on a device. |
| Long notes and row heights | UIKit font metrics (`boundingRectWithSize:`), `UITableViewAutomaticDimension`, and the page's measured height agree at layout time. | UIKit/CoreText only. | Nil/empty subtitle returns minimum height; no hard-coded 2-line cap; section/page notes already measure wrapped footer height. | Simulator checks measure long card switch (148pt), short minimum rows, slider and native rows, and all render with unlimited lines. Residual risk: Dynamic Type / localisation at extreme sizes was not exhaustively exercised. |
| Out-of-order synced lyrics | Source lines are `SGKaraokeLine` objects; cached lines are main-queue owned; page lines are consumed by existing `LyricsHook` protobuf requests and views. Synced `starts`/`texts` pairs are sorted stably during merge and before the offline cache save. | No new Spotify API. Existing `LyricsHook.x`/`KaraokeSource.x` still depend on Spotify's private `color-lyrics`/`scrollsita` request shapes and player state classes; Phase 21 changed only line ordering, cache normalization and page construction. | Non-line objects are filtered safely before timing or sorting; nil/empty inputs return nil/empty safely. `SGKaraokeLeadLine` returns -1 before the first line and callers guard bounds; unsorted input maps back to the caller's index. Failed walks stay un-cached; completed empty walks stay cached. | Static + compiled simulator harness (real timing, protobuf and source-chain code; stubs only for Spotify/player/network). No real out-of-order source payload or in-Spotify lyrics page was available. Residual risk remains in existing Spotify hook ABI and protobuf expectations, not introduced by this phase. |
| Localization and App Language | New strings resolve through the existing immutable `SGLocalized` table; ten real languages start at index 1; verbatim legal texts stay untranslated. | Foundation/UIKit only. | Missing key falls back to English source string; localized dependent hint formats one `%@` parent title. | Host checks verify ten languages for all ten new keys and format substitution; simulator checks Chinese licence page. Not viewed on a physical device. |

## 2. Hook initialization, ownership, threads and teardown

- **No new hook constructors** were added. `LookPages.m`'s existing constructor now installs the
  localized dependent-hint block once; the copy is immutable and read on the main thread.
- **Lyrics ordering helpers** allocate only local/mutable-copy arrays and touch no globals.
  `SGKaraokeChronologicalLines` returns the original array when already sorted or untimed.
  `SGKaraokeKeepLines` remains main-queue only, and all callers in `decide` already called it before
  Phase 21; sorting happens before that call and does not add cross-thread mutable state.
- **Object lifetime:** `SGModRow.controllingRow` is weak to avoid retain cycles (rows are retained
  by sections); controllers/views are owned by UIKit tables; the licence catalogue is a
  `dispatch_once` immutable array; generated licence strings are static constants.
- **Main thread:** `SGModPage` delegate/cell/layout methods, `SGLookSwitchRowHeight` and licence
  viewer layout run on the main thread as part of UIKit. No background thread touches views or
  haptics.
- **Teardown:** no timers, observers or hooks were added that need teardown. Existing
  `SGModPage` observer removal and lyrics caches are unchanged.

## 3. Version compatibility and failure behavior

- All selected roadmap entries are marked `independently_implementable` for Spotify 9.2.4.
- No Spotify 9.2.8-only selectors or contracts were added. No feature requiring proprietary Chroma
  source, private Workshop content, an external service or weaker validation was selected.
- **Compatibility helpers added:** `SGKaraokeChronologicalLines` centralizes line ordering;
  `SGLookSwitchRowHeight` centralizes card-switch height measurement; `SGLicenseCatalog` centralizes
  embedded legal documents; `SGModPageSetDependentHintProvider` keeps Settings below Shared while
  localizing hints.
- **Missing runtime interfaces:** the new code has no new direct Spotify class/selector
  dependencies. Existing `LyricsHook.x` and `KaraokeSource.x` still assume Spotify's internal lyrics
  endpoints/classes and remain the highest residual runtime risk for the lyrics work; this is
  unchanged existing risk and is not claimed verified.
- **Pixie interaction:** no Pixie hook, probe or verification path was changed. The licence
  catalogue now also lists the Pixie/Vitrine-Pixie GPL text, matching existing shipped notice
  files. The development pipeline still verifies the Pixie probe and notices.

## 4. Interaction with other Spotium modules

- **Settings-wide search** indexes the same `SGModPage` rows; `hidesWhenUnavailable` filters only
  rows whose `visible` block is false, preserving existing search behavior. Phase 15B search checks
  pass; Phase 14 settings-search simulator cases pass after the height expectation update.
- **App Language:** all new user-facing strings have ten-language entries; licence texts remain the
  verbatim English legal files. Existing older look-page strings keep their prior localization
  state.
- **Preview/production update channels:** untouched; channel isolation and README notice static
  guards pass, and the Phase 19/20 live read-only checks pass.
- **Development warning banner:** unchanged and still present in development-preview builds; the
  clean production build scan shows preview banner/config strings absent (see build report).
- **Web Player, Local Files, Workshop, Shader, audio effects/per-song memory, listening stats,
  Live Activity:** no production changes beyond the shared settings framework classifications.
  Live Activity, lock-screen lyrics and shader lyrics callers of `SGKaraokeLeadLine` were reviewed
  and index the same array they pass; full subsystem harnesses pass at their existing levels.
  `SGLyricsPageLines` monotonic times protect page consumers from backwards timestamps.

## 5. Findings and limits

1. **Fixed before audit:** the licence viewer originally subclassed `UIViewController`, which
   violated the `SPTPageController` requirement for pages pushed on Spotify's navigation stack.
   It now subclasses `SGPage`, with a static guard and simulator coverage.
2. **Fixed before audit:** two look/channel-conditional rows (`automatic` accent colour and
   `autoCheck` updates) were not switch-dependent and would have remained as dead disabled rows
   under the new default. Both now set `hidesWhenUnavailable = YES`, covered by a static guard and
   simulator fixture.
3. **Fixed after independent audit:** disabled sliders set `userInteractionEnabled = NO` and carry
   the localized dependent hint so taps reach the row for the nudge; the UI harness now checks real
   cell hit-testing (not only direct delegate calls). Synced result `starts`/`texts` are normalized
   in the source merge and again before `OfflineLyrics.x` saves them, closing the out-of-order
   offline cache path. Non-line entries are filtered before timing/sorting; `NOTICE.md` and the
   docs now match the complete tracked-licence page and clarify the Cloudflare wrapper MIT
   attribution and exclusions; dead `urlString` catalogue state was removed.
4. **Residual, not runtime-verified:** real Spotify navigation pushes, VoiceOver navigation, touch
   delivery on disabled accessories, Dynamic Type extremes, real lyrics source payloads and the
   existing Spotify private lyrics hooks cannot be verified without Spotify 9.2.4 runtime access.
   No new Spotify API was invented or claimed verified.
