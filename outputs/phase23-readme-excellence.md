# Phase 23 — README Excellence & Repository Transition Preparation

**Date:** 24 December 2026
**Scope:** documentation, README, badge/navigation contract, media presentation review and
repository-transition planning. **No application source, behaviour, gates, version metadata,
update feeds, policies, tags, releases, branches or Git history were changed.** No IPA or binary
was built or published. The planned repository migration was **not** performed.

## Baseline repository state (recorded before edits)

- Branch: `main`; `HEAD`: `3f4492c1d0b260b498b10ecaeec2190495c9f506`; working tree clean.
- Remotes:
  - `pweevee` → `https://github.com/codeboy2012/PwEevee.git`
  - `spotium` → `https://github.com/codeboy2012/Spotium.git` (currently resolves to the temporary
    public testing repository)
  - `upstream` → `https://github.com/skopevoj/spoti.pw.git`
- Local `main` tracked `upstream/main`; only local branch was `main`. The local
  `pweevee/main` remote-tracking ref was stale at `84116d8`, while live `git ls-remote pweevee`
  reported `main` = `1c58f499b4e4566588814f6627eceb1c4fc06c34` and
  `cla-signatures` = `5afa9db94b60487899df9b075f98400d15ad829c`.
- Live `git ls-remote spotium`: `main` = `3f4492c1d0b260b498b10ecaeec2190495c9f506`;
  tag `v3.6.2-dev.1-preview` = `8e4419057c7b55a512a3bd43ce0a354a7cbeb06f`.
- Local history checks: PwEevee and temporary histories share root `b348d6d` and merge base
  `f0fd8ef`; the temporary history also merges separate root `77aac62` at `8e44190`. Neither
  `main` is an ancestor of the other (276 commits on temporary history; cached `pweevee/main`
  had 540 at stale `84116d8`). Histories must remain separate branches.
- GitHub API observations on 24 December 2026 (rechecked with HTML release pages after API rate
  limiting):
  - Temporary `codeboy2012/spotium`: public, default `main`, Issues/Projects/Wiki/Discussions
    and private vulnerability reporting **disabled**, forking allowed, GPL-3.0, description
    identifies it as a temporary public development/testing repository; one prerelease
    `v3.6.2-dev.1-preview` (titled *Spotium 4.0.0 Development Preview (unstable, temporary
    repository)*, 0 assets, published `2026-12-24T06:46:37Z`); Actions and branch-protection APIs
    returned HTTP 401 without authentication (state **unverified**, not assumed disabled).
  - `codeboy2012/PwEevee`: public, default `main`, Issues/Projects/Wiki/Discussions **enabled**,
    private vulnerability reporting **enabled**, forking allowed, 68 stars / 16 forks, `CLA.md`
    present on `main`, 24 unique tag names; **21 GitHub releases with 44 assets** (30 IPA, 12
    `.deb`, 1 Markdown validation report, 1 `SHA256SUMS.txt`), including a publicly downloadable
    legacy `PwEevee-3.6.2.ipa` (HTTP 200 via release-assets redirect) and `.deb`. These assets
    are historical predecessor builds (and some decrypted/reference-named or older community
    builds), not Spotium v4. Twenty-one releases correspond to 21 of the 24 tags; `v0.18.0`,
    `v0.19.0` and `v3.6.0-build` have no GitHub release entry.
- Website: `https://spotium.dpdns.org/` returned HTTP 200 with the title *PwEevee — the site is
  offline, the project is not*; it contains PwEevee links and no Spotium download source.
- Source checks (read-only): production update feed still uses `codeboy2012/PwEevee`; preview
  (`SG_DEVELOPMENT_PREVIEW=1`) update URL and parser expect marked prereleases from
  `codeboy2012/spotium` with a validated IPA asset; testing raw-resource base uses
  `codeboy2012/spotium/main` only under testing flags; preview app links use `SGRepoURL` and
  `#signing`; at that baseline, `Tour.m` “Report a bug” still built `SGRepoURL + /issues`
  (preview pointed to the disabled temporary Issues page — documented as future app work; this
  documentation pass did not change it). A later app change routed preview builds to the support
  email while keeping production on PwEevee Issues; no source-modifying action was performed in
  this Phase 23 documentation pass.

