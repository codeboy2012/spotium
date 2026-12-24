# Phase 22 — Spotium human-first repository redesign

Date: 24 December 2026

> **Earlier Phase 22 record — final state supersedes it.** This file preserves the first
> redesign pass and its later ordering/v4 notes. The final badge, gallery, README-contract and
> report pass is recorded in [FINAL-REVIEW.md](phase22-repository-transformation/FINAL-REVIEW.md)
> and its nine sibling reports in `outputs/phase22-repository-transformation/`. Current README is
> the 16-section layout with 16 ShieldCN picture badges, 1,200 visible words / 242 lines (budget
> 1,250); earlier counts such as 999 words / 1,000 budget / six statistics are historical.

## Outcome

Spotium's repository is now organised around three audiences — ordinary visitors/users,
developers, and AI coding agents — while the full engineering record is preserved under
`docs/detailed/`. The public README is a short, visual project homepage; the 85-feature audit,
77-requirement foundation records, historical reports, licensing evidence and build tooling stay
available and validated.

This was a presentation and documentation transformation only. No working application behaviour
was changed, no stable release or IPA was created, and the fail-closed foundation gate (32 of 77
complete, 45 unmet), fail-closed IPA verification, Spotify 9.2.4-only policy,
preview/production update isolation and licensing boundaries are intact.

## What changed

### 1. README redesign (`README.md`)

- Rebuilt in the mandatory opening sequence: branding/logo/title/tagline; short one-sentence
  description; navigation badges (Website, Documentation, Issues, Contact); Repository
  statistics (Stars, Forks, Contributors, Open Issues, Latest Release, License) near the top;
  then What Spotium is, Screenshots and screen recordings, Feature overview, How Spotium works,
  Latest release and current development status, What's new (Added, Changed, Fixed, Removed,
  Known Issues), Compatibility and requirements, Getting started and installation availability,
  Contributing and support, and Acknowledgements and licensing, followed immediately by the
  separate `## License` H2 required by existing licensing tests (both form the final part).
- The massive Project Status section is gone; the detailed evidence lives in
  `docs/detailed/verification/`. The exact Phase 20 temporary-repository notice, the
  “development previews, not official releases” phrase, the website URL and the required GPL-3.0
  License-section claims are preserved and validated.
- Clearly states no stable release exists, no public IPA is published, the website is not a
  download source, the canonical IPA build is blocked, and nothing has been verified in Spotify
  9.2.4 or on a device.
- Feature overview uses **Available / Experimental / In development / Not currently available**
  with the explicit statement that no feature is Available yet.
- Repository statistics sit near the top and use dynamic shields.io badges from GitHub metadata
  for Stars, Forks, Contributors, Open Issues, Latest Release and License; no current counts are
  hardcoded and there are no redundant counters. The section notes GitHub Issues is disabled,
  links Support and points to the latest-release section.

### 2. Genuine simulator media (`assets/`)

Captured 24 December 2026 from the current tree in an iPhone 16e, iOS 26.3 Simulator harness:

- `assets/screenshots/player-look-simulator.jpg` (129 KB) and
  `player-lyrics-simulator.jpg` (132 KB) — `harness/player` (`PlayerHarness`) rendering the real
  Redesigned player, Kit and `SGRKaraokeView` sources, with Spotify view-tree/artwork/lyrics
  fixtures and stubs.
- `assets/screenshots/settings-home-simulator.jpg` (138 KB),
  `settings-lyrics-style-simulator.jpg` (113 KB), `settings-vibrations-simulator.jpg` (155 KB),
  `workshop-simulator.jpg` (186 KB) — `harness/phase14` (`Phase14LookHarness`) rendering real
  SGLook/SGModPage/LookPages/Workshop sources with Spotify/network/engine stubs and a harness mock
  dock.
- `assets/recordings/player-lyrics-simulator.mp4` (500 KB, 5.000 s) and
  `assets/recordings/settings-lyrics-style-simulator.mp4` (34 KB, 2.798 s) — real measured
  dimensions **444×960 portrait** H.264 MP4, no audio, trimmed with `avconvert`; frames were
  extracted and inspected to verify clean player→lyrics and Default→Pillars transitions.
