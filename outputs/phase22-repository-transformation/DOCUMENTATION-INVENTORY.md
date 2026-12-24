# Documentation inventory — Phase 22 repository transformation

Date: 24 December 2026

This inventory records every Markdown file considered during the final Phase 22 transformation. It complements the machine-readable checks in `scripts/validate-docs.py` and the migration record in [DOCUMENTATION-MIGRATION.md](DOCUMENTATION-MIGRATION.md).

## Scope and counts

| Group | Markdown files | Treatment |
|---|---:|---|
| .github templates | 1 | PR template; CLA link made absolute. |
| .skills (agent skills) | 136 | Third-party/tool skill reference pack, preserved unchanged; not product documentation. |
| agents (AI-only) | 11 | AI-agent instructions, workflows, procedures and references; kept under agents/ plus root AGENTS.md. |
| assets media provenance | 1 | Public media provenance; retained. |
| docs human guides/pages | 13 | Current ordinary-user documentation; reviewed and aligned with Spotium v4 identity. |
| docs/detailed (engineering reference) | 49 | Current engineering reference; retained in docs/detailed/ and link/claim-checked. |
| harness READMEs | 19 | Test/simulator harness documentation; preserved and link-checked where applicable. |
| outputs/phase22-repository-transformation (new final reports) | 10 | New final Phase 22 reports created in this pass (this file plus nine siblings). |
| outputs (existing technical records) | 116 | Existing phase/test/audit records; preserved, three stale relative links fixed, links validated. |
| root files | 8 | README, AGENTS, changelog, contribution/legal/community files; reviewed and preserved or rewritten as noted. |
| workshop documentation | 22 | Workshop formats, contracts and research notes; preserved and link-checked where applicable. |

**Total Markdown files inventoried (excluding `.git`, vendored dependencies and local signing/build folders): 386.** The documentation validator checks fences and relative links in the root, `docs/`, `agents/`, `assets/`, `.github/` and tracked `outputs/` Markdown (116 root technical records plus the 10 reports in `outputs/phase22-repository-transformation/`; ignored local `outputs/*/` folders are excluded).

## Active documentation (root, human docs, detailed docs, agents, assets, GitHub)

