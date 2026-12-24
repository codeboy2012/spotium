# Phase 10 — unified pipeline verification

Date: 22 December 2026. Host/static verification only. The canonical pipeline is still blocked at
the 9.2.4 foundation gate; no canonical IPA was produced. This report records the new verifier and
preflight stages, their integration, real/synthetic results and limits.

## 1. New verification stage

`scripts/verify-ipa.py` is a read-only post-build verifier. It accepts an IPA path and optional
`--expected-arch` (default `arm64`), `--expected-bundle-id` (default `com.spotify.client`),
`--require-pixie` (default) or `--no-pixie`, `--overlay-plist`, `--report PATH` and `--json`.
It writes a JSON/text report and does not modify the IPA.

Checks (29 checks in the current normal-build run):

| Area | Check IDs | Pass condition |
|---|---|---|
| Archive | `archive.readable`, `archive.integrity`, `archive.paths`, `archive.structure` | readable ZIP; all entries pass CRC and are unique; no absolute, `..` or backslash paths; exactly one `Payload/*.app/Info.plist` |
| Identity | `plist.info`, `app.bundle_id`, `app.version`, `app.build`, `plist.overlay` | dictionary with non-empty identity/version fields; expected bundle ID; 9.2.4 PASS, 9.1.90 `NOT_VERIFIABLE`, other FAIL; expected overlay keys match `plist/liquid-glass.plist` |
| Main executable | `main.executable`, `main.architectures`, `main.load.spotifyglass`, `main.load.appgroups` | valid Mach-O, expected architecture, loads tweak and App Groups dylibs |
| Tweak | `tweak.spotifyglass`, `tweak.appgroups` | expected arm64 dylibs; App Groups `LC_ID_DYLIB` is `@rpath/SpotifyGlassAppGroups.dylib` |
| Extensions | `extension.IntentsExtension`, `extension.NotificationContentExtension`, `extension.NotificationServiceExtension`, `extension.WidgetExtension`, `extension.SpotifyGlassLiveActivity`, `extension.SpotifyGlassLinks`, `extension.SpotifyGlassLinks.resources`, `widget.load.appgroups`, `metadata.appintents` | expected bundle IDs, executables, extension points, architectures, Live Activity version/build and metadata, Links resources, App Intents metadata for host and Live Activity, widget loads App Groups |
| Entitlements | `entitlements.main`, `entitlements.widget` | embedded signing entitlements and App Groups match the pipeline contract (main: all three required groups plus required entitlements; widget: widget group; application identifier suffix). Unsigned binaries or an absent entitlements slot are `NOT_VERIFIABLE`; malformed code signatures/plists are `FAIL` |
| Pixie | `pixie.engine`, `pixie.injection`, `pixie.notices` | `SpotifyAudioProbe.dylib` present with expected arch, loaded by main, and notices with stb_vorbis/GPL-3.0 text. `--no-pixie` marks these `NOT_APPLICABLE`; normal builds require them |

Status model in `scripts/sg_verify_common.py`: `PASS`, `FAIL`, `BLOCKED`, `NOT_APPLICABLE` and
`NOT_VERIFIABLE`. Overall severity is `FAIL > BLOCKED > NOT_VERIFIABLE > PASS`; `NOT_APPLICABLE`
checks do not fail the run. Exit codes: `0` PASS, `1` FAIL, `3` BLOCKED, `4` NOT_VERIFIABLE. An
unchecked property is never reported as PASS. Archive read/CRC/encryption errors (including a
damaged or encrypted `Info.plist`) are captured as FAIL checks, so the verifier always emits its
JSON/text report without a traceback. The shared helper also parses thin/fat 64/32-bit Mach-O load
commands, embedded code-signature entitlement blobs (XML plist) and BSD/GNU static archives
(including `#1/N` extended names).

## 2. Pre-build architecture validation

`scripts/verify-preflight.py <ipa>` checks, before compilation/packaging:

- host is Darwin on `arm64` or `x86_64`;
- required tools: `python3`, `gmake`, `ldid`, `dpkg-deb`, `cyan`, `unzip`, `plutil`, `xcrun`,
  `codesign`, plus `swiftc` (required for the Live Activity extension; missing `swiftc` is FAIL);
- one concrete iPhoneOS SDK path: Xcode's SDK is used when its version is 26+; otherwise the newest
  26+ SDK under `$THEOS/sdks` (version read from `SDKSettings.plist` or the directory name) is
  selected. A real clang compile-and-link probe for an `arm64-apple-ios16.0` dynamic library runs
  against that exact path with `-isysroot`; absent or older SDKs FAIL;
- target IPA is readable, bundle ID matches, version is 9.2.4 (`9.1.90` is `NOT_VERIFIABLE`, other
  versions FAIL), main executable contains the expected architecture;
- tweak Makefile, overlay plist, OpenSpotify and Live Activity inputs exist;
- `vendor/audio/build/ios/libsgaudio.a` and
  `vendor/cloudflare-tunnel/build/ios/libspotium_cloudflare_tunnel.a` exist and contain the
  expected architecture using the shared archive parser. Present libraries must be readable and
  contain the expected architecture (otherwise FAIL). When a library is absent, its build
  prerequisites are checked (audio: `xcrun --sdk iphoneos --find clang` and `libtool`;
  cloudflare-tunnel: `cargo`, Rust 1.86+ and the `aarch64-apple-ios` target/standard library):
  missing prerequisites FAIL; only when they are present is the absent library reported
  `NOT_APPLICABLE` (the tweak build creates it);