- All public files are optimized for GitHub (JPEG 780 px wide; MP4 444×960 portrait), named
  `-simulator`, and labelled simulator in the gallery. `assets/README.md` documents each file's
  real sources, fixtures and measured dimensions. Native look and Audio effects are explicitly
  listed as not shown yet because no genuine capture exists; they are not replaced with legacy
  or generated art.
- No Chroma screenshots, no fabricated/retouched UI, and no raw Chroma ODS/665 MB archive are
  included. The 22 previously tracked legacy WebPs moved to
  `docs/detailed/research-and-evidence/legacy-media/` with an explicit unverified-historical
  warning and are not shown as current proof.
- `harness/player/build.sh` now uses `ARCH=$(uname -m)` (harness-only capture fix); no app source
  was changed.

### 3. Documentation architecture

- **Human docs (`docs/`)**: `README.md` hub, `getting-started.md`, `features/README.md`,
  `features/lyrics.md`, `features/audio-effects.md`, `guides/README.md`,
  `guides/settings-reference.md`, `guides/player-looks.md`,
  `guides/pixie-download-manager.md`, `troubleshooting.md`, `faq.md`, `compatibility.md`,
  `release-notes.md`. Stale Phase wording/status tokens and outdated claims were rewritten;
  useful technical detail was kept or moved to `docs/detailed/`.
- **Detailed docs (`docs/detailed/`)**: `README.md` index plus:
  - `architecture/` (11 pages), `development/` (8 pages, including `versioning.md` added by the v4 identity correction), `spotify-compatibility/` (3 pages),
    `verification/` (status, generated 85-ID feature matrix, historical known issues),
    `licensing-and-provenance/` (4 pages, with historical notices where old provenance states are
    preserved),
  - `historical-development-reports/` (README + preserved `CHROMA-PLUS-FEATURE-AUDIT.md`,
    `LOCKED-FEATURE-IMPORT-PLAN.md`, `SPOTIUM-IMPLEMENTATION-RECORD.md`, full
    `legacy-pweevee-changelog.md`),
  - `research-and-evidence/` (Chroma parity/research, Pixie/Vitrine research, legacy media).
- **Agent docs (`agents/`)**: `README.md`, `instructions.md`,
  `workflows/{changes,build-and-test,releases,documentation-and-media}.md`,
  `procedures/simulator-media.md`, `references/tweaks.md` (updated map),
  `references/sensitive-subsystems.md` (required reading before changing hooks, DSP, lyrics,
  Pixie, networking, packaging, update checks, licensing or docs/media) and `deepseek.md`.
- **Root `AGENTS.md`** is a concise 49-line index pointing agents to instructions, workflows,
  release versioning and sensitive-subsystem docs. Agent workflows are not exposed in the public README.
- **Root audit outcomes**: historical engineering/research documents moved to detailed docs;
  `DEEPSEEK.md` moved to `agents/deepseek.md`; `CLA.md`, `COMMERCIAL-USE.md`, `LICENSE`,
  `NOTICE.md`, `SECURITY.md`, `CONTRIBUTING.md` and `CODE_OF_CONDUCT.md` remain accessible at the
  root with correct links. `docs/icon.png` stays byte-identical to the 1024 px source because
  the branding test and upstream icon URL expect it; the README header shows the existing 180 px
  `AppIcon-iphone-60x60@3x.png` (53 KB) instead of the 1.5 MB file, keeping the page fast without
  breaking branding checks.
- `docs/README.md` gives Compatibility and Release notes first-class navigation entries; the
  settings user guide now owns user-facing page/switch descriptions while
  `docs/detailed/architecture/settings-and-preferences.md` owns implementation keys, defaults,
  migration and apply rules (source wins on conflict).
- `docs/detailed/verification/status-facts.json` is the canonical machine-readable status record
  (no stable release; upcoming Spotium v4 `4.0.0`, unpublished, target dates and prerelease
  intent; gate 32/77 complete, 45 unmet; earlier preview tag/date/asset count marked not v4;
  Spotify 9.2.4/9.2.8; Issues disabled; website). `verification-status.md` now opens with the
  current Phase 21/22 state, marks older 10/77 and 31/77 counts as historical snapshots, updates
  the gate rows to 32/77, and adds Phase 21 and Phase 22 sections.

