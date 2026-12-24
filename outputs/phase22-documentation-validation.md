# Phase 22 — documentation validation report

Date: 24 December 2026

> **Earlier Phase 22 validation record — final state supersedes it.** The final validation run,
> 16-section README / badge audit, link check and delivery review are in
> [LINK-VALIDATION.md](phase22-repository-transformation/LINK-VALIDATION.md) and
> [FINAL-REVIEW.md](phase22-repository-transformation/FINAL-REVIEW.md). Current validator output
> checks 209 Markdown files (including `outputs/` and `.github/`), 71 required files; README is
> 16 sections / 16 ShieldCN picture badges / 1,200 visible words / 242 lines with a 1,250-word
> budget. Counts in this earlier report are historical.
Scope: Spotium human-first repository transformation (documentation, media, presentation and
tooling only; no working application behaviour change), including the subsequent README-ordering
follow-up and **Spotium v4 version identity correction**. The upcoming release is Spotium v4,
not PwEevee `3.6.2`; no release, version constant, feed or IPA was changed.

## Baseline and constraints recorded before edits

- Branch: `main`; baseline HEAD: `e1298659e5d069227352625238a61533622af45f`; baseline working tree
  clean.
- Remotes recorded: `spotium` (`https://github.com/codeboy2012/Spotium.git`), `pweevee`
  (`https://github.com/codeboy2012/PwEevee.git`), `upstream` (`https://github.com/skopevoj/spoti.pw.git`).
  Only `spotium` is authorized for push; no history was reset, cleaned, rebased, squashed or
  rewritten.
- GitHub metadata inspected live on 24 December 2026: `has_issues: false`, GPL-3.0, one
  non-draft prerelease `v3.6.2-dev.1-preview` (published 24 December 2026, zero assets), and the
  external website `https://spotium.dpdns.org/` is still an offline predecessor page. No external
  service or domain was changed.
- Existing technical evidence was preserved: all 85 Chroma disposition IDs, the 77-requirement
  foundation gate, fail-closed IPA verification, Spotify 9.2.4-only policy, preview/production
  update isolation, licensing/provenance files and historical reports remain in the repository.
  Tracked `outputs/` evidence was not modified.

## Checks run and results

| Command | Result | Notes |
|---|---|---|
| `python3 scripts/validate-docs.py` | **PASS** (exit 0) | 82 Markdown files checked, 71 required files, 85 feature IDs; no broken relative links/anchors, stale layout, internal tokens in human docs or unsupported claims. README contract, 1000-visible-word budget (currently **999 words / 180 lines**), dynamic stats/gallery checks, separate preview/Unreleased changelog checks, Spotium v4 identity/target/preview checks, human-doc release/status guards (including banned `Spotify v4`) and facts loaded from `status-facts.json` pass. |
| `python3 scripts/branding-audit.py --self-test` | **PASS** | 11 policy cases passed. |
| `python3 scripts/branding-audit.py --quiet` | **PASS** (exit 0) | 0 unexpected legacy branding occurrences; moved historical/agent docs classified as historical/internal documentation, never shipped. |
| `python3 scripts/generate-feature-matrix.py --check` | **PASS** | `docs/detailed/verification/feature-matrix.md` current (85 IDs). |
| `sh harness/phase8/test.sh` | **PASS** (exit 0) | Includes documentation validator, matrix freshness, branding audit, script syntax, evidence validation and Phase 8–9 host tests. |
| `python3 harness/phase11/test_phase11.py` | **PASS** (9 tests, exit 0) | Licensing consistency; one assertion was updated to follow the Phase 21 `SGLicenseCatalog`/`SGLicenseTexts` architecture instead of the old literal in `Licenses.m` (no licensing requirement weakened). |
| `python3 harness/phase19/test_static.py` | **PASS** | 98/98 checks, including the exact temporary-repository notice in README. |
| `python3 harness/phase20/test_static.py` | **PASS** | 106/106 checks, including preview/production isolation and README notice. |
| `python3 harness/phase21/test_static.py` | **PASS** | 181/181 checks, including license catalog, generated licence text freshness and README notice. |
| `sh harness/phase18/test.sh` | **PASS — earlier Phase 22 round, not rerun for identity correction** | 92 static checks for `CH-MI-10`/`CH-MP-12`, 3 flag-table simulator checks, 8 seed checks, real Local Files simulator harness 0 failures (booted iPhone 16e simulator). Unaffected by docs-only v4 correction. |
| `sh harness/regression/test.sh` | **PASS** (exit 0) | 8858 checks, 0 failures; confirms README has no donation/Discord terms and no Chroma promotional UI strings remain. |
| `python3 -m py_compile scripts/validate-docs.py` | **PASS** | Syntax check of the changed docs validator (the earlier round also compiled `branding-audit.py` and `generate-feature-matrix.py`; both were unchanged here). |
| `sh scripts/check-layers.sh` | **PASS** (exit 0) | Layer policy untouched; standalone check run for this correction. |