| Path | Title / purpose | Audience | Review result and destination |
|---|---|---|---|
| `.github/pull_request_template.md` | (no H1) | Contributors | CLA link changed to an absolute repository URL so the template is not a broken local relative link. |
| `AGENTS.md` | AGENTS.md — Spotium agent index | AI coding agents | Concise root index; read order, non-negotiables and links (including final reports); validated by docs validator. |
| `CHANGELOG.md` | Changelog | Visitors, developers | Rewritten: Spotium v4 identity, separate planned/preview/unreleased/historical sections, Added/Changed/Fixed/Removed/Security/Known issues/Compatibility categories. |
| `CLA.md` | Contributor License Agreement | Users, distributors, contributors | Legal record; preserved byte-for-byte; exact GPL-3.0 and authorized-successor wording validated. |
| `CODE_OF_CONDUCT.md` | Code of Conduct | Contributors, reporters | Reviewed as current; no conflicting release or compatibility claims; preserved (security/conduct/contributing rules unchanged). |
| `COMMERCIAL-USE.md` | Licensing, authorized successor status and commercial use | Users, distributors, contributors | Legal record; preserved byte-for-byte; exact GPL-3.0 and authorized-successor wording validated. |
| `CONTRIBUTING.md` | Contributing to Spotium | Contributors, reporters | Reviewed as current; no conflicting release or compatibility claims; preserved (security/conduct/contributing rules unchanged). |
| `NOTICE.md` | Spotium licensing notice | Users, distributors, contributors | Legal record; preserved byte-for-byte; exact GPL-3.0 and authorized-successor wording validated. |
| `README.md` | (no H1) | Visitors, users, contributors | Rewritten: 16-section order, 16 ShieldCN picture badges, grouped simulator gallery, expanded feature overview and Documentation section; validator-enforced. |
| `SECURITY.md` | Security policy | Contributors, reporters | Reviewed as current; no conflicting release or compatibility claims; preserved (security/conduct/contributing rules unchanged). |
| `agents/README.md` | Agent documentation | AI coding agents | Agent-only instruction/workflow/reference; retained under agents/ and kept out of public user docs. |
| `agents/deepseek.md` | DeepSeek agent pointer | AI coding agents | Agent-only instruction/workflow/reference; retained under agents/ and kept out of public user docs. |
| `agents/instructions.md` | Agent instructions | AI coding agents | Agent-only instruction/workflow/reference; retained under agents/ and kept out of public user docs. |
| `agents/procedures/simulator-media.md` | Procedure: simulator screenshots and recordings | AI coding agents | Agent-only instruction/workflow/reference; retained under agents/ and kept out of public user docs. |
| `agents/references/sensitive-subsystems.md` | Sensitive subsystems — read before editing | AI coding agents | Agent-only instruction/workflow/reference; retained under agents/ and kept out of public user docs. |
| `agents/references/tweaks.md` | Working on the mod | AI coding agents | Agent-only instruction/workflow/reference; retained under agents/ and kept out of public user docs. |
| `agents/workflows/build-and-test.md` | Workflow: build and test | AI coding agents | Agent-only instruction/workflow/reference; retained under agents/ and kept out of public user docs. |
| `agents/workflows/changes.md` | Workflow: code, test and configuration changes | AI coding agents | Agent-only instruction/workflow/reference; retained under agents/ and kept out of public user docs. |
| `agents/workflows/documentation-and-media.md` | Workflow: documentation, README and media | AI coding agents | Updated: full 16-section README contract, 15+1 ShieldCN badge rules, seven changelog categories, gallery categories and report deliverables. |
| `agents/workflows/releases.md` | Workflow: releases, IPA pipeline and update checks | AI coding agents | Agent-only instruction/workflow/reference; retained under agents/ and kept out of public user docs. |
| `assets/README.md` | Public media and provenance | Visitors, maintainers | Public media provenance; matches all four gallery categories and excludes Chroma/legacy proof; retained. |
| `docs/README.md` | Spotium documentation | Visitors, users | Current human documentation; Spotium v4 identity, conditional targets and honest preview/installation status verified; retained. |
| `docs/compatibility.md` | Compatibility and requirements | Visitors, users | Current human documentation; Spotium v4 identity, conditional targets and honest preview/installation status verified; retained. |
| `docs/detailed/README.md` | Detailed documentation | Developers, engineers | Detailed documentation index; links versioning and all engineering sections. |
| `docs/detailed/architecture/audio-effects.md` | Audio effects | Developers, maintainers | Current engineering reference; retained in docs/detailed/; links and claims checked. |
| `docs/detailed/architecture/hooking-and-runtime-resolution.md` | Hooking and runtime resolution | Developers, maintainers | Current engineering reference; retained in docs/detailed/; links and claims checked. |
| `docs/detailed/architecture/initialization.md` | Initialization and startup | Developers, maintainers | Current engineering reference; retained in docs/detailed/; links and claims checked. |
| `docs/detailed/architecture/lyrics.md` | Lyrics | Developers, maintainers | Current engineering reference; retained in docs/detailed/; links and claims checked. |
| `docs/detailed/architecture/networking.md` | Networking | Developers, maintainers | Current engineering reference; retained in docs/detailed/; links and claims checked. |
| `docs/detailed/architecture/overview.md` | Architecture overview | Developers, maintainers | Current engineering reference; retained in docs/detailed/; links and claims checked. |
| `docs/detailed/architecture/packaging-and-installation.md` | Packaging and installation | Developers, maintainers | Current engineering reference; retained in docs/detailed/; links and claims checked. |
| `docs/detailed/architecture/pixie.md` | Pixie Download Manager 1.5 | Developers, maintainers | Current engineering reference; retained in docs/detailed/; links and claims checked. |
| `docs/detailed/architecture/player-and-playback.md` | Player and playback | Developers, maintainers | Current engineering reference; retained in docs/detailed/; links and claims checked. |
| `docs/detailed/architecture/settings-and-preferences.md` | Settings and preferences | Developers, maintainers | Current engineering reference; retained in docs/detailed/; links and claims checked. |
| `docs/detailed/architecture/spotify-compatibility.md` | Spotify compatibility | Developers, maintainers | Current engineering reference; retained in docs/detailed/; links and claims checked. |
| `docs/detailed/development/adding-a-feature.md` | Adding a feature | Developers, maintainers | Current engineering/development reference; release process and versioning updated for Spotium v4. |
| `docs/detailed/development/building.md` | Building | Developers, maintainers | Current engineering/development reference; release process and versioning updated for Spotium v4. |
| `docs/detailed/development/debugging.md` | Debugging | Developers, maintainers | Current engineering/development reference; release process and versioning updated for Spotium v4. |
| `docs/detailed/development/release-process.md` | Release process | Developers, maintainers | Current engineering/development reference; release process and versioning updated for Spotium v4. |
| `docs/detailed/development/repository-structure.md` | Repository structure | Developers, maintainers | Current engineering/development reference; release process and versioning updated for Spotium v4. |
| `docs/detailed/development/setup.md` | Development environment setup | Developers, maintainers | Current engineering/development reference; release process and versioning updated for Spotium v4. |
| `docs/detailed/development/testing.md` | Testing | Developers, maintainers | Current engineering/development reference; release process and versioning updated for Spotium v4. |
| `docs/detailed/development/versioning.md` | Spotium v4 versioning and release identity | Developers, maintainers | Current engineering/development reference; release process and versioning updated for Spotium v4. |
| `docs/detailed/historical-development-reports/CHROMA-PLUS-FEATURE-AUDIT.md` | Chroma Plus and Restricted Feature Audit | Auditors, maintainers | Preserved historical record; clearly labelled not current guidance; links checked. |
| `docs/detailed/historical-development-reports/LOCKED-FEATURE-IMPORT-PLAN.md` | Locked Feature Backend Recovery and Import Plan | Auditors, maintainers | Preserved historical record; clearly labelled not current guidance; links checked. |
| `docs/detailed/historical-development-reports/README.md` | Historical development reports | Auditors, maintainers | Preserved historical record; clearly labelled not current guidance; links checked. |
| `docs/detailed/historical-development-reports/SPOTIUM-IMPLEMENTATION-RECORD.md` | Spotium — PwEevee backend recovery and Chroma feature replacement record | Auditors, maintainers | Preserved historical record; clearly labelled not current guidance; links checked. |
| `docs/detailed/historical-development-reports/legacy-pweevee-changelog.md` | Changelog | Auditors, maintainers | Preserved historical record; clearly labelled not current guidance; links checked. |
| `docs/detailed/licensing-and-provenance/ipa-and-artifact-inventory.md` | Spotium v4 Phase 5 — IPA and Pixie artifact inventory | Developers, auditors | Current licensing/provenance evidence; retained and link-checked; historical pages contextualised. |
| `docs/detailed/licensing-and-provenance/pixie-implementation-and-provenance.md` | Pixie Download Manager — implementation and provenance audit | Developers, auditors | Current licensing/provenance evidence; retained and link-checked; historical pages contextualised. |
| `docs/detailed/licensing-and-provenance/third-party-components.md` | Third-party components, provenance and attribution map | Developers, auditors | Current licensing/provenance evidence; retained and link-checked; historical pages contextualised. |
| `docs/detailed/licensing-and-provenance/vitrine-integration.md` | Vitrine integration | Developers, auditors | Current licensing/provenance evidence; retained and link-checked; historical pages contextualised. |
| `docs/detailed/research-and-evidence/chroma/chroma-1.2.0-vs-1.3.0-origin-analysis.md` | Chroma 1.2.0 vs 1.3.0 — Feature Origin Analysis for the Spotify 9.2.4 Target | Engineers, auditors | Preserved research evidence and progress logs; legacy media marked historical and excluded from public gallery. |
| `docs/detailed/research-and-evidence/chroma/chroma-ipa-forensics.md` | Chroma 1.3.0 — Desktop IPA Tweak Extraction and Component Forensics | Engineers, auditors | Preserved research evidence and progress logs; legacy media marked historical and excluded from public gallery. |
| `docs/detailed/research-and-evidence/chroma/chroma-ods-intake-workflow.md` | Chroma ODS Screenshot Intake — Workflow (Phase 7 plan; Phase 8 status in §6) | Engineers, auditors | Preserved research evidence and progress logs; legacy media marked historical and excluded from public gallery. |
| `docs/detailed/research-and-evidence/chroma/chroma-ui-evidence-analysis.md` | Chroma 1.3.0 — Desktop UI Visual Evidence Analysis and Reconciliation | Engineers, auditors | Preserved research evidence and progress logs; legacy media marked historical and excluded from public gallery. |
| `docs/detailed/research-and-evidence/chroma-parity.md` | Chroma parity status | Engineers, auditors | Preserved research evidence and progress logs; legacy media marked historical and excluded from public gallery. |
| `docs/detailed/research-and-evidence/legacy-media/README.md` | Legacy media (historical evidence) | Engineers, auditors | Preserved research evidence and progress logs; legacy media marked historical and excluded from public gallery. |
| `docs/detailed/research-and-evidence/phase5-progress-log.md` | Phase 5 progress log — Vitrine, Pixie and Chroma integration | Engineers, auditors | Preserved research evidence and progress logs; legacy media marked historical and excluded from public gallery. |
| `docs/detailed/research-and-evidence/phase6-progress-log.md` | Phase 6 progress log — Pixie review, licensing decision, Vitrine ports | Engineers, auditors | Preserved research evidence and progress logs; legacy media marked historical and excluded from public gallery. |
| `docs/detailed/research-and-evidence/phase7-progress-log.md` | Phase 7 Progress Log — 9.2.4 Reconstruction, ODS Preparation & Integration | Engineers, auditors | Preserved research evidence and progress logs; legacy media marked historical and excluded from public gallery. |
| `docs/detailed/research-and-evidence/pixie/pixie-integration-architecture.md` | Pixie Download Manager — Spotium v4 integration architecture | Engineers, auditors | Preserved research evidence and progress logs; legacy media marked historical and excluded from public gallery. |
| `docs/detailed/research-and-evidence/pixie/pixie-integration-review.md` | Pixie 1.5 integration review (Phase 6) | Engineers, auditors | Preserved research evidence and progress logs; legacy media marked historical and excluded from public gallery. |
| `docs/detailed/research-and-evidence/vitrine/vitrine-porting-status.md` | Vitrine source-porting status (Phase 6) | Engineers, auditors | Preserved research evidence and progress logs; legacy media marked historical and excluded from public gallery. |
| `docs/detailed/research-and-evidence/vitrine/vitrine-source-audit.md` | Vitrine — Source and Architecture Audit (Spotium v4, Phase 5) | Engineers, auditors | Preserved research evidence and progress logs; legacy media marked historical and excluded from public gallery. |
| `docs/detailed/spotify-compatibility/spotify-9.2.4-compatibility.md` | Spotify 9.2.4 compatibility record | Developers, testers | Current compatibility evidence under docs/detailed/spotify-compatibility/ (descriptive target folder adaptation); retained. |
| `docs/detailed/spotify-compatibility/spotify-924-device-validation.md` | Pixie 1.5 on Spotify 9.2.4 — Real-Device Validation Checklist | Developers, testers | Current compatibility evidence under docs/detailed/spotify-compatibility/ (descriptive target folder adaptation); retained. |
| `docs/detailed/spotify-compatibility/spotify-compatibility-matrix.md` | Spotify compatibility matrix — Spotium v4 / Pixie 1.5 / Vitrine Phase 5 | Developers, testers | Current compatibility evidence under docs/detailed/spotify-compatibility/ (descriptive target folder adaptation); retained. |
| `docs/detailed/verification/feature-matrix.md` | Spotium Chroma feature matrix (85 IDs) | Developers, auditors | Current verification record/status facts; updated with Spotium v4 identity, final reports and 32/77 gate state. |
| `docs/detailed/verification/known-issues-technical.md` | Known issues and limitations | Developers, auditors | Current verification record/status facts; updated with Spotium v4 identity, final reports and 32/77 gate state. |
| `docs/detailed/verification/phase8-progress-log.md` | Phase 8 progress log — audit, documentation, Chroma evidence and implementations | Developers, auditors | Current verification record/status facts; updated with Spotium v4 identity, final reports and 32/77 gate state. |
| `docs/detailed/verification/verification-status.md` | Verification status | Developers, auditors | Current verification record/status facts; updated with Spotium v4 identity, final reports and 32/77 gate state. |
| `docs/faq.md` | Frequently asked questions | Visitors, users | Current human documentation; Spotium v4 identity, conditional targets and honest preview/installation status verified; retained. |
| `docs/features/README.md` | Feature overview | Visitors, users | Current human feature overview/pages; plain status labels and no device-verification claims; retained. |
| `docs/features/audio-effects.md` | Audio effects | Visitors, users | Current human feature overview/pages; plain status labels and no device-verification claims; retained. |
| `docs/features/lyrics.md` | Lyrics | Visitors, users | Current human feature overview/pages; plain status labels and no device-verification claims; retained. |
| `docs/getting-started.md` | Getting started | Visitors, users | Current human documentation; Spotium v4 identity, conditional targets and honest preview/installation status verified; retained. |
| `docs/guides/README.md` | Guides | Visitors, users, contributors | Current practical guides; settings update-channel note corrected to identify the earlier 3.6.2-line preview as not Spotium v4; retained. |
| `docs/guides/pixie-download-manager.md` | Pixie Download Manager | Visitors, users, contributors | Current practical guides; settings update-channel note corrected to identify the earlier 3.6.2-line preview as not Spotium v4; retained. |
| `docs/guides/player-looks.md` | Player looks | Visitors, users, contributors | Current practical guides; settings update-channel note corrected to identify the earlier 3.6.2-line preview as not Spotium v4; retained. |
| `docs/guides/settings-reference.md` | Settings reference | Visitors, users, contributors | Current practical guides; settings update-channel note corrected to identify the earlier 3.6.2-line preview as not Spotium v4; retained. |
| `docs/release-notes.md` | Release notes | Visitors, users | Current human documentation; Spotium v4 identity, conditional targets and honest preview/installation status verified; retained. |
| `docs/troubleshooting.md` | Troubleshooting | Visitors, users | Current human documentation; Spotium v4 identity, conditional targets and honest preview/installation status verified; retained. |

