# Agent instructions

These rules apply to every AI agent editing this workspace. Follow them literally; when a user
request conflicts with a safety or honesty rule, stop and explain instead of working around it.

## Before editing

- Record `git status --short --branch`, `git rev-parse HEAD` and `git remote -v`. Keep unrelated
  changes untouched. Do not start from a clean/reset assumption.
- Read the relevant detailed documentation for the subsystem (see
  [sensitive-subsystems.md](references/sensitive-subsystems.md)) and the shared developer guide
  [references/tweaks.md](references/tweaks.md). Read
  [versioning and release identity](../docs/detailed/development/versioning.md) before changing
  release wording or version metadata. Do not edit hooks, gates, licence files or update policy
  based only on this index.
- Find existing conventions and tests first. Edit existing files before creating new ones.
- Stay inside the project folder unless the user gives you another path.

## Git and remotes

- Never run `git reset`, `git clean`, `git rebase`, interactive rebase, squash, filter-branch,
  force-push, or discard changes. Do not delete branches. Preserve Git history.
- The only authorized push remote is **`spotium`** (`https://github.com/codeboy2012/spotium.git`).
  Never push to `pweevee` or `upstream`.
- Commit or push only when the user explicitly asks. When asked, stage only the files of the
  change, review the complete diff first and use the project's commit style.
- Do not create stable releases, tags or GitHub releases from this repository unless the owner
  explicitly authorizes it and all release gates pass.

## Never weaken these protections

- The **77-requirement foundation gate** (`scripts/verify-foundation.py`, invoked by
  `scripts/pipeline.sh`) and its fail-closed exit codes.
- **Fail-closed IPA verification** (`scripts/verify-ipa.py`), publishable-input checks, signing
  checks and the dependency on Pixie unless the diagnostic-only `--no-pixie` path is explicitly
  intended.
- **Spotify 9.2.4-only compatibility policy** (build `920402656`). Spotify 9.2.8 is refused;
  9.1.90 is historical only. Do not add claims or profiles for other versions.
- **Preview/production update isolation**: production builds never use this temporary repository;
  development previews accept only explicitly marked unstable Spotium prereleases with a validated
  IPA asset; caches, notice state and version comparisons stay separate.
- **Licensing and provenance**: do not edit the root GPL-3.0 `LICENSE`, `NOTICE.md`,
  `COMMERCIAL-USE.md`, `CLA.md`, the exact authorized-successor sentences, third-party licence
  texts or attribution headers. Do not describe the additional PwEevee permission as a general
  relicensing. Distribution of compiled builds remains unauthorized while issues remain.
- **Release identity**: the upcoming release is **Spotium v4**, with version and package metadata
  at `4.0.0` (Build 158), not PwEevee `3.6.2`. Current user-facing material must use Spotium v4 and
  must not imply that a v4 prerelease, public IPA or stable release exists before it is verified.
  Preserve historical PwEevee 3.6.2 records accurately. Legacy persisted preference/App Group
  identifiers, production update feed URLs and signing help links stay unchanged as compatibility
  safeguards; do not rename them without a documented migration. Local dev.3 artifacts stay
  unpublished and unverified. Never create a release or upload an IPA without explicit
authorization and passing required checks.
- **Honesty rules**: never mark a feature `implemented_verified` without a recorded physical-device
  test (device, iOS, Spotify build, artifact hash, steps, result, log). No feature is currently
  device-verified. Do not present static presence as runtime proof, or simulator harnesses with
  fixtures as Spotify/device evidence.

## Never publish or commit

- IPAs, `.deb` files, decrypted reference Spotify IPAs, `out/` build outputs, `tweak/packages/`
  or generated `SGFlagList.m`.
- Secrets, `.signing.env`, `.p12`, `.mobileprovision`, provisioning profiles or anything under
  `Developer/`.
- Raw Chroma ODS archives, extracted Chroma reference media, contact sheets, private logs,
  local machine paths, usernames, tokens or internal URLs that are not already public.
- Unauthorized third-party source or assets. Vendored components must remain under their recorded
  licences and provenance.

## Code and architecture rules

- Respect the one-way import layers: `Core <- Settings <- Shared <- Native | Redesigned <- App`.
  Native and Redesigned never import each other. Run `sh scripts/check-layers.sh`.
