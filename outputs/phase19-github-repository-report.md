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

Pending in this draft; this section is updated after the authorized push with exact commit
hashes, branch, remote HEAD and push confirmation.

## Update-check testing

- Live script: `harness/phase19/live_update_check.py` with authenticated GitHub API (uses
  `GITHUB_TOKEN`/`GH_TOKEN` if set, otherwise local `git credential fill`; never prints tokens).
- Before any release (empty repository): **7/7 checks passed** — releases reachable, no
  development prerelease treated as stable, real `UpdateParser` agrees with live stable filtering
  (`parser valid=1 stable=0`), `/releases/latest` returns 404, repository is
  `codeboy2012/spotium`, homepage is `https://spotium.dpdns.org`, description identifies
  temporary development/testing repository.
- Host parser tests cover: correct owner/name, endpoints, latest lookup, prerelease/draft
  filtering, version comparison, changelog parsing, download URL handling, missing asset
  behavior, non-GitHub URL rejection, rate-limit/error messages.
- Prerelease live test: pending creation after push; results will be recorded here.

## Limits

The temporary repository and update results do not imply official release readiness or
Spotify-runtime verification. Prereleases must remain explicitly marked as unstable development
previews; no IPA asset is uploaded.
