# Phase 20 — Update channel validation

Date: 2026-12-24. Scope: production and development-preview update checks in
`tweak/Sources/App/About/UpdateChannel.{h,m}`, `UpdateParser.{h,m}`, `Update.m`, `UpdatePage.m`,
`UpdateNotice.m` and `App/LookPages.m`, plus live read-only GitHub validation against
`https://github.com/codeboy2012/spotium`.

## Channel isolation design

| Concern | Production build/channel | Development-preview build/channel (`SG_DEVELOPMENT_PREVIEW=1`) |
|---|---|---|
| Endpoint | Existing production endpoint `https://api.github.com/repos/codeboy2012/PwEevee/releases?per_page=20` from `UpdateChannel.h` | Only `https://api.github.com/repos/codeboy2012/spotium/releases?per_page=20` |
| Accepted releases | Valid stable releases only; drafts and prereleases rejected; invalid/missing versions rejected; `.ipa` assets are never selected as update downloads | Only an explicitly marked unstable Spotium development prerelease from `codeboy2012/spotium` with one fully validated expected IPA asset |
| Repository validation | No preview repo accepted; preview policy is a stub in production builds | `html_url` must be exactly `https://github.com/codeboy2012/spotium/releases/tag/<tag>`; release/asset API URLs must be under `https://api.github.com/repos/codeboy2012/spotium/`; download URL must be exactly `https://github.com/codeboy2012/spotium/releases/download/<tag>/<expected-asset>` |
| Preview acceptance rules | Never | `draft == false` (boolean), `prerelease == true` (boolean), tag `vX.Y.Z-dev.N-preview` (N > 0, version `X.Y.Z-dev.N`), body contains `Spotium development preview (unstable)` case-insensitively, exactly one asset with expected name `Spotium-X.Y.Z-dev.N-unstable.ipa`, `state == uploaded`, integer size 1..512 MiB, content type `application/octet-stream`/`application/zip`/`application/x-ios-app`, digest `sha256:<64 hex>`, exact GitHub download URL, optional API URL under the repo assets API |
| Preview rejection reasons | N/A | `missing_draft_flag`, `draft_release`, `missing_prerelease_flag`, `malformed_release` (non-boolean `draft`/`prerelease` in production or preview), `not_prerelease_stable_release`, `missing_version_metadata`, `invalid_version_metadata`, `invalid_repository`, `not_marked_development_preview`, `missing_ipa_asset`, `unexpected_asset`, `malformed_asset`, `malformed_asset_metadata`, `incorrect_asset_name`, `asset_not_uploaded`, `invalid_asset_size`, `invalid_asset_type`, `invalid_asset_digest`, `non_github_download_url`, `invalid_asset_api_url`, `invalid_asset_url`; malformed release/JSON fails closed |
| Labeling | Neutral version text only | `SGUpdateReleaseLabel` / `SGUpdateDisplayVersion` / page headings / notice append `(unstable development preview)`; preview page/notice intro explicitly says unstable development preview from the temporary testing repository; empty state is `no development previews` |
| Cache/state keys | `spotifyglass.update.releases`, `spotifyglass.update.checked`, `spotifyglass.update.told` (unchanged legacy production keys) | `spotifyglass.update.preview.releases`, `spotifyglass.update.preview.checked`, `spotifyglass.update.preview.told` |
| Cached-entry validation | `SGUpdateCacheEntryBelongsToPolicy(entry, production)` rejects entries marked preview/channel preview or with non-stable versions; legacy production entries remain readable; malformed non-boolean `isDevelopmentPreview` values are rejected without crashing | Requires preview channel + boolean preview flag + valid canonical preview version + exact valid preview download URL; malformed flag types rejected; production build stub returns `NO` |
| Version comparison | `SGUpdateVersionIsNewer(version, SG_VERSION)` | `SGUpdatePreviewVersionIsNewer(candidate, current)` compares core X.Y.Z and dev build number; ignores stable comparison |
| Compile separation | `SG_DEVELOPMENT_PREVIEW` defaults to 0; preview parser/helpers are compiled out and production stubs fail closed (`preview_policy_not_compiled`, `NO`/`nil`); single policy owner `SGUpdatePolicyForBuild` selects preview only in a compiled preview build on the production channel configuration and is checked against `SGUpdateChannelIsDevelopmentPreview`; testing/unknown channels still fail closed | Full preview parser compiled only when `SG_DEVELOPMENT_PREVIEW=1`; `SG_DEVELOPMENT_PREVIEW_BUILD` defaults to 1 and is passed as a compile define |
| UI copy in production binary | Preview-only strings are compile-gated out; production build string scan confirms `Spotium development preview (unstable)`, `unstable development preview`, `development preview`, `no development previews`, `temporary testing repository`, `codeboy2012/spotium` and `spotifyglass.update.preview` are absent | Preview build contains marker, unstable label, preview repository and scoped cache key |

HTTP handling (`SGUpdateResponseReleases` / `SGUpdateHandleResponse`) never parses non-200 bodies;
HTTP 403/429 maps to `asked too often`, other failures/malformed bodies map to `check failed`.
A network error path uses `SGUpdateFailureMessage(status)` without exposing raw detail.

