# Planned repository transition: PwEevee → Spotium

**Status: planned only. Not started and not authorized for execution by this document.**

This page records the intended future transition from two related repositories to one canonical
Spotium repository with a preserved `testing` branch. It is a preparation and review document.
No repository was renamed, transferred, pushed to, deleted or altered to create it.

Facts marked "observed" were checked read-only on 24 December 2026 with `git ls-remote`, the
GitHub REST API and local Git state. Recheck them immediately before any execution; branches,
tags, releases and settings can change.

## 1. Repository ownership and canonical identity

- **Owner:** `codeboy2012`.
- **Existing project repository:** `codeboy2012/PwEevee` holds the PwEevee main-line history and
  is the source of the future canonical repository.
- **Temporary testing repository:** `codeboy2012/spotium` is the current public development and
  testing repository. Its branch history is temporary testing history, not the canonical
  `main` line.
- **Future canonical repository:** `codeboy2012/Spotium`, produced by **renaming**
  `codeboy2012/PwEevee` to `Spotium`. It keeps the PwEevee repository identity, history, issues,
  releases, tags and settings. It is not a fresh empty repository and not a transfer to a
  different owner.
- **Case-insensitive naming:** GitHub treats repository names as case-insensitive. After the
  rename, both `codeboy2012/PwEevee` URLs (through GitHub redirects) and
  `codeboy2012/Spotium` / `codeboy2012/spotium` resolve to the same canonical repository.
- **Do not confuse the current remotes:** the local remote named `spotium` already points to
  `https://github.com/codeboy2012/Spotium.git`, which today resolves to the temporary testing
  repository. After the rename, that same URL resolves to the canonical repository. Remote names
  and push URLs must be rechecked and updated explicitly during execution.
- **External website:** `https://spotium.dpdns.org/` is still the offline predecessor PwEevee
  page. It is not changed by a GitHub rename and must not be described as rebuilt or as a Spotium
  download source.

## 2. Existing repository histories

Observed refs on 24 December 2026:

| Repository | Current role | Observed remote refs | Notes |
|---|---|---|---|
| `codeboy2012/PwEevee` | Existing project lineage; future canonical repository | `main` = `1c58f499b4e4566588814f6627eceb1c4fc06c34`; `cla-signatures` = `5afa9db94b60487899df9b075f98400d15ad829c`; 24 tag names | Default branch `main`; history includes the shared initial commit `b348d6d`; `CLA.md` exists on `main`; settings observed: Issues, Projects, Wiki and Discussions enabled, private vulnerability reporting enabled, forking allowed; **21 GitHub releases with 44 assets** (30 IPA, 12 `.deb`, 1 Markdown report, 1 `SHA256SUMS.txt`), including a publicly downloadable legacy `PwEevee-3.6.2.ipa` and `.deb` |
| `codeboy2012/spotium` | Temporary public testing repository | `main` = `3f4492c1d0b260b498b10ecaeec2190495c9f506`; tag `v3.6.2-dev.1-preview` = `8e4419057c7b55a512a3bd43ce0a354a7cbeb06f` | 276 commits reachable from local `main`; settings observed: Issues, Projects, Wiki, Discussions and private vulnerability reporting disabled, forking allowed; one GitHub prerelease with 0 assets |

History facts checked locally:

- Both histories contain the shared root `b348d6d` and merge base `f0fd8ef` (the 0.22.0 line).
- The temporary repository also merges a separate initial commit `77aac62` at `8e44190`
  (`v3.6.2-dev.1-preview`), then adds the Spotium v4 development and documentation commits.
- PwEevee `main` and temporary `main` have diverged: neither is an ancestor of the other.
  Neither branch can replace the other by fast-forward.
- The local remote-tracking ref `pweevee/main` was stale at `84116d8` while the remote was at
  `1c58f499`; the workspace branch `main` currently tracks `upstream/main`, not `spotium/main`.
  Do not use local tracking state as migration evidence; fetch or use `git ls-remote` at execution.

Consequence: both lines must be preserved as separate branches. **Never overwrite canonical
`main` with temporary-repository content, and never squash or replay the testing history.**

PwEevee's historical releases remain public and downloadable today; their availability is a
predecessor-release fact, not Spotium v4 availability. Current testing-branch documents that say
"this repository's only release" or "the only release is the zero-asset test preview" are true
for the temporary repository now but become false once its branch is hosted in the canonical
repository alongside the 21 PwEevee releases. They must be updated for the shared canonical
repository during migration (see sections 6 and 10).

