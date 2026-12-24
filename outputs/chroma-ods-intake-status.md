# Chroma ODS Screenshot Intake — Status

Date: 22 December 2026 (Phase 8). Previous status: Phase 7 (directory absent, nothing indexed).

| Item | Status |
|---|---|
| Source directory `~/Desktop/Chroma ODS/` | **Present**, read-only, unchanged |
| Verified archive contents | 351 files, 717,067,218 B: 307 PNG, 31 MP4, 13 WebP |
| Real-device Chroma ODS screenshots received | **307** (`IMG_1063.PNG`..`IMG_1372.PNG`; 1077, 1092, 1370 absent from the sequence) |
| Screenshots indexed | **307** as `CH-ODS-001`..`CH-ODS-307`; 1320×2868 PNG, 684,221,184 B total |
| Official website videos | **31** as `CH-VID-001`..`CH-VID-031`; byte-identical to the Phase 3/5 inventory (`CH-VR-001`..`CH-VR-044`), so reused by hash and **not** re-downloaded; 243.875 s total, no audio |
| Reference stills | **13** WebP as `CH-IMG-001`..`CH-IMG-013` (11 unique; 2 exact duplicate pairs) |
| Duplicate screenshots | None by SHA-256; 2 duplicate groups among the WebP stills |
| Unified evidence library | `outputs/chroma-evidence-index.json` (403 evidence records) and `outputs/chroma-evidence-index.md` |
| Screenshot / video inventories | `outputs/chroma-screenshot-inventory.csv`, `outputs/chroma-video-inventory.csv` |
| Contact sheets | `outputs/chroma-contact-sheets/` — 23 category sheets (5×4) with `CH-ODS-###` labels |
| Video frames | `outputs/chroma-video-frames/` — 750 adaptively sampled JPG frames (11–55 per clip; 70 state-change transitions; 0 missed target timestamps), 31 clip strips in `_sheets/`, `manifest.json` (schema v2); 4 clips ended with a decoder tail error after all target frames were written (`autoeq`, `cd`, `effects`, `glass`) |
| Reviewed mapping | `outputs/chroma-ods-mapping.json` — all 307 entries, 31 videos, 13 stills, 29 source records, 7 inference records, 85 comparisons |
| Visual / functional comparison reports | `outputs/phase8-chroma-visual-comparison.md`, `outputs/phase8-chroma-functional-comparison.md` |
| Phase 8 disposition / priorities | `outputs/phase8-chroma-disposition.json`; 85 IDs, statuses unchanged, 0 verified on a device |
| Unclassified / out-of-map evidence | `CH-ODS-236` (glass Now Playing display, not a settings screen) kept as `other_reference`; `CH-ODS-006`, `CH-ODS-267`, `CH-ODS-269` have no confident feature ID and carry no feature claim |
| Intake tool | `scripts/chroma-evidence-intake.py` (Phase 8; `--self-test` passes; exits 2 and writes nothing when the directory is missing) |
| Frame extractor | `scripts/chroma-video-frames.swift` — read-only AVFoundation extractor (adaptive sampling, per-clip retries) |
| Validator | `scripts/validate-chroma-evidence.py` — re-hashes the archive and checks IDs, mappings, classes, video dimensions and frame files, the Phase 8 disposition against the index and every evidence citation: **OK** |
| Phase 7 tool | `scripts/chroma-ods-intake.py` remains for simple read-only inventories; `outputs/chroma-ods-evidence-index.*` from that tool was not generated |
| Workflow | `docs/research/chroma/chroma-ods-intake-workflow.md` |
| Original files modified | **None** — SHA-256 of all 351 archive files re-validated after processing |

Reference version observed in the screenshots: **Chroma 1.2.0 on Spotify 9.2.4** (`CH-ODS-009`,
`CH-ODS-014`); Chroma 1.3.0 rows warn that 1.3.0 needs Spotify 9.2.8 (`CH-ODS-011`, `CH-ODS-012`,
`CH-ODS-022`). Screenshots show Chroma, not Spotium, and are visual evidence only; they do not
verify Spotium runtime behaviour.

To re-run or validate:

```sh
python3 scripts/validate-chroma-evidence.py
python3 scripts/chroma-evidence-intake.py --self-test
```

No screenshot or video was fabricated, modified or substituted. Feature statuses stay equal to the
Phase 7 baseline and are carried in `outputs/phase8-chroma-disposition.json` (which the matrix reads);
no feature is marked verified on a device.
