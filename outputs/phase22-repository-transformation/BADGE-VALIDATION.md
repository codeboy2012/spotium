# Badge validation — Phase 22 repository transformation

Date: 24 December 2026
Checked against: [README.md](../../README.md), [scripts/validate-docs.py](../../scripts/validate-docs.py)

## Summary

- **16 `<picture>` badges** are present immediately after navigation inside
  `## Repository statistics`: 15 ShieldCN repository badges and 1 Agent-friendly badge.
- **32 ShieldCN URLs** are present: 16 light `<img>` URLs (`mode=light`) and 16 matching dark
  `<source>` URLs (`mode=dark`).
- **All 32 endpoints returned HTTP 200 with `Content-Type: image/svg+xml` and SVG content** on
  24 December 2026, checked with `curl -sS -L --max-time 30`.
- Every request passed through **one 308 permanent redirect** from
  `https://www.shieldcn.dev/...` to `https://shieldcn.dev/...`, preserving the path and query
  (including `mode=light` / `mode=dark`). The supplied `www.shieldcn.dev` URL patterns are kept
  exactly as requested. Note: Python's default `urllib` did not follow HTTP 308 in the local
  check, so curl with `-L` was used; the redirect is protocol-level, not a broken endpoint.
- All 15 repository badge URLs contain `codeboy2012/spotium`. The Agent-friendly badge is a
  static badge URL and links to root `AGENTS.md`.
- The four header navigation badges (Website, Documentation, Issues, Contact) remain
  `img.shields.io` badges. No other `img.shields.io` badge is used.

## Live endpoint results

Each URL below returned HTTP 200, `image/svg+xml`, the shown byte count, and contained `<svg`.
Light and dark variants returned the same byte count.

| Badge | Group | Light / dark SVG bytes | Anchor link |
|---|---|---:|---|
| GitHub Stars | Repository activity | 2,630 | `https://github.com/codeboy2012/spotium/stargazers` |
| GitHub Forks | Repository activity | 2,415 | `https://github.com/codeboy2012/spotium/forks` |
| Watchers | Repository activity | 3,734 | `https://github.com/codeboy2012/spotium/watchers` |
| Branches | Repository activity | 3,517 | `https://github.com/codeboy2012/spotium/branches` |
| Contributors | Repository activity | 4,289 | `https://github.com/codeboy2012/spotium/graphs/contributors` |
| Last Commit | Repository activity | 5,279 | `https://github.com/codeboy2012/spotium/commits/main` |
| Commits | Repository activity | 3,347 | `https://github.com/codeboy2012/spotium/commits/main` |
| Open Issues | Project health | 5,180 | `https://github.com/codeboy2012/spotium/issues` |
| Closed Issues | Project health | 5,700 | `https://github.com/codeboy2012/spotium/issues?q=is%3Aissue+is%3Aclosed` |
| Open PRs | Project health | 3,655 | `https://github.com/codeboy2012/spotium/pulls` |
| Closed PRs | Project health | 4,171 | `https://github.com/codeboy2012/spotium/pulls?q=is%3Apr+is%3Aclosed` |
| Merged PRs | Project health | 4,530 | `https://github.com/codeboy2012/spotium/pulls?q=is%3Apr+is%3Amerged` |
| CI | Project health | 4,013 | `https://github.com/codeboy2012/spotium/actions` |
| Release | Project metadata | 4,013 | `https://github.com/codeboy2012/spotium/releases` |
| License | Project metadata | 4,722 | `https://github.com/codeboy2012/spotium/blob/main/LICENSE` |
| Agent-friendly | Documentation | 5,723 | `AGENTS.md` |

## Exact URL patterns preserved

Light URLs in the README:

- `https://www.shieldcn.dev/github/stars/codeboy2012/spotium.svg?variant=secondary&size=sm&mode=light`
- `https://www.shieldcn.dev/github/forks/codeboy2012/spotium.svg?variant=secondary&size=sm&mode=light`
- `https://www.shieldcn.dev/github/watchers/codeboy2012/spotium.svg?variant=secondary&size=sm&mode=light`
- `https://www.shieldcn.dev/github/branches/codeboy2012/spotium.svg?variant=ghost&size=sm&mode=light`
- `https://www.shieldcn.dev/github/contributors/codeboy2012/spotium.svg?theme=emerald&size=sm&mode=light`
- `https://www.shieldcn.dev/github/last-commit/codeboy2012/spotium.svg?variant=secondary&size=sm&mode=light`
- `https://www.shieldcn.dev/github/commits/codeboy2012/spotium.svg?variant=secondary&size=sm&mode=light`
- `https://www.shieldcn.dev/github/open-issues/codeboy2012/spotium.svg?variant=secondary&size=sm&mode=light`
- `https://www.shieldcn.dev/github/closed-issues/codeboy2012/spotium.svg?variant=ghost&size=sm&mode=light`
- `https://www.shieldcn.dev/github/open-prs/codeboy2012/spotium.svg?variant=secondary&size=sm&mode=light`
- `https://www.shieldcn.dev/github/closed-prs/codeboy2012/spotium.svg?variant=ghost&size=sm&mode=light`
- `https://www.shieldcn.dev/github/merged-prs/codeboy2012/spotium.svg?variant=ghost&size=sm&mode=light`
- `https://www.shieldcn.dev/github/release/codeboy2012/spotium.svg?size=sm&mode=light`
- `https://www.shieldcn.dev/github/ci/codeboy2012/spotium.svg?variant=secondary&size=sm&mode=light`
- `https://www.shieldcn.dev/github/license/codeboy2012/spotium.svg?variant=ghost&size=sm&mode=light`
- `https://www.shieldcn.dev/badge/Agent--friendly-AGENTS.md-D97757.svg?variant=secondary&size=sm&mode=light`

Each dark `<source>` uses the same URL with `mode=dark`. All 32 URLs were tested.

## Order and grouping verification

- README order places `## Repository statistics` immediately after the four navigation badges and
  before `## What is Spotium?`.
- Group labels present: **Repository activity**, **Project health**, **Project metadata** and
  **Documentation**.
- No badge was removed because GitHub shows 0 stars/forks/watchers on this temporary testing
  repository; values are live from ShieldCN and never hardcoded.
- GitHub Issues is disabled (`has_issues: false` in the GitHub API); the README says so and links
  support to the email route. Issue/PR badge links use the standard repository routes.
- The release badge links to the repository releases page. The README states: “The release badge
  shows the GitHub release entry; it does not make an unstable preview a stable release.” The
  Latest release section explains that the only release is the earlier unstable
  `v3.6.2-dev.1-preview` test entry with zero assets and not Spotium v4.

## Validator guardrails

`python3 scripts/validate-docs.py` fails if any of these are missing or changed:

- the exact 16 light URLs and their matching dark-mode `<source>` URLs in order;
- the `<picture>` structure (`<source media="(prefers-color-scheme: dark)">` plus `<img>`);
- exact alt labels, expected anchor links, `codeboy2012/spotium` in every repository URL,
  the anchor `href` set to `AGENTS.md` for Agent-friendly in the Documentation group;
- 16 `<picture>` blocks, 32 `shieldcn.dev` occurrences, 4 navigation `img.shields.io` badges,
  required group labels and release-badge caveat;
- README Documentation-section links and no agent workflows beyond the badge.

## Limitations

- Badge SVG content/values are dynamic and were not hardcoded or verified against each GitHub
  statistic; only HTTP status, content type, SVG presence and URL/anchor correctness were checked.
- The `www.shieldcn.dev` host requires following the 308 redirect. If ShieldCN later removes the
  redirect, GitHub image rendering (which follows redirects) would need rechecking.