## 3. Intended branch mapping

```text
Spotium (renamed from codeboy2012/PwEevee)
│
├── main
│   └── Existing PwEevee main-line history (unchanged tip; not testing history)
│
├── testing
│   └── Full development history from the temporary Spotium testing repository
│
├── cla-signatures
│   └── Existing PwEevee CLA signature branch, original name and history preserved
│
└── any other branches present at execution
    └── Preserve original names and histories; do not rename or delete unnecessarily
```

Mapping rules:

| Source ref | Destination ref | Rule |
|---|---|---|
| PwEevee `main` | Canonical `main` | Must stay the canonical default branch with its exact original tip and entire PwEevee history |
| Temporary `spotium` `main` | Canonical `testing` | Push the full commit graph by refspec to a new `testing` branch; never to `main`; do not squash |
| PwEevee `cla-signatures` | Canonical `cla-signatures` | Keep unchanged; do not replace it with a testing-repository branch |
| Other PwEevee branches present at execution | Same names | Retain original names and tips; audit before and after |
| Temporary repository branches other than `main` | Decide before execution | Today the remote has only `main`; if a `cla-signatures` or other branch exists later, preserve it under its own distinct branch name or reconcile signatures with owner approval; never overwrite the existing canonical branch |

The created `testing` branch will share repository-level GitHub features (Issues, Actions,
releases, settings) with the canonical repository. It does not keep the temporary repository's
settings. The temporary repository had Issues disabled on 24 December 2026, but **Build 158
(26 December 2026) enabled Issues** there with structured bug-report and feature-request forms,
a 33-label manifest and email fallback; PwEevee also has Issues enabled. After the rename,
canonical repository Issues settings apply to all branches, so the owner must recheck support
links, issue forms, labels and documentation on the `testing` branch before execution.

## 4. History-preservation requirements

- Preserve every commit, merge commit, author, date and commit SHA on both `main` lines and all
  retained branches and tags. No squash, rebase, interactive rebase, commit rewriting, replace
  refs, filter-branch or force-push.
- Use a normal fetch and push with full history (or an owner-approved equivalent that keeps
  object IDs). Do not use shallow clones for the migration.
- Push testing history with an explicit refspec, for example the planned direction
  `main:refs/heads/testing` from the temporary history, after the destination is confirmed to
  have no `testing` branch. This is a planning example, not a command to run now.
- Never push the temporary history to canonical `main`; if Git reports a non-fast-forward
  rejection, stop and investigate. Do not force.
- Keep GitHub's default branch on the canonical `main` (PwEevee line). Do not change it to
  `testing`.
- Preserve existing branches and tags. Do not delete historical branches, tags, releases or
  signatures. Do not remove the temporary repository until the owner separately authorizes it.
- Record before/after `git ls-remote` output and ref tips, plus a private local backup bundle or
  mirror of both repositories. Do not commit backups or Git internals to the repository.
- Do not copy build outputs, IPAs, secrets, raw Chroma evidence or local-only files during the
  transition; transfer Git refs, not untracked workspace files.

## 5. Remote and upstream configuration

Current local remotes (observed; preserved during preparation):

| Remote | URL | Today | During/after the rename |
|---|---|---|---|
| `pweevee` | `https://github.com/codeboy2012/PwEevee.git` | Existing project repository | GitHub redirects to canonical Spotium after rename; treat as a legacy alias, not a separate project |
| `spotium` | `https://github.com/codeboy2012/Spotium.git` | Case-insensitively resolves to the temporary testing repository | Will resolve to the canonical renamed repository; recheck its push target before any push |
| `upstream` | `https://github.com/skopevoj/spoti.pw.git` | Unrelated upstream; never push | Leave untouched |

- The only remote authorized for ordinary project pushes is `spotium`, and only when the user
  asks. `pweevee` and `upstream` must never be pushed to.
- During execution, use explicit URLs/refspecs verified immediately before pushing. Do not rely
  on the old `spotium` tracking setup: local `main` currently tracks `upstream/main`, and its
  push URL became valid for a different repository after the rename.
- Remove, rename or re-point old remote aliases only after backups and remote verification, with
  the owner's approval. Do not silently rewrite unrelated remote configuration.
- After migration, retarget local tracking so canonical `main` tracks the PwEevee main-line
  remote and a local `testing` branch tracks canonical `testing`. Do not leave the temporary
  history configured to push to canonical `main`.

