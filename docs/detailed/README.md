# Detailed documentation

This section preserves the full engineering knowledge and evidence behind Spotium. The short
human documentation lives at [docs/README.md](../README.md); the public homepage is
[README.md](../../README.md).

## Architecture

How the tweak is layered and how each subsystem works. Read the relevant page before changing a
sensitive subsystem.

- [Overview](architecture/overview.md) — layers, module map, data flow and source-of-truth rules.
- [Initialization](architecture/initialization.md) — load order, constructors, look gates and startup registration.
- [Hooking and runtime resolution](architecture/hooking-and-runtime-resolution.md) — Logos hooks, runtime lookup, import-slot rebinding and fail-soft behaviour.
- [Settings and preferences](architecture/settings-and-preferences.md) — `NSUserDefaults` keys, resets, flag overrides, apply timing and stored files.
- [Player and playback](architecture/player-and-playback.md) — player state, controls, speed/pitch, gestures, haptics, sleep timer and Live Activity.
- [Audio effects](architecture/audio-effects.md) — DSP engine, hooks, effect list, presets, AutoEq and per-output routing.
- [Lyrics](architecture/lyrics.md) — sources, timing, translations, lock screen, meanings and offline lyrics.
- [Pixie](architecture/pixie.md) — required Pixie 1.5 lifecycle, build integration, host bridges and limitations.
- [Networking](architecture/networking.md) — ad/upsell filtering, telemetry blocking, Pixie rewrites, lyric/update/AutoEq requests and Web Player.
- [Spotify compatibility](architecture/spotify-compatibility.md) — 9.2.4 target, 9.1.90/9.2.8 handling, static vs runtime evidence.
- [Packaging and installation](architecture/packaging-and-installation.md) — pipeline stages, extensions, icons, plist overrides, signing/install and blockers.

## Development

- [Setup](development/setup.md), [building](development/building.md), [testing](development/testing.md),
  [debugging](development/debugging.md), [adding a feature](development/adding-a-feature.md),
  [repository structure](development/repository-structure.md),
  [release process](development/release-process.md),
  [versioning and release identity](development/versioning.md) (upcoming Spotium v4, planned tag
  scheme, metadata audit and migration work) and the
  [planned repository transition](development/repository-transition.md) (PwEevee → Spotium rename,
  `main`/`testing` branch mapping and history-preservation checklist; planned only).
- [Working on the mod](../../agents/references/tweaks.md) — the original developer guide to layout, layers,
  settings, features, make targets and conventions (kept and updated for the current paths).

Agent-oriented instructions and task procedures live under [`agents/`](../../agents/README.md);
contributors do not need them.

## Spotify compatibility

- [Spotify 9.2.4 compatibility](spotify-compatibility/spotify-9.2.4-compatibility.md) — build/profile, host classes/selectors, runtime-resolved symbols and static-vs-runtime claims.
- [Spotify compatibility matrix](spotify-compatibility/spotify-compatibility-matrix.md) — Pixie/engine profiles and version handling.
- [Pixie 9.2.4 device validation checklist](spotify-compatibility/spotify-924-device-validation.md) — unexecuted device checks.

## Verification

- [Verification status](verification/verification-status.md) — what was tested where and what remains unverified.
- [Feature matrix](verification/feature-matrix.md) — generated 85-ID Chroma disposition with source paths, evidence, tests, compatibility and remaining work.
- [Phase 8 progress log](verification/phase8-progress-log.md) — evidence-intake progress record.

## Licensing and provenance

- [Third-party components](licensing-and-provenance/third-party-components.md) — inventory, licences and attribution map.
- [Vitrine integration](licensing-and-provenance/vitrine-integration.md) — ported modules, held modules and GPL-3.0 status.
- [Pixie implementation and provenance](licensing-and-provenance/pixie-implementation-and-provenance.md).
- [IPA and artifact inventory](licensing-and-provenance/ipa-and-artifact-inventory.md).

Root legal documents stay accessible at [NOTICE.md](../../NOTICE.md),
[COMMERCIAL-USE.md](../../COMMERCIAL-USE.md), [CLA.md](../../CLA.md) and
[LICENSE](../../LICENSE).

## Historical development reports

- [Historical development reports index](historical-development-reports/README.md) — the
  preserved Chroma Plus feature audit, locked-feature import plan, Spotium implementation record
  and full PwEevee changelog.

## Research and evidence

- [Chroma parity](research-and-evidence/chroma-parity.md) — honest parity summary and origin routes.
- [Chroma research](research-and-evidence/chroma/) — origin analysis, IPA forensics, UI evidence
  analysis, ODS intake workflow and changelog snapshot.
- [Pixie research](research-and-evidence/pixie/) — integration architecture and review.
- [Vitrine research](research-and-evidence/vitrine/) — porting status and source audit.
- [Phase 5–7 progress logs](research-and-evidence/phase5-progress-log.md).
- [Legacy media](research-and-evidence/legacy-media/README.md) — earlier unverified artwork and
  Chroma-related captures, preserved as historical evidence and not used as public Spotium proof.
- Phase reports, audits, test results and machine-readable data remain under
  [`outputs/`](../../outputs/).