### 4. Changelog and release presentation (`CHANGELOG.md`, `docs/release-notes.md`)

- Human-readable Added, Changed, Fixed, Removed, Known issues and Compatibility entries state
  user-visible effects. The **Published preview (earlier test build, not Spotium v4)** section
  records only what GitHub actually has: `v3.6.2-dev.1-preview`, 24 December 2026, prerelease,
  0 assets, update-check test notice, and notes the tag/version vs GitHub-title mismatch.
  Post-published Phase 21/22 work is under a separate **Unreleased** section, not attributed to
  that preview; no stable release details are invented.
- Release identity and targets were corrected after the ordering follow-up: the upcoming release
  is **Spotium v4** (`4.0.0` planned), not `3.6.2`; no Spotium v4 prerelease is published yet;
  target 24 December 2026 only if repository/build/release checks are ready; stabilization target
  before 31 December 2026 only if testing and verification support it; dates are targets, not
  guarantees. A v4 preview may be unstable, is for testing/feedback, is not official stable and
  is not for everyday use. Internal version metadata was not changed; the scheme and migration
  audit are in `docs/detailed/development/versioning.md` and
  `outputs/phase22-version-identity-audit.md`.
- Predecessor PwEevee stable releases (`v3.6.2`, `v3.6.1`, `v3.6.0`) are clearly labelled
  historical and preserved; no stable Spotium version, date, IPA or availability was invented.
- Website consistency: `https://spotium.dpdns.org/` is described honestly as an offline
  predecessor page and not a Spotium download/update source. The external site was not modified
  (no source/tooling in this repository).

### 5. Tooling, validators and repository housekeeping

- `scripts/validate-docs.py` was extended (not weakened) to validate the new IA: required human,
  detailed and agent files; README section order plus line and **visible-word budgets** (max 1000
  visible words after stripping HTML, URLs, code blocks and Markdown; after the v4 identity
  correction the README has **999 words and 180 lines**; the ordering-follow-up README was 931
  words / 174 lines), required notices, dynamic statistics, gallery and license wording;
  separate Published preview and Unreleased changelog sections with all six categories required
  under Unreleased; Spotium v4 identity, conditional targets and honest preview wording in
  README/CHANGELOG/release notes; status facts loaded from `status-facts.json` instead of
  hardcoded constants;
  plain status labels and no internal tokens in human docs; docs navigation and AGENTS index;
  old-layout removal; all relative links/anchors plus local HTML `src`/`href`; inline
  paths/commands; licensing/provenance consistency; 85-ID feature-matrix freshness. Dead
  validator code (`LINK_ONLY_HISTORICAL_DIRS`, unused set and redundant label loop) was removed.
  It still runs the existing licensing, branding, feature-ID and unsupported-claim checks.
- `scripts/generate-feature-matrix.py` now writes
  `docs/detailed/verification/feature-matrix.md`; the matrix was regenerated and passes
  `--check`.
- `scripts/branding-audit.py` classifications were updated for the moved detailed/agent/historical
  paths; the 11-case self-test still passes and the workspace audit has zero unexpected branding
  occurrences.
- Path constants/comments in tooling and tests were updated for moved docs
  (`phase19-roadmap-inventory.py`, `phase20-roadmap-audit.py`, `phase7-chroma-disposition.py`,
  `phase8-chroma-reports.py`, `generate-phase14-full-audit.py`, `harness/phase11/test_phase11.py`,
  `harness/phase18/test.sh`, Workshop references, vendor integration note).
- The Phase 11 licensing test now follows the Phase 21 `SGLicenseCatalog`/`SGLicenseTexts`
  architecture (Spotium mapped to GPL-3.0 with embedded verbatim GPL-3.0 text) rather than
  expecting the old literal in `Licenses.m`; the licensing invariants remain asserted.
- `.github`: CLA workflow condition targets `codeboy2012/spotium`; PR template links relative
  `CLA.md` and asks for checks/unverified notes; issue templates use Spotium docs, Spotify 9.2.4
  and “Issues disabled” wording. The build workflow's upstream kit fallback remains fail-closed.
- Tracked `outputs/` reports were left unmodified by the documentation move; only new Phase 22
  reports were added.

### 6. Documentation and validation reports

