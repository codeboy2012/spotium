# Link validation — Phase 22 repository transformation

Date: 24 December 2026
Validator: [scripts/validate-docs.py](../../scripts/validate-docs.py)

## What was checked

1. **Documentation validator** — runs offline and checks:
   - all relative Markdown links, image links, heading anchors and local HTML `href`/`src`
     attributes in the maintained documentation set plus tracked `outputs/` Markdown (116 root
     records + 10 final reports; local ignored `outputs/*/` folders are not scanned) and
     `.github/` Markdown; inline-code spans are ignored by the link scanner;
   - balanced Markdown code fences;
   - inline-code repository paths and make/script command references where applicable;
   - README badge URLs, anchors, media references, required section links and topic category
     agreement between README What's new and CHANGELOG Unreleased;
   - documentation navigation links in `docs/README.md` and agent index links in `AGENTS.md`.
2. **Repository-wide one-off scan** — Python walk over all Markdown outside `.git/`, `vendor/`,
   `Developer/`, `out/`, `.freebuff/` and `.cloud-attachments/`, resolving relative file links
   from each file's directory. `.skills/` was scanned separately with the validator's link
   checker.
3. **Badge endpoints** — all 32 ShieldCN light/dark URLs fetched and checked as `image/svg+xml`
   with `<svg>` content (see [BADGE-VALIDATION.md](BADGE-VALIDATION.md)).
4. **Website** — `https://spotium.dpdns.org/` fetched live on 24 December 2026 (HTTP 200; offline
   predecessor PwEevee page, links to the PwEevee repository/releases; see
   [REPOSITORY-STATUS.md](REPOSITORY-STATUS.md)).

## Broken links found and fixed

| File | Before | After | Reason |
|---|---|---|---|
| `outputs/phase10-runtime-readiness.md` | `../docs/research/spotify-9.2.4-compatibility.md` | `../docs/detailed/spotify-compatibility/spotify-9.2.4-compatibility.md` | Old path from before the Phase 22 document move |
| `outputs/phase8-repository-audit.md` | `../docs/research/feature-matrix.md` | `../docs/detailed/verification/feature-matrix.md` | Current matrix location |
| `outputs/phase8-repository-audit.md` | `../docs/research/verification-status.md` | `../docs/detailed/verification/verification-status.md` | Current verification location |
| `.github/pull_request_template.md` | `CLA.md` (broken as a local path from `.github/`) | `https://github.com/codeboy2012/spotium/blob/main/CLA.md` | Absolute repository link resolves in GitHub PR template context |
| New report links | `outputs/phase22-repository-transformation/FINAL-REVIEW.md` did not exist before this pass | All ten report files created in this pass; links in `AGENTS.md`, `agents/README.md`, `docs/README.md`, `docs/detailed/development/repository-structure.md` now resolve | Required final deliverables |

No other broken relative link, missing anchor or missing local image/recording path was found.

## Link inventory at audit time

Counts include Markdown inline links/images and local HTML `href`/`src` attributes in the final
tree after all reports were written.

| Area | Markdown files | Link/HTML references | Result |
|---|---:|---:|---|
| Root maintained files | 9 | 117 Markdown + 41 HTML | PASS |
| `docs/` (human + detailed) | 62 | 622 Markdown | PASS |
| `agents/` | 10 | 98 Markdown | PASS |
| `assets/README.md` | 1 | 0 (media referenced from README/docs) | PASS |
| `outputs/` (technical records + final reports) | 126 | 67 Markdown, 0 HTML | PASS |
| `.github/` templates | 1 | 1 Markdown | PASS |
| `harness/` READMEs | 19 | 0 | PASS |
| `workshop/` docs | 22 | 96 Markdown | PASS |
| `.skills/` tool skill docs | 136 | 1,648 Markdown (scanned separately) | PASS (0 findings) |

## Final validator output

After all changes and final reports were added, the documentation validator checks **209 Markdown
files** (the maintained root/docs/agents/assets set plus 116 root `outputs/` records, 10 final
reports and one `.github/` template), **71 required files**, 85 feature IDs, and reports no broken
relative links, missing anchors, stale layout or unsupported claims. Inline-code spans are
stripped before link parsing, and ignored local `outputs/*/` folders are outside the scan, so
local evidence cannot change validation results. Companion checks also pass:

- `python3 scripts/branding-audit.py --self-test` — 11 cases;
- `python3 scripts/branding-audit.py --quiet` — 0 unexpected branding;
- `python3 scripts/generate-feature-matrix.py --check` — 85 IDs current;
- `python3 -m py_compile scripts/validate-docs.py` — exit 0;
- `sh harness/phase8/test.sh` — exit 0;
- `python3 harness/phase11/test_phase11.py` — 9 tests, exit 0;
- `python3 harness/phase19/test_static.py` — 98/98;
- `python3 harness/phase20/test_static.py` — 106/106;
- `python3 harness/phase21/test_static.py` — 181/181;
- `sh harness/regression/test.sh` — 8,858 checks, 0 failures;
- `sh scripts/check-layers.sh` — exit 0.

Exact final command output is recorded in [FINAL-REVIEW.md](FINAL-REVIEW.md).

## Limitations

- External web links were not exhaustively crawled; the repository website and all badge
  endpoints were checked directly. External links such as GitHub pages and third-party references
  are standard repository/documentation destinations.
- Anchor checks cover Markdown files in the maintained set, `outputs/`, `.github/`, and anchor
  targets in `.skills/` link scan; the one-off scan did not HTTP-test every external URL.
- Website fix is outside this repository: `spotium.dpdns.org` still shows the predecessor
  PwEevee page and was not modified.
