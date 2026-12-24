# Workflow: documentation, README and media

Read [sensitive-subsystems.md](../references/sensitive-subsystems.md) (licensing/documentation
entries), [versioning and release identity](../../docs/detailed/development/versioning.md) and
[assets/README.md](../../assets/README.md) before changing public presentation.

## Documentation information architecture

- **Human docs (`docs/`):** Getting started, Features, Guides, Troubleshooting, FAQ, Compatibility,
  Release notes, plus the `docs/README.md` hub. Write for an ordinary visitor. Use plain status
  labels — **Available**, **Experimental**, **In development**, **Not currently available** — not
  internal phase or disposition tokens. Never imply that source existence or a simulator check is
  device verification.
- **Detailed docs (`docs/detailed/`):** Architecture, Development, Spotify compatibility,
  Verification, Licensing and provenance, Historical development reports, Research and evidence.
  Preserve full technical detail; move long reports here instead of deleting them. Historical
  pages keep their facts and links even when statuses are old, and are clearly dated/contextualised.
- **Agent docs (`agents/`):** instructions, workflows, procedures and references. Do not put agent
  workflows in the public README or human getting-started pages.
- **Root:** README (homepage), AGENTS.md (short agent index), CONTRIBUTING (human contributor
  guide), CHANGELOG (human-readable), and legal/community files (`LICENSE`, `NOTICE.md`,
  `COMMERCIAL-USE.md`, `CLA.md`, `SECURITY.md`, `CODE_OF_CONDUCT.md`). Do not move or edit the
  legal files' required notices.

## README contract

Keep the mandatory opening sequence and section order:

1. Branding, logo, title and tagline.
2. Short one-sentence description.
3. Navigation badges: Website, Documentation, Issues, Contact.
4. Repository statistics (near the top, before all other sections): stars, forks, contributors,
   open issues, latest release and license.
5. What Spotium is.
6. Screenshots and screen recordings.
7. Feature overview.
8. How Spotium works.
9. Latest release and current development status.
10. What's new: Added, Changed, Fixed, Removed, Known Issues.
11. Compatibility and requirements.
12. Getting started and installation availability.
13. Contributing and support.
14. Acknowledgements and licensing, followed immediately by the separate `## License` H2 that
    existing licensing tests split on (both headings form the final licensing part).

Do not move Repository statistics to the bottom or into another page. Keep the navigation badge
set to exactly those four badges, and avoid extra counters such as last commit.

Do **not** remove or reword these required statements:

- The exact temporary-repository notice in the status section (the paragraph beginning
  “Temporary public repository for Spotium v4 development and internal testing.” and ending
  “expected to be taken down when Spotium v4 is officially released.”).
- The phrase “development previews, not official releases”.
- The website URL `https://spotium.dpdns.org/` and the truth that it is not a Spotium download or
  update source while it shows the offline predecessor page.
- The `## License` section's GPL-3.0 statement with lowercase `authorized successor`, `NOTICE.md`,
  `eligible` and `not a general relicensing`. Never write `Root \`LICENSE\`: GNU GPL-3.0`.

Keep repository statistics dynamic (shields.io badges from GitHub metadata): stars, forks,
contributors, open issues, latest release and license. Do not hardcode counts or add redundant
counters. Note that GitHub Issues is disabled and give the real support email.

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
- **Describe a preview honestly:** Spotium v4 development preview, may be unstable, for testing
  and feedback, not official stable, not assumed suitable for everyday use.
- Keep milestones separate: Phase 22 repository/documentation transformation; Spotium v4
  prerelease; stabilization; official stable v4. A README redesign is not release readiness; a
  build is not foundation-gate passage.
- Do not change `version.txt`, package identifiers, update feeds or build metadata just to match
  wording. Document migration using the versioning page.
- Group user-visible changes under Added, Changed, Fixed, Removed, Known issues and Compatibility.
- Keep development previews separate from stable releases; mark previews clearly unstable.
- Use actual GitHub release metadata only. Never invent a stable release, date, IPA, asset or
  feature availability.
- Website consistency: do not label the offline predecessor page as Spotium v4 or claim
  spotium.dpdns.org installs or distributes Spotium. Do not make unrequested changes to external
  services or domains.

## Validation

Run and pass:

```sh
python3 scripts/validate-docs.py
python3 scripts/branding-audit.py --quiet
```

For README or static contract changes also run relevant focused suites: `sh harness/phase8/test.sh`,
`python3 harness/phase19/test_static.py`, `python3 harness/phase20/test_static.py`,
`python3 harness/phase21/test_static.py`, and `python3 harness/phase11/test_phase11.py` for
licensing wording. Do not weaken validators to hide a broken link or unsupported claim; fix the
content or update the validator only when the information architecture legitimately changed, and
keep all previous substantive checks.

## Media

Follow [procedures/simulator-media.md](../procedures/simulator-media.md). Public screenshots live
in `assets/screenshots/`, recordings in `assets/recordings/`, and every file must be described in
`assets/README.md` with its harness, real sources and fixtures. Label simulator captures clearly.
Never use Chroma or legacy art as Spotium proof, never fabricate UI, and never commit raw Chroma
ODS/665 MB media.
