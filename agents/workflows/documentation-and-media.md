# Workflow: documentation, README and media

Read [sensitive-subsystems.md](../references/sensitive-subsystems.md) (licensing/documentation
entries) and [assets/README.md](../../assets/README.md) before changing public presentation.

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

Keep the section order: branding/identity; short description; navigation badges; What Spotium is;
Screenshots and recordings; Feature overview; How Spotium works; Current release and status;
What's new; Compatibility and requirements; Getting started/installation availability; Repository
statistics; Contributing; Support/acknowledgements/license.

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
contributors, open issues, latest release, license and last commit. Do not hardcode counts. Note
that GitHub Issues is disabled and give the real support email.

## Changelog and release claims

- Group user-visible changes under Added, Changed, Fixed, Removed, Known issues and Compatibility.
- Keep development previews separate from stable releases; mark previews clearly unstable.
- Use actual GitHub release metadata only. Never invent a stable release, date, IPA, asset or
  feature availability.
- Website consistency: do not claim spotium.dpdns.org installs or distributes Spotium. Do not make
  unrequested changes to external services or domains.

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