## README changes

`README.md` was rewritten as a visitor-first project homepage, keeping the required 16-part
order: branding/logo/name/tagline → one-sentence description → navigation → repository
statistics + Agent-friendly badge → What is Spotium? → Screenshots and recordings → Feature
overview → How Spotium works → Latest release and current development status → What's new →
Compatibility and requirements → Installation and getting started → Documentation → Contributing
and community → Acknowledgements → License.

- **Size:** 1,298 visible words, 196 lines, 18,841 bytes (word budget raised from 1,250 to 1,300
  in the validator to fit the newly required three-category distinction, Signing anchor,
  transition link and qualified PwEevee legacy-release disclosure; the final wording stays under
  the budget).
- **Navigation:** `Website`, `Documentation`, `Release`, `Contact` — no Issues badge and no
  non-working Support destination. `Release` points to
  `https://github.com/codeboy2012/spotium/releases` and renders as a valid SVG badge.
- **Testing-repository explanation:** a dedicated three-row table separates
  **testing-repository restrictions** (Issues disabled, public bug filing unavailable, preview
  repository/update testing, temporary metadata and test release; explicitly “not permanent
  Spotium product limits”), **actual product limitations** (fail-closed foundation gate 32 of 77,
  45 unmet; unauthorized distribution; Spotify 9.2.4 only; partial/missing features; inherited
  3.6.2 metadata) and **verification limitations** (source, host/static, simulator harness,
  Spotify runtime, physical device; no feature Verified in Spotify; simulator fixtures).
  Availability wording is qualified: no Spotium v4 IPA exists in this testing repository, while
  the predecessor PwEevee repository keeps 21 historical public releases with 44 assets
  (including legacy `PwEevee-3.6.2.ipa` and `.deb`), which are not Spotium v4.
- **Feature overview:** scannable user-value table using exact labels **Verified in Spotify**,
  **Experimental**, **In development**, **Not currently available**; no feature labelled
  Verified; experimental reliability caveat included; Chroma/unauthorized cloud and public IPA
  remain Not currently available.
- **Release/status section:** Spotium v4 upcoming; temporary repository for development/testing;
  no stable Spotium v4 release; first v4 preview prerelease not published; no installable IPA is
  published for Spotium v4 (legacy PwEevee releases remain public historical downloads, not v4);
  canonical IPA build blocked by source-foundation gate; earlier `v3.6.2-dev.1-preview` is from
  the inherited 3.6.2 line, has zero assets and is not Spotium v4; 24 and 31 December 2026 are
  conditional targets, not guarantees; preview is unstable, for testing/feedback, not official
  stable and not for everyday use.
- **Screenshots and recordings:** preserved the six simulator screenshots and two simulator
  recordings with explicit simulator labels, screenshot/recording distinction, fixture/simulated
  content disclosure, provenance link, Chroma/legacy exclusion, and “no genuine capture yet”
  note. No fake, physical-device or Chroma evidence was added.
- **What's new:** exact H2/H3 categories Added, Changed, Fixed, Removed, Known Issues;
  repository-presentation changes separated from product changes; no historical work attributed
  to the wrong release.
- **Installation/getting started:** no ready-to-install Spotium v4 build; legacy PwEevee releases
  remain public historical downloads (not v4); website accurately described as an offline
  predecessor page, not a Spotium download source; source-build and maintainer preview paths;
  added `### Signing` so the preview signing-help link (`#signing`) resolves.
- **Documentation/Contributing:** links to human docs, engineering detail, transition plan,
  contributing, security, commercial use, conduct; kept `### Support` with real email and
  no instruction to use disabled GitHub Issues.

## Documentation changes

- **Created** `docs/detailed/development/repository-transition.md` — planned-only migration
  document with all ten required areas (ownership/canonical identity; histories; branch mapping;
  history preservation; remotes/upstream; tags/releases; GitHub settings/integrations; update
  endpoints/repository references; CI/automation; validation/rollback), plus a migration
  checklist and explicit preconditions before execution.
