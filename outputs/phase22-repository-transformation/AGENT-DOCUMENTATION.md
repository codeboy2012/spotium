# Agent documentation — Phase 22 repository transformation

Date: 24 December 2026

## Separation rule

Public README and ordinary docs are for people. AI-specific instructions, workflows, procedures
and references live under [`agents/`](../../agents/README.md). Root [`AGENTS.md`](../../AGENTS.md)
is a concise entry index. The README contains no agent workflow or instruction text; its only
agent-oriented item is the required **Agent-friendly** badge that links to `AGENTS.md`.

## Root `AGENTS.md`

- 49 lines (validator limit 120).
- Points agents to `agents/README.md`, `agents/instructions.md`, `agents/references/tweaks.md`
  and `agents/references/sensitive-subsystems.md` before editing.
- Preserves all non-negotiables: Git history and `spotium`-only push remote; commit/push only when
  asked; 77-requirement foundation gate, fail-closed IPA verification, Spotify 9.2.4-only policy,
  preview/production update isolation and licensing/provenance rules; no publishing IPAs/secrets;
  no fabricated verification; Spotium v4 identity without blind version/feed edits; no app
  behaviour change for documentation work.
- Where-to-look table links the detailed docs, release/versioning pages, media procedure and the
  final Phase 22 reports.

## `agents/` contents reviewed

| File | Lines | Purpose | Final-pass change |
|---|---:|---|---|
| `agents/README.md` | 43 | Agent doc hub and reading order | Added final transformation report link |
| `agents/instructions.md` | 112 | Global agent rules and protections | Reviewed; no final-pass change beyond earlier v4 update |
| `agents/deepseek.md` | 14 | DeepSeek loader pointer to shared `AGENTS.md` | Preserved |
| `agents/procedures/simulator-media.md` | 127 | Genuine simulator capture/trim/provenance procedure | Preserved; gallery audit references it |
| `agents/references/sensitive-subsystems.md` | 34 | Required reading before touching sensitive areas | Preserved |
| `agents/references/tweaks.md` | 370 | Repository map, layers, settings and commands | Preserved |
| `agents/workflows/changes.md` | 35 | General code/test change workflow | Preserved |
| `agents/workflows/build-and-test.md` | 52 | Build and focused test workflow | Preserved |
| `agents/workflows/releases.md` | 66 | Release policy, gate, versioning and update isolation | Preserved; links versioning page |
| `agents/workflows/documentation-and-media.md` | 138 | Documentation/README/media workflow | Rewritten contract: 16-section README, 15+1 ShieldCN badges, gallery categories, seven changelog categories, planned work, final reports and validation commands |

## `.skills/`

`.skills/` contains 136 Markdown files for external/tool skills (Liquid Glass, Apple HIG,
animation review/vocabulary and related reference material). They are not Spotium user or
contributor documentation, are preserved unchanged, and are not linked from the public README.
Detailed counts are in [DOCUMENTATION-INVENTORY.md](DOCUMENTATION-INVENTORY.md).

## Public-doc isolation checks

- `scripts/validate-docs.py` rejects `AGENTS.md`, `agents/` and AI-agent wording in the README
  after removing the single allowed Agent-friendly badge anchor.
- Root `AGENTS.md` is checked for conciseness (<=120 lines) and for links to
  `agents/README.md`, `agents/instructions.md`, `agents/references/tweaks.md`,
  `agents/references/sensitive-subsystems.md`, `agents/workflows/build-and-test.md`,
  `agents/workflows/documentation-and-media.md` and `agents/workflows/releases.md`.
- All relative links in `agents/` and root docs resolve (see [LINK-VALIDATION.md](LINK-VALIDATION.md)).
- Human docs contain no internal phase/disposition tokens; the only README agent link is the
  required badge.

## Limitations

- No `agents/templates/` folder was created because the repository has no prompt templates to
  move; creating empty directories would add no value.
- Agent instructions are documentation only; this pass did not change agent behavior, app code or
  release gates.
