# Spotium v4 — Branding Audit (Build 158 refresh)

Date: 26 December 2026. Working tree only. Nothing was committed, pushed, published or released.
Generated from `python3 scripts/branding-audit.py --inventory outputs/branding-audit-inventory.tsv`
(exit 0). The per-finding inventory is in `outputs/branding-audit-inventory.tsv` (44,476 current rows).
The earlier 21 December 2026 detailed narrative is preserved in Git history and the Phase 22 reports.

## Result

**PASS — 0 unexpected legacy branding occurrences.**

Scanned 3,857 text files and 9,020 path entries: 44,340 text occurrences and 136 legacy-named path
occurrences. The only change needed in Build 158 was reclassifying the removed Chroma patcher
download: `.github/workflows/build-ipa.yml` no longer fetches `chroma.pw/patcher.mjs` or a release
kit, and `scripts/validate-github-config.py` (which asserts those paths stay gone) is classified as
a compatibility guard.

## Identities

| Identity | Text | Files | Paths |
|---|---:|---:|---:|
| EeveeSpotifyReincarnated | 62 | 23 | 0 |
| EeveeSpotify | 378 | 79 | 3 |
| PwEevee | 6,118 | 189 | 4 |
| Spoti.pw | 1,573 | 122 | 1 |
| spot.pw | 1 | 1 | 0 |
| Chroma | 31,032 | 327 | 85 |
| Taurus | 1,085 | 54 | 0 |
| Tarnes | 0 | 0 | 0 |
| SpotifyGlass | 4,076 | 354 | 42 |
| Freebuff | 15 | 13 | 1 |

## Classification

| Category | Text | Paths | Why retained |
|---|---:|---:|---|
| Obsolete branding | 0 | 11 | Original Chroma/Eevee artwork, old Chroma reference IPAs and an old Spoti.pw kit archive kept on disk but excluded from the product or not distributed. |
| User-facing legacy branding | 0 | 0 | No user-facing legacy branding remains. |
| Internal identifiers | 1,232 | 6 | `spotifyglass` keys, classes, log/notification names, extension build names, legacy icon keys and build scripts; compatibility-sensitive. |
| Compatibility references | 206 | 0 | Current repository URLs, persisted `spoti.pw` paths, `spotipw.*` keys, `com.spotipw`, source-feed/news IDs, harness expectations and negative guards; retained as compatibility safeguards. |
| Attribution and licensing | 182 | 0 | README/LICENSE/CLA/COMMERCIAL-USE/NOTICE credits, vendor provenance, PwEevee/Taurus/Vitrine/Glassify credits; required attribution. |
| Historical references | 42,719 | 118 | CHANGELOG, plans, audits, phase reports, historical records and evidence filenames; preserved history. |
| External dependencies | 1 | 1 | `.freebuff` tooling marker; not shipped. The Chroma `chroma.pw/patcher.mjs` build dependency was removed in Build 158. |
| Uncertain findings | 0 | 0 | None requiring code action. |

## Build 158 notes

- Product identity is **Spotium v4**, version `4.0.0`; legacy persisted identifiers
  (`spotifyglass.*`, `spotipw.*`, `com.spotipw`, `spoti.pw` paths) and the production
  `codeboy2012/PwEevee` update feed/signing-help URLs stay unchanged as compatibility safeguards.
- Acknowledgements were preserved and extended: all previously credited people and projects remain
  listed, and the in-app, README and third-party credits now also name **Spicy Lyrics**,
  **AMLL (via Vitrine)**, **PetitLyrics/Lyra** and **Glassify (MVTTSUN)**.
- The obsolete Chroma kit/patcher GitHub Actions workflow was removed and replaced with a
  read-only validation workflow plus a manual, read-only, fail-closed IPA workflow that downloads
  nothing from `chroma.pw`.