- Updated human docs: `docs/README.md`, `docs/features/README.md`, `docs/faq.md` (new “Which
  limitations are temporary testing-repository choices?” answer), `docs/getting-started.md`,
  `docs/troubleshooting.md`, `docs/compatibility.md`, `docs/release-notes.md`,
  `docs/guides/settings-reference.md`, `docs/guides/pixie-download-manager.md`; all qualify
  availability as no Spotium v4 IPA while disclosing that legacy PwEevee public releases remain
  downloadable and are not Spotium v4.
- `SECURITY.md`: removed the obsolete “open a GitHub issue” fallback, merged duplicate bullets,
  and states that Issues and GitHub private vulnerability reporting are disabled in this
  temporary repository (email is currently the only channel); notes canonical PwEevee private
  vulnerability reporting is enabled and must be rechecked/updated during transition.
- Updated engineering docs: `docs/detailed/README.md`,
  `docs/detailed/development/versioning.md`, `docs/detailed/development/release-process.md`,
  `docs/detailed/development/repository-structure.md` (accurate `.gitignore` wording), and
  `docs/detailed/verification/verification-status.md` (current-state wording only; 0
  runtime/device verification facts unchanged); transition doc records 21 releases / 44 assets
  (30 IPA, 12 `.deb`, 1 Markdown report, 1 `SHA256SUMS.txt`), 24 tags (3 without releases),
  private vulnerability reporting, and post-rename availability/security wording updates.
- Updated `CHANGELOG.md`: moved the simulator media gallery from Added to Changed as repository
  presentation, expanded the repository-presentation bullet (README navigation/badges/gallery,
  testing-vs-product-vs-verification language, transition plan, human/engineering/agent docs),
  and standardized `Known Issues` heading spelling.
- Updated contributor/agent guidance: `AGENTS.md` (still a concise index),
  `agents/README.md`, `agents/instructions.md`,
  `agents/workflows/documentation-and-media.md`, `agents/workflows/releases.md`, and
  `CONTRIBUTING.md` for labels, navigation, the three-category distinction, Signing/Support
  anchors, transition-plan reference, and Phase 23 record.
- Historical Phase 22 reports and evidence were preserved without rewriting; new material is in
  `outputs/phase23-readme-excellence.md` (this report) and the transition document.
- `scripts/validate-docs.py` updated for the new navigation, labels, exact `### Signing` /
  `### Support` headings, three-category distinctness, migration document numbered sections/
  preconditions/checklist and release/PVR facts, qualified availability claims (forbids
  unqualified “no IPA on any release” wording and requires legacy PwEevee disclosure), README
  word budget (1,300), simulator-gallery category and `Known Issues` capitalization.

## Testing-repository restrictions clarified

- GitHub Issues is disabled on the temporary public repository; public bug reporting is
  unavailable and issue templates redirect to README `#support` (email).
- GitHub Discussions, Projects and Wiki are disabled on the temporary repository per API
  observation; README states the user-facing restriction (Issues/public bug filing) without
  promising unavailable workflows.
- Preview builds use the temporary repository for update-check testing; its metadata, earlier
  zero-asset test preview and expected take-down are temporary choices, not permanent Spotium
  product decisions.
- The repository-level settings gap is recorded in the transition plan: after the future rename,
  canonical PwEevee settings (Issues enabled, private vulnerability reporting enabled) apply, so
  the temporary repository's disabled Issues and PVR settings do not carry over automatically;
  `testing`-branch `SECURITY.md` and support wording need a migration-time update.

## Product limitations retained

- Canonical Spotium v4 IPA build blocked by the fail-closed foundation gate: **32 of 77**
  Chroma 1.2 requirements complete, **45 unmet**; distribution of compiled builds not authorized
  while provenance questions remain.
- Spotify 9.2.4 (build `920402656`) only; Spotify 9.2.8 unsupported/fail-closed; 9.1.90 is
  legacy reference only; Native look iOS 16+, Redesigned iOS 18+, Live Activity iOS 17+.
