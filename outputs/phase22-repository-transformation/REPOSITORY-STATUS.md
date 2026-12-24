# Repository status — Phase 22 repository transformation

Date: 24 December 2026. Facts rechecked live against GitHub and the working tree.

## Git and delivery baseline

- Branch: `main`.
- Final-pass baseline commit: `66d402e451eb79eea73250d8359020a27bf8379f` (`Finalize README ordering
  and Spotium v4 documentation identity`), preceded by `2f04df5` (merge of the remote README
  tagline update), `a079a5c` (first Phase 22 redesign), `e129865` (Phase 21) and prior history.
- Remotes recorded: `spotium` → `https://github.com/codeboy2012/Spotium.git` (case-insensitive
  GitHub repo `codeboy2012/spotium`), `pweevee` → `https://github.com/codeboy2012/PwEevee.git`,
  `upstream` → `https://github.com/skopevoj/spoti.pw.git`.
- Only `spotium` is authorized and used for push. `pweevee` and `upstream` were not modified.
  History is preserved (no reset, clean, rebase, squash or force-push).
- Earlier uncommitted README-ordering/v4 work was preserved in commit `66d402e`; this final pass
  was committed separately on top as `68ba3f6` (`Complete Phase 22 README, docs and repository
  presentation`) and `ef4e5ae` (`Add Phase 22 repository transformation reports`), pushed only to
  `spotium/main`. `git ls-remote spotium refs/heads/main` verified
  `ef4e5aea1a3a5f0cab0094d6438e4a8171a7e5b9` after that push. A small post-push consistency
  follow-up commit was pushed the same way; its SHA is in `git log`.

## GitHub repository metadata (live API, 24 December 2026)

| Field | Value |
|---|---|
| Full name | `codeboy2012/spotium` |
| URL | `https://github.com/codeboy2012/spotium` |
| Default branch | `main` |
| Issues enabled | **false** (disabled) |
| Open issues count | 0 |
| Stars / forks / watchers | 0 / 0 / 0 (expected for a temporary development/testing repository; badges are dynamic) |
| License | GNU General Public License v3.0 (GPL-3.0) |
| Description | “Temporary public repository for Spotium v4 development and internal testing. Not an official release or supported update channel.” |
| Homepage | `https://spotium.dpdns.org` |
| Archived / private | false / false |

### Releases and tags

- One release/tag exists: **`v3.6.2-dev.1-preview`**.
- GitHub title: *Spotium 4.0.0 Development Preview (unstable, temporary repository)*.
- `prerelease=true`, `draft=false`, target `main`, **0 assets**, published
  `2026-12-24T06:46:37Z`.
- It is an earlier 3.6.2-line update-check test preview, **not Spotium v4**; tag/title mismatch
  is disclosed in docs and preserved. No Spotium v4 prerelease, stable release, tag or IPA asset
  exists. No release was created, renamed, deleted or uploaded in this pass.

## Website consistency check

`https://spotium.dpdns.org/` returned HTTP 200 on 24 December 2026, but its live content is still
the predecessor PwEevee offline page:

- `<title>`: “PwEevee — the site is offline, the project is not”;
- says the website is deliberately offline while rebuilt for v4, and links
  `https://github.com/codeboy2012/PwEevee` and the PwEevee v3.6.0 release;
- shows ten PwEevee 3.5.7 Beta screenshots labelled as real iPhone captures, offers PwEevee
  AltStore/SideStore source links and a Freebuff link;
- contains no Spotium v4 documentation links or `codeboy2012/spotium` download links.

Repository docs describe it only as an offline predecessor page and **not** a Spotium download or
update source. The repository contains no website source or credentials, so the external site was
not modified. The PwEevee links are not presented as current Spotium destinations in repository
docs; lineage attribution remains in Acknowledgements/License.

## Project and release status

- **Project:** Spotium.
- **Upcoming release:** Spotium v4, planned version `4.0.0` (unpublished; scheme in
  [versioning](../../docs/detailed/development/versioning.md)).
- **Inherited source baseline:** `version.txt` is still `3.6.2` — predecessor PwEevee baseline,
  not the upcoming Spotium identity. No version constant, package metadata, feed or build
  configuration was changed.
- **Initial publication:** intended GitHub prerelease/development preview; **not published yet**.
  Target 24 December 2026 only if repository, build and release checks are ready; stabilization
  target before 31 December 2026 only if testing and verification support it; official stable v4
  only after all mandatory gates. Dates are targets, not guarantees.
- **Stable release:** none.
- **Public IPA:** none; the only GitHub release has 0 assets; distribution of compiled builds is
  not authorized while provenance questions remain.
- **Source foundation gate:** **BLOCKED — 32/77 required Chroma 1.2 features complete, 45 unmet**
  (19 incomplete, 10 missing source, 10 authorization-blocked, 2 reconstructable, 3 unknown,
  1 Vitrine-only). Fail-closed `verify-foundation.py` and source-foundation checks are unchanged.
- **Runtime/device verification:** 0 features verified inside Spotify 9.2.4 or on a physical
  device; every implemented feature remains experimental/unverified.
- **Spotify compatibility:** Spotify 9.2.4 (build `920402656`) only; Spotify 9.2.8 unsupported
  and fail-closed; 9.1.90 legacy reference only.
- **License/provenance:** root GPL-3.0 (SHA-256 validated); authorized-successor additional
  permission applies only to eligible PwEevee code; compiled distribution still requires
  provenance clearance.
- Canonical machine-readable facts: `docs/detailed/verification/status-facts.json`.

## Repository documentation state after this pass

- README: 16 required sections, four navigation badges, 15 ShieldCN repository badges plus
  Agent-friendly badge (16 `<picture>` blocks / 32 ShieldCN URLs), grouped simulator gallery,
  11-row user-value feature overview, explicit Documentation section; 1,200 visible words /
  242 lines (validator budget 1,250 / 320).
- Changelog: Spotium v4 identity, planned work, earlier non-v4 preview, unreleased work with seven
  categories including Security, historical PwEevee releases.
- Documentation: 62 Markdown files under `docs/` (13 human pages + 49 detailed), 10 agent docs
  under `agents/` plus 49-line root `AGENTS.md`, assets provenance, 126 tracked Markdown files
  under `outputs/` (116 root technical records + 10 final reports), 68 Markdown links checked
  across the 127 `outputs/` and `.github/` files, and 136 `.skills` tool docs preserved. Full
  counts in [DOCUMENTATION-INVENTORY.md](DOCUMENTATION-INVENTORY.md).
- Final reports: ten files under `outputs/phase22-repository-transformation/`; earlier Phase 22
  reports kept with historical banners.

## What did not change

No app source, hooks, tests, `tweak/`, `version.txt`, package identifiers, update feeds, build
configuration, `.github/workflows/`, foundation gate, IPA verifier or release artifact was
changed. No IPA, `.deb`, signing secret, credential, decrypted Spotify input, Chroma ODS archive
or raw Chroma media was added. The website and GitHub release metadata were not modified.
