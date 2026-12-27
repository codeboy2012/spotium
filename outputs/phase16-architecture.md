# Phase 16 architecture

Date: 23 December 2026. Scope: Spotium-native Workshop foundation, typed adapters, presets, and
application integration. This is an architecture description of the source in this working tree,
not a claim of Spotify runtime or physical-device verification.

## Design goals and boundaries

- The Workshop is **Spotium-native**. Its local format is `spotium.workshop` version 1. It is not
  claimed to be compatible with Chroma Workshop bundles, WGSL packages, CSS templates or the
  inferred schemas in `workshop/schemas/`.
- Content is local and explicit: built-in Spotium entries plus JSON envelopes in
  `Documents/Spotium/Workshop`. Nothing is downloaded, uploaded, executed as a script, or fetched
  from a private or gated endpoint.
- Spotium's existing preference keys, shader catalogue, lyrics style, tab-bar hooks, audio preset
  loader and diagnostics store remain the source of truth. The Workshop is a typed model, catalog
  and set of adapters in front of them, not a parallel settings store.
- The design is deliberately small: one content model, one strict manifest codec, one catalog, one
  adapter protocol and six adapters. A future category adds one adapter and registers it; there is
  no plugin runtime.

## Layers and files

All Workshop model files live in the shared layer (`tweak/Sources/Shared/Workshop/`) so they can
be compiled by host harnesses and the tweak without importing upward into `App/`.

| File | Role |
| --- | --- |
| `SGWorkshopContent.{h,m}` | Typed model: `SGWorkshopContent`, `SGWorkshopAssetReference`, content-type identifiers, identifiers/version/compatibility/path helpers, error domain and limits. |
| `SGWorkshopManifest.{h,m}` | Strict envelope decode/encode (`spotium.workshop` v1), field validation, canonical sorted-key JSON output, asset-reference validation. |
| `SGWorkshopAdapter.h` | `SGWorkshopContentAdapter` protocol: type identity, built-ins, payload validation, apply, optional legacy-format decode, optional current-selection lookup. |
| `SGWorkshopCatalog.{h,m}` | Registry, built-in collection, local directory discovery, compatibility/asset checks, load-issue list, per-category selection persistence, local preset save and envelope export. |
| `SGWorkshopPreset.{h,m}` | Allowlisted preset keys, payload validation, capture of current supported settings, atomic apply with snapshot and rollback. |
| `SGWorkshopShaderAdapter.{h,m}` | Bridges the shader catalogue (`SGShaderCatalog`/`SGShaderDefinition`) to Workshop content, imports legacy `spotium.shader` files and selects shaders through the shader catalogue. |
| `SGWorkshopLyricsAdapter.{h,m}` | Maps lyrics styles Default / Pillars / Neon to the existing `spotifyglass.lyrics.style` preference. |
| `SGWorkshopTabBarAdapter.{h,m}` | Maps tab-bar style payloads to the existing `appleIcons` and `iconsOnly` (alias of `navbar.hideLabels`) preferences. |
| `SGWorkshopLockScreenAdapter.{h,m}` | Maps lock-screen style payloads only to supported lock-screen lyrics options. |
| `SGWorkshopPresetAdapter.{h,m}` | Registers built-in presets (`aurora-neon`, `focus-pillars`, `bass-boost`) and applies saved local preset payloads through the atomic preset engine. |
| `SGWorkshopAudioPresetAdapter.{h,m}` | Maps existing built-in/user audio presets into the catalogue and loads them through the audio engine's own loader with rollback on failure. |
| `SGWorkshopContent.h` / `SGLookPrefs.h` | `SGKeyTabBarIconsOnly` alias = `spotifyglass.redesign.navbar.hideLabels`, so the Workshop adapter uses the existing key name and value. |

Application-facing files:

| File | Role |
| --- | --- |
| `tweak/Sources/App/WorkshopPages.{h,m}` | `SGWorkshopSummary()` and `SGWorkshopPage()`: root Workshop page, category pages, preset save prompt, local status/reload, and links to existing Shader, audio presets and Problem reports pages. |
| `tweak/Sources/App/ModSettings.x` | Adds the localized Workshop row after Player on the Mod Settings root. |
| `tweak/Sources/Shared/Localization/SGLocalization.m` | 53 `workshop.*` keys in all ten Spotium languages. |
| `tweak/Sources/Shared/Shader/SGShaderMetalView.m` | Unchanged-frame skip added to the existing timer-driven renderer. |