## Required test coverage (16 cases)

All cases run against deterministic fixtures using the real compiled Objective-C parser and
`UpdateChannel`; production and preview binaries are compiled separately. Full results:
`harness/phase20/update_policy_main.m` — **53/53 production**, **119/119 development-preview**.

| # | Required case | Result / fixture coverage |
|---:|---|---|
| 1 | Production stable release accepted | PASS — `stable v3.6.2` accepted; notes/date/url/download parsed; IPA asset skipped as download |
| 2 | Production prerelease rejected | PASS — `prerelease=true` rejected (`prerelease_release`), even with a stable-looking tag |
| 3 | Production draft rejected | PASS — `draft=true` rejected (`draft_release`) |
| 4 | Preview stable release handled per documented policy | PASS — `prerelease=false` stable rejected (`not_prerelease_stable_release`); `prerelease=true` with stable tag `v3.6.3` rejected (`invalid_version_metadata`) |
| 5 | Preview prerelease accepted only when explicitly valid | PASS — marked `v3.6.3-dev.2-preview` + valid asset accepted and labelled; missing marker rejected; marker case-insensitive; missing draft/prerelease flags rejected; draft rejected; prerelease with invalid tag rejected |
| 6 | Preview draft rejected | PASS — `draft=true` rejected (`draft_release`) |
| 7 | Missing IPA asset rejected | PASS — empty/missing assets (`missing_ipa_asset`), multiple assets (`unexpected_asset`) |
| 8 | Incorrect asset name rejected | PASS — wrong name (`incorrect_asset_name`) |
| 9 | Invalid version rejected | PASS — missing/empty tag, malformed tag, zero/negative/malformed dev build, non-numeric version rejected (`missing_version_metadata`/`invalid_version_metadata`) |
| 10 | Invalid repository owner/repository rejected | PASS — wrong `html_url`/release `url`/`assets_url`, wrong owner/name, API URL outside repo rejected (`invalid_repository`) |
| 11 | Non-GitHub download URL rejected | PASS — `https://raw.githubusercontent.com/...`, `http://github.com/...`, wrong GitHub path/repo/tag/asset all rejected (`non_github_download_url`/`invalid_repository`/`invalid_asset_url`); exact expected URL required |
| 12 | HTTP 403 rate-limit handling | PASS — `SGUpdateFailureMessage(403)` and `SGUpdateResponseReleases(403, ...)` yield `asked too often`, `nil` releases; 429 also handled |
| 13 | HTTP 404 handling | PASS — non-200 response rejected with `check failed`, no parse; 404 through failure helper |
| 14 | Network failure and malformed JSON handling | PASS — malformed/empty JSON returns `nil` with failure message; `SGUpdateHandleResponse` rejects non-JSON; host fixture covers nil/JSON-object-instead-of-array; network failure path in `Update.m` preserved (no fabricated success) |
| 15 | Preview cache never contaminates production cache | PASS — compiled `cache_probe` production binary reads only `spotifyglass.update.*`; after preview writes, production reads its own value and preview keys absent to production; static entry-policy tests reject preview-marked entries and preview channel entries in production |
| 16 | Production cache never contaminates preview cache | PASS — compiled preview `cache_probe` reads only `spotifyglass.update.preview.*`; production writes to `releases`/`checked`/`told` are invisible to preview; preview rejects unmarked entries and legacy production entries; preview requires valid preview version + download URL |

Post-audit hardening is included in these counts: malformed JSON flag types (`[]`, `{}`, string, `null`) are rejected with `malformed_release` in production and preview-strict handling, cached entries with malformed `isDevelopmentPreview` are rejected without crashing, and non-canonical preview tags/versions (`V...`, missing `v`, leading zeros, oversized numbers) are rejected; accepted preview entries are asserted to pass cache-policy validation. A malformed flag/type fixture is covered in both production and preview builds.

Additional coverage in the same suite: asset state not `uploaded`; invalid sizes (0, negative,
fractional, over 512 MiB, boolean, non-number); disallowed content types; malformed/wrong-length
digest; optional API asset URL outside repo; sorting newest-first by preview version/build and by
stable version; unknown policy fails closed; production build preview stubs fail closed; preview
build policy constants/current version marker; `SGUpdateReleaseLabel` production vs preview;
cache-entry policy validation both ways; missing-region/changelog parser behavior.

## Compiled build checks

| Check | Result |
|---|---|
| `harness/phase20/test_static.py` | **106/106** checks passed |
| `harness/phase20/update_policy_main.m` production compile | **53/53** checks passed |
| `harness/phase20/update_policy_main.m` preview compile (`-DSG_DEVELOPMENT_PREVIEW=1 -DSG_VERSION=\"3.6.2\" -DSG_DEVELOPMENT_PREVIEW_BUILD=1`) | **119/119** checks passed |
| Compiled cache/state isolation probe (production + preview binaries; `releases`, `checked`, `told`) | **PASS** — cross-namespace reads return absent, each binary preserves its own value |
| Phase 19 update parser (`harness/phase19/test.sh`) | **51/51** production + **51/51** preview-build checks |
| Phase 19 static | **119/119** checks passed |
| Phase 14 channel boundary host compiles (production, testing, testing+resources, unknown, preview) | **PASS** (see `phase20-test-results.md`) |
| Production arm64 tweak build string scan | **PASS** — preview marker/label/repo/cache key absent from `tweak/.theos/obj/spotifyglass.dylib` |
| Development-preview IPA arm64 dylib scan | **PASS** — preview marker `Spotium development preview (unstable)`, `(unstable development preview)`, `codeboy2012/spotium`, `spotifyglass.update.preview` and dynamic warning template present; preview endpoint string present |

