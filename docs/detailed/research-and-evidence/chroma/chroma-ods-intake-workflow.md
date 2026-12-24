# Chroma ODS Screenshot Intake — Workflow (Phase 7 plan; Phase 8 status in §6)

Date: 21 December 2026
Expected directory: `~/Desktop/Chroma ODS/`
Intake tool: `scripts/chroma-ods-intake.py`
Status on 21 December 2026: **directory not present; no screenshots received or indexed.** No screenshot
evidence is fabricated, substituted or marked received.

These are real-device Chroma screenshots the user will deliver separately. They are visual evidence only:
they never prove a feature works, and they never change a feature status to implemented or runtime-verified.

## 1. When the directory becomes available

1. **Confirm the directory and preserve originals.**
   - Check that `~/Desktop/Chroma ODS/` exists and list every file (including nested folders, hidden files,
     non-image files, screenshots with duplicates).
   - Do not rename, move, convert, re-encode, crop or delete any original. If processing is needed later, write
     derived copies to a new working folder and keep the originals untouched.
2. **Inventory every file with the intake script:**
   ```sh
   python3 scripts/chroma-ods-intake.py \
       --dir "$HOME/Desktop/Chroma ODS" \
       --out-json outputs/chroma-ods-evidence-index.json \
       --out-md outputs/chroma-ods-evidence-index.md
   ```
   The script reads originals only. It records for each file: relative path, original filename, format
   (PNG/JPEG/GIF/WebP/BMP/TIFF/HEIC/HEIF by magic bytes, else `other`), pixel dimensions when readable
   without external dependencies (PNG/JPEG/GIF/WebP/BMP; HEIC/TIFF stay null), byte size, SHA-256, whether it
   is an image, filename hint, duplicate group and mapping fields. If the directory is missing it exits `2`
   and writes nothing.
3. **Identify duplicates without deleting them.** Every file with the same SHA-256 is listed under
   `duplicates` and in each file's `duplicate_of`; all copies are kept. Decide which copy is canonical only in
   the evidence index notes.
4. **Classify by provenance, not by appearance alone.** Allowed `classification` values:
   - `chroma_on_device` — actual Chroma on-device screenshots (name the Chroma version and Spotify build in
     notes, e.g. "Chroma 1.3.0-beta.4, Spotify 9.2.8"; never call a Spotium screenshot Chroma).
   - `spotium` — Spotium screenshots taken on the 9.2.4 build (record device/OS/look).
   - `other_reference` — promotional clips/stills, web images, mockups, or other reference images.
   - `unidentified` — default for every unreviewed file. Filename hints (`filename_suggests_chroma`,
     `filename_suggests_spotium`) are **hints only** and are not evidence.
5. **Group by visible screen/feature and map to IDs.** A reviewer fills a mapping JSON (see §3) with
   `classification`, `screen_id` (existing `CH-SCR-*` from `outputs/chroma-screen-hierarchy.json` /
   `outputs/chroma-screenshot-index.md` rows `CH-SS-*`), `feature_ids` (`CH-*`), `reviewed: true` and notes.
   Unmapped/reviewed-false entries stay `unidentified` / `mapping_status: pending_review`, `screen_id: null`,
   `feature_ids: []`. Re-run the script with `--mapping`.
6. **Compare with Chroma 1.3.0 UI research.** For each mapped screen, compare visible controls, copy, layout,
   navigation, states and gates against `outputs/chroma-research.md`, per-feature notes in
   `outputs/phase7-chroma-disposition.json`, and the origin analysis
   (`docs/detailed/research-and-evidence/chroma/chroma-1.2.0-vs-1.3.0-origin-analysis.md`). Record differences as observations,
   not inferred functionality. Do not unlock or bypass Plus paywalls for screenshots; locked screens are valid
   evidence of the gate itself.
7. **Compare with Spotium's current UI.** Build/take Spotium screenshots separately (same screen/state where
   possible) and record them as `spotium`; label them with the look (redesign or native), device, iOS version
   and build. Never mix Spotium and Chroma files without provenance.
8. **Produce a visual gap report.** List missing UI elements, copy differences, layout/ordering differences,
   interaction differences and unresolved questions. Attach each gap to feature IDs and screenshot IDs. Distinguish
   "visual difference seen" from "behaviour inferred"; the latter needs source or device testing.
9. **Use the screenshots to improve implementation.** Turn confirmed gaps into source tasks (settings row copy,
   ordering, missing controls, states) with tests where testable. Purely visual items stay unverified until
   viewed on a device.
10. **Update the evidence index.** Keep `outputs/chroma-ods-evidence-index.json` / `.md` (generated) and append a
    short reviewed summary to `outputs/chroma-screenshot-index.md`. Do not overwrite the original research
    rows; add result notes/statuses.