## 6. Tag and release preservation

- **PwEevee tags (24 observed):** `3.1.0`, `v0.18.0`, `v0.19.0`, `v0.21.1`, `v0.22.0`,
  `v0.22.0-alpha`, `v0.22.0-alpha.2`, `v1.0.2`, `v2.0.0`, `v2.1.0-pre`, `v2.2.0-pre`,
  `v3.1.5`, `v3.1.6.1`, `v3.5.7-alpha`, `v3.5.8-alpha`, `v3.5.8.7-alpha`, `v3.5.9-rc.1`,
  `v3.5.9-rc.2`, `v3.5.9-rc.3`, `v3.5.9-rc.4`, `v3.6.0`, `v3.6.0-build`, `v3.6.1`, `v3.6.2`.
  Preserve tag objects, peeled commits and GitHub releases/assets attached to PwEevee; a GitHub
  rename keeps them on the canonical repository. Inventory releases and assets before and after
  with the GitHub API; no release or asset may be deleted, retagged or relabelled.
- **PwEevee release and asset inventory (observed 24 December 2026):** **21 GitHub releases**
  with **44 assets**: **30 IPA**, **12 `.deb`**, 1 Markdown validation report and 1
  `SHA256SUMS.txt`. Assets include legacy PwEevee builds, decrypted/reference-named Spotify IPAs,
  older community builds and the publicly downloadable `PwEevee-3.6.2.ipa` / `.deb`. The 21
  releases correspond to 21 of the 24 tags; tags such as `v0.18.0`, `v0.19.0` and
  `v3.6.0-build` have no GitHub release entry. Preserve all of them; none are Spotium v4 releases
  or verified Spotium builds. Record every release ID, tag, name, asset ID, filename, size,
  digest, state and publication date before and after the rename.
