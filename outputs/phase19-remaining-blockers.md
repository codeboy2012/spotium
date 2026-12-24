# Phase 19 — Remaining Blockers

Date: 2026-12-24.

## Official Spotium v4 gate (BLOCKED)

`scripts/verify-source-foundation.py --ipa outputs/Spotium-3.6.2-dev.1-unstable.ipa --json`
exits **3 BLOCKED** (10 PASS / 1 BLOCKED / 0 FAIL): candidate IPA passes 29/29 checks, but the
Chroma 1.2 source foundation is **32/77 complete, 45 unmet**:

| Category | Count | IDs |
|---|---:|---|
| Incomplete in Spotium | 17 | `CH-AC-04`, `CH-AC-07`, `CH-AC-13`, `CH-AC-17`, `CH-EI-03`, `CH-EI-04`, `CH-LS-02`, `CH-LS-07`, `CH-MI-06`, `CH-MI-08`, `CH-MI-09`, `CH-MI-11`, `CH-MI-12`, `CH-MI-13`, `CH-MI-15`, `CH-MP-03`, `CH-MP-13` |
| Missing authorized source | 10 | documented in `outputs/phase8-chroma-disposition.json` |
| Authorization-blocked | 10 | documented in `outputs/phase8-chroma-disposition.json` |
| Reconstructable, not implemented | 4 | `CH-DA-06`, `CH-MI-16`, `CH-MI-19`, `CH-MI-21` |
| Unknown evidence | 3 | `CH-MI-17`, `CH-MI-18`, `CH-MP-07` |
| Vitrine-only (not Spotium source) | 1 | `CH-AS-04` |

The 85-ID disposition also retains 3 `incompatible_with_current_target` records. No requirement
was relabeled complete without source evidence, and no verifier threshold was weakened.
`verify-foundation.py` on the modified development IPA exits 4 (modified output); the baseline
clean-input gate remains BLOCKED exit 3. `outputs/Spotium-v4-test.ipa` remains the old failing
artifact (unchanged).

## Runtime, device and signing

- No Spotify 9.2.4 runtime test, no physical-device install/test, no signed release profile.
- The development IPA is ad-hoc/testing signed only; packaging/static/simulator success is not
  Spotify-runtime or functionality evidence.
- Implemented features (including Phase 19 CH-MP-06) are `implemented_unverified_in_spotium` only.

## Roadmap source gaps and external dependencies

- 10 requested roadmap versions lack public release records/supplied changelog artifact:
  1.0.0 beta 3, 1.0.0 beta 4, 1.0.0 beta 5, 1.0.1, 1.1.0 beta 1, 1.1.0 beta 2, 1.1.0 beta 3,
  1.1.0 beta 4, 1.2.0 beta 2, 1.2.0 beta 3. They are catalogued as source gaps; nothing fabricated.
- 90 roadmap entries require authorized source, 3 require an external service, 7 are screened
  incompatible with the current 9.2.4 foundation, and 2 depend on a newer Spotify (9.2.8).
  Compatibility screening is not parity/runtime proof. Chroma 9.2.8 support is not started;
  the foundation remains Spotify 9.2.4.
- Chroma Plus/server-only features remain blocked by authorization/server dependencies and must
  not be copied from compiled binaries or private APIs.

## Repository / update testing

- The GitHub repository `codeboy2012/spotium` is temporary and must not be treated as an official
  supported update channel or permanent canonical repository. It will be taken down when v4
  officially releases; no removal date is promised beyond that.
- Live update testing covers the temporary development prerelease (`v3.6.2-dev.1-preview`,
  prerelease=true, no IPA asset) and filters it out (`parser valid=1 stable=0`; `/releases/latest`
  returns 404); no stable release or IPA asset is published. Real device update-check network
  behavior in Spotify 9.2.4 has not been exercised.
- Unauthenticated GitHub API rate limiting was observed during testing (HTTP 403); the app's
  failure message path is host-tested, and the live script uses authenticated read-only calls.

## Known limitations (non-blocking for a development preview)

- CH-MP-06 snapshot excludes the reverb room parameter and has no runtime/device verification.
- Remaining audit Low items were resolved; no Critical/High/Medium audit finding remains open.
- Raw Chroma ODS evidence, unverified icon artwork and legacy screenshots stay local-only and
  are intentionally not pushed.
