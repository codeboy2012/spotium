# README redesign — Phase 22 final pass

Date: 24 December 2026
File: [README.md](../../README.md)
Baseline before this pass: `66d402e` (earlier Phase 22 work already committed).

## Objective and outcome

The README is the public landing page for visitors, users, developers and evaluators. This pass
replaced the earlier 14-section/six-statistics README with the final human-first structure required
by the Phase 22 brief: 16 ordered sections, all 15 supplied ShieldCN repository badges, the
Agent-friendly badge, a categorized simulator gallery, a user-value feature overview, an explicit
Documentation section and clear release/installation limits.

The current README is **1,200 visible words, 242 lines and 18,127 bytes**. The validator enforces
a 1,250 visible-word budget and a 320-line limit. Most added words come from the required badge
labels/groups, the Documentation section and the expanded feature table. The page remains
human-first: no internal engineering logs, no AI workflows and no invented availability claims.

## Mandatory order implemented

| # | Required section | README implementation |
|---:|---|---|
| 1 | Branding, logo, title, tagline | Centred 180 px app icon (96 px display), `Spotium` H1 and `Spotium v4 — a feature rich iOS tweak…` tagline |
| 2 | Short project description | One sentence starting `Spotium v4` (under 40 words) |
| 3 | Navigation badges | Website, Documentation, Issues, Contact — four `<img.shields.io>` badges in that order |
| 4 | Repository statistics and agent-friendly badges | `## Repository statistics` immediately after navigation; 15 ShieldCN repository badges plus Agent-friendly badge, grouped into activity/health/metadata/documentation |
| 5 | What is Spotium? | `## What is Spotium?` — product summary, two looks, no affiliation, no Premium unlocking |
| 6 | Screenshots and screen recordings | `## Screenshots and screen recordings` — four categories with only authentic simulator evidence |
| 7 | Feature overview | `## Feature overview` — eleven user-value rows with honest status labels |
| 8 | How Spotium works | `## How Spotium works` — Theos tweak injected into user-supplied IPA; no account/backend |
| 9 | Latest release and development status | `## Latest release and current development status` — exact temporary notice, unpublished Spotium v4 preview, earlier non-v4 preview, 32/77 gate, unverified runtime |
| 10 | What's new | `## What's new` — Added, Changed, Fixed, Removed, Known Issues |
| 11 | Compatibility and requirements | `## Compatibility and requirements` — Spotify 9.2.4/9.2.8 policy, iOS requirements, build tools |
| 12 | Installation and getting started | `## Installation and getting started` — no public build, offline predecessor website, source build and maintainer preview limits |
| 13 | Documentation | `## Documentation` — human hub, getting started, features, guides, FAQ, troubleshooting, compatibility, release notes, changelog, detailed engineering index |
| 14 | Contributing and community | `## Contributing and community` — Contributing and `### Support` (preserves `README.md#support`), CLA, conduct, security, support email |
| 15 | Acknowledgements | `## Acknowledgements` — PwEevee/Pixie/Chroma/third-party credits and lineage |
| 16 | License | `## License` — GPL-3.0 statement, authorized-successor paragraph, `NOTICE.md`, `eligible`, `not a general relicensing`; final H2 split kept for existing licensing tests |

## Badge section

- Four navigation badges stay in the header (`img.shields.io`).
- Repository badges use the exact supplied ShieldCN light URL patterns and matching dark-mode URLs
  (`mode=dark`) inside `<picture>` blocks: dark `<source media="(prefers-color-scheme: dark)">`
  and light `<img>`. No hardcoded counts are shown.
- Layout groups, in order:
  - **Repository activity:** stars, forks, watchers, branches, contributors, last commit, commits.
  - **Project health:** open issues, closed issues, open PRs, closed PRs, merged PRs, CI.
  - **Project metadata:** release, license.
  - **Documentation:** Agent-friendly, linked to root `AGENTS.md`.
- All 15 repository badges use the `codeboy2012/spotium` identifier. The low-activity testing
  repository keeps every badge as required.
- The section states that badges load dynamically from ShieldCN, GitHub Issues is disabled, and
  the release badge does not make an unstable preview a stable release. The full endpoint check is
  in [BADGE-VALIDATION.md](BADGE-VALIDATION.md).

## Gallery, feature overview and docs section

- Gallery categories: **Main interface** (player simulator), **Music playback** (lyrics simulator
  plus player→lyrics recording), **Settings and customization** (settings, lyrics style,
  vibrations plus lyrics-style recording), **Workshop and shaders** (Workshop simulator). Every
  capture is labelled simulator; track/artwork/lyrics fixtures and real-source provenance are
  disclosed and linked to `assets/README.md`.
- Native look and Audio effects are explicitly absent because no genuine capture exists. Legacy
  and Chroma media are historical only and never shown as Spotium proof.
- Feature overview uses the established honest labels — **Available** (none yet),
  **Experimental**, **In development**, **Not currently available** — and describes user value:
  interface customization, music playback, Local Files, Live Activities, listening statistics,
  audio customization, Workshop/presets, themes/icons/shaders, Pixie/downloads/Web Player, privacy
  and quality-of-life, and unavailable Chroma/cloud/public release items. It states that nothing
  is ready for daily use.
- Documentation section links the human docs hub and every main visitor page, detailed engineering
  docs, release notes and changelog. It does not include agent instructions.

## Required statements preserved

- Exact temporary-repository notice and temporary-lifetime sentence (phases 19–21 tests and
  validator still pass).
- `development previews, not official releases`.
- `https://spotium.dpdns.org/` described as an offline predecessor page, not a Spotium download
  source.
- Spotium v4 identity, conditional 24 December 2026 preview target, before-31-December-2026
  stabilization target, “targets, not guarantees”, preview warnings (unstable, testing/feedback,
  not official stable, not for everyday use).
- Earlier `v3.6.2-dev.1-preview` test entry identified as **not Spotium v4**, 0 assets.
- Foundation gate **32 of 77 complete, 45 unmet**; no runtime/device verification; no stable
  release; no public IPA.
- GPL-3.0 License-section wording required by licensing tests.

## Validator changes

`scripts/validate-docs.py` now enforces:

- the 16-section README order (13 H2 headings after the header) and rejects the old heading names;
- exactly four `img.shields.io` navigation badges and exactly 16 ShieldCN `<picture>` blocks with
  exact light URLs, dark-mode counterpart, alt names, and expected link targets;
- all 15 repository badge URLs contain `codeboy2012/spotium`, and the Agent-friendly badge is in
  the Documentation group and links to `AGENTS.md`;
- 32 total `shieldcn.dev` URLs (16 light + 16 dark) and group labels;
- badge labels/counters, dynamic-badge statement, Issues-disabled note and release-badge caveat;
- README Documentation section links, `### Support` anchor and no agent instructions beyond the
  Agent-friendly badge;
- shared What's new topics must stay in the same category in README and the CHANGELOG Unreleased
  section (catches category drift such as per-song reverb-room memory);
- release/version/notice/licensing/gallery/facts checks carried forward from earlier passes.

## Not changed

No app source, build configuration, `version.txt`, update channel, release metadata, IPA or
website content was changed. The README does not add download claims, Chroma screenshots,
fabricated statistics or AI workflows.