## Presentation and documentation validation details

### README contract

- Opening sequence matches the mandatory order: branding/logo/title/tagline; short one-sentence
  description; navigation badges (Website, Documentation, Issues, Contact); Repository
  statistics (Stars, Forks, Contributors, Open Issues, Latest Release, License) near the top;
  What Spotium is; Screenshots and screen recordings; Feature overview; How Spotium works; Latest
  release and current development status; What's new (Added, Changed, Fixed, Removed, Known
  Issues); Compatibility and requirements; Getting started and installation availability;
  Contributing and support; Acknowledgements and licensing, followed immediately by the separate
  `## License` H2 required by existing licensing tests. The validator parses the header in one
  sequential pass, compares the complete H2 list, enforces exactly four navigation badges and
  six dynamic statistics with no extra badges or counters, and requires the five What's new
  categories with content. Negative tests confirmed swapped header order, extra H2 sections,
  extra badges/counters and wrong badge order all fail.
- Length after the v4 identity correction: **999 visible words / 180 lines** (the ordering
  follow-up was 931 words / 174 lines). The validator counts words after stripping HTML, URLs,
  code blocks and Markdown and enforces a **1000-word budget** (raised from 950 to fit the
  required Spotium v4 identity, target-date and preview wording); the earlier draft reached
  ~1386 visible words and was trimmed. The massive Project Status section is gone; technical
  status lives in `docs/detailed/verification/`.
- Exact required strings verified by the validator and phase tests: the full Phase 20
  temporary-repository notice, the temporary-lifetime sentence, `development previews, not
  official releases`, the website URL, the GPL-3.0 License section wording (`authorized successor`,
  `NOTICE.md`, `eligible`, `not a general relicensing`), and the current foundation-gate status
  (**32 of 77** complete, **45 unmet**).
- Spotium v4 checks: README now uses Spotium v4, states the initial development preview is not
  published yet, gives 24 December 2026 and before-31-December-2026 targets as conditional and
  “targets, not guarantees”, describes preview limits, and marks the earlier
  `v3.6.2-dev.1-preview` as **not Spotium v4** with no downloadable asset.
- No AI-agent workflows or `AGENTS.md`/`agents/` links appear in the public README.
- Repository statistics sit near the top and are dynamic shields.io badges sourced from GitHub
  metadata for Stars, Forks, Contributors, Open Issues, Latest Release and License. No counts are
  hardcoded; redundant counters (last commit, repository label) were removed. The section notes
  that GitHub Issues is disabled, points to Support and links the latest-release section.

### Information architecture

- **Human docs** (`docs/`): `README.md` hub plus `getting-started.md`, `troubleshooting.md`,
  `faq.md`, `compatibility.md`, `release-notes.md`, `features/{README,audio-effects,lyrics}.md`,
  and `guides/{README,settings-reference,player-looks,pixie-download-manager}.md`.
- **Detailed docs** (`docs/detailed/`): `README.md` plus `architecture/` (11 pages),
  `development/` (8 pages, including `versioning.md`), `spotify-compatibility/` (3 pages), `verification/` (including the
  generated 85-ID matrix and archived technical known issues), `licensing-and-provenance/` (4
  pages, with historical provenance notices where old licence/path states are preserved),
  `historical-development-reports/` (preserved Chroma audit, locked-feature import plan,
  implementation record, predecessor PwEevee changelog) and `research-and-evidence/` (Chroma,
  Pixie, Vitrine research; legacy media provenance).
- **Agent docs** (`agents/`): `README.md`, `instructions.md`, `workflows/{changes,build-and-test,releases,documentation-and-media}.md`,
  `procedures/simulator-media.md`, `references/{tweaks,sensitive-subsystems}.md`, `deepseek.md`.
  Root `AGENTS.md` is a concise 49-line index that directs agents to read relevant detailed docs
  before editing sensitive subsystems, including versioning and release identity.
