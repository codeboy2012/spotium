# Spotium documentation index

Start here. This index links the maintained documentation set. Research reports, audit records and
test results live under `outputs/` and `docs/research/`; historical Phase 5–7 reports are preserved
and linked rather than copied.

## Project overview

- [README](../README.md) — overview, status, features, screenshots status, build/testing summary,
  third-party acknowledgments and links.
- [NOTICE.md](../NOTICE.md) — licensing notice: PwEevee authorized-successor declaration,
  additional-permission scope, code categories and open provenance questions.
- [CONTRIBUTING](../CONTRIBUTING.md) — workflow, coding conventions, tests and pull request rules.
- [SECURITY](../SECURITY.md) — vulnerability reporting and security boundaries.
- [CODE_OF_CONDUCT](../CODE_OF_CONDUCT.md) — Contributor Covenant 2.1 (adapted summary).
- [CHANGELOG](../CHANGELOG.md) — verified release history plus the unreleased v4 worktree note.
- [AGENTS](../AGENTS.md) — project instructions and hard rules.
- [docs/tweaks.md](tweaks.md) — original developer guide to layout, layers, settings and features
  (kept, updated for current paths and namespaces).

## Architecture

- [Overview](architecture/overview.md) — layers, module map, data flow and source-of-truth rules.
- [Initialization](architecture/initialization.md) — load order, constructors, look gates and
  startup registration.
- [Hooking and runtime resolution](architecture/hooking-and-runtime-resolution.md) — Logos hooks,
  runtime class/symbol lookup, import-slot rebinding and fail-soft behavior.
- [Settings and preferences](architecture/settings-and-preferences.md) — `NSUserDefaults` keys,
  resets, flag overrides, apply timing and stored files.
- [Player and playback](architecture/player-and-playback.md) — player state, controls, speed/pitch,
  gestures, haptics, sleep timer and live activity.
- [Audio effects](architecture/audio-effects.md) — DSP engine, hooks, effect list, presets, AutoEq
  and per-output routing.
- [Lyrics](architecture/lyrics.md) — lyrics sources, timing, translations, lock screen, meanings
  and offline lyrics.
- [Pixie](architecture/pixie.md) — required Pixie 1.5 lifecycle, build integration, host bridges
  and limitations.
- [Networking](architecture/networking.md) — ad/upsell network hooks, telemetry blocking, Pixie
  rewrites, lyrics/update/AutoEq requests and Web Player.
- [Spotify compatibility](architecture/spotify-compatibility.md) — 9.2.4 target, 9.1.90/9.2.8
  handling, static vs runtime evidence.
- [Packaging and installation](architecture/packaging-and-installation.md) — pipeline stages,
  extensions, icons, plist overrides, signing/install and blockers.

## Development

- [Setup](development/setup.md) — host tools, Theos, Xcode SDK, Rust, signing prerequisites.
- [Building](development/building.md) — tweak-only build, pipeline flags, why IPA builds are
  blocked, environment variables and outputs.
- [Testing](development/testing.md) — harness catalogue, exact commands, pre-existing failures,
  device testing status.
- [Debugging](development/debugging.md) — device logs, view trees, FLEX, crash triage and common
  errors.
- [Adding a feature](development/adding-a-feature.md) — layer selection, keys, hooks, settings rows,
  tests and docs.
- [Repository structure](development/repository-structure.md) — directories, generated vs
  source-controlled files, vendored code and reference artifacts.
- [Release process](development/release-process.md) — intended gated process; currently not
  authorized or ready.

## User documentation

- [Getting started](user/getting-started.md) — what to expect, requirements, installing a build
  when available, first launch.
- [Settings reference](user/settings-reference.md) — Mod Settings pages, keys and apply behavior.
- [Player looks](user/player-looks.md) — Native vs Redesigned, iOS requirements and differences.
- [Audio effects](user/audio-effects.md) — effects, presets, headphones, AutoEq and per-output
  presets.
- [Lyrics](user/lyrics.md) — sources, display options, translations, lock screen and offline
  lyrics.
- [Pixie Download Manager](user/pixie-download-manager.md) — downloads, export, Offline Backup,
  offline lyrics, settings and limitations.
- [Known issues](user/known-issues.md) — blockers, unimplemented features and unverified work.

## Research, compatibility and verification

- [Feature matrix](research/feature-matrix.md) — generated 85-ID Chroma disposition with purpose,
  source paths, evidence, tests, device status, Phase 8 comparison class, screenshot/video evidence,
  priority and remaining work.
- [Chroma parity](research/chroma-parity.md) — honest parity summary and origin routes; links the
  Phase 5–7 reports.