11. **Record hashes and counts.** Record file count, image count, duplicate groups, classification counts and
    the index SHA-256 in `docs/detailed/research-and-evidence/phase7-progress-log.md` (or the next phase log) and `outputs/test-results.md`.

## 2. What is explicitly not done before the directory exists

- No placeholder screenshots, synthetic images or copied web references are placed in `outputs/` as Chroma ODS
  evidence; the intake self-test uses a temporary directory only (never written to `outputs/`).
- No screenshot row is changed to `RECEIVED`/`ANALYZED`.
- No visual comparison or "looks right" claim is made for the new Phase 7 UI.

## 3. Mapping JSON format (for the reviewer)

```json
{
  "files": {
    "IMG_0001.PNG": {
      "classification": "chroma_on_device",
      "screen_id": "CH-SCR-...",
      "feature_ids": ["CH-DA-07"],
      "reviewed": true,
      "notes": "Chroma 1.3.0-beta.4 on Spotify 9.2.8; AI content settings page."
    },
    "IMG_0002.PNG": {
      "classification": "other_reference",
      "reviewed": true,
      "notes": "Official promotional still, not a device screenshot."
    }
  }
}
```

Keys may be a relative path (`nested/IMG_0003.PNG`) or a filename. Without `reviewed: true`, the script ignores
any claimed classification/screen/feature and records `unidentified` + `pending_review`.

## 4. Self-test (safe, synthetic, no evidence)

`python3 scripts/chroma-ods-intake.py --self-test` creates a temporary folder with a 3×2 PNG, a duplicate copy,
a 5×4 JPEG and a text file, and checks dimensions, hashes, duplicate grouping, default `unidentified`
classification, unchanged originals and exit code 2 for a missing directory. It never writes to `outputs/`.
This is a tool test, not screenshot evidence.

## 5. Status at Phase 7 (21 December 2026, historical)

- `~/Desktop/Chroma ODS/` was **absent**; nothing was indexed or written.
- `outputs/chroma-screenshot-index.md` keeps its 56 capture-plan rows at `PENDING_SCREENSHOT` / `NOT_STARTED`
  as historical planning data.

## 6. Status at Phase 8 (22 December 2026)

- `~/Desktop/Chroma ODS/` is **present** and was processed read-only by the Phase 8 intake
  `scripts/chroma-evidence-intake.py` (the Phase 7 `scripts/chroma-ods-intake.py` stays available for
  simple inventories; its `outputs/chroma-ods-evidence-index.*` files were not created).
- Indexed: 307 screenshots `CH-ODS-001`..`CH-ODS-307`, 31 official website clips `CH-VID-001`..`CH-VID-031`
  (reused by hash from the earlier video inventory, not re-downloaded), 13 stills `CH-IMG-001`..`CH-IMG-013`,
  29 source-code records and 7 inference records.
- Outputs: `outputs/chroma-evidence-index.json` / `.md`, `outputs/chroma-screenshot-inventory.csv`,
  `outputs/chroma-video-inventory.csv`, `outputs/chroma-contact-sheets/` (23 sheets),
  `outputs/chroma-video-frames/` (750 adaptively sampled frames + 31 strips + `manifest.json` v2;
  70 state-change transitions, 0 missed target timestamps, 4 clips with a decoder tail error after
  all target frames were written), and the reviewed mapping `outputs/chroma-ods-mapping.json`
  (all 307 entries; `CH-ODS-236` kept as `other_reference`).
- Frame tool: `scripts/chroma-video-frames.swift` (read-only AVFoundation sequential reader, adaptive
  sampling around detected state changes); report generator: `scripts/phase8-chroma-reports.py`.
- Validation: `python3 scripts/validate-chroma-evidence.py` re-hashes all 351 archive files and checks IDs,
  mappings, evidence classes and media: **OK**. `python3 scripts/chroma-evidence-intake.py --self-test` passes.
- Comparisons and priorities: `outputs/phase8-chroma-visual-comparison.md`,
  `outputs/phase8-chroma-functional-comparison.md`, `outputs/phase8-chroma-disposition.json` and
  `docs/detailed/verification/feature-matrix.md` (85 IDs; statuses unchanged; no feature verified on a device).
- Evidence categories stay separate: screenshots are `DEVICE_SCREENSHOT`; the 31 clips are
  `OFFICIAL_WEBSITE_VIDEO` (promotional demonstrations, not device recordings); `SOURCE_CODE` and
  `INFERENCE` records are labelled as such.
- Originals were never modified, renamed, compressed, deleted or reorganised.
