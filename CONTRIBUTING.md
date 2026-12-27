# Contributing to Spotium

Thanks for helping. Spotium is a Theos tweak (Objective-C + Logos) injected into a decrypted
Spotify iOS IPA that a builder supplies locally. It has a strict layer structure and an honesty
rule about testing. You do **not** need AI-agent documentation to contribute.

Start with the [documentation hub](docs/README.md) and
[developer setup](docs/detailed/development/setup.md), then read
[adding a feature](docs/detailed/development/adding-a-feature.md),
[architecture overview](docs/detailed/architecture/overview.md) and
[testing](docs/detailed/development/testing.md). AI coding agents should start at
[AGENTS.md](AGENTS.md) instead.

## Non-negotiable rules

- **Target Spotify 9.2.4.** Spotify 9.2.8 is unsupported and fail-closed; 9.1.90 is a historical
  reference only. Do not claim other versions work without evidence, and do not treat a class,
  selector or flag appearing in a binary as runtime verification.
- **Pixie Download Manager 1.5 is required and on by default.** Do not add a second download
  engine. Keep `--no-pixie` / `PIXIE=0` as a diagnostic-only escape hatch; its output is named
  `*-nopixie-DIAGNOSTIC.ipa`.
- **Never rewrite shared history.** Do not reset, rebase, squash, force-push, delete branches or
  change remotes without explicit owner instruction. The only authorized push remote is `spotium`.
- **Do not edit the root `LICENSE`, [NOTICE.md](NOTICE.md) or remove third-party
  attribution/licence notices.** New contributions are accepted under the [CLA](CLA.md) and
  distributed under the root GPL-3.0 terms unless a file states another licence. Spotium is the
  authorized successor to PwEevee, but the additional permission covers only eligible PwEevee
  code where `codeboy2012` holds the necessary rights; third-party components keep their own
  licences. See [NOTICE.md](NOTICE.md) and [COMMERCIAL-USE.md](COMMERCIAL-USE.md).
- **Do not touch reference IPAs, signing secrets or certificates.** Reference IPAs are read-only
  evidence. Never commit `.signing.env`, `.p12`, `.mobileprovision` or anything under
  `Developer/`. The ignored `.signing.env` and `Developer/` must stay private.
- **No fabricated verification.** Source code, host tests, a static check, a compiled package or
  a simulator harness does not prove on-device behaviour. Say what you actually ran and what
  remains unverified. No feature is currently verified on a physical device.
- **Do not weaken the v4 foundation gate.** `scripts/verify-foundation.py` runs first in the
  canonical IPA pipeline and currently refuses clean Spotify 9.2.4 input because no authorized,
  buildable Chroma 9.2.4 foundation is available (32/77 complete, 45 unmet). The explicit
  `--development-preview` flag builds an unsigned development-preview (alpha) IPA for local
  testing; it is not an ordinary installation route and publishes nothing.
- **Do not delete existing functionality to simplify architecture or documentation.**

## Layers and code conventions

Imports run one way: `Core <- Settings <- Shared <- Native | Redesigned <- App`. Native and
Redesigned never import each other. `sh scripts/check-layers.sh` runs before every tweak build and
fails on a violation. Put behaviour shared by both looks in `Shared/`; put screen-specific code in
`Native/` or `Redesigned/` under its own names (`SG…` native, `SGR…` redesign) and its own keys.

- Every `%ctor` in `Native/` starts with `if (!SGNativeUI()) return;` and every `%ctor` in
  `Redesigned/` with `if (!SGRedesignedUI()) return;`. The only exception is flag registration in
  `Redesigned/*Field.x` and `Kit/SGRGlassDesign.x`, which registers forcers before the look gate so
  settings rows can show locked flags; `%init` still runs only after the gate.
- New preference keys start with `spotifyglass.` (redesign-only keys with
  `spotifyglass.redesign.`) and include the new feature's values. Read keys with `SGFlag`,
  `SGEnabled`, `SGHidden`, `SGInt` from `Core/SGPrefs.h`. A setting read at launch needs the
  restart note; state clearly if it applies immediately. Document new keys in
  [settings reference](docs/guides/settings-reference.md).
- A feature lives in its own directory: `<Feature>.h` for keys and public functions, one
  `.x`/`.m` hook file per screen or mechanism with its own `%ctor`, `<Feature>Settings.m` for its
  settings rows, and testable model code in a plain `.m` file.
- Use the existing settings framework (`Settings/SGModPage.h`) instead of hand-built controllers.
  Prove private Spotify classes and selectors against a recorded view tree or the binary first.
