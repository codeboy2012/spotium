# Phase 14 — Temporary testing repository integration audit

Date: 23 December 2026. Temporary repository: `https://github.com/codeboy2012/spotium`.

This audit covers the complete working tree (`tweak/`, `scripts/`, `harness/`, `docs/`,
`.github/`, `README.md`, build configuration and update UI). It records what was found, what was
changed, how production is isolated from testing, and the exact future migration.

## 1. What was inspected and how

Commands used (read-only):

```sh
git remote -v
git branch --show-current && git rev-parse HEAD
grep -rn "codeboy2012/spotium\|codeboy2012/Spotium\|github.com/codeboy2012" tweak/Sources tweak/Makefile scripts .github README.md
grep -rn "github.com\|raw.githubusercontent\|api.github" tweak/Sources scripts .github/workflows
git ls-remote https://github.com/codeboy2012/spotium.git HEAD
```

Result of `git ls-remote`: exit 0, no refs printed. That is consistent with an empty/uninitialised
or non-public repository and does not prove visibility, branches, releases, Actions state or fork
setting. `gh` is not available in this environment; GitHub web/API settings were **not** inspected
or changed. No repository was created, renamed, deleted, pushed to, or altered; no remote was
changed; no workflow, release or IPA was published.

Baseline Git state (unchanged):

- Branch `main`, HEAD `031be5df5f3bf26ee40dfbaf43b6d5c4eaed1716`.
- Remotes: `pweevee` → `https://github.com/codeboy2012/PwEevee.git`,
  `spotium` → `https://github.com/codeboy2012/Spotium.git`,
  `upstream` → `https://github.com/skopevoj/spoti.pw.git`.
- History, LICENSE, NOTICE, attribution and prior reports preserved; this pass made no commit,
  push, tag, reset or publish.

## 2. Repository reference inventory

