# Schemas and format inventory

**Status: inferred only. No official Chroma schema was found.** Do not present anything in this folder as an official Chroma format or treat it as proof of interoperability.

## Files

| File | What it is | Evidence basis | Confidence |
| --- | --- | --- | --- |
| `schema-inventory.json` | Machine-readable index of all discovered format evidence and gaps | Public pages, public client JS, GitHub tree, HTTP probes | Mixed; per entry |
| `inferred-shader-manifest.schema.json` | JSON Schema (draft 2020-12) for the shader manifest, contract 1, covering player, tab-bar and logo variants | Served client `2h482blayqju-.js` | High for public web validator behaviour; **not official** |
| `inferred-lyrics-shader-manifest.schema.json` | JSON Schema for the lyrics shader manifest, contract 1 | Served client `2mm5szijxrxoy.js` | High for public web validator behaviour; **not official** |
| `inferred-lock-style.schema.json` | Partial schema for the web preview's `{css, template}` style input plus runtime/template rules | Served client `3k6dq3b6admps.js` | Medium-high for web preview; low for Workshop storage |
| `inferred-audio-preset-preview.schema.json` | Partial schema for the public preset display model and preview settings dictionary | Served clients `2mlvwsr4dx1_1.js`, `2mqzgohxbzyv5.js`, `0r6i-14qkii5y.js` | Medium for preview; low for storage/import |

## What is genuinely documented publicly

Only the public pages and metadata are "documented" in the ordinary sense:

- The five Workshop routes redirect anonymous visitors to `/signin`. Their 307 shells carry a title, description and Open Graph image URL. That is redirect metadata, not Workshop content ([`../shared/http-evidence.json`](../shared/http-evidence.json)).
- `/` showcases named shaders, styles, presets, editor features and marketing copy.
- `/terms` and `/privacy` explain ownership, use restrictions and some sync/reporting behaviour ([`../references/attribution-and-licensing.md`](../references/attribution-and-licensing.md)).
- GitHub `skopevoj/spoti.pw` describes older app releases and includes some docs/screenshots, but no Workshop format specifications.

Everything about `contract: 1`, manifest keys, validators, CSS engine rules and preview fields comes from **reading public client code**. It is strong evidence of how the public website preview behaves on **23 December 2026**, not an official specification and not a guarantee about the native iOS app.

## Important caveats for implementers

1. **Do not name Spotium loaders "Chroma-compatible".** No real Workshop download/export bundle was obtained or tested.
2. **Manifest size/limits may differ server-side.** The observed checks are client-side in minified browser chunks.
3. **The shader runtime contract is not saved here as code.** It is summarised in the category notes; the source prelude is not redistributed because the served code is PolyForm Strict 1.0.0.
4. **No API contract is known.** Server action names appear in public JS, but action IDs, payloads, authentication, upload storage and version checks are unverified. None were invoked.
5. **Machines should validate schemas as JSON only.** These are research artefacts; no test suite against real Chroma data exists.

## Evidence files and hashes

Exact URLs, sizes and SHA-256 checksums of the public client files and site assets are in [`../assets/asset-inventory.json`](../assets/asset-inventory.json). Summaries and limits for each category are in:

- [`../shaders/contract-notes.md`](../shaders/contract-notes.md)
- [`../lyrics/contract-notes.md`](../lyrics/contract-notes.md)
- [`../tab-bar/contract-notes.md`](../tab-bar/contract-notes.md)
- [`../lock-screen/style-format-notes.md`](../lock-screen/style-format-notes.md)
- [`../audio-presets/format-notes.md`](../audio-presets/format-notes.md)
