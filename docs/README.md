# Spotium documentation

Spotium is a glass-inspired redesign and feature toolkit for Spotify on iPhone. This
documentation starts with what an ordinary visitor needs. Engineering material lives under
[`docs/detailed/`](detailed/README.md).

> **Project status:** Spotium v4 is the upcoming release. No Spotium v4 prerelease is published
> yet (target 24 December 2026 if repository, build and release checks are ready; dates are
> targets, not guarantees). The existing GitHub release `v3.6.2-dev.1-preview` is an earlier test
> preview, **not Spotium v4**, with no IPA asset. No stable release or published Spotium v4
> IPA exists; local dev.3 artifacts exist only on the maintainer's machine and are not published
> or verified on a device. The predecessor PwEevee repository keeps historical releases and IPA/.deb
> assets, which are not Spotium v4. When published, a Spotium v4 development preview is a public
> alpha release: you can use it daily, but it may be unstable and bugs and incomplete features
> are expected; users should report any issues they encounter through GitHub Issues (structured
> bug-report forms) or email.
> A stable release is a more mature release for general use: it has completed stability,
> compatibility and release verification, has fewer known issues than development previews, and
> shows no internal development build numbers. See [release notes](release-notes.md) and the
> [repository README](../README.md).

## Getting started

- [Getting started](getting-started.md) — what Spotium is, what you can do today, requirements,
  finding Mod Settings, and the honest installation/build situation.
- [Feature overview](features/README.md) — every major area with a plain status label.

## Features

- [Features index](features/README.md) — **Verified in Spotify**, **Experimental**, **In development**
  and **Not currently available** explained; no feature is Verified in Spotify yet.
- [Lyrics](features/lyrics.md) — sources, timing, translation, pronunciation, lock screen and
  offline lyrics.
- [Audio effects](features/audio-effects.md) — EQ, bass, compander, reverb, convolver, presets,
  AutoEq and per-song memory.

The complete 85-ID audit is preserved in the
[feature matrix](detailed/verification/feature-matrix.md).

## Guides

- [Guides index](guides/README.md) — how to find and use the settings pages.
- [Settings reference](guides/settings-reference.md) — user-facing Mod Settings pages, preference
  keys and apply behaviour.
- [Player looks](guides/player-looks.md) — Native vs Redesigned, iOS requirements and what each
  look changes.
- [Pixie Download Manager](guides/pixie-download-manager.md) — downloads, offline backup, offline
  lyrics, storage and limitations.

## Troubleshooting

- [Troubleshooting](troubleshooting.md) — build and installation blockers, compatibility issues,
  feature gaps and how to report a problem.

## FAQ

- [Frequently asked questions](faq.md) — releases, IPAs, Premium, privacy, support and the
  relationship to Spotify, Chroma and PwEevee.

## Compatibility

- [Compatibility and requirements](compatibility.md) — supported Spotify versions, iOS
  requirements and build prerequisites.

## Release notes

- [Release notes](release-notes.md) — upcoming Spotium v4 targets, earlier 3.6.2-line test
  preview (not Spotium v4), unreleased work, stable-release status and links to the full changelog.

## For contributors and maintainers

- [Contributing guide](../CONTRIBUTING.md) — workflow, coding rules, tests and pull-request
  requirements. No AI-agent documentation is needed to contribute.
- [Developer setup](detailed/development/setup.md), [building](detailed/development/building.md),
  [adding a feature](detailed/development/adding-a-feature.md) and
  [testing](detailed/development/testing.md).
- [Detailed documentation index](detailed/README.md) — architecture, Spotify compatibility,
  verification, licensing/provenance, historical reports and research evidence.
- [Planned repository transition](detailed/development/repository-transition.md) — future PwEevee
  rename to Spotium, `main`/`testing` branch mapping, history-preservation rules and migration
  checklist. Planned only; not executed.
- [Changelog](../CHANGELOG.md), [security policy](../SECURITY.md),
  [licensing notice](../NOTICE.md) and [commercial-use terms](../COMMERCIAL-USE.md).
- Technical validation records and phase reports remain under `outputs/` and are indexed from the
  [detailed documentation](detailed/README.md) and the [historical reports](detailed/historical-development-reports/README.md); they are not required reading to use or contribute to Spotium.