| Area | Location | Reference found | Assessment / Phase 14 action |
|---|---|---|---|
| Production update check | `tweak/Sources/App/About/Update.m` (`SGUpdateURL`), `About/UpdateChannel.h` (`SG_UPDATE_CHANNEL_PRODUCTION_URL`), `About/UpdateChannel.m` | `https://api.github.com/repos/codeboy2012/PwEevee/releases?per_page=20` | Production update source remains PwEevee; the literal now has one owner in `UpdateChannel.h`. `SGUpdateReleases`, `SGUpdateVersion`, `SGUpdateStatus` and `SGCheckForUpdate` fail closed in testing and unknown builds; status is `"disabled in testing build"` and no endpoint is returned. Fixed the error path to clear `sg_running` so a failed check can retry. |
| Testing resource base | `tweak/Sources/App/About/UpdateChannel.m` (`kTestingResourcesBase`) | `https://raw.githubusercontent.com/codeboy2012/spotium/main/` | **Only** temporary-repository reference in product source. Compiled in **only** when `SG_UPDATE_CHANNEL=testing` and `SG_ENABLE_TESTING_RESOURCES=1`; otherwise the literal is absent from the built binary. Returned only when the compiled channel is testing; production/default builds always return `nil`. |
| Build flags | `tweak/Makefile` | `SG_UPDATE_CHANNEL ?= production`, `SG_ENABLE_TESTING_RESOURCES ?= 0` passed as `-D` flags | Explicit build-time boundary. Unknown/empty channel compiles to the `unknown` channel, which fails closed (no update checks, no endpoint, no testing base). Production (`production`) is the default. No production target enables the testing flags. |
| Update UI | `tweak/Sources/App/LookPages.m` (Updates page), `Outputs` via `Update.m` | Uses `SGUpdateChannelAllowsUpdateChecks()` | Testing builds hide **Auto check** and show a testing-channel note; production UI unchanged. |
| Update notice / status helpers | `tweak/Sources/App/About/Update.m` (`SGUpdateStatus`, `SGCheckForUpdate`, `SGUpdateReleases`, `SGUpdateVersion`) | Production PwEevee endpoint | Testing build returns `"disabled in testing build"` and `nil`; no temporary manifest, testing build or metadata is considered an official release. |
| Production repository links | `tweak/Sources/Settings/SGPageStyle.m` (`SGRepoURL`), `App/About/Signing.m` (`SGSigningHelpURL`), `Shared/LyricsSources/LrcLib.m` (User-Agent), `App/About/Licenses.m` | `https://github.com/codeboy2012/PwEevee` (and unrelated upstream license URLs) | Stay production (PwEevee). Not used for update checks or test resources. |
| Pixie build-instructions link | `tweak/Sources/Shared/Pixie/PixieSettings.m` | Previously `https://github.com/codeboy2012/Spotium` | GitHub repository names are case-insensitive, so the link could resolve to the temporary `spotium` repository. **Changed to `https://github.com/codeboy2012/PwEevee`**, matching the app's production repository links. No test may point production UI at temporary content. |
| Pixie engine download | `scripts/pipeline.sh`, vendored Pixie pipeline | Authorized Pixie 1.5 source/engine pipeline | Not dependent on the temporary repository and not changed. |
| Existing GitHub workflows | `.github/workflows/build-ipa.yml`, `.github/workflows/cla.yml` | Existing workflow files guarded by the current repository context / PwEevee; no hardcoded temporary repo | No workflow was added or enabled. Repository setting **Actions must stay disabled**; nothing in Spotium requires Actions or forking. Do not enable either, and do not add Actions-based releases/distribution. |
| Releases / test IPAs | `scripts/pipeline.sh`, `packaging`, `outputs/Spotium-v4-test.ipa` | Local build output only; no release workflow points at testing repo | No test IPA was uploaded, released or distributed. `outputs/Spotium-v4-test.ipa` is a pre-existing local output, rejected by the foundation gate as not a valid Chroma foundation. |
| Installer / provider configuration | Build scripts and packaging | No temporary-repository URLs | No installer, provisioning profile or auto-install path references the temporary repository. No automatic installation of test builds was added. |
| Docs / historical records | `README.md`, `docs/`, `outputs/` | README documents the existing remotes (`PwEevee`, `Spotium`, upstream); prior reports mention Chroma/PwEevee history | Preserved. Docs tooling/historical reports are not product runtime. README should note the temporary-repository boundary and migration if maintained docs are updated. |
| Other external URLs in source | `AutoEq.m`, `AudioEffectsPage.m`, `Licenses.m` | AutoEq, libbs2b, WDL, GitHub API commit-link parsing | Unrelated to the temporary repository; unchanged. |

Post-change static result:

```sh
grep -rn "codeboy2012/spotium\|codeboy2012/Spotium" tweak/Sources tweak/Makefile scripts .github README.md
```

Matches only `tweak/Sources/App/About/UpdateChannel.m` (the compile-time-gated testing literal)
and `README.md` (historical remote documentation). `tweak/Sources` production compilation excludes
the literal unless both testing flags are set.

## 3. Channel boundary and fail-safe behavior

`tweak/Sources/App/About/UpdateChannel.h/.m`:

- `SGUpdateChannelCompiled()` derives the channel from the compile-time string (`production` by
  default) and returns `production` only for the exact value `production`,
  `testing` only for `testing`, and `unknown` for any other/empty value. Unknown builds fail closed.
- `SGUpdateChannelAllowsUpdateChecks()` is true only when the compiled channel is `production`;
  testing and unknown builds are false.
- `SGUpdateChannelUpdateURL()` returns `nil` in testing builds; production returns the PwEevee
  releases endpoint.
- `SGUpdateChannelTestingResourceBaseURL()` returns the raw testing base only when the compiled
  channel is testing **and** `SG_ENABLE_TESTING_RESOURCES` is non-zero at compile time; in every
  other build the URL literal is not compiled in and the function returns `nil`.

Host verification (`sh harness/phase14/test.sh` builds and runs 4 host binaries; 51 helper checks
total, all passed):

