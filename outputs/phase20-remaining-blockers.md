# Phase 20 — Remaining blockers

Date: 2026-12-24. Official Spotium v4 release readiness remains **BLOCKED**. This file separates
what Phase 20 improved from what still prevents an official release.

## 1. Official source-foundation gate — BLOCKED (unchanged)

`python3 scripts/verify-source-foundation.py --ipa outputs/Spotium-3.6.2-dev.1-unstable.ipa --json`
exits **3 BLOCKED** with 10 PASS / 1 BLOCKED / 0 FAIL. Candidate IPA checks pass (29/29); the
`features.chroma_1_2` gate is BLOCKED:

- Required Chroma 1.2 features: **77**; complete `implemented_unverified_in_spotium`: **32**; unmet: **45**.
- Unmet breakdown: **19** `implemented_incomplete_in_spotium`, **10** `blocked_missing_source`,
  **10** `blocked_authorization`, **2** `missing_reconstructable`, **3** `unknown`, **1**
  `implemented_in_vitrine_reusable`.
- No requirement moved to complete in Phase 20 (`resolved_this_phase: []`).
- `CH-MI-19` (app language) and `CH-MI-21` (page transitions) were reclassified from
  `missing_reconstructable` to `implemented_incomplete_in_spotium`; existing Phase 15B source/tests
  exist but broad parity is incomplete. `CH-DA-06` (podcasts/audiobooks) and `CH-MI-16` (profile
  page) remain `missing_reconstructable` because no authorized Spotify 9.2.4 contract/view-tree
  evidence exists to implement them cleanly without inventing private hooks or placeholder UI.
- No authorized source-maintained Chroma 9.2.4 foundation is available. The clean Spotify 9.2.4
  input is classified `clean-spotify` and refused by the v4 gate (exit 3). The Phase 20 development
  IPA is refused by `verify-foundation.py` (exit 4) because it is a modified output, not an
  authorized foundation.
- Authorization blockers (10 of the 77 requirements; plus 4 of the 85 disposition IDs outside the
  77) require authorized Chroma source/contracts. Chroma binaries are PolyForm Strict reference-only;
  Chroma ODS archives/proprietary assets cannot be published or copied.

## 2. Release signing and distribution

- No Apple Developer distribution certificate/profile, provisioning, notarization or release QA
  pipeline. The development IPA is ad-hoc/testing signed only and was not installed.
- The artifact embeds proprietary Spotify 9.2.4 binaries from a local input IPA; it is not appropriate
  for public distribution. It stays out of Git and off GitHub Releases.
- No stable GitHub release exists; the single prerelease `v3.6.2-dev.1-preview` (id `495732370`) is
  explicitly unstable, asset-less and temporary. The temporary repository notice prohibits treating
  it as an official update channel or supported distribution. No IPA was uploaded to make live tests
  pass; live asset validation is limited to deterministic fixtures.

## 3. Spotify 9.2.4 runtime and physical-device verification — absent

- **0 subsystems** have Spotify-runtime testing or physical-device testing (see
  `outputs/phase20-runtime-readiness.md`). Every subsystem remains unverified in Spotify: hooks,
  audio effects/per-song restore, lyrics/sync, Local Files, Live Activity, Workshop/renderer,
  update check UI/network, settings bootstrap/banner, and Pixie probe loading.
- Host, static and simulator evidence cannot prove hook ABI compatibility, audio render behavior,
  private class/selector availability, UI injection or device-only behavior.
- Device audit was read-only: paired iPhone 18 Pro Max (`eyePhone 18`) had an empty app list; paired
  iPad was locked (CoreDevice 10003 / RemotePairing 1016); three other devices were unavailable. No
  install, unlock, reset or settings change was attempted. A compatible test setup with explicit
  owner authorization and a rollback plan is still required.

## 4. Live update asset limitation

- The live temporary prerelease has **0 assets**. The compiled preview parser discovers the tag
  `v3.6.2-dev.1-preview`, computes expected asset `Spotium-3.6.2-dev.1-unstable.ipa`, and rejects it
  as `missing_ipa_asset`; the production parser offers 0. No download was tested or claimed.
- Asset acceptance is covered only by deterministic fixtures (preview 119/119 checks including asset
  metadata validation and malformed-type/canonical-tag regressions; production 53/53).
- No in-Spotify URLSession request, Updates page/notice UI, `NSUserDefaults` migration or production
  endpoint live request was exercised inside the app.

## 5. Roadmap gaps and external dependencies

- Roadmap audit passes 20/20 checks: 30/30 requested versions represented, 10 source gaps preserved
  without invented changelog content (1.0.0 beta 3/4/5, 1.0.1, 1.1.0 beta 1/2/3/4, 1.2.0 beta 2/3),
  425 entries retained with original version attribution; 9 exact duplicate groups (28 entries) and
  4 near-duplicate pairs preserved; 1 stale source reference (`tweak/Sources/Shared/Links` →
  actual `tweak/Sources/Shared/Navigation/Links.{h,x}`).
- 82 entries are unmapped to an existing feature ID; 77 are `Not implemented`, of which 46 are
  independent candidates and 31 are excluded/deferred (generic release bullets, meta/chore, branding,
  needs definition). Existing implementations still need Spotify-runtime verification.
- Blocked entries: 90 `Requires authorized source` (25 compatibility class), 55
  `dependent_on_external_service` (3 `Requires external service`), 5 incompatible with current
  foundation, 12 unknown, 2 explicit Spotify 9.2.8 dependencies plus 40 entries in releases whose
  target states Spotify 9.2.8. External services and 9.2.8 contracts are not available; no bulk
  implementation was attempted.
- Branding/licensing: Chroma Plus/Hub/Workshop promotions and donation prompts must not return; the
  Ko-fi entry is excluded. All independent equivalents must be Spotium-native clean-room work.

## 6. Documentation and claim boundaries

- Development preview readiness is supported only for host/static/simulator/live-API update-policy
  validation and build/package verification; it is not a supported distribution.
- Official Spotium v4 release readiness stays **BLOCKED** until the unchanged source-foundation gate
  genuinely passes, a distribution-signed artifact exists, runtime/device evidence is collected for
  every subsystem, and release/authorization requirements are satisfied.
- No feature is promoted to verified merely because a harness passes.
