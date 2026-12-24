# Phase 19 — Temporary GitHub Repository Report

Date: 2026-12-24. This repository is **temporary development/testing infrastructure**, not an
official release repository or supported update channel.

## Repository identity

- URL: https://github.com/codeboy2012/spotium (configured remote `spotium`,
  `https://github.com/codeboy2012/Spotium.git`). The upstream `upstream` remote
  (skopevoj/spoti.pw) and historical `pweevee` remote were not modified or pushed to.
- Visibility: public.
- Repository description (set through GitHub API):
  `Temporary public repository for Spotium v4 development and internal testing. Not an official release or supported update channel.`
- Homepage: `https://spotium.dpdns.org/`.
- README notice: the exact notice and the fuller temporary-repository explanation are prominent
  in `README.md`; it states that the repository will be taken down when Spotium v4 officially
  releases, that builds are development previews, and that no proprietary Spotify binaries/IPAs
  are published. Website and branding point to spotium.dpdns.org.
- Existing remote state before Phase 19 push: public orphan commit
  `77aac62888c0b2b776f85c681bdc42a0814fedbf` (`Initial commit`, two-line README), preserved by
  merge, not overwritten.

## Configuration changes

- Repository description and homepage updated via GitHub API (verified by live check and README).
- README rewritten/updated for the temporary repository, development warning, exact notice,
  links to reports and local-only evidence exclusions.
- Development-only update endpoint and build warning are compile-gated by
  `SG_DEVELOPMENT_PREVIEW=1`; default production builds keep the historical endpoint. The
  temporary repository is not configured as a permanent supported update channel.
- `.gitignore` excludes local-only evidence and unverified artwork (`/outputs/*/`, `/icons/`,
  `/docs/media/`, `/docs/screenshots/`, build/stage directories). No secrets, `.signing.env`, raw
  Chroma ODS media, private archives, build intermediates or IPAs are committed or published.
- No GitHub Actions workflow changes were added; existing workflows, if any, are unchanged.

## Commit and push

Authorized push completed to `spotium` (`https://github.com/codeboy2012/Spotium.git`; GitHub
redirects/reports the repository as `https://github.com/codeboy2012/spotium.git`) on branch
`main`:

- `7227c7a5c6ba2260eb0a0611c9e646c1bb5f0b0a` — Add Spotium v4 development source, harnesses,
  docs and tooling (1,109 files; excludes local-only `outputs/*` evidence records).
- `1353c40b002b03f2ce52d5cda664947e684dc517` — Add Phase 19 reports, roadmap inventory and
  verification records (125 files, top-level `outputs/` text/JSON only).
- `8e4419057c7b55a512a3bd43ce0a354a7cbeb06f` — Merge existing temporary repository initial
  commit (`77aac62888c0b2b776f85c681bdc42a0814fedbf`), preserving the remote orphan commit;
  the `README.md` add/add conflict was resolved to the Spotium README.
- Push output: `77aac62..8e44190  main -> main`, exit 0; `git ls-remote spotium
  refs/heads/main` matched local HEAD `8e4419057c7b55a512a3bd43ce0a354a7cbeb06f`. A final
  documentation-only commit updates this report; its hash is recorded in the final Phase 19
  response. `upstream` and `pweevee` remotes were not modified or pushed.
- Local-only exclusions (not committed/published): raw Chroma ODS evidence and `outputs/`
  subdirectories, `/icons/`, `docs/media/`, `docs/screenshots/`, IPAs and build intermediates,
  `.signing.env`, and generated CSV/TSV/build logs. No secrets were found in the staged secret
  scan.

## Update-check testing

- Live script: `harness/phase19/live_update_check.py` with authenticated GitHub API (uses
  `GITHUB_TOKEN`/`GH_TOKEN` if set, otherwise local `git credential fill`; never prints tokens).
- Before any release (empty repository): **7/7 checks passed** (the no-IPA-asset check was
  added after this empty-repository run).
- Temporary development prerelease created after push: tag `v3.6.2-dev.1-preview`, release id
  `495732370`, URL
  https://github.com/codeboy2012/spotium/releases/tag/v3.6.2-dev.1-preview, name
  `Spotium 3.6.2 Development Preview (unstable, temporary repository)`, `prerelease=true`,
  `draft=false`, `assets=0`. Its body contains the exact temporary-repository notice and
  explanation, the development warning text and the statement that no IPA is attached. It is
  clearly labelled a temporary development preview, not an official release. No binary asset
  was uploaded.
- Post-prerelease live check: **8/8 checks passed** — `release count: 1 stable: 0
  prerelease/development: 1`; `v3.6.2-dev.1-preview prerelease=True assets=0`; real C
  `UpdateParser` output `parser valid=1 stable=0` on the live JSON; `/releases/latest` HTTP 404;
  no development prerelease treated as stable; no release publishes an IPA; repository
  owner/homepage/description checks pass.
- Host parser tests cover: correct owner/name, endpoints, latest lookup, prerelease/draft
  filtering, version comparison, changelog parsing, download URL handling, missing asset
  behavior (including a stable release with no asset), non-GitHub URL rejection and
  rate-limit/error messages (48/48 production and 48/48 preview build checks).

## Limits

The temporary repository and update results do not imply official release readiness or
Spotify-runtime verification. Prereleases must remain explicitly marked as unstable development
previews; no IPA asset is uploaded.