- [Spotify 9.2.4 compatibility](research/spotify-9.2.4-compatibility.md) — build/profile, host
  classes/selectors, runtime-resolved symbols and static-vs-runtime claims.
- [Vitrine integration](research/vitrine-integration.md) — ported modules, held modules,
  attribution and GPL-3.0 status.
- [Third-party components](research/third-party-components.md) — inventory, licences and
  attribution map.
- [Verification status](research/verification-status.md) — what was tested where and what is still
  unverified.
- [Phase 8 repository audit](../outputs/phase8-repository-audit.md) and
  [Phase 8 completion report](../outputs/phase8-completion-report.md) — Phase 8's full audit,
  findings, fixes and results.
- Phase 9: [completion report](../outputs/phase9-completion-report.md),
  [test results](../outputs/phase9-test-results.md),
  [build pipeline audit](../outputs/phase9-build-pipeline-audit.md) and
  [runtime readiness](../outputs/phase9-runtime-readiness.md).
- Phase 10: [completion report](../outputs/phase10-completion-report.md),
  [test results](../outputs/phase10-test-results.md),
  [pipeline verification](../outputs/phase10-pipeline-verification.md) and
  [runtime readiness](../outputs/phase10-runtime-readiness.md).
- Phase 10 tooling: `scripts/verify-ipa.py` (unified post-build IPA verifier),
  `scripts/verify-preflight.py` (pre-build architecture/SDK/dependency/Pixie checks) and
  `harness/phase10/test.sh` (verifier and compatibility suite).
- Phase 11: [completion report](../outputs/phase11-completion-report.md) — root GPL-3.0 license
  alignment, clean 9.2.4 foundation blocker reproduction, five verifier failure dispositions and
  the 9.2.4 App Groups rule fix. Tooling: `harness/phase11/test.sh` (license consistency,
  authorized-successor scope and 9.2.4 verifier regression tests).
- Phase 12: [completion report](../outputs/phase12-completion-report.md) — source/artifact
  inventory, Chroma-to-Spotium architecture comparison, 32/77 Chroma 1.2 source coverage (Phase 19), retained
  v4 gate, opt-in `scripts/verify-source-foundation.py` readiness contract, verifier hardening and
  reproducible Phase 12 fixtures. Tooling: `harness/phase12/test.sh` (12 host/static fixture tests).
- [Phase 8 progress log](research/phase8-progress-log.md) — work log for this phase.
- Phase 8 Chroma evidence: [unified evidence index](../outputs/chroma-evidence-index.md),
  [visual comparison](../outputs/phase8-chroma-visual-comparison.md),
  [functional comparison](../outputs/phase8-chroma-functional-comparison.md),
  [screenshot inventory](../outputs/chroma-screenshot-inventory.csv),
  [video inventory](../outputs/chroma-video-inventory.csv),
  [contact sheets](../outputs/chroma-contact-sheets/), [video frames](../outputs/chroma-video-frames/) and
  [Phase 8 disposition](../outputs/phase8-chroma-disposition.json).
- Phase 19: [GitHub repository report](../outputs/phase19-github-repository-report.md),
  [implementation report](../outputs/phase19-implementation-report.md),
  [roadmap inventory](../outputs/phase19-roadmap-inventory.md),
  [IPA build report](../outputs/phase19-ipa-build-report.md) and
  [independent audit](../outputs/phase19-independent-audit.md).
- Phase 20: [implementation report](../outputs/phase20-implementation-report.md),
  [feature status](../outputs/phase20-feature-status.json),
  [test results](../outputs/phase20-test-results.md),
  [update channel validation](../outputs/phase20-update-channel-validation.md),
  [roadmap priorities](../outputs/phase20-roadmap-priorities.md),
  [runtime readiness](../outputs/phase20-runtime-readiness.md),
  [build and IPA report](../outputs/phase20-build-and-ipa-report.md),
  [remaining blockers](../outputs/phase20-remaining-blockers.md) and
  [independent audit](../outputs/phase20-independent-audit.md).
- [Test results](../outputs/test-results.md) — all recorded test passes/failures and exact commands.
- [Implementation record](../SPOTIUM-IMPLEMENTATION-RECORD.md) — long-form historical record.
- Detailed Phase 5–7 records: [Phase 5 completion](../outputs/phase5-completion-report.md),
  [Phase 6 completion](../outputs/phase6-completion-report.md),
  [Phase 7 completion](../outputs/phase7-completion-report.md),
  [Phase 7 unified matrix](../outputs/phase7-unified-feature-matrix.md),
  [Chroma 1.2.0 vs 1.3.0 analysis](research/chroma/chroma-1.2.0-vs-1.3.0-origin-analysis.md).
