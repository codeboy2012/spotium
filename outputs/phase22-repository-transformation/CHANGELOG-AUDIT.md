# Changelog audit — Phase 22 repository transformation

Date: 24 December 2026
File: [CHANGELOG.md](../../CHANGELOG.md)

## Final structure

1. **Header** — Spotium v4 changelog, no stable release, no published Spotium v4 prerelease,
   link to GitHub Releases.
2. **Release identity and targets** — Spotium v4 / planned `4.0.0`; GitHub prerelease target
   24 December 2026 only if checks are ready; stabilization before 31 December 2026 only if
   supported; stable v4 only after gates; dates are targets, not guarantees.
3. **Milestones kept separate** — Phase 22 documentation transformation, Spotium v4 prerelease
   (not published), stabilization (not complete), official stable v4 (not released).
4. **Planned work (not scheduled)** — foundation completion, device verification, provenance and
   version/feed migration, authorized v4 preview publication. Clearly not released and not part
   of a current preview.
5. **Development previews (unstable)**:
   - **Published preview (earlier test build, not Spotium v4)** — `v3.6.2-dev.1-preview`,
     24 December 2026 06:46 UTC, prerelease, 0 assets, tag/title mismatch disclosed, update-check
     test only; all seven categories present.
   - **Unreleased development changes (unstable, not yet published)** — planned for Spotium v4,
     not part of `v3.6.2-dev.1-preview`; all seven categories present.
6. **Stable releases (predecessor PwEevee — historical)** — PwEevee v3.6.2, v3.6.1 and v3.6.0
   preserved as predecessor history with link to the full legacy changelog.

## Category coverage

| Category | Published preview (not Spotium v4) | Unreleased work |
|---|---|---|
| Added | Temporary GitHub prerelease entry for update-discovery testing; no binary | Licences page, per-song reverb-room memory, categorized simulator media gallery |
| Changed | None | Spotium v4 identity, repository presentation and docs split, dependent settings rows, developer-preview validation, docs/tooling links |
| Fixed | None | Lyrics timing/page splitting, failed lyric-source caching, licence-text integrity, preview/production isolation |
| Removed | None | None; Chroma promotional code was already absent |
| Security | No binary distributed; preview validation rejects the entry as missing its asset | Fail-closed preview update checks, verbatim licence generation, no secrets/decrypted inputs committed, no known unresolved security issue |
| Known issues | No IPA asset; not a v4 release; no implied v4 tag/version/date | No public IPA, gate 32/77 complete and 45 unmet, no runtime/device verification, unavailable features, inert gesture zones, unverified Pixie lifecycle, pending version/feed migration, offline predecessor website |
| Compatibility | Spotify 9.2.4 only; 9.2.8 fail-closed; 9.1.90 legacy reference; iOS look requirements | Spotify 9.2.4 build 920402656 only; iOS 16+/18+/17+/26+ requirements; no v4 release/date/availability implied |

## Accuracy review

- **No released work is overstated.** The only actual GitHub release is the earlier
  `v3.6.2-dev.1-preview` entry (0 assets); the changelog labels it as a test preview, not Spotium
  v4. Unreleased app and documentation work is not attributed to that preview.
- **No incomplete/simulator-only feature is described as released.** Media captures are called
  simulator captures; features remain experimental/unverified; no feature is claimed verified
  in Spotify 9.2.4 or on a device.
- **Spotium v4 identity is consistent.** The upcoming release is Spotium v4 (`4.0.0` planned).
  `3.6.2` is identified as the inherited PwEevee baseline and historical line, not the upcoming
  Spotium version.
- **Historical records are preserved.** PwEevee 3.6.2/3.6.1/3.6.0 entries remain historical and
  link to the preserved legacy changelog.
- **Planned, unreleased, preview and released changes are separated** by headings and opening
  statements; external technical reports are linked rather than copied in.

## Validator enforcement

`python3 scripts/validate-docs.py` now checks:

- presence of a clearly labelled Published preview section and a separate Unreleased section
  after it;
- a clearly labelled Planned section;
- all seven categories under Unreleased: Added, Changed, Fixed, Removed, Security, Known issues
  and Compatibility, each with content;
- the earlier preview section marked **not Spotium v4** and stating it has no downloadable assets;
- actual GitHub tag (`v3.6.2-dev.1-preview`), date (24 December 2026), zero-asset wording and
  predecessor PwEevee history;
- Spotium v4 target/preview wording, conditional dates and “targets, not guarantees”.

## Not changed

No release, tag, GitHub release metadata, version constant, feed or IPA was created or changed by
the changelog work. Historical PwEevee changelog remains byte-identical under
`docs/detailed/historical-development-reports/legacy-pweevee-changelog.md`.
