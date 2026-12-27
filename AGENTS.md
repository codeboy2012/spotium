# AGENTS.md — Spotium agent index

This file is the short entry point for AI coding agents. Humans should start at
[README.md](README.md), [CONTRIBUTING.md](CONTRIBUTING.md) and [docs/README.md](docs/README.md).
Agent instructions and workflows live under [`agents/`](agents/README.md); they are not product
documentation and must not be added to the public README.

## Start here

1. Read [agents/instructions.md](agents/instructions.md) — non-negotiable rules.
2. Read [agents/references/tweaks.md](agents/references/tweaks.md) — repository map, layers,
   build commands, settings keys and tracing.
3. Classify your task in [agents/README.md](agents/README.md) and read the relevant workflow and
   sensitive-subsystem references **before editing**.

## Non-negotiables

- Preserve Git history. Never reset, clean, rebase, squash, discard or rewrite history. The only
  authorized push remote is `spotium` (`https://github.com/codeboy2012/spotium.git`); never push
  to `pweevee` or `upstream`. Commit/push only when the user asks.
- Do not weaken the 77-requirement foundation gate, fail-closed IPA verification, the Spotify
  9.2.4-only policy, preview/production update isolation, or licensing/provenance requirements.
- Never publish IPAs, `.deb` packages, stable releases, secrets, signing credentials, raw Chroma
  evidence, unauthorized source/assets, private logs or local machine information.
- Never fabricate verification. Host tests, static checks, simulator harnesses and compiled
  binaries do not prove Spotify runtime or physical-device behaviour. No feature is
  `implemented_verified` without recorded device evidence.
- Use **Spotium v4** (metadata `4.0.0` since Build 158) for the upcoming release, not PwEevee
  `3.6.2`; preserve historical 3.6.2 records. Keep legacy persisted identifiers and production
  update feed URLs as compatibility safeguards. Follow the versioning page for any metadata
  change. Never create a release or upload an IPA without explicit authorization and passing
  checks.
- Do not change working application behaviour for documentation or presentation work. Do not
  delete existing functionality or evidence.

## Where to look

| Task | Read first |
|---|---|
| Any code change | [agents/instructions.md](agents/instructions.md), [tweaks](agents/references/tweaks.md), [sensitive subsystems](agents/references/sensitive-subsystems.md) |
| Build or test | [build-and-test workflow](agents/workflows/build-and-test.md), [testing](docs/detailed/development/testing.md) |
| Spotify hooks, flags, lyrics, playback, Pixie, packaging, networking, licensing | [sensitive subsystems](agents/references/sensitive-subsystems.md) and the linked detailed docs |
| Releases, update checks, IPA pipeline | [release workflow](agents/workflows/releases.md), [release process](docs/detailed/development/release-process.md), [versioning](docs/detailed/development/versioning.md), [packaging](docs/detailed/architecture/packaging-and-installation.md) |
| Documentation, README, media | [documentation-and-media workflow](agents/workflows/documentation-and-media.md), [simulator media procedure](agents/procedures/simulator-media.md), [media provenance](assets/README.md), [planned repository transition](docs/detailed/development/repository-transition.md), [Build 158 cleanup record](outputs/build158-repository-cleanup.md), [Phase 23 report](outputs/phase23-readme-excellence.md), [Phase 22 reports](outputs/phase22-repository-transformation/FINAL-REVIEW.md) |

## Validation before handoff

Run the focused checks that cover your change, plus `python3 scripts/validate-docs.py` and
`python3 scripts/branding-audit.py --quiet` for documentation changes. Report exactly what ran,
what passed, and what remains unverified.
