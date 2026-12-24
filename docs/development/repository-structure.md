# Repository structure

This page maps the current working tree. Paths are relative to the repository root. For the full
inventory with hidden files, generated artifacts and hashes, see the Phase 8 audit
(`outputs/phase8-repository-audit.md`).

```text
.
├── README.md, CONTRIBUTING.md, SECURITY.md, CODE_OF_CONDUCT.md, CHANGELOG.md, COMMERCIAL-USE.md
├── LICENSE (root, GPL-3.0 since Phase 11 — change only with owner approval), CLA.md, AGENTS.md, version.txt
├── tweak/                       Theos tweak project
│   ├── Makefile, control, spotifyglass.plist
│   ├── Sources/
│   │   ├── Core/                logging, prefs, look mode, capability detection, flags, glass helpers, rebinding, view tree
│   │   ├── Headers/             minimal reverse-engineered Spotify headers
│   │   ├── Settings/            SGPage/SGModPage framework
│   │   ├── Shared/              look-independent features (see subsystem map)
│   │   ├── Native/              hooks on Spotify's screens (native look)
│   │   ├── Redesigned/          clean-sheet redesign (Kit, screens, player, lyrics; Liquid Glass on iOS 26+, fallbacks on iOS 18)
│   │   ├── App/                 Mod Settings root, composed pages, About, onboarding, banner
│   │   └── Diagnostics/         debug/FLEX-only diagnostics
│   ├── Resources/               Assets, plists, privacy strings, localized strings
│   └── packages/                generated .deb (ignored)
├── vendor/
│   ├── vitrine-pixie/           GPL-3.0 Pixie 1.5 engine + tools (required, default-on)
│   ├── cloudflare-tunnel/       Rust Quick Tunnel crate (MIT/Apache-2.0; wrapper MIT)
│   ├── audio/                   libbs2b, WDL EEL2 and audio build outputs
│   └── …                        other third-party components (see third-party-components.md)
├── extension/
│   ├── LiveActivity/            iOS 17 widget AppEx
│   ├── OpenSpotify/             Safari extension (SpotifyGlassLinks.appex)
│   └── AppGroups/               App Groups shim dylib source
├── scripts/                     pipeline, verification, generators, validators, install
├── harness/                     host/static tests and simulator harnesses per feature
├── docs/                        maintained documentation (this set), research and historical notes
│   ├── architecture/            this layer's architecture pages (11)
│   ├── development/             developer guides (7)
│   ├── user/                    user guides (7)
│   ├── research/                feature matrix, parity, compatibility, Pixie/Vitrine/Chroma deep dives
│   ├── tweaks.md                original developer guide
│   ├── media/, screenshots/     historical WebP assets (unverified, see README)
│   └── README.md                documentation index
├── outputs/                     phase reports, test results, disposition JSON, reference IPAs
├── icons/                       source icon PNGs (82)
├── plist/                       plist overrides merged by the pipeline
├── .github/workflows/           CI (build-ipa gated, branding, CLA/release-related checks)
└── Developer/                   local signing assets (ignored; do not read or commit)
```

`.gitignore` excludes build outputs (`out/`, `tweak/packages/`, `trees/`, `ipa/`, generated
`SGFlagList.m`, vendor build dirs), signing secrets (`.signing.env`, `*.p12`, `*.mobileprovision`),
and local developer files. Check it before adding generated files.

## Source modules at a glance

`tweak/Sources/Shared/` (look-independent): `AdBlock`, `AIContent`, `AudioEffects`, `Flags`,
`Fonts`, `Gestures`, `Haptics`, `HeadGestures`, `ListeningStats`, `LiveActivity`, `LocalFiles`,
`LockScreenArtwork`, `LockScreenLyrics`, `Lyrics`, `LyricsMeanings`, `LyricsSources`,
`LyricsTranslation`, `Pixie`, `Player`, `Privacy`, `Updates`, `WebPlayer` and related helpers.

`tweak/Sources/Native/`: `Home`, `Library`, `Lyrics`, `Navbar`, `Player`, `Search`, `Settings`,
`Shell`, `Shelf`, `TabBar` and supporting hook/settings files.

`tweak/Sources/Redesigned/`: `Kit` (glass components, design token/flag registration), `Home`,
`Library`, `Lyrics`, `Navbar`, `NowPlayingBar`, `Player`, `Search`, `Shell`, `Shelf`, `TabBar` and
field/settings files. Check the directory listing for the current exact set; files are grouped by
area and `<Area>Fields.x` hold the redesign's flag rows.

`tweak/Sources/Core/` is the base every other layer may import: `SGPrefs`, `SGUIMode`,
`SGFlagForce`, `SGLog`, `SGRebind`, `SGSpotifyBuild`, `SGSpotifySupport`, `SGViewTree`,
`SGGlassKit` helpers, `SGPlaceholder`/shared UI utilities, `SGRestart`, etc.