- **Post-rename availability wording:** after the rename the canonical repository exposes all 21
  legacy PwEevee releases and 44 assets. Before or during migration, update the `testing` branch's
  README, FAQ, getting-started, troubleshooting, release-notes, feature overview and CHANGELOG
  wording that treats the testing repository as the whole GitHub repository (for example "this
  repository's only release" or "the only release is the zero-asset test preview") so it refers
  to the testing branch/temporary history. Continue to state that no public Spotium v4 IPA exists
  and that legacy PwEevee assets are not Spotium v4; do not imply the legacy assets are supported
  Spotium downloads. Do not overwrite canonical PwEevee documentation with testing-branch text.
- **Temporary repository tag and release:** `v3.6.2-dev.1-preview` points to `8e44190`; its
  GitHub prerelease is titled *Spotium 4.0.0 Development Preview (unstable, temporary repository)*
  and has 0 assets. It is an earlier 3.6.2-line update-check test, **not Spotium v4**. Keep the
  record and its tag/title mismatch disclosed; never rename or delete it.
- **Tags are not copied by pushing a branch.** The temporary repository's tag and release stay
  in that repository unless explicitly fetched/pushed as a tag and recreated as release metadata
  in the canonical repository. Decide that separately with owner approval; never create it on
  canonical `main` by rewriting history, never upload an IPA and never create a stable v4 release.
- Release names, prerelease flags, target commits, assets, checksums and publication dates must
  be recorded and compared before and after. Preserve existing PwEevee release feeds rather than
  assuming an old URL redirect is permanent.
- Planned v4 tags remain the scheme in [versioning](versioning.md); none exists yet. Do not
  create `v4.0.0-dev.1-preview` or `v4.0.0` during the repository transition.

## 7. GitHub settings and integration considerations

Observed settings (check again at execution):

| Setting | `codeboy2012/PwEevee` | `codeboy2012/spotium` |
|---|---|---|
| Visibility | Public | Public |
| Default branch | `main` | `main` |
| Issues / Projects / Wiki / Discussions | Enabled / Enabled / Enabled / Enabled | Disabled / Disabled / Disabled / Disabled |
| Private vulnerability reporting | Enabled (observed) | Disabled (observed) |
| Forking | Allowed | Allowed |
| Forks / stars (observed) | 16 / 68 | 0 / 0 |
| License | GPL-3.0 | GPL-3.0 |
| Homepage | `https://spotium.dpdns.org` | `https://spotium.dpdns.org` |

- Actions permissions on the testing repository returned HTTP 401 without authentication; branch
  protection and rulesets also require authenticated checks. They are **unverified**, not assumed
  disabled. Check all settings with an authenticated owner account at execution.
- **Repository-level features move with the PwEevee repository.** The temporary repository's
  disabled Issues/Projects/Wiki/Discussions do not carry over. Decide whether canonical features
  stay enabled for PwEevee history and how `testing`-branch documentation describes reporting.
  Do not enable or disable features without owner approval.
- **Private vulnerability reporting (PVR) also follows the repository, not the branch.** PwEevee
  has GitHub PVR enabled while the temporary repository has it disabled (both observed through the
  GitHub API on 24 December 2026). `SECURITY.md` on the temporary repository correctly says email
  is the only current reporting channel there; after the rename, canonical PVR is enabled. Update
  the `testing` branch's `SECURITY.md` (and support links/README wording) at migration to describe
  the canonical reporting options accurately, or record an explicit owner decision to change the
  setting. Do not disable canonical PVR merely to match the temporary repository.
- **Links that assume `main`:**
  - `.github/pull_request_template.md` links the CLA to
    `https://github.com/codeboy2012/spotium/blob/main/CLA.md`. After rename, `main` is PwEevee
    history. `CLA.md` exists on PwEevee `main`, but review its version/content and use a
    branch-aware link if needed.
  - `.github/ISSUE_TEMPLATE/config.yml` sends users to
    `https://github.com/codeboy2012/spotium#support`; after rename that opens the canonical
    `main` README, not the `testing` branch README. Update repository links or docs as needed.
  - `.github/workflows/cla.yml` has `github.repository == 'codeboy2012/spotium'`. Repository names
    are case-insensitive, so this matches the canonical renamed repository. Verify trigger scope,
    token permissions, `cla-signatures` branch handling and fork pull-request behaviour before
    relying on it for canonical PRs.
  - README links containing `blob/main/` or `commits/main` follow the canonical `main`; links in
    the `testing` branch should use relative paths or explicit `testing` branch URLs when they
    must refer to testing content.
- Preserve existing GitHub issues, discussions, wiki pages, projects, releases, fork network,
  webhooks, deploy keys, GitHub Apps, Actions secrets/variables, environments, Pages settings,
  private vulnerability reporting, security advisories and branch protection. Audit each
  authenticated integration before rename because redirects cover web URLs, not every
  API/token/permission path.
- Forks created from PwEevee stay in the fork network; verify fork PR targets, default branch and
  workflows before accepting contributions. There are currently 16 PwEevee forks and forking is
  allowed on both repositories.
- Repository description/homepage/topics/status checks should be reviewed by the owner at
  execution. This preparation pass changes none.

## 8. Update endpoint and repository-reference migration

Current source facts (inspected, not changed):

| Area | Current reference | Migration concern |
|---|---|---|
| Production update feed | `tweak/Sources/App/About/UpdateChannel.h` → `https://api.github.com/repos/codeboy2012/PwEevee/releases?per_page=20` | After rename it resolves to canonical Spotium; verify HTTP/API redirects, parser expectations, release history and no cross-over with preview channels |
| Preview update feed and validation | `UpdateChannel.h` → `https://api.github.com/repos/codeboy2012/spotium/releases?per_page=20`; `UpdateParser` accepts only marked preview releases from `codeboy2012/spotium` with a validated `.ipa` asset | After rename the same path names canonical Spotium, whose release list will include PwEevee releases. Keep fail-closed preview validation and add tests for canonical release history, redirects and rejection of stable/PwEevee releases |
| Testing resource base | `UpdateChannel.m` → `https://raw.githubusercontent.com/codeboy2012/spotium/main/` (compiled only with testing flags) | After rename `/main/` would read canonical PwEevee `main`, not testing content. Change or retire this base before any testing-channel build depends on it; keep it absent from production |
| Repository links in app | `SGPageStyle.m` (`SGRepoURL`) and `Signing.m` (`SGSigningHelpURL`) use PwEevee in production and `codeboy2012/spotium` when `SG_DEVELOPMENT_PREVIEW=1`; `Signing.m` points preview users to `README.md#signing` | After rename both resolve to canonical; the `#signing` anchor must exist on the branch the link opens; update links and verify on canonical `main` and `testing` |
| Bug-report link | `SGIssueFormURL()` in `SGPageStyle.m` sends preview builds to `https://github.com/codeboy2012/spotium/issues/new?template=bug_report.yml` and production builds to `https://github.com/codeboy2012/PwEevee/issues`; About and Problem Reports also keep the support email row (`codeboy2012@spotium.dpdns.org`). GitHub Issues is enabled on the temporary repository since Build 158 | After the rename, both URLs resolve to the canonical repository; recheck the issue-form template path, labels, compiled link branches and documented support channel before migration. Security reports stay email-only |
| Preview UI text | `LookPages.m` and `UpdateNotice.m` use “temporary testing repository” wording in preview builds | Review wording and visibility after rename; do not show testing notices in production builds |
| Legacy sideloader feeds | `source-stable.json` and `source-beta.json` are branded Spotium Stable/Beta but still point to PwEevee URLs and list 3.6.0; `LrcLib` user-agent and `PixieSettings` link also need audit | Owner decision and separate feed/code migration; do not present these as v4 channels or edit them during a docs/repo rename |
| Docs, boards and badges | README, SECURITY, CONTRIBUTING, templates, changelog, ShieldCN badge URLs and support email | After rename, update only facts that changed; badge URLs using `codeboy2012/spotium` resolve canonical automatically; keep email/domain accurate and do not claim website rebuild |

Required rules for any later code/feed change:

- Keep production and preview update channels strictly isolated. Production must never use the
  temporary testing branch's raw resources or testing metadata. Preview builds must keep
  fail-closed asset, repository, tag and URL validation.
- Do not change `version.txt`, package identifiers, update feeds, plist metadata or app code as
  part of the repository rename. Those are separate release-engineering changes with tests,
  owner approval and rollback plans.
- `version.txt` is `4.0.0` since Build 158; the repository rename itself must not change version
  identity or legacy persisted identifiers/feed URLs.

## 9. CI and automation migration

- `.github/workflows/build-ipa.yml` is a manual, read-only, fail-closed workflow that runs the
  v4 foundation gate on maintainer-supplied clean Spotify 9.2.4 input before any patch step. It
  is not a release pipeline and cannot produce a canonical IPA while the gate is blocked (32/77
  complete, 45 unmet). Do not turn it into an automatic release or binary-distribution path
  during the transition. `.github/workflows/validate.yml` runs read-only static checks on pushes
  and pull requests with no secrets. The obsolete Chroma kit/patcher workflow was removed in
  Build 158.
- `.github/workflows/cla.yml` runs on `pull_request_target` and `issue_comment` events, is guarded
  by `github.repository == 'codeboy2012/spotium'`, and writes `signatures.json` to the orphan
  `cla-signatures` branch. After the rename, verify the guard, permissions, branch protection,
  secret handling, fork behaviour and which `CLA.md` version applies to canonical `main`.
- Actions permission state is unverified from unauthenticated API checks. The Phase 14 audit
  recommended keeping Actions disabled on the testing repository; confirm actual settings with
  the owner before execution and do not enable workflows or new automation implicitly.
- Update the testing branch's workflow files and templates only if the branch layout requires
  different branch references. Preserve PwEevee `main` workflow history and existing
  `cla-signatures` commits.
- External automation to audit and update after rename: repository webhooks, GitHub Apps,
  deploy keys, status checks, branch protection/rulesets, release tooling, any Release Please
  configuration, links in documentation/templates and any local scripts that assume the old
  repository name. Keep automation changes small, reviewable and tested separately from the
  rename itself.

## 10. Validation and rollback requirements

### Conditions that must be satisfied before execution

1. Explicit owner authorization for the rename, branch creation and any release/tag action.
2. Clean, fully fetched backups of both repositories and recorded `git ls-remote` refs, branch
   tips, tag objects, GitHub release/asset metadata (baseline 21 releases, 44 assets: 30 IPA,
   12 `.deb`, 1 Markdown report, 1 `SHA256SUMS.txt`) and the recorded PVR state.
3. Verified branch mapping: canonical `main` still points to the PwEevee tip; no `testing`
   branch already exists; every existing branch and tag has an owner-approved destination.
4. Verified GitHub settings with an authenticated owner account: Issues/Projects/Wiki/
   Discussions decision, private vulnerability reporting, Actions permissions, branch
   protection/rulesets, secrets, webhooks, GitHub Apps, forks and release settings.
5. A reviewed plan to update `testing`-branch availability and support wording for the shared
   canonical repository (legacy PwEevee releases remain public; no Spotium v4 IPA exists; PVR
   enabled on canonical), with no "this repository's only release" claims left on the `testing`
   branch.
6. Reviewed source and workflow references (section 8 and 9), with separate approved plans for
   testing-resource base, preview links, CLA links/templates, and legacy feeds. No production
   update change is bundled into the rename.
7. A written owner decision about the temporary repository's future (keep read-only, archive or
   retire) and about the `v3.6.2-dev.1-preview` tag/release. The temporary repository must not be
   deleted during the rename.
