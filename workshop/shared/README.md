# Shared evidence

This folder holds cross-category evidence and source maps. No raw Chroma response bodies, binaries or code are stored in this repository; the JSON files carry URLs, checksums, sizes and extracted facts.

| File | Contents |
| --- | --- |
| `http-evidence.json` | HTTP evidence for the five Workshop routes, auxiliary routes, public pages, sign-in controls, 404 checks and header excerpts |
| `public-client-evidence.md` | Map of the public client JS/CSS bundles used for format analysis, hashes for the key files, observed Workshop shell routes/actions, limitations |
| `page-text-excerpts.md` | Short attributed excerpts and observed last-updated dates from public pages and legal documents |
| `git-evidence.json` | Structured git before/after state: branch/HEAD/remotes, status counts, new/removed porcelain entries, safety notes |
| `git-status-before.txt` | Raw `git status --porcelain=v1` snapshot taken before any task file was written (416 pre-existing dirty entries) |
| `git-status-after.txt` | Raw `git status --porcelain=v1` snapshot taken after archive/report creation (417 entries; see git-evidence.json) |

## Key facts at a glance

- All five targets (`/workshop/shaders`, `/workshop/lyrics`, `/workshop/tab-bar`, `/workshop/lock-screen`, `/workshop/presets`) return **HTTP 307 → `/signin`** for anonymous requests. The final `/signin` page is HTTP 200.
- Redirect-shell metadata is recorded per category in `<category>/redirect-metadata.json`; it is **not** Workshop listing content.
- `/` (homepage), `/terms` (last updated 30 November 2026), `/privacy` (last updated 22 December 2026), `/patch`, `/robots.txt` and `/signin` were accessible anonymously.
- Public Next.js chunks (40 JS + 4 CSS) were fetched and inspected temporarily. Full metadata is in [`../assets/public-client-files.json`](../assets/public-client-files.json).
- Public GitHub repo `skopevoj/spoti.pw` at commit `031be5df5f3bf26ee40dfbaf43b6d5c4eaed1716` was read for repo/release/docs evidence; it contains no Workshop implementation.

## Legal / reuse reminder

Chroma's public terms restrict Workshop content use to Chroma and forbid downloading/copying/extracting it elsewhere or passing it on. Chroma code is under PolyForm Strict License 1.0.0. This archive therefore records metadata, checksums, facts and short attributed quotes only. See [`../references/attribution-and-licensing.md`](../references/attribution-and-licensing.md).