- **Root audit outcomes**: `CHROMA-PLUS-FEATURE-AUDIT.md`, `LOCKED-FEATURE-IMPORT-PLAN.md` and
  `SPOTIUM-IMPLEMENTATION-RECORD.md` moved to `docs/detailed/historical-development-reports/`;
  `DEEPSEEK.md` moved to `agents/deepseek.md`; the old changelog is preserved as
  `legacy-pweevee-changelog.md`; `CLA.md` and `COMMERCIAL-USE.md` (plus `LICENSE`, `NOTICE.md`,
  `SECURITY.md`, `CONTRIBUTING.md`, `CODE_OF_CONDUCT.md`) remain accessible at the root.
- **Legacy media**: the 22 tracked legacy WebPs moved to
  `docs/detailed/research-and-evidence/legacy-media/` with a README marking them unverified
  historical art; they are not used in the public gallery. No raw Chroma ODS archive or 665 MB
  media is in the repository. `docs/icon.png` remains byte-identical to
  `assets/branding/spotium-icon-1024.png` (the branding test and upstream icon URL require it);
  the README shows the existing 180 px `AppIcon-iphone-60x60@3x.png` (53 KB) at 96 px instead of
  loading the 1.5 MB file.

### Links, anchors and moved references

- All relative Markdown links, heading anchors and local HTML `src`/`href` attributes in 81
  Markdown files are checked by `scripts/validate-docs.py`; 63 relative links in detailed docs were
  corrected for the extra directory depth after the move, and all profile links to `outputs/` and
  root documents now resolve.
- `scripts/generate-feature-matrix.py` writes to
  `docs/detailed/verification/feature-matrix.md`; the matrix was regenerated and `--check` passes.
  Path constants in `scripts/phase20-roadmap-audit.py`, `scripts/phase7-chroma-disposition.py`,
  `scripts/phase19-roadmap-inventory.py`, `scripts/phase8-chroma-reports.py`,
  `scripts/branding-audit.py`, `scripts/pipeline.sh` comments, `harness/phase11/test_phase11.py`,
  `harness/phase18/test.sh`, Workshop references and vendor integration notes were updated to the
  new locations. `harness/player/build.sh` now selects `uname -m` so the simulator capture app
  builds on the host architecture (harness-only change).
- `docs/README.md` links every human section and the detailed index; `docs/detailed/README.md`
  links every detailed section; `AGENTS.md` links the agent entry files; `assets/README.md`
  documents every public media file and fixture. The README anchor `#support` is kept by the
  `### Support` subheading, so `.github/ISSUE_TEMPLATE/config.yml` still resolves.

### README media and provenance

- Public captures made 24 December 2026 from current source in an iPhone 16e, iOS 26.3 Simulator
  (local simulator identifiers are not published):
  - `assets/screenshots/player-look-simulator.jpg` (129 KB), `player-lyrics-simulator.jpg`
    (132 KB): `harness/player` (`PlayerHarness`) compiling real `Redesigned/Player`,
    `Redesigned/Kit` and `SGRKaraokeView` sources with explicit Spotify view-tree/artwork/lyrics
    fixtures and stubs.
  - `assets/screenshots/settings-home-simulator.jpg` (138 KB),
    `settings-lyrics-style-simulator.jpg` (113 KB), `settings-vibrations-simulator.jpg` (155 KB),
    `workshop-simulator.jpg` (186 KB): `harness/phase14` (`Phase14LookHarness`) compiling real
    `SGLook`/`SGModPage`/`LookPages`/Workshop sources with Spotify/network/engine stubs and a
    harness mock dock.
  - `assets/recordings/player-lyrics-simulator.mp4` (500 KB, 5.000 s, **444×960 portrait**
    H.264) and `assets/recordings/settings-lyrics-style-simulator.mp4` (34 KB, 2.798 s,
    **444×960 portrait** H.264): trimmed with `avconvert`, no audio; key frames were extracted and
    inspected for clean transitions and for selection of the Pillars lyrics style. Dimensions
    are measured output, not the `Preset960x540` name; the capture procedure now requires
    checking real dimensions (for example with `avmediainfo`) before documenting them.
- The gallery and `assets/README.md` state that Native look and Audio effects are not shown yet
  because no genuine capture exists; no legacy, Chroma or generated art was substituted.