- No stable Spotium v4 release and no Spotium v4 prerelease published; this testing repository's
  only release is the zero-asset `v3.6.2-dev.1-preview`; no Spotium v4 public IPA/`.deb` exists;
  version metadata remains inherited `3.6.2`. **Legacy fact retained:** predecessor PwEevee has
  21 public releases with 44 assets (30 IPA, 12 `.deb`, 1 Markdown report, 1 `SHA256SUMS.txt`),
  including downloadable `PwEevee-3.6.2.ipa`; those are historical predecessor/community/
  reference-named builds, not Spotium v4, and are not supported or verified here.
- Chroma Plus/Hub/cloud Workshop/cloud translation, Chroma themes/tab-bar shaders/HDR/visualizer
  backgrounds, a Spotium public IPA and other unimplemented items remain **Not currently
  available**; gesture zones remain inert on 9.2.4; experimental features are not Spotify-verified.
- Website remains the offline predecessor PwEevee page; not rebuilt or updated by this phase.
- Legacy PwEevee 3.6.2 records remain historical; they were not relabelled Spotium v4.

## Badge and navigation validation

- Preserved all 15 required ShieldCN repository statistics badges grouped as activity (7), health
  (6), metadata (1), documentation/Agent-friendly badge (1) using `<picture>` light/dark variants
  for `codeboy2012/spotium`; all 16 badge image URLs, grouping and alt text are intact, and the
  Agent-friendly badge links to `AGENTS.md`.
- Each of the 16 picture badges has one dark `<source srcset>` and one light `<img src>` URL;
  all 16 dark and 16 light URLs (32 total) reference the expected source and return HTTP 200 with
  `image/svg+xml` content (the `www.shieldcn.dev` host redirects to `shieldcn.dev`, followed and
  verified). All 15 repository badge image URLs contain `codeboy2012/spotium`; the Agent-friendly
  badge is the required docs badge and links to `AGENTS.md`.
- Navigation badges are exactly Website, Documentation, Release, Contact (4 `img.shields.io`
  URLs, all HTTP 200 SVG). No Issues or Support navigation badge exists.
- Link fix found during validation: the original Star and Watcher badge anchors
  (`/stargazers`, `/watchers`) returned HTTP 404 on this zero-star temporary repository; both
  anchors now point to `https://github.com/codeboy2012/spotium` (HTTP 200), still referring to
  `codeboy2012/spotium`. The validator's expected-anchor list was updated to match; no badge
  image URL, grouping, label or alt text changed.
- Live README link check: 53 unique external URLs from badge images/anchors and Markdown links
  all returned HTTP 200; all local README paths resolve; `#support` resolves to `### Support` and
  `### Signing` exists for the preview `#signing` anchor (enforced by the validator).

## Gallery validation

- **Files:** 6 screenshots (`player-look-simulator.jpg`, `player-lyrics-simulator.jpg`,
  `settings-home-simulator.jpg`, `settings-lyrics-style-simulator.jpg`,
  `settings-vibrations-simulator.jpg`, `workshop-simulator.jpg`, 116,110–190,459 bytes) and 2
  recordings (`player-lyrics-simulator.mp4`, `settings-lyrics-style-simulator.mp4`), all
  simulator captures from an iPhone 16e / iOS 26.3 Simulator harness captured 24 December 2026.
- Each README reference is labelled simulator; fixtures (track names, artwork, lyrics, dock
  previews) are disclosed; provenance linked to `assets/README.md`; screenshots and recordings
  are distinguished; Chroma and legacy promotional material are excluded.
- Validation: all six Markdown image references and both recording links exist, are non-empty,
  and pass the documentation validator's link/reference and required-media checks; the gallery
  uses local repository media only (no external image hosts). GitHub's rendered README was
  **not** visually inspected; layout was checked from the Markdown structure and validator.

## Repository migration plan and branch mapping

The plan is documented in `docs/detailed/development/repository-transition.md` and is **planned
only**:

- Rename `codeboy2012/PwEevee` → `codeboy2012/Spotium` (same repository identity/history; not a
  transfer to a new owner). Preserve canonical `main` with full PwEevee main-line history.
- Preserve the temporary `codeboy2012/spotium` repository's full `main` history as a new branch
  named `testing` in the canonical repository; do not squash, rewrite or overwrite `main`.