## Content model

`SGWorkshopContent` carries:

- `identifier` — stable id within its category (`[A-Za-z0-9._-]`, max 64 characters).
- `typeIdentifier` — canonical category id (known enum for the six built-ins, or a custom lowercase
  adapter id; `type` is `SGWorkshopContentTypeUnknown` for extension types).
- `name`, `summary` — display name and description.
- `contentVersion` — author version string (validated `x.y.z` style version).
- `requiredSpotium` — compatibility requirement, comma-separated comparisons such as `>=3.6.2`.
- `author`, `license`, `provenance` — attribution fields; empty/nil/`unknown` normalizes to
  `"unknown"`, never invented.
- `assets` — typed references (`path`, `kind`, optional `sha256`, optional declared `size`).
- `payload` — JSON object validated only by the owning adapter.
- `builtIn`, `sourceDirectory`, `validationStatus`, `validationMessage`.
- Derived `stableIdentifier` (`"<type>/<id>"`), `compatibilityRequirementMet`, `isUsable`.

`SGWorkshopCurrentVersionString()` returns the compile-time `SG_VERSION` (fallback `0.0.0` in
unversioned host builds; the Phase 16 host harness compiles with `SG_VERSION="3.6.2"`).

## Envelope format (`spotium.workshop` version 1)

```json
{
  "format": "spotium.workshop",
  "version": 1,
  "id": "my-preset",
  "name": "My preset",
  "description": "...",
  "type": "presets",
  "contentVersion": "1.0.0",
  "requires": ">=3.6.2",
  "author": "unknown",
  "license": "unknown",
  "provenance": "unknown",
  "assets": [{"path": "preview.png", "kind": "image", "sha256": "…64 lowercase hex…", "size": 1234}],
  "payload": {}
}
```

Validation rules in `SGWorkshopManifest.m`/`SGWorkshopContent.m`:

- Top-level keys are closed: exactly the fields above (`format`, `version`, `id`, `name`,
  `description`, `type`, `contentVersion`, `requires`, `author`, `license`, `provenance`, `assets`,
  `payload`). Unknown keys are an error, not ignored.
- `format` must be `spotium.workshop` and `version` must be integer `1`; anything else is
  `SGWorkshopErrorUnsupportedFormat` / `SGWorkshopErrorUnsupportedVersion`.
- Required strings are bounded and non-empty; bools and integers are type-checked (booleans are not
  accepted as integers). JSON must be an object; malformed JSON is rejected.
- Asset list: max 8 entries; keys closed (`path`, `kind`, `sha256`, `size`); duplicate paths
  rejected; `path` must be relative with letters/digits/`.`/`_`/`-` only and no `..` or absolute
  path; `kind` is `image`, `text`, `binary` or `unknown`; `sha256`, when present, must be 64
  lowercase hex characters; declared size must fit the asset limit.
- Local content checks existence, regular-file status, declared size, and SHA-256 when given.
  Every path component is walked and rejected if it is a symbolic link, including symlinked
  intermediate directories. Invalid asset references reject the item.
- Compatibility: requirement is one or more comma-separated comparisons (`>=`, `>`, `<=`, `<`, `=`)
  against the Spotium version. A well-formed requirement that the running version does not meet
  marks the item `Incompatible`; malformed requirements are rejected.
- Type identifiers: known six categories plus lowercase extension identifiers (`[a-z0-9-]`).
  An unknown type is rejected as `SGWorkshopErrorUnknownContentType` unless an extension adapter is
  registered for it.
- All limits: max 64 KB envelope, max 128 items, max 512 scanned files, max 8 assets per item,
  max 16 MB per asset. Scanning looks at the Workshop directory and one subdirectory level, skips
  symlinks, and does not follow them.

## Catalog, discovery and registry

`SGWorkshopCatalog` is the single registry and discovery owner (reload performs bounded synchronous
local scanning and hashing on the caller thread; moving larger asset verification off the UI
thread is future work):