## Harness documentation (preserved, not user-facing)

| Path | Title / purpose | Audience | Action |
|---|---|---|---|
| `harness/album/README.md` | Album harness | Test/simulator developers | Retained under harness/; not shipped in product docs. |
| `harness/artist/README.md` | Artist harness | Test/simulator developers | Retained under harness/; not shipped in product docs. |
| `harness/audio-effects/README.md` | Audio effects harness | Test/simulator developers | Retained under harness/; not shipped in product docs. |
| `harness/audio-effects-page/README.md` | Audio effects page harness | Test/simulator developers | Retained under harness/; not shipped in product docs. |
| `harness/compat/README.md` | iOS 18 compatibility harness | Test/simulator developers | Retained under harness/; not shipped in product docs. |
| `harness/glass/README.md` | Glass harness | Test/simulator developers | Retained under harness/; not shipped in product docs. |
| `harness/haptics/README.md` | Music Haptics harness | Test/simulator developers | Retained under harness/; not shipped in product docs. |
| `harness/haptics-page/README.md` | Vibrations settings harness | Test/simulator developers | Retained under harness/; not shipped in product docs. |
| `harness/library/README.md` | Library harness | Test/simulator developers | Retained under harness/; not shipped in product docs. |
| `harness/lockart/README.md` | Lock artwork harness | Test/simulator developers | Retained under harness/; not shipped in product docs. |
| `harness/lyrics/README.md` | Lyrics harness | Test/simulator developers | Retained under harness/; not shipped in product docs. |
| `harness/menu/README.md` | Menu harness | Test/simulator developers | Retained under harness/; not shipped in product docs. |
| `harness/morph/README.md` | Morph harness | Test/simulator developers | Retained under harness/; not shipped in product docs. |
| `harness/pitch/README.md` | Pitch harness | Test/simulator developers | Retained under harness/; not shipped in product docs. |
| `harness/player/README.md` | Player harness | Test/simulator developers | Retained under harness/; not shipped in product docs. |
| `harness/playlist/README.md` | Playlist harness | Test/simulator developers | Retained under harness/; not shipped in product docs. |
| `harness/speed/README.md` | Speed harness | Test/simulator developers | Retained under harness/; not shipped in product docs. |
| `harness/tabbar/README.md` | Tab bar harness | Test/simulator developers | Retained under harness/; not shipped in product docs. |
| `harness/update/README.md` | Updates harness | Test/simulator developers | Retained under harness/; not shipped in product docs. |

