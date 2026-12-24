# Phase 22 — documentation validation report

Date: 24 December 2026
Scope: Spotium human-first repository transformation (documentation, media, presentation and
tooling only; no working application behaviour change).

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
| `python3 scripts/validate-docs.py` | **PASS** (exit 0) | 81 Markdown files checked, 70 required files, 85 feature IDs; no broken relative links/anchors or local HTML `src`/`href`, no stale layout dirs, no internal status tokens in human docs, no unsupported claims. README contract, 950-visible-word budget (currently 919), dynamic stats/gallery checks, separate preview/Unreleased changelog checks and facts loaded from `status-facts.json` pass. |
| `python3 scripts/branding-audit.py --self-test` | **PASS** | 11 policy cases passed. |
| `python3 scripts/branding-audit.py --quiet` | **PASS** (exit 0) | 0 unexpected legacy branding occurrences; moved historical/agent docs classified as historical/internal documentation, never shipped. |
| `python3 scripts/generate-feature-matrix.py --check` | **PASS** | `docs/detailed/verification/feature-matrix.md` current (85 IDs). |
| `sh harness/phase8/test.sh` | **PASS** (exit 0) | Includes documentation validator, matrix freshness, branding audit, script syntax, evidence validation and Phase 8–9 host tests. |
| `python3 harness/phase11/test_phase11.py` | **PASS** (9 tests, exit 0) | Licensing consistency; one assertion was updated to follow the Phase 21 `SGLicenseCatalog`/`SGLicenseTexts` architecture instead of the old literal in `Licenses.m` (no licensing requirement weakened). |
| `python3 harness/phase19/test_static.py` | **PASS** | 98/98 checks, including the exact temporary-repository notice in README. |
| `python3 harness/phase20/test_static.py` | **PASS** | 106/106 checks, including preview/production isolation and README notice. |
| `python3 harness/phase21/test_static.py` | **PASS** | 181/181 checks, including license catalog, generated licence text freshness and README notice. |
| `sh harness/phase18/test.sh` | **PASS** (exit 0) | 92 static checks for `CH-MI-10`/`CH-MP-12`, 3 flag-table simulator checks, 8 seed checks, real Local Files simulator harness 0 failures (booted iPhone 16e simulator). |
| `sh harness/regression/test.sh` | **PASS** (exit 0) | 8858 checks, 0 failures; confirms README has no donation/Discord terms and no Chroma promotional UI strings remain. |
| `python3 -m py_compile scripts/validate-docs.py scripts/branding-audit.py scripts/generate-feature-matrix.py` | **PASS** | Syntax check of changed validators/generator. |
| `sh scripts/check-layers.sh` | **PASS** (checked by harness runs) | Layer policy untouched. |

## Presentation and documentation validation details

### README contract

- Section order matches the Phase 22 brief: identity/branding, short description, navigation
  badges, What Spotium is, Screenshots and recordings, Features, How Spotium works, Current release
  and status, What's new, Compatibility and requirements, Getting started, Repository statistics,
  Contributing, Support, Acknowledgements, License.
- Length: **919 visible words / 163 lines** (1052 whitespace tokens including URLs, HTML, badges
  and the required legal notice). The validator counts words after stripping HTML, URLs, code
  blocks and Markdown and enforces a 950-word budget; the earlier draft reached ~1386 visible
  words and was trimmed. The massive Project Status section is gone; technical status lives in
  `docs/detailed/verification/`.
- Exact required strings verified by the validator and phase tests: the full Phase 20
  temporary-repository notice, the temporary-lifetime sentence, `development previews, not
  official releases`, the website URL, the GPL-3.0 License section wording (`authorized successor`,
  `NOTICE.md`, `eligible`, `not a general relicensing`), and the current foundation-gate status
  (**32 of 77** complete, **45 unmet**).
- No AI-agent workflows or `AGENTS.md`/`agents/` links appear in the public README.
- Repository statistics are dynamic shields.io badges sourced from GitHub metadata for stars,
  forks, contributors, open issues, latest release, license and last commit. No counts are
  hardcoded. The section notes that GitHub Issues is disabled and gives the real support email.

### Information architecture

- **Human docs** (`docs/`): `README.md` hub plus `getting-started.md`, `troubleshooting.md`,
  `faq.md`, `compatibility.md`, `release-notes.md`, `features/{README,audio-effects,lyrics}.md`,
  and `guides/{README,settings-reference,player-looks,pixie-download-manager}.md`.
- **Detailed docs** (`docs/detailed/`): `README.md` plus `architecture/` (11 pages),
  `development/` (7 pages), `spotify-compatibility/` (3 pages), `verification/` (including the
  generated 85-ID matrix and archived technical known issues), `licensing-and-provenance/` (4
  pages, with historical provenance notices where old licence/path states are preserved),
  `historical-development-reports/` (preserved Chroma audit, locked-feature import plan,
  implementation record, predecessor PwEevee changelog) and `research-and-evidence/` (Chroma,
  Pixie, Vitrine research; legacy media provenance).
- **Agent docs** (`agents/`): `README.md`, `instructions.md`, `workflows/{changes,build-and-test,releases,documentation-and-media}.md`,
  `procedures/simulator-media.md`, `references/{tweaks,sensitive-subsystems}.md`, `deepseek.md`.
  Root `AGENTS.md` is a 61-line index that directs agents to read relevant detailed docs before
  editing sensitive subsystems.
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
  documents every public media file and fixture.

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

- New `CHANGELOG.md` separates the **Published preview** (`v3.6.2-dev.1-preview`, 24 December
  2026, prerelease, 0 assets, update-check test notice only) from the **Unreleased** section,
  which carries Added / Changed / Fixed / Removed / Known issues / Compatibility for
  post-published work. It states that Spotium has no stable release and labels the preview
  unstable; the validator now requires both sections and all six categories under Unreleased.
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
- Canonical status facts live in `docs/detailed/verification/status-facts.json`; the validator
  loads preview metadata, gate counts, Spotify target, Issues state and website from it.
  `verification-status.md` opens with the current Phase 21/22 state (32/77 complete, 45 unmet;
  no stable release; 0 Spotify-runtime/device verifications), marks older 10/77 and 31/77
  snapshots as historical, updates the gate rows and includes Phase 21/22 sections.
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

## Not checked / residual limitations

- No application runtime was available in Spotify 9.2.4 and no physical-device test was run;
  every feature remains experimental/unverified by design.
- The canonical IPA pipeline was not run in this phase (known fail-closed foundation gate, exit 3:
  32/77 complete, 45 unmet). No IPA was produced, signed, published or released.
- The external website remains unchanged and stale; there is no website source or tooling in this
  repository to fix it without credentials/authorization.
- Changes were committed and pushed to the `spotium` remote only after validation and review
  fixes; `pweevee` and `upstream` were not pushed and no history was rewritten. See git history
  for the commit and remote HEAD.
- One `freebuff-auditor` review was run after initial validation; its worthwhile findings
  (README length, stale verification-status header, changelog attribution, missing docs nav
  entries, duplicated status facts, wrong video dimensions, missing gallery omission note,
  oversized README icon load, duplicated settings ownership and dead validator code) were fixed
  directly and all checks rerun. No second audit was requested. The fixes and scores are
  recorded in `outputs/phase22-repository-redesign.md`.