- Pixie research: [integration architecture](research/pixie/pixie-integration-architecture.md),
  [integration review](research/pixie/pixie-integration-review.md),
  [compatibility matrix](research/pixie/spotify-compatibility-matrix.md),
  [9.2.4 device checklist](research/pixie/spotify-924-device-validation.md),
  [implementation and provenance](research/pixie/pixie-implementation-and-provenance.md).
- Vitrine research: [porting status](research/vitrine/vitrine-porting-status.md),
  [source audit](research/vitrine/vitrine-source-audit.md).
- Chroma ODS: [screenshot index](../outputs/chroma-screenshot-index.md),
  [intake status](../outputs/chroma-ods-intake-status.md),
  [intake workflow](research/chroma/chroma-ods-intake-workflow.md), and the Phase 8
  [evidence library](../outputs/chroma-evidence-index.md) (307 screenshots, 31 official clips, 13
  stills; originals read-only in `~/Desktop/Chroma ODS`).
- Licensing: [licensing notice](../NOTICE.md), [commercial-use status](../COMMERCIAL-USE.md),
  [licensing review](../outputs/licensing-redistribution-review.md) (with Phase 11 addenda, §8
  authorized-successor review and §9 Phase 12 provenance findings),
  [licensing decision](../outputs/phase6-licensing-decision.md) (historical Phase 6 record),
  [Phase 11 completion report](../outputs/phase11-completion-report.md),
  [Phase 12 completion report](../outputs/phase12-completion-report.md).

## Automation entry points

- `scripts/validate-docs.py` — documentation validator (this set, links, paths, commands, feature
  IDs, README sections, stale branding and verification claims).
- `scripts/generate-feature-matrix.py` — regenerates `docs/research/feature-matrix.md` from
  `outputs/phase8-chroma-disposition.json` (authoritative; it keeps the Phase 7 statuses unchanged
  and adds Phase 8 evidence, comparison and priority data; falls back to
  `outputs/phase7-chroma-disposition.json` if absent and checks the statuses match); use `--check` in CI.
- `scripts/branding-audit.py` — workspace legacy-branding audit with self-test.
- `scripts/check-layers.sh` — layer import guard (also run by `tweak/Makefile`).
- `scripts/pipeline.sh` — full IPA pipeline (currently blocked by the foundation gate).
- `scripts/check-publishable.sh` — pre-publish guard used by `scripts/pipeline.sh`: the input IPA
  must be unchanged and the staged output IPA non-empty before publish.
- `scripts/verify-foundation.py`, `scripts/verify-pixie.py`, `scripts/pixie-report.py` — pipeline
  gates and verification.
- `scripts/verify-source-foundation.py` — opt-in Phase 12 readiness contract for a future
  source-maintained foundation (not wired into `scripts/pipeline.sh`; real repo exits 3 BLOCKED).
- `harness/phase12/test.sh` — Phase 12 fixture tests for the source contract, verifier hardening and
  retained v4 gate.
- `scripts/chroma-ods-intake.py` — read-only Chroma ODS screenshot intake (Phase 7 tool; self-test).
- `scripts/chroma-evidence-intake.py` — Phase 8 evidence intake: IDs, hashes, metadata, contact
  sheets, video strips, CSVs and the unified JSON/Markdown index (`--self-test` supported; reads the
  archive read-only).
- `scripts/chroma-video-frames.swift` — read-only AVFoundation frame extractor: sequential decode,
  adaptive sampling around state changes, per-clip retries, `manifest.json` v2.
- `scripts/validate-chroma-evidence.py` — re-hashes the archive and validates the index, mappings,
  evidence classes, video dimensions/frame files, the Phase 8 disposition against the index and
  the Phase 8 evidence citations.
- `scripts/phase8-chroma-reports.py` — regenerates the visual and functional comparison reports
  from the Phase 8 disposition and frame manifest.
- `harness/phase8/test.sh` — docs validation, matrix freshness, branding audit, Python compile,
  intake self-test, evidence validation, Listening stats host tests (including edge-case and
  preference-migration runs), static Phase 8 source checks and clean-9.2.4 reference checks.
- `harness/phase9/test.sh` — pipeline syntax, Python compile, foundation and regression checks,
  morph/player/update harness builds, audio-effects host/simulator/page builds, host-architecture
  DSP engine run on a generated WAV and lyrics argument guards.
- `harness/pixie/test-build.sh` — optional temporary `/tmp` Pixie 1.5 engine build and
  `verify-pixie.py` run on a copy of the 9.2.4 test IPA (deletes the copy; not a canonical build).