- with Pixie required: vendored Pixie 1.5 sources/tools/license and host verifiers exist, and
  `select_target.py` produces a JSON target profile for the IPA (exit 3 is `BLOCKED`, other failure
  is `FAIL`; `--no-pixie` marks Pixie prerequisite/profile checks `NOT_APPLICABLE`). The profile
  must be a non-empty JSON object with non-empty `id`, `spotify_version`, `spotify_build`,
  `uuid` (32 lowercase hex), `pixie_version`, `native` object and `groups` object, and its version
  and build must match the inspected IPA; an empty or mismatched profile is FAIL.

It does not compile the tweak or modify the IPA; its compiler probe uses a temporary directory.

## 3. Pipeline integration

`scripts/pipeline.sh` keeps the existing 9.2.4 foundation gate unchanged and adds:

1. `verify-preflight.py` inside the read-only `--check` section, alongside the existing tool/SDK/
   Pixie source table, with `--expected-bundle-id` and `--require-pixie`/`--no-pixie`.
2. `verify-preflight.py` on the real build path after the foundation gate and before any tweak
   compile/packaging; a non-zero preflight stops the build with `no IPA was written to $OUT`.
3. `verify-ipa.py` on the staged IPA after the Pixie verifier and **before**
   `scripts/check-publishable.sh` and the atomic `mv -f "$WORK_OUT" "$OUT"` publish. A non-zero
   status stops with no file written to the final output path (covered by a behavioral fixture:
   verifier exit 1 leaves an existing final IPA untouched, skips `check-publishable.sh` and removes
   the staging directory). Missing `swiftc` or iPhoneOS `clang` after preflight also stops the
   build instead of silently omitting a required extension; App Intents metadata is merged only
   after the Live Activity extension builds.

Preserved behavior: `--check` reads only and builds nothing; `--no-pixie`/`PIXIE=0` remains a
diagnostic path with the `-nopixie-DIAGNOSTIC.ipa` name and `NOT_APPLICABLE` Pixie checks; the
staging directory is cleaned by trap; publish still requires an unchanged input SHA-256 and
non-empty staged IPA; no partial final IPA is written. The foundation gate still runs before build
and its status is preserved by `--check` (clean 9.2.4 exits 3 even though the architecture preflight
itself passes).

## 4. Recorded verification runs

- Clean Spotify 9.2.4 reference
  (`~/Downloads/SpotifyIPAs/com.spotify.client_v9.2.4_und3fined.ipa`, SHA-256 `0cbca7e6…`):
  `python3 scripts/verify-preflight.py <clean> --require-pixie --json` → exit 0, overall PASS
  (host/tools/SDK, compiler probe, dependencies, Pixie sources and 9.2.4 profile all PASS).
- `sh scripts/pipeline.sh <clean> --no-flex --check` → exit 3, `foundation: BLOCKED (status 3)`,
  `OVERALL: PASS (exit 0)` from the architecture preflight, `preflight: BLOCKED (status 3)`, no IPA
  written.
- Preserved `outputs/Spotium-v4-test.ipa` (SHA-256 `9a613853…`):
  `python3 scripts/verify-ipa.py outputs/Spotium-v4-test.ipa --json` → exit 1, overall FAIL,
  24 PASS / 5 FAIL: `plist.overlay` (missing `MusicHapticsSupported`), `entitlements.main`
  (missing `group.com.spotify.client.localfiles`), `pixie.engine`, `pixie.injection`,
  `pixie.notices` (the older IPA predates Pixie 1.5 and the Phase 7 plist). Archive CRC/paths,
  version, arm64 main, dylibs, all stock/Spotium extensions and widget entitlements PASS.
  With `--no-pixie`, the three Pixie checks become `NOT_APPLICABLE`; the two other failures remain.
- Clean 9.2.4 reference through `verify-ipa.py` → exit 1 (as a v4 output it lacks the tweak, Spotium
  extensions and Pixie; version and main architecture PASS).
- Temporary Pixie build/verification on a `/tmp` copy of the test IPA → passed (profile
  `d7a6a3ae…`, 9 exports, arm64, UUID match; output SHA-256 `db4bccd3…`; temp output deleted).
- Synthetic Phase 10 fixtures: complete valid IPA passes all checks; missing components,
  wrong groups/IDs/version/architecture, unsigned vs absent vs malformed entitlements, archive
  errors (including corrupt/encrypted `Info.plist`), empty/mismatched Pixie profiles, missing
  library prerequisites and pipeline `--check`/final-verifier publish blocking are covered by
  `harness/phase10/test_phase10.py` (25 tests, exit 0).

## 5. Limits

- Entitlements are only `PASS` when embedded signing entitlements are present and match the
  contract. An unsigned IPA (or a signature without an entitlements slot) yields
  `NOT_VERIFIABLE`, exit 4. The verifier does not perform code-signing trust validation; signing
  and provisioning profile checks remain separate future work.
- Synthetic fixtures prove verifier logic, not that a real Spotium IPA satisfies all checks. The
  existing test IPA fails five checks as listed and no canonical IPA exists to run the success path.
- The verifier checks the documented archive/plist/Mach-O/extension/Pixie contract; it does not
  execute the tweak or prove runtime behavior, version-specific selector ABI or device behaviour.
- The clean-9.2.4 pipeline build and publish path could not be exercised past the foundation gate.

## Related records

- [Phase 10 test results](phase10-test-results.md)
- [Phase 10 completion report](phase10-completion-report.md)
- [Phase 9 build pipeline audit](phase9-build-pipeline-audit.md)
