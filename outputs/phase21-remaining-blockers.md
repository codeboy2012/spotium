# Phase 21 — Remaining blockers

Date: 2026-12-24. Official Spotium v4 release readiness remains **BLOCKED**. This file separates
what Phase 21 delivered from what still prevents an official release.

## 1. Official source-foundation gate — BLOCKED (unchanged)

`python3 scripts/verify-source-foundation.py --ipa outputs/Spotium-3.6.2-dev.1-unstable.ipa --json`
exits **3 BLOCKED** with 10 PASS / 1 BLOCKED / 0 FAIL. Candidate IPA checks pass (29/29); the
`features.chroma_1_2` gate is BLOCKED:

- Required Chroma 1.2 features: **77**; complete `implemented_unverified_in_spotium`: **32**;
  unmet: **45**.
- Unmet breakdown: **19** `implemented_incomplete_in_spotium`, **10** `blocked_missing_source`,
  **10** `blocked_authorization`, **2** `missing_reconstructable`, **3** `unknown`, **1**
  `implemented_in_vitrine_reusable`.
- No requirement moved to complete in Phase 21 (`resolved_this_phase: []`). The four implemented
  roadmap targets are unmapped to the 85-ID inventory and are tracked separately in
  `outputs/phase21-roadmap-progress.md`.
- No authorized source-maintained Chroma 9.2.4 foundation is available. The clean Spotify 9.2.4
  input is classified `clean-spotify` and refused by the v4 gate (exit 3). The Phase 21
  development IPA is refused by `verify-foundation.py` (exit 4) because it is a modified output,
  not an authorized foundation.
- Authorization blockers (10 of the 77 requirements; plus 4 of the 85 disposition IDs outside the
  77) require authorized Chroma source/contracts. Chroma binaries are PolyForm Strict reference-only;
  Chroma ODS archives/proprietary assets cannot be published or copied.

## 2. Release signing and distribution

- No Apple Developer distribution certificate/profile, provisioning, notarization or release QA
  pipeline. The development IPA is ad-hoc/testing signed only and was not installed.
- The artifact embeds proprietary Spotify 9.2.4 binaries from a local input IPA; it is not
  appropriate for public distribution. It stays out of Git and off GitHub Releases.
- No stable GitHub release exists; the single prerelease `v3.6.2-dev.1-preview` (id `495732370`) is
  explicitly unstable, asset-less and temporary. The temporary repository notice prohibits treating
  it as an official update channel or supported distribution. No IPA was uploaded to make live tests
  pass; live asset validation is limited to deterministic fixtures.

## 3. Spotify 9.2.4 runtime and physical-device verification — absent

- **0 subsystems** have Spotify-runtime testing or physical-device testing. Every subsystem remains
  unverified in Spotify: hooks, audio effects/per-song restore, lyrics/sync, ordering hardening in
  real payloads, settings/nav-stack injection, Local Files, Live Activity, Workshop/renderer,
  update check UI/network, settings bootstrap/banner, and Pixie probe loading.
- Phase 21 adds host/static/simulator evidence only: byte-exact licence texts, settings UI
  dependent-row/nudge/wrapping behavior, licence viewer pages, and compiled lyrics ordering/cache
  checks. These cannot prove hook ABI compatibility, audio render behavior, private
  class/selector availability, Spotify navigation behavior, UI injection or device-only behavior.
- A compatible Spotify 9.2.4 test setup with explicit owner authorization and a rollback plan is
  still required before runtime/device claims can be made.

## 4. Live update asset limitation

- The live temporary prerelease has **0 assets** (read-only GitHub API check in the Phase 20 suite:
  15/15 live checks pass; 1 release, 0 stable, 1 non-draft prerelease
  `v3.6.2-dev.1-preview`, `assets=0`; `/releases/latest` HTTP 404).
- The compiled preview parser discovers the tag, computes expected asset
  `Spotium-3.6.2-dev.1-unstable.ipa`, and rejects it as `missing_ipa_asset`; the production parser
  offers 0. No download was tested or claimed.
- Asset acceptance is covered only by deterministic fixtures (preview 119/119 checks including
  asset metadata validation and malformed-type/canonical-tag regressions; production 53/53).
- No in-Spotify URLSession request, Updates page/notice UI, `NSUserDefaults` migration or production
  endpoint live request was exercised inside the app. The production update endpoint was not
  changed. No development IPA was uploaded publicly.

## 5. Roadmap gaps and external dependencies

- Phase 20 roadmap audit passes 20/20 checks: 30/30 requested versions represented, 10 source gaps
  preserved without invented changelog content (1.0.0 beta 3/4/5, 1.0.1, 1.1.0 beta 1/2/3/4,
  1.2.0 beta 2/3), 425 entries retained with original version attribution; 9 exact duplicate groups
  (28 entries) and 4 near-duplicate pairs preserved; 1 stale source reference
  (`tweak/Sources/Shared/Links` → actual `tweak/Sources/Shared/Navigation/Links.{h,x}`).
- 82 entries are unmapped to an existing feature ID; 77 are `Not implemented`, of which 46 were
  independent candidates and 31 are excluded/deferred. Phase 21 implemented 4 candidates and added
  a regression test for existing behavior in 1, leaving **41** untouched independent candidates.
- Explicit blockers remain: 90 `Requires authorized source` entries (25 compatibility class), 55
  `dependent_on_external_service` (3 `Requires external service`), 5 incompatible with current
  foundation, 12 unknown, 2 explicit Spotify 9.2.8 dependencies plus 40 entries in releases whose
  target states Spotify 9.2.8. High-ranked `SG-RM-0-50-0-F-003` and `SG-RM-0-50-0-F-056` need
  Spotify 9.2.4 player/lyrics view-tree contracts that are not available and were deliberately not
  guessed.
- Branding/licensing: Chroma Plus/Hub/Workshop promotions and donation prompts must not return; the
  Ko-fi entry is excluded. All independent equivalents must be Spotium-native clean-room work. The
  new Licenses page embeds only tracked Spotium/vendor licence texts; a complete corresponding-source
  bundle for GPL components remains a release prerequisite.

## 6. Phase 21 feature-level limitations

- Licences: page and selectable viewer are simulator-verified only; not opened inside Spotify.
  Legal texts are intentionally English and verbatim; descriptions are localized in ten languages.
- Dependent settings rows: nudge/haptics/VoiceOver/height behavior, disabled-control UIKit
  hit-testing and slider hint propagation are simulator-verified with stubs; real touch delivery on
  a device, VoiceOver navigation order and Dynamic Type extremes were not exercised. Older
  look-page strings outside the new keys keep their existing localization state.
- Lyrics hardening: compiled simulator harness covers stable sort, monotonic page lines, original
  index lead lookup, malformed non-line filtering, synced starts/texts normalization (including
  before the offline cache save) and failed-walk caching; no live out-of-order source payload or
  in-Spotify color-lyrics page was exercised, and `OfflineLyrics.x` itself is not compiled by the
  host harness (its call site is static-checked and its normalizer is host-simulator tested).

## 7. Documentation and claim boundaries

- Development preview readiness is supported only for host/static/simulator/live-API update-policy
  validation and build/package verification; it is not a supported distribution.
- Official Spotium v4 release readiness stays **BLOCKED** until the unchanged source-foundation gate
  genuinely passes, a distribution-signed artifact exists, runtime/device evidence is collected for
  every subsystem, and release/authorization requirements are satisfied.
- No feature is promoted to verified merely because a harness passes.