## Workshop documentation (preserved, not user-facing)

| Path | Title / purpose | Audience | Action |
|---|---|---|---|
| `workshop/README.md` | Chroma Workshop research archive | Workshop/format developers, researchers | Retained under workshop/; not shipped in product docs. |
| `workshop/accessibility-report.md` | Accessibility report | Workshop/format developers, researchers | Retained under workshop/; not shipped in product docs. |
| `workshop/assets/README.md` | Assets — metadata inventory only | Workshop/format developers, researchers | Retained under workshop/; not shipped in product docs. |
| `workshop/audio-presets/README.md` | Audio presets — technical research | Workshop/format developers, researchers | Retained under workshop/; not shipped in product docs. |
| `workshop/audio-presets/format-notes.md` | Audio preset format notes — observed preview model, not an official schema | Workshop/format developers, researchers | Retained under workshop/; not shipped in product docs. |
| `workshop/compatibility/feature-compatibility.md` | Feature compatibility and Spotium integration research | Workshop/format developers, researchers | Retained under workshop/; not shipped in product docs. |
| `workshop/lock-screen/README.md` | Lock screen — Workshop category research | Workshop/format developers, researchers | Retained under workshop/; not shipped in product docs. |
| `workshop/lock-screen/style-format-notes.md` | Lock-screen style format notes — observed in public web preview code | Workshop/format developers, researchers | Retained under workshop/; not shipped in product docs. |
| `workshop/lyrics/README.md` | Lyrics — Workshop category research | Workshop/format developers, researchers | Retained under workshop/; not shipped in product docs. |
| `workshop/lyrics/contract-notes.md` | Lyrics shader contract notes — observed, not official | Workshop/format developers, researchers | Retained under workshop/; not shipped in product docs. |
| `workshop/presets/README.md` | Presets — Workshop category research | Workshop/format developers, researchers | Retained under workshop/; not shipped in product docs. |
| `workshop/references/attribution-and-licensing.md` | Attribution and licensing | Workshop/format developers, researchers | Retained under workshop/; not shipped in product docs. |
| `workshop/research-methodology.md` | Research methodology | Workshop/format developers, researchers | Retained under workshop/; not shipped in product docs. |
| `workshop/schemas/README.md` | Schemas and format inventory | Workshop/format developers, researchers | Retained under workshop/; not shipped in product docs. |
| `workshop/shaders/README.md` | Shaders — Workshop category research | Workshop/format developers, researchers | Retained under workshop/; not shipped in product docs. |
| `workshop/shaders/contract-notes.md` | Shader contract notes (player, tab-bar, logo) — observed, not official | Workshop/format developers, researchers | Retained under workshop/; not shipped in product docs. |
| `workshop/shared/README.md` | Shared evidence | Workshop/format developers, researchers | Retained under workshop/; not shipped in product docs. |
| `workshop/shared/page-text-excerpts.md` | Short public page excerpts | Workshop/format developers, researchers | Retained under workshop/; not shipped in product docs. |
| `workshop/shared/public-client-evidence.md` | Public client bundle evidence | Workshop/format developers, researchers | Retained under workshop/; not shipped in product docs. |
| `workshop/sources.md` | Sources | Workshop/format developers, researchers | Retained under workshop/; not shipped in product docs. |
| `workshop/tab-bar/README.md` | Tab bar — Workshop category research | Workshop/format developers, researchers | Retained under workshop/; not shipped in product docs. |
| `workshop/tab-bar/contract-notes.md` | Tab-bar shader contract notes — observed, not official | Workshop/format developers, researchers | Retained under workshop/; not shipped in product docs. |