- Keep `.editorconfig` style: UTF-8, LF, final newline, trimmed trailing spaces, 4-space indent
  (tabs in Makefiles, 2 spaces in JSON/YAML). Match the surrounding file's style.
- Preserve attribution headers on GPL-3.0 derived files (Pixie/Vitrine and other upstream code).

## Development workflow

1. Set up the environment: [docs/detailed/development/setup.md](docs/detailed/development/setup.md).
2. Make a focused change. Prefer editing existing files. Do not refactor unrelated code.
3. Build the tweak: `cd tweak && THEOS=$HOME/theos env -u MAKELEVEL gmake clean package`.
   Full IPA pipeline builds are currently blocked by the foundation gate; see
   [docs/detailed/development/building.md](docs/detailed/development/building.md) and
   [release workflow](agents/workflows/releases.md) if you are a maintainer.
4. Add or update a focused test where behaviour can be tested without a device. Existing harnesses
   are listed in [docs/detailed/development/testing.md](docs/detailed/development/testing.md).
5. Run the checks that cover your change, plus:
   ```sh
   sh scripts/check-layers.sh
   sh harness/phase7/test.sh
   sh harness/pixie/test.sh
   sh harness/vitrine/test.sh
   python3 scripts/branding-audit.py --quiet
   python3 scripts/validate-docs.py
   ```
6. Update documentation when paths, keys, commands, statuses or verification claims change. If a
   feature status changes, update the disposition data and run
   `python3 scripts/generate-feature-matrix.py`; do not edit
   `docs/detailed/verification/feature-matrix.md` by hand.
7. Record failed commands and pre-existing failures honestly; do not skip or weaken a test to make
   a change pass.

## Testing expectations

- Host-only logic (pure Foundation helpers, parsers, stores) should be testable in a macOS harness
  under `harness/`.
- Swift/ObjC compile coverage comes from the Theos package build. Simulator harnesses exist for
  UI/audio/state pieces; they are not a substitute for device testing and use fixtures for
  Spotify/network/engine dependencies.
- Real-device status belongs in the relevant checklist/report. Do not mark a feature verified
  without a recorded device test (device, iOS version, IPA/package hash, steps, result, log).
- Known pre-existing harness failures are recorded in
  [outputs/test-results.md](outputs/test-results.md) (for example `harness/icons` stale fixture,
  `harness/morph` hard-coded path, `harness/player` and `harness/update` link errors). Do not hide
  them.

## Pull requests

- Tick the CLA box in the pull request description
  (`I agree to the [Contributor License Agreement](CLA.md)`). See [CLA.md](CLA.md). The CLA check
  workflow records acceptance; if it does not run on this temporary repository, state your CLA
  acceptance in the PR.
- Describe what changed and why, list the exact checks you ran with results, and list what remains
  unverified (especially device/runtime behaviour).
- Keep changes inside the layers, include tests where possible, and update the affected docs.
- Do not include build outputs (`out/`, `tweak/packages/`, generated `SGFlagList.m`), reference
  IPAs, screenshots without provenance, credentials or signing profiles.
- Do not mix unrelated refactors, branding changes or licence changes into a feature pull request.
- Do not claim Chroma parity or Spotify version support from static evidence.

## Documentation

The documentation index is [docs/README.md](docs/README.md). User guidance lives in `docs/`;
engineering detail lives in `docs/detailed/`; agent workflows live in `agents/`. The future
PwEevee → Spotium repository rename, `main`/`testing` branch layout and history-preservation rules
are planned in [repository-transition.md](docs/detailed/development/repository-transition.md); that
migration has not been performed and is not part of ordinary contribution work. Use exact file
paths, real commands and verified values. Mark unknown or unverified items explicitly. Run
`python3 scripts/validate-docs.py` and `python3 scripts/branding-audit.py --quiet` before opening a
pull request. Documentation is shipped in the repository, not in the tweak, but it must stay
honest and grounded in source.

## Reporting bugs and security issues

GitHub Issues is enabled on the temporary repository with structured
[bug report](https://github.com/codeboy2012/spotium/issues/new?template=bug_report.yml) and
[feature request](https://github.com/codeboy2012/spotium/issues/new?template=feature_request.yml)
forms. You can also email **codeboy2012@spotium.dpdns.org**. Include your device model, iOS
version, Spotify version, Spotium version and development-preview build number when applicable,
and clear reproduction steps. Report reproducible problems, crashes, broken settings, update
problems and regressions. Do not include private account data; attach diagnostics only if you
choose, after checking them for private data. Installing Spotium does not automatically send
diagnostics. For security issues, follow [SECURITY.md](SECURITY.md) and report privately by email
only. All participants follow [CODE_OF_CONDUCT.md](CODE_OF_CONDUCT.md).