- Each public image is labelled “simulator” in alt text/captions; recordings are labelled
  “(simulator)” and their filenames carry `-simulator`. `assets/README.md` lists every real source
  and fixture and explains what is deliberately excluded.

### Changelog and release claims

- `CHANGELOG.md` separates the **Published preview (earlier test build, not Spotium v4)**
  (`v3.6.2-dev.1-preview`, 24 December 2026, prerelease, 0 assets, update-check test notice,
  tag/title mismatch disclosed) from **Unreleased development changes (unstable, not yet
  published)**, which carries Added / Changed / Fixed / Removed / Known issues / Compatibility.
  It states that Spotium has no stable release, no Spotium v4 prerelease is published yet, labels
  previews unstable and distinguishes the Spotium v4, stabilization and stable milestones. The
  validator requires both sections, all six Unreleased categories, v4 wording/targets, and a
  Published preview section marked not Spotium v4 with no downloadable assets.
- `docs/release-notes.md` opens with Spotium v4 identity and conditional targets, separates
  current status, milestones, unreleased work and the earlier test preview, and links the
  versioning page. `docs/detailed/development/release-process.md` records the v4 scheme, current
  32/77 gate status and separate preview/stable requirements.
- Historical stable releases are explicitly separated as predecessor **PwEevee** releases
  (v3.6.2, v3.6.1, v3.6.0) and linked to the preserved legacy changelog; no Spotium stable
  version, date or IPA availability is invented.
- Website description matches reality: `spotium.dpdns.org` is documented as an offline
  predecessor page and explicitly **not** a Spotium download or update source. README keeps the
  URL as required by existing tests.

### Feature and status language

- Human docs use only **Available**, **Experimental**, **In development** and **Not currently
  available**. `docs/features/README.md` and README state that **no feature is Available yet**
  because nothing has been verified inside Spotify 9.2.4 on a physical device.
- Human docs contain no internal disposition tokens (`CH-*` IDs, `implemented_*`, `Phase N`,
  `host-tested`, etc.); validator checks enforce this. The full 85-feature audit and 77-requirement
  foundation record remain in `docs/detailed/verification/feature-matrix.md` and
  `outputs/`.
- Canonical status facts live in `docs/detailed/verification/status-facts.json` (schema v2);
  the validator loads project/upcoming-release facts (Spotium v4, `4.0.0`, unpublished, target
  dates, prerelease initial publication), earlier preview metadata classified not v4, gate
  counts, Spotify target, Issues state and website. `verification-status.md` opens with the
  current Phase 21/22 state (32/77 complete, 45 unmet; no stable release; 0 Spotify-runtime/device
  verifications), marks older 10/77 and 31/77 snapshots as historical, updates the gate rows and
  includes Phase 21/22 sections (including the v4 identity correction).
- `docs/README.md` has first-class Compatibility and Release notes entries; the settings
  reference owns user-facing page descriptions while the architecture settings page owns keys,
  defaults, migration and apply rules.

### Preserved restrictions and licensing

- Root `LICENSE` SHA-256 remains the GPL-3.0 text
  `3972dc9744f6499f0f9b2dbf76696f2ae7ad8af9b23dde66d6af86c9dfb36986` and byte-identical to
  `vendor/vitrine-pixie/LICENSE`. `NOTICE.md` and `COMMERCIAL-USE.md` keep the exact
  authorized-successor declaration sentences and scope limits; link paths were updated to the
  moved detailed documents, while the literal quoted `LOCKED-FEATURE-IMPORT-PLAN.md` header text
  was restored so existing source headers remain accurately described.
- Foundation gate, fail-closed IPA verification, Spotify 9.2.4-only policy, preview/production
  update isolation and build workflows were not weakened. No IPA, `.deb`, signing material,
  decrypted reference IPA, raw Chroma evidence or stable release was added.
- `.github` links/conditions were updated: CLA workflow guards `codeboy2012/spotium`; PR template
  links `CLA.md`; issue templates use Spotium docs/9.2.4 wording and note Issues is disabled. The
  build workflow's upstream kit fallback remains fail-closed and was not changed.

### Spotium v4 version identity correction

- Upcoming release is **Spotium v4**, planned version `4.0.0`; `3.6.2` is predecessor PwEevee
  baseline/history. Initial publication is intended as a GitHub prerelease/development preview
  and is **not published yet**. Target 24 December 2026 only if repository, build and release
  checks are ready; stabilization target before 31 December 2026 only if testing and verification
  support it; official stable v4 only after mandatory gates. Dates are targets, not guarantees.
