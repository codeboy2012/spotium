# Workflow: documentation, README and media

Read [sensitive-subsystems.md](../references/sensitive-subsystems.md) (licensing/documentation
entries), [versioning and release identity](../../docs/detailed/development/versioning.md),
[planned repository transition](../../docs/detailed/development/repository-transition.md) and
[assets/README.md](../../assets/README.md) before changing public presentation.

## Documentation information architecture

- **Human docs (`docs/`):** Getting started, Features, Guides, Troubleshooting, FAQ, Compatibility,
  Release notes, plus the `docs/README.md` hub. Write for an ordinary visitor. Use plain status
  labels — **Verified in Spotify**, **Experimental**, **In development**, **Not currently
  available** — not internal phase or disposition tokens. Never imply that source existence, a
  host/static test or a simulator check is Spotify runtime or device verification. Experimental
  features may not work reliably in Spotify. Keep **testing-repository restrictions** (temporary
  choices such as disabled GitHub Issues or preview update testing), **actual product limitations**
  (blocked foundation gate, unsupported Spotify versions, partial/missing features, unauthorized
  distribution) and **verification limitations** (source vs host/static vs simulator harness vs
  Spotify runtime vs physical device) separate.
- **Detailed docs (`docs/detailed/`):** Architecture, Development, Spotify compatibility,
  Verification, Licensing and provenance, Historical development reports, Research and evidence.
  Preserve full technical detail; move long reports here instead of deleting them. Historical
  pages keep their facts and links even when statuses are old, and are clearly dated/contextualised.
- **Agent docs (`agents/`):** instructions, workflows, procedures and references. Do not put agent
  workflows in the public README or human getting-started pages.
- **Technical reports (`outputs/`):** phase reports and validation evidence stay out of the root
  README. The current README/docs/badge/gallery/link/transition record is
  `outputs/phase23-readme-excellence.md`. Phase 22's detailed historical records live in
  `outputs/phase22-repository-transformation/` (`README-REDESIGN.md`, `DOCUMENTATION-INVENTORY.md`,
  `DOCUMENTATION-MIGRATION.md`, `AGENT-DOCUMENTATION.md`, `BADGE-VALIDATION.md`,
  `SCREENSHOT-GALLERY-AUDIT.md`, `CHANGELOG-AUDIT.md`, `LINK-VALIDATION.md`,
  `REPOSITORY-STATUS.md`, `FINAL-REVIEW.md`); Phase 23 supersedes their navigation, feature-label,
  and transition-planning parts without rewriting history.
- **Root:** README (homepage), AGENTS.md (short agent index), CONTRIBUTING (human contributor
  guide), CHANGELOG (human-readable), and legal/community files (`LICENSE`, `NOTICE.md`,
  `COMMERCIAL-USE.md`, `CLA.md`, `SECURITY.md`, `CODE_OF_CONDUCT.md`). Do not move or edit the
  legal files' required notices.

## README contract

Keep the mandatory opening sequence and section order:

1. Branding, logo, title and tagline.
2. Short one-sentence description.
3. Navigation badges: Website, Documentation, Release, Contact. Do not show Issues or a Support
   destination that does not work in the current testing repository.
4. Repository statistics and agent-friendly badges, immediately after navigation and before all
   other sections:
   - Repository activity: stars, forks, watchers, branches, contributors, last commit, commits.
   - Project health: open issues, closed issues, open PRs, closed PRs, merged PRs, CI.
   - Project metadata: release and license.
   - Documentation: Agent-friendly badge linked to root `AGENTS.md`.
   All 15 repository badges and the Agent-friendly badge use the supplied ShieldCN URLs with a
   `<picture>` element: dark-mode `<source>` (`mode=dark`) and light-mode `<img>` (`mode=light`).
   Repository badges must reference `codeboy2012/spotium`. Do not remove badges because the
   temporary testing repository has low activity.
5. What is Spotium?
6. Screenshots and screen recordings, grouped by categories with authentic evidence only (for
   example Main interface, Music playback, Settings and customization, Workshop and shaders).
7. Feature overview, organized by user value and using honest status labels.
8. How Spotium works.
9. Latest release and current development status.
10. What's new: Added, Changed, Fixed, Removed, Known Issues.
11. Compatibility and requirements.
12. Installation and getting started (keep `### Signing` so the preview signing-help
    `README.md#signing` anchor remains).
13. Documentation, including the [planned repository transition](../../docs/detailed/development/repository-transition.md).
14. Contributing and community (keep `### Support` so the `README.md#support` anchor remains).
15. Acknowledgements.
16. License, as the final `## License` H2 that existing licensing tests split on.

Do not move Repository statistics to the bottom or into another page. Keep the navigation badge
set to exactly those four badges. Avoid extra counters, fabricated values or badges beyond the
required set. The Agent-friendly badge is the only agent-oriented link allowed in the README; do
not add agent workflows or instructions. State that the release badge does not make an unstable
preview a stable release.

