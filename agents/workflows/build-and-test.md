# Workflow: build and test

The full command reference is [docs/detailed/development/building.md](../../docs/detailed/development/building.md)
and [testing.md](../../docs/detailed/development/testing.md). This page is the agent's selection
guide. Use background processes for long or interactive commands and check their logs.

## Baseline checks for code changes

```sh
sh scripts/check-layers.sh
cd tweak && THEOS="$HOME/theos" env -u MAKELEVEL gmake clean package
```

The tweak package build gives compile coverage; it is not runtime or device evidence. A full
`scripts/pipeline.sh <clean-9.2.4.ipa>` run is blocked by the fail-closed foundation gate unless
the explicit `--development-preview` path is used in an authorized environment with a clean
decrypted 9.2.4 input.

## Pick focused tests

| Change area | Typical focused checks |
|---|---|
| Hook/static contracts, update channel, settings | static harnesses such as `python3 harness/phase19/test_static.py`, `harness/phase20/test_static.py`, `harness/phase21/test_static.py` |
| Docs and README | `python3 scripts/validate-docs.py`, `python3 scripts/branding-audit.py --quiet`, `sh harness/phase8/test.sh` |
| Settings/workshop/UI pages | `harness/phase14` simulator tests (requires a booted iOS Simulator); `sh harness/phase18/test.sh` needs a booted simulator for its real-device-free simulator phase |
| Layout/imports | `sh scripts/check-layers.sh` |
| Foundation gate | `python3 scripts/verify-foundation.py <ipa> --mode identify` / `--mode v4 --json`; do not change expected fail-closed behaviour |
| Feature matrix | `python3 scripts/generate-feature-matrix.py --check` |
| Production integration / parity | `python3 harness/integration/test_production_integration.py` or `sh harness/integration/test.sh` (static, compiled dylib symbols/strings, evidence paths and parity-matrix schema/honesty); after source edits rebuild `tweak` first so the compiled checks read current objects |
| Branding | `python3 scripts/branding-audit.py --self-test` and `--quiet` |
| Licensing consistency | `python3 harness/phase11/test_phase11.py` (needs the clean IPA only for the skipped-by-default gate test) |

Do not run the entire expensive suite for small changes. Run the suites that exercise the changed
logic or contract, then report the exact commands and exit status. If a harness cannot run (for
example no booted simulator, no signing identity, no reference IPA), say so; never weaken it.

## Simulator harnesses

- Host architecture must match the simulator slice: the harness build scripts choose
  `uname -m`; the installed simulator runtime is iPhone 16e iOS 26.3 (the booted iPhone 16e simulator
  on the owner's machine).
- Simulator results are harness evidence, not Spotify runtime or physical-device evidence.
- For captures and cleanup, follow [procedures/simulator-media.md](../procedures/simulator-media.md).
  Temporary captures and build products stay in the system temp folder and must not be committed.

## Reporting

State:

- what you ran and the exit status;
- any pre-existing failures or skipped checks and their reason;
- what remains unverified (usually Spotify 9.2.4 runtime and physical-device behaviour);
- what you could not check, and what the user should check manually.