- Existing GitHub release `v3.6.2-dev.1-preview` (published 24 December 2026 06:46 UTC,
  prerelease, 0 assets, GitHub title says “Spotium 4.0.0 Development Preview (unstable, temporary
  repository)”) is an earlier update-check test preview, **not Spotium v4**; its record is
  preserved and it is rejected by preview update checks as `missing_ipa_asset`. No tag or release
  was created, renamed or deleted.
- `docs/detailed/development/versioning.md` records the scheme (`4.0.0` version, first preview
  tag `v4.0.0-dev.1-preview`, asset `Spotium-4.0.0-dev.1-unstable.ipa`, stable `v4.0.0` only
  after gates), the metadata audit and migration work. `version.txt` remains inherited `3.6.2`;
  `tweak/Makefile`, `tweak/control` (`com.spotipw`), `source-stable.json`/`source-beta.json`
  (legacy PwEevee feeds max 3.6.0), update fixtures, installed package identifiers and CI kit
  fallback were not changed. The planned tag form fits the existing generic preview parser by
  code inspection only; no build or runtime test was run.
- Validator negative checks confirmed missing not-published, target-disclaimer or preview-limits
  wording, an unmarked old preview, and facts marked as v4 all produce findings. The bug-report
  placeholder was updated to a v4 preview example. Detailed audit:
  `outputs/phase22-version-identity-audit.md`.
- One follow-up `freebuff-auditor` review found and these were fixed: `docs/guides/settings-reference.md`
  now names `v3.6.2-dev.1-preview` as the live earlier preview, not Spotium v4, and states no
  Spotium v4 prerelease is published; `docs/faq.md` no longer claims a Spotium v4 website rebuild;
  README scopes rejection to preview checks and says previews are not for everyday use;
  `docs/release-notes.md` fixes `Spotify v4` to `Spotium v4` and uses the explicit not-for-everyday
  wording; `verification-status.md` shows the current 82/71 validator counts; `versioning.md` and
  `release-process.md` document `SG_DEV_BUILD` as the pipeline input that becomes
  `SG_DEVELOPMENT_PREVIEW_BUILD`; and the validator now bans `Spotify v4`, removes the redundant
  preview-facts helper, requires the exact not-for-everyday phrase, and applies release/status
  guards across all human docs. Negative tests still fail as expected; no second audit was run.

## Not checked / residual limitations

- No application runtime was available in Spotify 9.2.4 and no physical-device test was run;
  every feature remains experimental/unverified by design.
- The canonical IPA pipeline was not run in this phase (known fail-closed foundation gate, exit 3:
  32/77 complete, 45 unmet). No IPA was produced, signed, published or released.
- The external website remains unchanged and stale; there is no website source or tooling in this
  repository to fix it without credentials/authorization.
- The Phase 22 transformation was committed and pushed to the `spotium` remote only (`a079a5c`,
  merge `2f04df5`); `pweevee` and `upstream` were not pushed and no history was rewritten. The
  README-ordering follow-up and Spotium v4 identity correction are uncommitted worktree state;
  no commit or push was made because those requests did not ask for it.
- No app/build/release/runtime verification was performed for the v4 version scheme: the parser
  acceptance of `v4.0.0-dev.1-preview`, compiled version strings, migration and preview build
  remain release-engineering work and are unverified at runtime. No IPA was built or published.
- One `freebuff-auditor` review was run after initial validation; its worthwhile findings
  (README length, stale verification-status header, changelog attribution, missing docs nav
  entries, duplicated status facts, wrong video dimensions, missing gallery omission note,
  oversized README icon load, duplicated settings ownership and dead validator code) were fixed
  directly and all checks rerun. No second audit was requested. The fixes and scores are
  recorded in `outputs/phase22-repository-redesign.md`.
- A single follow-up audit of the mandatory README ordering found remaining validator gaps
  (tagline order, extra H2/badge/counter cases) and weak Known Issues content. These were fixed
  with the sequential structural parser, exact H2 and badge checks, real Known Issues entries
  and negative tests; no second follow-up audit was run.
- A single later audit of the Spotium v4 identity correction exercised the compiled update parser
  and live release metadata and found the doc/validator gaps listed above; all were fixed and
  focused checks rerun. No further audit was run. This remains documentation/static verification
  only: no IPA, release, feed, version constant, Spotify runtime or device test happened.