- Keep existing PwEevee branches (observed `main`, `cla-signatures`) and their names; preserve
  other branches and all 24 PwEevee tags, 21 releases and 44 assets (30 IPA, 12 `.deb`, 1
  Markdown report, 1 `SHA256SUMS.txt`; 21 tags have releases; `v0.18.0`, `v0.19.0` and
  `v3.6.0-build` do not; `PwEevee-3.6.2.ipa` is publicly downloadable today). Legacy PwEevee
  assets are historical and not Spotium v4. Temporary tag/release `v3.6.2-dev.1-preview` stays
  as-is (not Spotium v4, zero assets, no IPA), with any copying to canonical handled separately
  with owner approval.
- Post-rename consequences recorded: canonical `main` keeps PwEevee settings (Issues and PVR
  enabled, unlike the temporary repository), so `testing`-branch README/FAQ/getting-started/
  troubleshooting/CHANGELOG wording that says "this repository's only release" must be updated for
  the shared canonical repository; legacy releases remain public but not Spotium v4.
- History-preservation guarantees: no squash/rebase/filter/force-push, explicit refspec
  `main:refs/heads/testing`, full-history fetch, backups, before/after `git ls-remote` comparison,
  no deleting branches/tags/releases, default branch stays canonical PwEevee `main`.
- Ten required topics, migration checklist, preconditions, validation pass criteria and rollback
  procedure are included. The document explicitly records update-channel hazards: after rename,
  testing raw-resource `/main/` would point to canonical PwEevee `main` and must change before use;
  preview repo URL/parser path would resolve canonical; production feed/legacy feeds need separate
  owner-approved migration; CLA workflow guard matches the case-insensitive canonical name but
  scope must be verified; `main`-relative links/templates point to PwEevee `main`.

## Validation results

Run on 24 December 2026 from the project root; all commands exited 0 unless noted.

| Check | Result |
|---|---|
| `python3 scripts/validate-docs.py` | PASS — 211 Markdown files checked in this pass (the current validator reports 212 after the development-preview report was added), 72 required files, 85 feature IDs, no broken links, stale layout or unsupported claims |
| README metrics (validator counter) | 1,298 visible words (limit 1,300), 196 lines, 18,841 bytes |
| `python3 scripts/branding-audit.py --quiet` | PASS — exit 0 |
| `python3 scripts/branding-audit.py --self-test` | PASS — 11 cases passed |
| `python3 scripts/generate-feature-matrix.py --check` | PASS — `feature-matrix.md` up to date (85 IDs) |
| `sh harness/phase8/test.sh` | PASS — all host/static, docs, matrix, branding, intake, host stats, preference and static checks OK |
| `python3 harness/phase11/test_phase11.py` | PASS — 9 tests OK (licensing/provenance and entitlement regressions) |
| `python3 harness/phase19/test_static.py` | PASS — 98/98 checks |
| `python3 harness/phase20/test_static.py` | PASS — 106/106 checks |
| `python3 harness/phase21/test_static.py` | PASS — 181/181 checks, 0 failures |
| `sh harness/regression/test.sh` | PASS — 8,858 checks, 0 failures |
| `sh scripts/check-layers.sh` | PASS — exit 0 |
| Live README badge/link check | PASS — 53/53 unique external URLs HTTP 200; 36 badge SVG URLs valid (32 ShieldCN + 4 Shields nav); 16 picture badges with paired dark/light variants and alt text; all local links/media exist; `#support` anchor resolved |
| Validator negative tests | PASS — 11/11 mutations produced findings: Issues nav, non-exact Signing/Support headings, old `Available` label, missing testing/product/verification distinctions, open-issue instruction, over-budget README, missing legacy PwEevee disclosure and unqualified “no release carries an IPA” claim |
| Transition document structure check | PASS — 10 numbered sections, explicit preconditions heading and migration checklist heading present; required release/PVR facts present |

Note: an initial check showed the Star/Watcher badge anchors returning HTTP 404; that was fixed as
recorded in the badge section, and the full live link check was rerun after the fix (53/53 HTTP
200). All checks in this table were also rerun after the independent-review fixes; all pass.
All checks are host/static or read-only network checks; none prove Spotify runtime or on-device
behaviour.

## Independent review findings