## Live GitHub validation

Pre-existing temporary prerelease inspected before any change:

- id `495732370`, tag `v3.6.2-dev.1-preview`, name `Spotium 3.6.2 Development Preview (unstable, temporary repository)`, `draft=false`, `prerelease=true`, `assets=[]`, target `main`.
- `/repos/codeboy2012/spotium/releases/latest` returned **HTTP 404**.
- Repository is `codeboy2012/spotium`, homepage `https://spotium.dpdns.org/`, temporary development/testing description; no stable releases; no IPA or other asset published.

Safe update made to that existing prerelease only: authenticated GitHub API `PATCH` on release id
`495732370` changed only its `body` to include the exact temporary-repository notice and the marker
`Spotium development preview (unstable)`, retaining the temporary-repository explanation, development
warning, no-asset statement and website. Response: HTTP 200, same id/tag, `draft=false`,
`prerelease=true`, `assets=0`, marker present, notice present. No duplicate release was created; no
tag, draft state, prerelease state or asset was changed; no IPA was uploaded.

Decision not to upload the development IPA: the artifact is a 157 MB proprietary Spotify-derived
IPA, ad-hoc/testing signed with no distribution profile, built from a temporary repository with no
redistribution authorization for Spotify binaries. Uploading it publicly merely to make a live
update test pass would be inappropriate. No artifact was attached.

Live verification command: read-only `harness/phase20/live_update_check.py` using authenticated
GitHub API (token from `git credential fill`, never printed) and the real compiled parser binaries.
Result: **15/15 checks passed**:

- releases list endpoint HTTP 200; 1 release total, 0 stable, 1 prerelease/development; `v3.6.2-dev.1-preview prerelease=True draft=False assets=0`.
- Compiled preview parser output:
  `policy=development-preview current=3.6.2-dev.1 valid=1 offered=0`
  `diagnostic tag=v3.6.2-dev.1-preview version=3.6.2-dev.1 valid=0 offered=0 reason=missing_ipa_asset expected=Spotium-3.6.2-dev.1-unstable.ipa asset=(none)`
- Compiled production parser output:
  `policy=production current=(none) valid=1 offered=0`
  `diagnostic tag=v3.6.2-dev.1-preview version= valid=0 offered=0 reason=prerelease_release expected=(none) asset=(none)`
- Preview parser discovers the live prerelease and computes the exact expected IPA asset name, but
  rejects it as `missing_ipa_asset` and offers nothing. Production parser offers 0 releases and
  never exposes the preview. `/releases/latest` stays 404. Repository identity/website/description
  pass.
- Live prerelease body carries the exact temporary notice and marker; no IPA or asset is published.

Phase 19 live check also re-run against the updated body: **8/8** passed (`valid=1 stable=0`, latest
404, no IPA). The live limitation is explicit: the live release has no asset, so asset acceptance
and download eligibility are validated against deterministic controlled fixtures, not a live
download. No download was performed or claimed.

## Production binary scan detail

Production tweak built with `THEOS="$HOME/theos" env -u MAKELEVEL gmake -C tweak clean package
SG_DEVELOPMENT_PREVIEW=0` (exit 0), leaving `tweak/.theos/obj/spotifyglass.dylib` (arm64,
9,347,888 bytes, SHA-256 `ebfa4d81bbd78e630abe40041b99a623df2e450aa625b39b6fedb10e226f159c`)
in place. The production endpoint (`api.github.com/repos/codeboy2012/PwEevee/releases?per_page=20`)
is present (1 match). `strings` scan of that binary:

| String | Production dylib |
|---|---|
| `Spotium development preview (unstable)` | ABSENT |
| `unstable development preview` | ABSENT |
| `development preview` | ABSENT |
| `no development previews` | ABSENT |
| `temporary testing repository` | ABSENT |
| `codeboy2012/spotium` | ABSENT |
| `spotifyglass.update.preview` | ABSENT |

The production endpoint remains owned by `UpdateChannel.h` (verified by Phase 20 static checks);
the production runtime package is built without preview parser code. The preview IPA contains the
preview strings and scoped cache keys (verified above) as expected.

## Limitations

- No live asset exists, so there is no live asset acceptance or download test; this is reported
  honestly and covered only by fixtures.
- No in-Spotify URLSession/UI check ran on a device; host/live tests exercise the compiled parser
  and request-boundary logic, not Spotify's runtime UI.
- Production endpoint behavior relies on the existing production API contract; no production
  stable release was fetched or modified in Phase 20.