| Build configuration | `SGUpdateChannelIsTesting()` | Update checks allowed | `SGUpdateChannelUpdateURL()` | Testing resource base |
|---|---|---|---|---|
| default / production | false | true | PwEevee releases URL | nil |
| `SG_UPDATE_CHANNEL=testing` | true | false | nil | nil |
| `SG_UPDATE_CHANNEL=testing SG_ENABLE_TESTING_RESOURCES=1` | true | false | nil | `https://raw.githubusercontent.com/codeboy2012/spotium/main/` |
| `SG_UPDATE_CHANNEL=unknown` | false | false | nil | nil |

No production code path checks, downloads, parses or displays testing metadata as a release. No
automatic installation of test builds exists. No GitHub Actions or forking capability is required
or used.

## 4. Repository settings to confirm manually (not changed here)

Because this environment cannot sign in to GitHub or call the GitHub API (`gh` unavailable) and the
task forbids creating or changing repository content/settings without authorization, confirm in
GitHub's web UI while the repository is used:

1. Repository is **public** while testing resources are needed.
2. **Settings → Actions → General: Actions disabled** (no Actions-based builds, releases or
   distribution; no new workflows).
3. **Settings → General → Features: Allow forking unchecked** (forking disabled; cloning remains
   possible for public repositories).
4. **No Releases** and no test IPAs uploaded; source only.
5. No production update metadata or official-looking releases published there.

## 5. Future release migration (exact steps)

Required when Spotium v4 officially launches:

1. **Establish the official repository** under the final Spotium/v4 identity with the intended
   account/organization and licensing.
2. **Transfer the intended source/history without destroying existing Git history.** Add the
   official repository as a new remote, push the existing history (no force, no rebase, no
   squash, no reset). Keep existing remotes `pweevee`, `spotium`, `upstream` and their history
   intact until the owner explicitly retires them; never rewrite existing history.
3. **Update production repository identifiers:** replace `codeboy2012/PwEevee` in
   `App/About/UpdateChannel.m` (`kProductionReleasesURL`), `App/About/Update.m` (`SGUpdateURL`),
   `Settings/SGPageStyle.m` (`SGRepoURL`), `App/About/Signing.m` (`SGSigningHelpURL`),
   `Shared/LyricsSources/LrcLib.m` User-Agent and `Shared/Pixie/PixieSettings.m` link with the
   official repository identifiers; update README/docs links and remote documentation.
4. **Update update manifests and endpoints:** point production update checks at the official
   repository's signed/attested release metadata; do not point production at any temporary
   repository; do not enable automatic install of test builds.
5. **Remove temporary repository references from production code:** delete
   `kTestingResourcesBase` and the testing-channel branch from shipped production source (or move
   the testing channel to a separate non-shipping build branch), remove `SG_UPDATE_CHANNEL` /
   `SG_ENABLE_TESTING_RESOURCES` testing hooks from production targets, and remove temporary
   repository mentions from maintained docs and tests that ship.
6. **Verify isolation again:** rerun `sh harness/phase14/test.sh` (all four channel
   configurations), `python3 scripts/branding-audit.py --self-test`,
   `python3 scripts/branding-audit.py --quiet`, documentation validation, feature-matrix check and
   the full regression suite; grep the production sources/build product for temporary repository
   strings; confirm no production path checks/downloads temporary resources and that testing
   builds still fail closed.
7. **Remove the temporary repository only when explicitly authorized** by the owner after the
   official repository, update channel and tests are verified. Phase 14 does **not** delete,
   rename, transfer, push to or modify `codeboy2012/spotium`.

## 6. Remaining risks / open items

- Actual GitHub state of `codeboy2012/spotium` (existence, visibility, branches, releases, Actions,
  forking) could not be verified from this machine; manual web verification is listed above.
- The existing local remote named `spotium` (`https://github.com/codeboy2012/Spotium.git`) is
  case-insensitively the same GitHub repository name as the temporary `codeboy2012/spotium`. It was
  left unchanged per preservation rules; avoid pushing this workspace's `spotium` remote while the
  testing repository is in controlled use, and resolve remotes explicitly during step 2 of the
  migration.
- `.github/workflows/` exists from earlier history. It was not modified or enabled, and no new
  workflow was added; repository Actions must remain disabled.
- The temporary testing resource base is retained only behind the explicit dual build flags and
  is not compiled into default/production builds. Tests assert production returns nil.