- Registers the six adapters by type identifier: `shaders`, `lyrics-shaders`, `tab-bar-styles`,
  `lock-screen-styles`, `presets`, `audio-presets`. `registerAdapter:` is the extension point;
  re-registering the same id replaces the adapter, and malformed identifiers are ignored.
- Collects built-in entries, then scans `<Directory>/Spotium/Workshop` (default directory under the
  app's Documents) for `.json` files in the root and one subdirectory level. Each accepted item is
  added to `contents`; rejected items are recorded in `loadIssues` with their path and error and
  never crash or block other entries. Adapter entries keep the `builtIn` flag the adapter supplies:
  imported shaders and saved user audio presets are listed but are not mislabelled as Spotium
  built-ins.
- Each file is first offered to adapters implementing `contentFromData:format:sourceDirectory:error:`
  for legacy formats. In particular, a local `spotium.shader` manifest is recognized by the shader
  adapter; otherwise the file must decode as a `spotium.workshop` envelope.
- Duplicate stable identifiers are rejected as conflicts; a local item cannot silently replace a
  built-in or another local item with a different definition. When a selected local shader file has
  been imported into the shader catalogue, the next reload sees the imported non-built-in adapter
  entry and the local source file with the same id and payload; the local source entry replaces the
  adapter entry, so it stays valid and local without a false conflict.
- `selectContent:error:` validates, applies through the adapter and persists the stable identifier
  in `spotifyglass.workshop.selected.<type>`. Adapters may derive the live selection from the
  existing preference key (`currentSelectedIdentifierAmongContent:`), so external setting changes
  stay consistent with the Workshop page.
- `saveLocalPresetWithName:payload:error:` derives a unique id, builds and validates a `presets`
  envelope, writes it under `<Workshop>/presets/` and reloads.
- `exportDataForContent:error:` returns canonical sorted-key envelope JSON. Import is local file
  discovery; no network or share service is involved.

Built-in entries are original Spotium entries marked `author = "Spotium"`,
`license = "GPL-3.0-or-later"` and `provenance = "spotium-…"` with `requires` set to the current
Spotium version. No archive/Chroma entry is embedded.

## Category adapters

| Category | Type id | Built-in entries | Existing preference / engine | Payload keys |
| --- | --- | --- | --- | --- |
| Shaders | `shaders` | Built-in/imported entries from `SGShaderCatalog` | `SGShaderCatalog` selection, `spotifyglass.shader.enabled`, `spotifyglass.shader.selected` | A `spotium.shader` v1 manifest object; validated with `SGShaderDefinition` |
| Lyrics shaders | `lyrics-shaders` | Default, Pillars, Neon | `spotifyglass.lyrics.style` (0/1/2) | `style`: `default`, `pillars`, `neon` |
| Tab-bar styles | `tab-bar-styles` | Default, Apple icons, Icons only, Apple icons + icons only | `appleIcons` and `iconsOnly` (alias `navbar.hideLabels`) | `appleIcons` and/or `iconsOnly` booleans |
| Lock-screen styles | `lock-screen-styles` | Off, Classic lines, Split lines, Calm gaps | `lockScreenLyrics`, `.splitLines`, `.breakSeconds` | `showLyrics` bool, `splitLines` bool, `lineGapSeconds` 0–10 |
| Presets | `presets` | `aurora-neon`, `focus-pillars`, `bass-boost` plus local saved presets | Atomic preset engine over allowlisted keys and optional audio preset | `settings` object and optional `audioPreset` object |
| Audio presets | `audio-presets` | Existing built-in and user audio presets | Existing audio engine preset list/loader | `kind` (`built-in`/`user`), `name` |

Adapters validate their own payloads. They reject unknown keys and wrong types rather than silently
ignoring unsupported settings. Lock-screen styles reject any CSS/HTML or unknown payload keys;
only the supported options map to settings. Lock-screen hooks are installed at launch regardless of
the switch, so `showLyrics`, `splitLines` and `lineGapSeconds` apply live through
`SGLockScreenLyricsSettingsChanged()`.

## Preset engine and rollback

`SGWorkshopPreset.m` allowlists these existing Spotium keys:

- Booleans: `spotifyglass.shader.enabled`, `spotifyglass.shader.shuffleOnTrack`,
  `spotifyglass.lyrics.furigana`, `spotifyglass.lockScreenLyrics`,
  `spotifyglass.lockScreenLyrics.splitLines`, `spotifyglass.redesign.tabBar.appleIcons`,
  `spotifyglass.redesign.navbar.hideLabels` (icons only), `spotifyglass.redesign.miniPlayer.squareCover`.
- Integers: `spotifyglass.lyrics.style` (0–2), `spotifyglass.lockScreenLyrics.breakSeconds` (0–10),
  `spotifyglass.redesign.miniPlayer.controls` (0–1).
- String: `spotifyglass.shader.selected` (must be an installed shader id).

Application is all-or-nothing:

1. Validate the payload shape, keys and every value before writing anything.
2. Snapshot the previous value (or absence) of every target key and snapshot the audio-effects
   settings through the existing DPS snapshot helper.
3. Apply settings through the existing preference setters and load the optional audio preset through
   the existing loader.
4. If any step fails, restore every snapshotted key and the audio snapshot, and return an error.

Preset validation that checks `spotifyglass.shader.selected` uses the shader catalogue owned by the
Workshop catalog (the factory-built adapter receives that catalogue), not a hard-coded shared
catalogue, so isolated/custom shader catalogues validate their own installed shaders. Public
wrapper functions keep the shared catalogue as their default.

Unsupported keys are rejected at validation time. Invalid, incomplete, outdated-version and
incompatible envelopes are rejected before apply. Saving a preset captures the supported settings
currently set (out-of-range/unset values are omitted) and writes a versioned preset envelope.

## Shader render loop and unchanged-frame skip

`SGShaderMetalView` keeps its existing `NSTimer` (common run-loop mode) because the existing
lifecycle, thermal, low-power, paused and Reduce Motion policy is timer-based, and no device
measurement showed that a display link is better for this deployment target and lifecycle.
`CADisplayLink` was investigated and not substituted; the timer comment records that reason.

A minimal unchanged-frame skip was added in `SGShaderMetalView.m`: before submitting a new frame,
the view compares viewport pixels, the frame state blob (`memcmp`) and the shader definition
dictionary with the last submitted frame. If all are unchanged, the frame is skipped; the flag
resets on `refreshShader`, on a new submission, and when `setArtworkImage:` changes the artwork
input (a new cover must render even at a fixed preview time/Reduce Motion). This removes needless
GPU work when paused/reduced-motion inputs are static without changing the existing Prism/fallback
path.

## Diagnostics changes

- `SGProblemReportStore` now rejects report JSON with a boolean `format`, empty `kind`, or an
  invalid `createdAt` (must parse as an ISO-8601 timestamp with or without fractional seconds)
  instead of accepting malformed records.
- `SGDeleteAllProblemReportsInDirectory` deletes every top-level regular non-symlink `.json` file,
  including malformed/oversized reports that do not appear in the list; the public delete-all
  wrapper also clears the stale pending crash flag.
- No upload, telemetry, network or automatic export path was added.

## Extension mechanism

To add a future category:

1. Implement `SGWorkshopContentAdapter` for a new lowercase type id.
2. Validate the payload in `validateContent:error:` and apply through existing Spotium APIs in
   `applyContent:error:`.
3. Optionally implement legacy-format decoding and current-selection lookup.
4. Register the adapter with `[SGWorkshopCatalog.sharedCatalog registerAdapter:adapter]`; if it is a
   first-class category, add its identifier to the content-type enum/mapping and a UI row.

## Provenance and licensing boundaries

- Built-in entries are original Spotium entries under the project's GPL-3.0-or-later license.
- Unknown local attribution stays `"unknown"`. The catalog does not invent authors or licenses.
- The `workshop/` archive remains metadata/research only; no Chroma code, CSS, fonts or media are
  copied, and the app does not read archive files at runtime.
- `scripts/branding-audit.py` has a narrow `workshop/` historical-research exemption for the archive
  (filename and text); the new Workshop source contains no legacy brand names.