- `outputs/phase22-documentation-validation.md` — full validation matrix, link/media checks,
  licensing/claims verification and residual limitations.
- Validation results: docs validator PASS (81 Markdown files, 70 required files, 85 IDs);
  branding audit PASS (self-test 11/11, workspace 0 unexpected); feature matrix current;
  `harness/phase8` PASS; `harness/phase11` 9/9 tests PASS; phase19 static 98/98; phase20 static
  106/106; phase21 static 181/181; `harness/phase18` PASS (static 92 checks, flag/seed simulator
  checks, Local Files harness 0 failures); `harness/regression` 8858 checks / 0 failures;
  `scripts/check-layers.sh` PASS; both reports committed with the transformation.

## Independent review and fixes

One `freebuff-auditor` review was run after the initial validation (no second audit). It scored
SPEC 7/10, DESIGN 6/10, CORRECTNESS 6/10 and QUALITY 6/10. Worthwhile findings were fixed directly:

- README was trimmed from ~1386 visible words to **931 visible words / 174 lines**, and a
  visible-word budget was added to the validator.
- `verification-status.md` no longer opens with a stale Phase 14/10-of-77 state; current status,
  historical snapshots and Phase 21/22 sections are explicit, and gate rows use 32/77.
- `CHANGELOG.md` was reorganised so published preview data is separate from Unreleased work.
- `docs/README.md` gained first-class Compatibility and Release notes entries.
- Status facts were centralised in `status-facts.json` and wired into the validator.
- Video dimensions were corrected from 960×540 to the measured **444×960 portrait**, with
  capture guidance to verify real output instead of trusting the preset name.
- The gallery states that Native look and Audio effects have no genuine capture yet.
- The README header no longer loads the 1.5 MB `docs/icon.png`; it uses the existing 180 px app
  icon (53 KB), leaving `docs/icon.png` byte-identical for branding tests.
- Settings reference vs. architecture settings page ownership was split explicitly.
- Dead validator code was removed and the label check simplified.

A small owner tagline edit made on GitHub (`55eb163`) was merged without rewriting history and kept in the new homepage. All checks were rerun after these fixes.

## README ordering follow-up

The owner then made the README ordering mandatory: statistics near the top and the exact
14-part opening sequence. The README was restructured to match: four navigation badges (Website,
Documentation, Issues, Contact), the six required statistics as the first section after the
badges, the renamed sections, the five What's new categories with real known limitations,
combined Contributing and support, and combined Acknowledgements and licensing followed by the
sibling `## License` heading required by existing tests.

The validator now parses the opening in one sequential pass (centred logo, H1, centred tagline,
one-sentence description, exact four-badge paragraph, then Repository statistics), compares the
complete H2 list so no extra section can appear, limits README badges to exactly four navigation
plus six statistics, rejects extra counters such as last-commit or Downloads, and requires the
five What's new categories with content. The description check is structural (one sentence up to
40 words starting with Spotium), not tied to one literal phrase. Negative tests confirmed that a
swapped tagline/description, an extra H2, an extra header badge, an extra statistics counter and
a wrong badge order all fail validation; a rewritten valid description passes. The ordering
follow-up ended at 931 visible words / 174 lines; after the version identity correction below,
the current README is **999 visible words / 180 lines** (budget 1000).

## Version identity correction (24 December 2026)

The owner corrected the project direction: the upcoming release is **Spotium v4**, not PwEevee
`3.6.2`; that earlier assumption is superseded. Spotium v4 is planned as version `4.0.0`, with
an initial GitHub prerelease/development preview (target 24 December 2026 only if repository,
build and release checks are ready), a stabilization target before 31 December 2026 only if
testing and verification support it, and official stable v4 only after all mandatory gates.
Dates are targets, not guarantees; a preview may be unstable, is for testing and feedback, is
not official stable and is not for everyday use. Milestones stay separate: Phase 22
transformation, Spotium v4 prerelease, stabilization, official stable v4.

Completed in the worktree:

- Updated current identity and release wording in `README.md`, `CHANGELOG.md`, release notes and
  human docs; added `docs/detailed/development/versioning.md` (scheme, metadata audit, migration
  and readiness work), rewrote release-process identity/gates, and linked versioning from detailed
  docs, agents and `AGENTS.md`. Existing GitHub `v3.6.2-dev.1-preview` is kept as an earlier
  test preview, **not Spotium v4**, with 0 assets and preserved history.
