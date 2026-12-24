# Phase 15B Vitrine reuse audit

## Finding

The single `implemented_in_vitrine_reusable` classification in the frozen disposition is
CH-MI-05, Hub, Workshop and settings search/discovery. The vendored Vitrine material does not
provide that feature as an importable module.

The vendored tree is Vitrine/Pixie download infrastructure:

- `vendor/vitrine-pixie/SOURCE.md` records the Vitrine 1.0.0-beta.16 base pinned to commit
  `36d3b38ec39c0b8b696f1d2db026ca9e9939bf14` and says the current source snapshot is Pixie Manager
  v1.4 (the vendored companion engine evolved from Glongq's EeveeSpotifyReincarnated extension,
  ported to Spotify 9.1.90 / Vitrine).
- `vendor/vitrine-pixie/SPOTIUM-INTEGRATION.md` documents the vendored Pixie 1.5 engine copy,
  native download bridge, module contracts and host integration already used by Spotium.

Candidate files checked:

| Path | What it is | Reusable for CH-MI-05? |
| --- | --- | --- |
| `NativeDownloads/src/UI/PlaylistPickerController.m` | Playlist picker and filter | No. It filters playlists; it is not a settings index and has no Hub or Workshop store. |
| `NativeDownloads/src/UI/PixieManagerSettings.m` | Pixie download manager settings | No. It configures downloads, not Mod Settings search. |
| `NativeDownloads/src/UI/PixiePageController.m` | Pixie page controller | No. Download UI shell. |
| `NativeDownloads/src/Playlists/PlaylistRepository.m` | Playlist download repository | No. Download data layer. |

A search of the vendored tree finds no Hub store, Workshop catalog or settings-wide search
module. No new Vitrine code was copied, integrated or relabelled in Phase 15B.

## Compatibility and licensing

The tree is Objective-C and UIKit based, with Spotify private class contracts, target profiles
and the Pixie host bridge. It fits the existing Pixie integration because that bridge is already
present and tested (`harness/pixie/test.sh`: 20 tests OK; `harness/vitrine/test.sh`: 5 tests OK).
It is not a clean dependency for Hub, Workshop or settings search; porting unrelated download UI
would add coupling without satisfying the requirement.

`vendor/vitrine-pixie/LICENSE` is GPL-3.0. `SOURCE.md` records the upstream base, companion
provenance and SHA-256 source manifest. Existing attribution and third-party notices are kept.
Any future reuse must keep that attribution and the GPL-3.0 terms.

## Decision and action taken

Do not integrate the Vitrine download module for CH-MI-05. Instead Phase 15B implemented a small
Spotium-owned settings search index and page:

- `tweak/Sources/Settings/SGSearchIndex.{h,m}` — Foundation-only folding, token matching and
  deterministic ranking.
- `tweak/Sources/App/SettingsSearch.{h,m}` — builds from the shared `modSettingsRootSections`
  builder (including Appearance), walks root rows and nested `SGModPage` sections, groups results
  by page path, opens the owning page (root page for root switches, target page for nested rows).
- `tweak/Sources/App/ModSettings.x` — localized Search all settings row first in the settings parts.
- `harness/phase15b/search_main.m` — 16 host checks pass, plus five settings-search fixture cases
  in `harness/phase14/test_sim.py`.

Hub and Workshop remain blocked by unavailable service contracts and authorization. The frozen
foundation disposition still places CH-MI-05 in the Vitrine bucket; that historical record was
not rewritten.

## Provenance

`outputs/phase15b-feature-status.json` records the audit result for CH-MI-05. Phase 15B adds no
new third-party code, so no notice file change was needed. The repository-wide branding audit
passes (`harness/phase8/test.sh`).