One independent read-only review (`freebuff-auditor`) ran after the initial Phase 23 draft. It
independently reran the validator, branding, feature-matrix, focused harnesses and link checks,
and raised these substantive findings, all fixed before this final report:

1. **Unqualified release/availability claims contradicted real PwEevee releases.** Live GitHub
   data showed the predecessor `codeboy2012/PwEevee` repository has **21 releases / 44 assets**
   (30 IPA, 12 `.deb`, 1 Markdown report, 1 `SHA256SUMS.txt`), including a publicly downloadable
   `PwEevee-3.6.2.ipa`. The README, docs, CHANGELOG and report had said “no IPA”, “no release
   carries an IPA” or “the only release” without scoping to Spotium v4/this testing repository.
   **Fix:** every affected document now states no Spotium v4 IPA exists, that this testing
   repository has only the zero-asset test preview, and that legacy PwEevee public releases remain
   downloadable but are not Spotium v4; the validator forbids the unqualified phrasings and
   requires the legacy disclosure.
2. **Transition plan lacked the PwEevee release/asset inventory and post-rename consequences.**
   **Fix:** the plan now records 21 releases, 44 assets, type counts, 24 tags (3 without releases),
   public legacy `PwEevee-3.6.2.ipa`/`.deb`, and requires updating `testing`-branch “this
   repository's only release” wording because canonical repository releases will be visible after
   rename; preconditions, checklist and pass criteria were updated.
3. **Private vulnerability reporting was missing from the settings audit.** Observed: enabled on
   PwEevee, disabled on the temporary repository. **Fix:** added to the settings table,
   preservation list, preconditions, checklist and pass criteria; `SECURITY.md` now records both
   disabled settings and the canonical PVR state needing a migration-time update.
4. **Report inaccuracies and weaker checks.** **Fix:** updated README byte count, removed “all 16
   links intact” wording, separated 24 tags from 21 releases, strengthened transition-document
   validation from keyword presence to required numbered sections/preconditions/checklist plus
   release/PVR facts, corrected `.gitignore` wording in `repository-structure.md`, merged duplicate
   `SECURITY.md` bullets, and trimmed/consolidated README wording to 1,298 words (under budget).

Residual non-blocking notes: availability status is restated across several documents (guarded by
validator checks for the main human docs and README); authenticated GitHub settings/Actions/
protection state remains unverified; no second audit was run, per the brief. No finding remained
that blocks the acceptance criteria.

## Remaining limitations and unverified items

- No Spotify runtime or physical-device verification exists; all implemented features remain
  Experimental/In development, and 0 features are Verified in Spotify. All checks below are
  host/static (plus existing simulator harness evidence), not runtime proof.
- GitHub's rendered README was not visually inspected; validation is file/link/badge URL and parser
  based.
- GitHub Actions permissions, branch protection/rulesets, secrets, webhooks, GitHub Apps and fork
  settings were not readable unauthenticated and remain unverified until an owner-authenticated
  check.
- The external website is still the predecessor PwEevee offline page and cannot be changed here.
- The in-app `Tour.m` “Report a bug” link was fixed in a later app change: preview builds open
  the support email and production builds keep `SGRepoURL/issues`; this documentation-only phase
  did not change app code.
- Legacy `source-stable.json`, `source-beta.json`, production feed, preview raw-resource base and
  version/package metadata remain unchanged pending separate approved migration/release work.
- Temporary repository's CLA workflow/Actions state and GitHub private vulnerability reporting
  values come from live API observations during review; Actions/protection/rulesets/secrets/
  webhooks/apps remain unverified until an owner-authenticated check. Unauthenticated API rate
  limiting occurred during re-checking, so the PwEevee release/asset inventory was confirmed from
  live GitHub release HTML pages instead; assets were not downloaded or inspected.
- Legacy PwEevee public releases remain live on GitHub and include historical IPA/.deb and
  decrypted/reference-named builds; they were not modified, validated or endorsed by this phase.

## Commit IDs and remote status

At the end of this documentation pass, the changes were **not committed or pushed** because no
explicit commit/push request was part of that task. Commit and push status for later work is
recorded in Git history and the handoff message, not in this static report. Nothing was pushed to
`pweevee` or `upstream`; no branches, tags, releases or history were modified.