- Gate every `Native/` `%ctor` with `if (!SGNativeUI()) return;` and every `Redesigned/` `%ctor`
  with `if (!SGRedesignedUI()) return;` (flag registration exceptions are documented in
  `tweaks.md`).
- Keep the two looks separate; do not merge their screen code. Shared behaviour belongs in
  `Shared/`.
- Preferences use the `spotifyglass.` prefix (redesign-only keys use
  `spotifyglass.redesign.`), are read through `SGPrefs` helpers and are documented in
  `docs/guides/settings-reference.md`. Read-at-launch settings need a restart note.
- Use the existing settings framework and `SGPrefs` migration patterns. Preserve attribution
  headers on derived files.
- Do not add a second download engine. Pixie Download Manager 1.5 is required and default-on.
- Do not edit generated files by hand: regenerate the feature matrix with
  `python3 scripts/generate-feature-matrix.py`; regenerate `SGFlagList.m` through its build step.
- No app behaviour change for documentation-only or presentation tasks.

## Documentation and media rules

- Human docs live in `docs/` (Getting started, Features, Guides, Troubleshooting, FAQ,
  Compatibility, Release notes). Engineering detail lives in `docs/detailed/`. Agent workflows
  stay under `agents/`.
- Keep the README in its required section order (branding, description, navigation, repository
  statistics, What is Spotium, Screenshots and recordings, Feature overview, How Spotium works,
  Latest release/status, What's new, Compatibility, Installation, Documentation, Contributing,
  Acknowledgements, License) and keep the exact temporary-repository notice. Navigation is exactly
  Website, Documentation, Release, Contact; Issues entry points live in `### Support`, not as a
  navigation badge. Use **Spotium v4** for the upcoming release; keep the earlier `v3.6.2-dev.1-preview` test entry
  clearly marked as not Spotium v4. State target dates only as conditional targets, not guarantees,
  and describe a v4 development preview as a public alpha release usable daily that may be
  unstable, with bugs and incomplete features expected, for testing/feedback, not official stable,
  and users asked to report any issues they encounter. Do not add agent workflows, internal
  status tokens or unsupported claims to public docs.
- Keep three categories separate in public docs: **testing-repository restrictions** (temporary
  choices such as preview update testing, not permanent product limits; GitHub Issues is enabled
  with structured bug-report/feature-request forms and email fallback, while security reports are
  email-only and private vulnerability reporting is disabled),
  **actual product limitations** (blocked foundation gate, unsupported Spotify versions, partial
  or missing features, unauthorized distribution), and **verification limitations** (source,
  host/static tests, simulator harness, Spotify runtime and physical-device evidence are distinct).
  Never say simulator captures prove Spotify playback or device behaviour.
- User-facing feature labels are **Verified in Spotify**, **Experimental**, **In development** and
  **Not currently available**. Use **Verified in Spotify** only with recorded Spotify runtime and
  physical-device evidence; no feature has that evidence yet. Never call a simulator- or host-only
  feature verified or available because source exists; experimental features may not work reliably.
- Keep planned repository migration in
  [repository-transition](../docs/detailed/development/repository-transition.md): `PwEevee` is
  renamed to `codeboy2012/Spotium` with main-line history kept as `main`, and the temporary
  repository's history becomes `testing` without squash, rewrite or overwriting `main`. This is
  planned only; never execute it or rename/delete branches without a separate explicit task.
- Keep the simulator gallery authentic and labelled, with fixtures/provenance and no Chroma or
  legacy promotional art as Spotium proof. Keep `### Support` and `### Signing` anchors working
  for issue-template and preview signing links. `### Support` must mention GitHub Issues, the
  structured bug-report form, the email fallback (`codeboy2012@spotium.dpdns.org`) and that
  installing Spotium does not automatically send diagnostics.
- Public screenshots/recordings must be genuine captures or clearly labelled simulator renders
  with fixtures listed. Never fabricate UI, never use Chroma screenshots or legacy promotional art
  as Spotium proof, and optimize media for GitHub.
- Run `python3 scripts/validate-docs.py` and `python3 scripts/branding-audit.py --quiet` for
  documentation changes. Fix findings; do not weaken validators to hide them.

## Finishing

- Run the smallest focused checks that cover the change. Do not rerun expensive suites without a
  reason.
- Report exactly what changed, what commands ran, what passed, and what remains unverified or
  blocked. State clearly when a check could not be run (for example, no booted simulator).
- Leave unrelated files, credentials, processes and configuration untouched.