8. A rollback plan and a named owner who will verify each step.

### Migration checklist (for the later, authorized execution)

- [ ] Re-run baseline commands: `git status --short --branch`, `git rev-parse HEAD`,
      `git remote -v`, `git ls-remote --heads --tags spotium`, `git ls-remote --heads --tags pweevee`.
- [ ] Recheck GitHub API metadata, branches, tags, releases/assets (21 releases, 44 assets:
      30 IPA, 12 `.deb`, 1 MD, 1 TXT at baseline) and authenticated settings including PVR for
      both repositories. Record every SHA, count and asset hash.
- [ ] Create private local backups/bundles of both histories plus release/asset metadata; verify
      bundle restore in a temporary directory.
- [ ] Obtain explicit owner approval for the rename and the exact branch/release plan.
- [ ] Rename `codeboy2012/PwEevee` to `codeboy2012/Spotium`; verify the redirect from the old name
      and that `main`, `cla-signatures`, tags and releases are unchanged.
- [ ] Fetch both histories with full objects; push temporary `main` to canonical
      `refs/heads/testing` with an explicit refspec and no force. Confirm canonical `main` is
      untouched.
- [ ] Preserve any temporary-repository tags/releases or other branches only per the approved
      decision; do not upload IPAs or create stable releases.
- [ ] Update remote URLs/tracking locally and re-verify that `main` tracks canonical PwEevee
      history while `testing` tracks testing history.