## Technical records (`outputs/`)

Existing phase reports, test results and evidence remain under `outputs/`. The three earlier Phase 22 reports now carry a banner pointing to the final records in `outputs/phase22-repository-transformation/`. No historical report was deleted.

<details>
<summary>All Markdown records under outputs/ (click to expand)</summary>

- `outputs/blocked-and-unverified.md`
- `outputs/branding-audit.md`
- `outputs/build-configuration.md`
- `outputs/chroma-1.3.0-component-preservation-report.md`
- `outputs/chroma-1.3.0-vs-1.2.0.md`
- `outputs/chroma-component-architecture.md`
- `outputs/chroma-dependencies.md`
- `outputs/chroma-evidence-index.md`
- `outputs/chroma-feature-matrix.md`
- `outputs/chroma-foundation-audit.md`
- `outputs/chroma-kit-inventory.md`
- `outputs/chroma-ods-intake-status.md`
- `outputs/chroma-pweevee-compatibility-matrix.md`
- `outputs/chroma-reconstruction-build-test-report.md`
- `outputs/chroma-reconstruction-roadmap.md`
- `outputs/chroma-research.md`
- `outputs/chroma-screenshot-index.md`
- `outputs/chroma-source-analysis.md`
- `outputs/chroma-ui-specification.md`
- `outputs/chroma-unknowns.md`
- `outputs/git-upstream-transition.md`
- `outputs/ipa-verification.md`
- `outputs/licensing-redistribution-review.md`
- `outputs/phase10-completion-report.md`
- `outputs/phase10-pipeline-verification.md`
- `outputs/phase10-runtime-readiness.md`
- `outputs/phase10-test-results.md`
- `outputs/phase11-completion-report.md`
- `outputs/phase12-completion-report.md`
- `outputs/phase13-completion-report.md`
- `outputs/phase14-chroma-visual-comparison.md`
- `outputs/phase14-completion-report.md`
- `outputs/phase14-earlier-verification-completion-report.md`
- `outputs/phase14-earlier-verification-test-results.md`
- `outputs/phase14-feature-implementation-plan.md`
- `outputs/phase14-known-limitations.md`
- `outputs/phase14-shader-architecture.md`
- `outputs/phase14-shader-audit.md`
- `outputs/phase14-shader-test-results.md`
- `outputs/phase14-shader-visual-comparison.md`
- `outputs/phase14-test-results.md`
- `outputs/phase14-testing-repository-audit.md`
- `outputs/phase14-visual-comparison.md`
- `outputs/phase15-build-blockers.md`
- `outputs/phase15-foundation-reconciliation.md`
- `outputs/phase15-verifier-audit.md`
- `outputs/phase15-workshop-research-report.md`
- `outputs/phase15b-build-and-regression-results.md`
- `outputs/phase15b-feature-priorities.md`
- `outputs/phase15b-implementation-report.md`
- `outputs/phase15b-remaining-blockers.md`
- `outputs/phase15b-shader-architecture.md`
- `outputs/phase15b-shader-test-results.md`
- `outputs/phase15b-vitrine-reuse-audit.md`
- `outputs/phase16-architecture.md`
- `outputs/phase16-implementation-report.md`
- `outputs/phase16-remaining-blockers.md`
- `outputs/phase16-runtime-integration.md`
- `outputs/phase16-test-results.md`
- `outputs/phase17-launch-readiness.md`
- `outputs/phase17-source-foundation-recovery.md`
- `outputs/phase17-test-results.md`
- `outputs/phase18-implementation-report.md`
- `outputs/phase18-independent-audit.md`
- `outputs/phase18-remaining-blockers.md`
- `outputs/phase18-test-results.md`
- `outputs/phase19-github-repository-report.md`
- `outputs/phase19-implementation-report.md`
- `outputs/phase19-independent-audit.md`
- `outputs/phase19-ipa-build-report.md`
- `outputs/phase19-launch-readiness.md`
- `outputs/phase19-remaining-blockers.md`
- `outputs/phase19-roadmap-inventory.md`
- `outputs/phase19-spotify-compatibility.md`
- `outputs/phase19-test-results.md`
- `outputs/phase20-build-and-ipa-report.md`
- `outputs/phase20-implementation-report.md`
- `outputs/phase20-independent-audit.md`
- `outputs/phase20-remaining-blockers.md`
- `outputs/phase20-roadmap-priorities.md`
- `outputs/phase20-runtime-readiness.md`
- `outputs/phase20-test-results.md`
- `outputs/phase20-update-channel-validation.md`
- `outputs/phase21-build-and-ipa-report.md`
- `outputs/phase21-implementation-report.md`
- `outputs/phase21-independent-audit.md`
- `outputs/phase21-remaining-blockers.md`
- `outputs/phase21-roadmap-progress.md`
- `outputs/phase21-spotify-integration-audit.md`
- `outputs/phase21-test-results.md`
- `outputs/phase22-documentation-validation.md` — earlier Phase 22 record; final status cross-linked
- `outputs/phase22-repository-redesign.md` — earlier Phase 22 record; final status cross-linked
- `outputs/phase22-version-identity-audit.md` — earlier Phase 22 record; final status cross-linked
- `outputs/phase5-completion-report.md`
- `outputs/phase5-component-inventory.md`
- `outputs/phase5-unified-feature-matrix.md`
- `outputs/phase6-completion-report.md`
- `outputs/phase6-component-inventory.md`
- `outputs/phase6-licensing-decision.md`
- `outputs/phase6-unified-feature-matrix.md`
- `outputs/phase7-completion-report.md`
- `outputs/phase7-component-inventory.md`
- `outputs/phase7-unified-feature-matrix.md`
- `outputs/phase8-chroma-functional-comparison.md`
- `outputs/phase8-chroma-visual-comparison.md`
- `outputs/phase8-completion-report.md`
- `outputs/phase8-repository-audit.md`
- `outputs/phase9-build-pipeline-audit.md`
- `outputs/phase9-completion-report.md`
- `outputs/phase9-runtime-readiness.md`
- `outputs/phase9-test-results.md`
- `outputs/signing-and-install.md`
- `outputs/spotium-v4-architecture-proposal.md`
- `outputs/spotium-v4-gap-analysis.md`
- `outputs/spotium-v4-test-plan.md`
- `outputs/test-results.md`