## Generated vs source-controlled

| Path | Status | How it is produced |
|---|---|---|
| `tweak/Sources/Shared/Flags/SGFlagList.m` | Generated, **ignored** | Scripts from the 9.2.4 flag list; needed for build |
| `tweak/packages/*.deb` | Generated, ignored | `gmake package` |
| `out/`, `trees/`, `ipa/` | Generated, ignored | Pipeline and harness builds (created on demand) |
| `vendor/audio/build/`, `vendor/cloudflare-tunnel/build/` | Generated, ignored | Vendor Makefile / cargo |
| `docs/research/feature-matrix.md` | Generated, **committed by design** | `python3 scripts/generate-feature-matrix.py`; validate with `--check` |
| `docs/research/phase8-progress-log.md` | Maintained log | Written by hand during Phase 8 |
| `outputs/phase8-chroma-disposition.json` | Authoritative data for the feature matrix | 85 IDs, statuses copied unchanged from Phase 7 plus Phase 8 evidence, comparison class, priority and change notes; change only with evidence |
| `outputs/phase7-chroma-disposition.json` | Phase 7 status baseline | Preserved history; its statuses must stay equal to the Phase 8 copy (checked by the validators) |
| `outputs/test-results.md` | Appended record | Test commands/results across phases |
| `icons/*.png` | Source-controlled assets | Some generated from icon sources by `scripts/app-icons.py` during pipeline; do not delete |
| `docs/media/*`, `docs/screenshots/*` | Legacy/unverified assets | Kept locally but excluded from the temporary public repository (`.gitignore`); README labels them historical; Chroma ODS material is indexed separately under `outputs/chroma-*` |
| `outputs/chroma-evidence-index.*`, `outputs/chroma-ods-mapping.json`, `outputs/chroma-*-inventory.csv` | Generated evidence library (Phase 8) | Regenerated read-only from `~/Desktop/Chroma ODS` by `scripts/chroma-evidence-intake.py`; validated by `scripts/validate-chroma-evidence.py` |
| `outputs/chroma-contact-sheets/`, `outputs/chroma-video-frames/` | Generated contact sheets, video frames and strips (local-only, not committed) | Written only under `outputs/` by `scripts/chroma-evidence-intake.py` and, for the frame JPGs and `manifest.json` (schema v2), `scripts/chroma-video-frames.swift`; original archive is never modified |
| `outputs/phase8-chroma-visual-comparison.md`, `outputs/phase8-chroma-functional-comparison.md` | Phase 8 reports | Generated by `scripts/phase8-chroma-reports.py` from the disposition and frame manifest; visual and functional Chroma-to-Spotium comparison with evidence IDs |

## Reference artifacts and evidence

- Reference IPAs stay untouched and read-only in `outputs/` and the workspace (`Spotium-v4-test.ipa`,
  9.1.90, 9.2.8). Their hashes are recorded in the audit/test results.
- Phase 5–7 reports and evidence under `outputs/` and `docs/research/` are preserved and linked
  from [docs/README.md](../README.md) rather than duplicated.
- Chroma ODS material is present outside the repository at `~/Desktop/Chroma ODS/` and is kept
  read-only. Phase 8 indexed 307 screenshots, 31 official website clips (reused by hash from the
  earlier inventory) and 13 stills into `outputs/chroma-evidence-index.json` / `.md`; the
  visual/functional comparisons and contact sheets live under `outputs/`. Screenshots and official
  promotional clips are evidence about Chroma, not Spotium, and do not verify anything on a device.

## Vendored and third-party code

See [Third-party components](../research/third-party-components.md) for licences and attribution.
Key ones: `vendor/vitrine-pixie/` (GPL-3.0, Pixie engine), `vendor/cloudflare-tunnel/`
(MIT/Apache-2.0 Rust engine, MIT wrapper), `vendor/audio/` (libbs2b, WDL EEL2), and other
vendored libraries in `vendor/`. Preserve their licence headers; do not move them into the tweak
sources.

## Reference counts (Phase 8 baseline)

For orientation only; verify with `find`/generated inventories:

- About 370 source files, 94 Logos `.x` files, 3 Swift files in the tweak.
- 85 Chroma feature IDs in `outputs/phase8-chroma-disposition.json` (Phase 7 baseline: `outputs/phase7-chroma-disposition.json`).
- 2,504 flags generated from Spotify 9.2.4 (gitignored source list).
- 82 icon PNGs in `icons/` (73 added, 9 skipped: 4 blank, 5 Chroma-only).
- Version file: `version.txt` = `3.6.2`.

## Related documents

- [Setup](setup.md)
- [Building](building.md)
- [Architecture overview](../architecture/overview.md)
- [Phase 8 repository audit](../../outputs/phase8-repository-audit.md)