- [ ] Apply approved GitHub settings/template/link/workflow changes; verify the `#support` and
      `#signing` anchors and CLA links from each branch. Update `testing`-branch availability and
      `SECURITY.md` text for the shared canonical repository's legacy releases and enabled PVR.
- [ ] Verify the `testing` branch no longer says "this repository's only release" or implies no
      IPA exists anywhere on GitHub; retain "no Spotium v4 IPA" and legacy PwEevee non-v4 labels.
      Confirm all 21 releases / 44 assets are present and unchanged on canonical, and PVR matches
      the approved setting.
- [ ] Defer app/feed/version changes to separate approvals; if approved later, run the update
      isolation, parser, foundation, IPA verifier and documentation checks.
- [ ] Validate: compare branch tips and tag objects against backups; confirm every PwEevee commit,
      tag, release and asset is reachable on canonical; confirm testing tip is reachable from
      `testing`; run `git fsck`, docs validator, branding audit, feature matrix check and the
      focused static/regression suites on both branches.
- [ ] Record final remote refs and a transition report; leave the old temporary repository
      untouched until separate owner authorization.

### Validation and rollback

- **Pass criteria:** canonical `main` equals the recorded PwEevee `main` SHA; `testing` equals the
  recorded temporary `main` SHA; every retained branch/tag exists with the same object; all 21
  PwEevee releases and 44 assets are unchanged; PVR and other settings match the approved
  baseline/decisions; availability and security wording on each branch is accurate for the shared
  canonical repository; tests and document links pass on each branch; no new IPA, secret or raw
  evidence was added.
- **Rollback:** if any check fails, stop. Rename the repository back to `PwEevee` (GitHub keeps
  redirects; history is preserved). If the new `testing` branch was created during the failed
  attempt, remove only that newly created ref with explicit owner approval and only after
  confirming it contains nothing unique that is not in the backup; never reset, force-push or
  rewrite canonical `main`. Restore any changed settings/templates from the recorded baseline.
- **Never roll back by deleting existing branches, tags, releases or history.** If an external
  redirect or integration breaks, update the links/configurations forward or revert only the
  specific approved settings change.

## Related records

- [Versioning and release identity](versioning.md)
- [Release process](release-process.md)
- [Repository structure](repository-structure.md)
- [Verification status](../verification/verification-status.md)
- [Phase 23 README excellence and transition preparation](../../../outputs/phase23-readme-excellence.md)
- [Temporary testing repository audit](../../../outputs/phase14-testing-repository-audit.md)
- [Phase 22 repository status](../../../outputs/phase22-repository-transformation/REPOSITORY-STATUS.md)