- `outputs/phase22-repository-transformation/AGENT-DOCUMENTATION.md` — new final Phase 22 report
- `outputs/phase22-repository-transformation/BADGE-VALIDATION.md` — new final Phase 22 report
- `outputs/phase22-repository-transformation/CHANGELOG-AUDIT.md` — new final Phase 22 report
- `outputs/phase22-repository-transformation/DOCUMENTATION-INVENTORY.md` — new final Phase 22 report
- `outputs/phase22-repository-transformation/DOCUMENTATION-MIGRATION.md` — new final Phase 22 report
- `outputs/phase22-repository-transformation/FINAL-REVIEW.md` — new final Phase 22 report
- `outputs/phase22-repository-transformation/LINK-VALIDATION.md` — new final Phase 22 report
- `outputs/phase22-repository-transformation/README-REDESIGN.md` — new final Phase 22 report
- `outputs/phase22-repository-transformation/REPOSITORY-STATUS.md` — new final Phase 22 report
- `outputs/phase22-repository-transformation/SCREENSHOT-GALLERY-AUDIT.md` — new final Phase 22 report
</details>

## Agent skills (`.skills/`, preserved unchanged)

These 136 Markdown files are third-party/tool skill instructions used by coding agents, not Spotium product documentation. They are excluded from the public gallery, README and ordinary docs. Top-level files are preserved; no release or compatibility claim was changed.