Do **not** remove or reword these required statements:

- The exact temporary-repository notice in the status section (the paragraph beginning
  “Temporary public repository for Spotium v4 development and internal testing.” and ending
  “expected to be taken down when Spotium v4 is officially released.”).
- The phrase “development previews, not official releases”.
- The website URL `https://spotium.dpdns.org/` and the truth that it is not a Spotium download or
  update source while it shows the offline predecessor page.
- The `## License` section's GPL-3.0 statement with lowercase `authorized successor`, `NOTICE.md`,
  `eligible` and `not a general relicensing`. Never write `Root \`LICENSE\`: GNU GPL-3.0`.

Repository statistics must be dynamic ShieldCN badges (no hardcoded counts). State that GitHub
Issues is enabled with structured bug-report and feature-request forms, and give the real
support email as a fallback. `### Support` must mention GitHub Issues, the structured bug report
form, the email address and that installing Spotium does not automatically send diagnostics.
Security reports stay email-only. If a badge endpoint is unavailable, keep the required badge
and record the failure in the validation report rather than silently removing it.

## Changelog and release claims

- **Use Spotium v4 for the upcoming release** in README, docs, current release notes and planning.
  Do not label the upcoming release `3.6.2`; that is the predecessor PwEevee line and inherited
  baseline. Preserve historical PwEevee 3.6.2/3.6.1/3.6.0 records accurately.
- **Separate existing and upcoming previews.** GitHub's `v3.6.2-dev.1-preview` entry is an earlier
  test preview from the 3.6.2 line, not Spotium v4, with 0 assets; preserve its record. No Spotium
  v4 prerelease or stable release is published. Planned scheme: version `4.0.0`, first preview tag
  `v4.0.0-dev.1-preview`, official stable `v4.0.0` only after all gates.
- **Targets are conditional.** Initial Spotium v4 development preview target: 24 December 2026
  only if repository, build and release checks are ready. Stabilization target: before 31 December
  2026 only if testing and verification support it. Never promise stability by 31 December or
  claim a milestone happened before verified.
- **Describe a preview honestly:** Spotium v4 development preview is a public alpha release;
  users can use it daily, but it may be unstable, bugs and incomplete features are expected, it
  is for testing and feedback, not official stable, and users should report any issues.
- Keep milestones separate: Phase 22–23 repository/documentation work; Spotium v4 prerelease;
  stabilization; official stable v4. A README redesign is not release readiness; a build is not
  foundation-gate passage.
- Do not change `version.txt`, package identifiers, update feeds or build metadata just to match
  wording. Document migration using the versioning page and the
  [planned repository transition](../../docs/detailed/development/repository-transition.md); the
  PwEevee → Spotium rename and `testing` branch mapping are planned only and must not be executed
  as documentation work.
- README **What's new** uses exactly **Added, Changed, Fixed, Removed, Known Issues** in that
  order; the full CHANGELOG also carries separate Security and Compatibility sections. Distinguish
  repository presentation from product behaviour, and keep published previews, unreleased work,
  planned work and historical PwEevee stable releases separate. Never describe incomplete or
  simulator-only work as released.
- Use actual GitHub release metadata only. Never invent a stable release, date, IPA, asset or
  feature availability.
- Website consistency: the live site is still the offline predecessor PwEevee page (links to the
  PwEevee repository and 3.6.0 release). Do not label it Spotium v4 or claim it installs or
  distributes Spotium. Do not make unrequested changes to external services or domains.

## Validation

Run and pass:

```sh
python3 scripts/validate-docs.py
python3 scripts/branding-audit.py --quiet
python3 scripts/branding-audit.py --self-test
python3 scripts/generate-feature-matrix.py --check
```

For README or static contract changes also run relevant focused suites: `sh harness/phase8/test.sh`,
`python3 harness/phase19/test_static.py`, `python3 harness/phase20/test_static.py`,
`python3 harness/phase21/test_static.py`, `python3 harness/phase11/test_phase11.py` for licensing
wording and `sh harness/regression/test.sh`. Check badge endpoints where the network allows and
record results in the current phase report (for example `outputs/phase23-readme-excellence.md`).
Also validate every README image/video reference, heading order, badge URLs/grouping and link
target, and recheck the transition plan against live `git ls-remote` and GitHub metadata. Do not weaken
validators to hide a broken link or unsupported claim; fix the content or update the validator
only when the information architecture legitimately changed, and keep all previous substantive
checks.

## Media

Follow [procedures/simulator-media.md](../procedures/simulator-media.md). Public screenshots live
in `assets/screenshots/`, recordings in `assets/recordings/`, and every file must be described in
`assets/README.md` with its harness, real sources and fixtures. Label simulator captures clearly.
Never use Chroma or legacy art as Spotium proof, never fabricate UI, and never commit raw Chroma
ODS/665 MB media. Organize the README gallery only into categories with authentic evidence.