- Extended `status-facts.json` to schema v2 and validator enforcement of Spotium v4, target
  conditionality, preview communication and non-v4 classification of the old preview; updated
  the bug-report placeholder. Negative checks confirmed missing not-published/target/preview
  wording, missing not-v4 marking and misclassified facts all fail validation.
- Audited metadata without editing it: `version.txt` remains inherited `3.6.2`; package
  identifiers `com.spotipw`, legacy PwEevee update feed/production endpoint, source-stable/beta
  JSON feeds (max 3.6.0), parser test fixtures and CI kit fallback remain migration work.
  `v4.0.0-dev.1-preview` / `Spotium-4.0.0-dev.1-unstable.ipa` fit the existing parser by code
  inspection; startup/version source is `version.txt` via `SG_VERSION`, so it must migrate only
  as release work. No app/build/feed/release/IPA change was made.
- New report: `outputs/phase22-version-identity-audit.md`. This correction and the README
  ordering follow-up are uncommitted worktree changes; no commit or push was made.

One follow-up `freebuff-auditor` review ran (no second audit). Worthwhile findings were fixed:
`docs/guides/settings-reference.md` now identifies the live preview as `v3.6.2-dev.1-preview`,
not Spotium v4, and says no Spotium v4 prerelease exists; the FAQ no longer claims an unverified
website rebuild; README scopes rejection to preview update checks and says plainly that previews
are not for everyday use; the `Spotify v4` typo was corrected; `verification-status.md` shows the
current validator count; `SG_DEV_BUILD` is documented for pipeline preview numbering; and the
validator now rejects `Spotify v4` and checks release/status wording across all human docs. The
README count after these fixes is 999 visible words / 180 lines.

## Final acceptance review (new visitor perspective)

| Question | Result |
|---|---|
| Understand Spotium in 30 seconds? | Yes — header, one-line description, “What Spotium is”, badges and a concise feature/status overview make the product and its limits clear. |
| See genuine examples? | Yes — six screenshots and two recordings captured from current real harness sources, every one labelled simulator with fixtures disclosed. |
| Understand what works? | Yes — status labels and the explicit statement that no feature is Available/device-verified yet; what exists and its evidence level are linked. |
| Identify current release situation? | Yes — upcoming Spotium v4 not published yet with conditional targets; earlier `v3.6.2-dev.1-preview` test preview is not v4 and has no IPA asset; no stable release; canonical pipeline blocked (32/77 complete, 45 unmet); update isolation and metadata migration explained. |
| Find installation instructions? | Yes — clearly states no public IPA/install route, then links setup/building and the maintainer-only unstable preview path without presenting it as ready to use. |
| Find support? | Yes — disabled Issues explained, support email, security policy and Code of Conduct linked; website status made honest. |
| Contributor starts without agent docs? | Yes — CONTRIBUTING + human getting-started/developer docs cover setup, building, testing, layers, CLA and PR expectations. |
| AI agent finds detailed instructions? | Yes — `AGENTS.md` index → instructions, workflows, procedures and sensitive-subsystem required reading under `agents/`. |

## Preserved protections and known limits

- 77-requirement foundation gate unchanged and still fail-closed; canonical pipeline not run and
  no IPA built/published.
- Fail-closed IPA verifier, Spotify 9.2.4-only policy, preview/production update isolation,
  GPL-3.0 root license and authorized-successor scope unchanged; no secrets, IPAs, `.deb`s,
  decrypted inputs or raw Chroma evidence added.
- No feature has Spotify 9.2.4 runtime or physical-device verification; the simulator captures are
  not device evidence and the README says so.
- External website is still an offline predecessor page and cannot be updated from this repository.
- The Phase 22 transformation was committed and pushed to the authorized `spotium` remote only
  (`a079a5c`, merge `2f04df5`); `pweevee` and `upstream` were not pushed and no history was
  rewritten. The README-ordering follow-up and the Spotium v4 version-identity correction are
  currently uncommitted worktree changes; they were not committed or pushed because those
  requests did not ask for it.