| Skill folder | Markdown files |
|---|---:|
| `(top level)` | 1 |
| `animation-vocabulary` | 1 |
| `apple-design` | 1 |
| `apple-hig` | 125 |
| `liquid-glass` | 6 |
| `review-animations` | 2 |

## Audit findings and dispositions

- **README contract changed:** the final brief requires 16 ordered sections, 15 ShieldCN repository badges and an Agent-friendly badge. The old 14-section/6-badge contract was replaced in `README.md`, `scripts/validate-docs.py` and `agents/workflows/documentation-and-media.md`.
- **Broken relative links fixed:** three old links in `outputs/phase8-repository-audit.md` and `outputs/phase10-runtime-readiness.md` pointed at pre-reorganisation `docs/research/` paths; they now point to `docs/detailed/verification/` and `docs/detailed/spotify-compatibility/`. The `.github/pull_request_template.md` CLA link is now absolute.
- **No obsolete root duplicates remain:** `DEEPSEEK.md`, the Chroma audit, locked-feature plan and implementation record were moved out of the root in the earlier Phase 22 pass; root legal and community files remain in place.
- **Duplication is intentional and layered:** README feature summaries mirror `docs/features/README.md`; release notes summarise `CHANGELOG.md`; detailed docs own full engineering evidence. Each links to the owner page instead of replacing it.
- **Historical claims remain marked:** `docs/detailed/historical-development-reports/`, `docs/detailed/research-and-evidence/legacy-media/` and in-page historical notices preserve old phase facts; they are not current guidance.
- **No raw Chroma ODS, legacy screenshots or Chroma promotional images were added to the public gallery.** Only the six genuine simulator screenshots and two simulator recordings under `assets/` are referenced by the README.
