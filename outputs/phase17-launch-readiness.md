# Phase 17 launch readiness

Date: 24 December 2026. Planned v4 launch: approximately 24–25 December 2026.

## Conclusion: **BLOCKED**

**The planned launch date must move.** A legitimate Spotium v4 release candidate
does not exist, and the source-foundation gate cannot pass on the current source
tree. This is not a CONDITIONAL result: besides the 20 external source/authorization
blockers, 28 requirements still need source or evidence work (20 incomplete
implementations, 4 reconstructable requirements, 3 unknown requirements and 1
Vitrine-classified requirement), and both the source-foundation and IPA gates fail.

## Gate status

| Gate | Result | Evidence |
| --- | --- | --- |
| Source foundation (`verify-source-foundation.py --json`) | **BLOCKED** (exit 3) | 29/77 Chroma 1.2 records complete; 48 unmet. PASS 9, BLOCKED 2, FAIL 0. `features.chroma_1_2` BLOCKED; `candidate.ipa` BLOCKED. |
| v4 foundation (`verify-foundation.py outputs/Spotium-v4-test.ipa --mode v4 --json`) | **FAIL** (exit 4) | The old artifact is an already-built Spotium output, not a Chroma foundation. No new IPA was built. |
| IPA verifier (`verify-ipa.py outputs/Spotium-v4-test.ipa --json`) | **FAIL** (exit 1) | PASS 25, FAIL 4: `plist.overlay` (MusicHapticsSupported missing), `pixie.engine`, `pixie.injection`, `pixie.notices`. The old file is not a candidate. |
| Tweak package build (Theos) | PASS (exit 0) | `tweak/packages/com.spotipw_3.6.2_iphoneos-arm.deb` built. A tweak `.deb` is not an IPA and not a release candidate. |
| Mandatory regression suite | PASS | All required commands pass on a compatible booted simulator; details in `outputs/phase17-test-results.md`. |
| Spotify 9.2.4 runtime | Not verified | No Spotify runtime available in this environment. All feature evidence is source, host, static or standalone simulator harness evidence. |
| Physical device | Not verified | No device test evidence exists for Phase 17 features or the v4 build. |

No candidate IPA exists. No IPA was built, signed or installed in Phase 17.

## Why the gate is still blocked

The 48 unmet Chroma 1.2 requirements break down as follows:

1. **20 incomplete implementations** — partial Spotium source exists, but each
   lacks functionality, verified Spotify 9.2.4 contracts, or runtime/device
   evidence. These are `CH-AC-04`, `CH-AC-07`, `CH-AC-13`, `CH-AC-17`, `CH-EI-03`,
   `CH-EI-04`, `CH-LS-02`, `CH-LS-07`, `CH-MI-06`, `CH-MI-08`, `CH-MI-09`,
   `CH-MI-10`, `CH-MI-11`, `CH-MI-12`, `CH-MI-13`, `CH-MI-15`, `CH-MP-03`,
   `CH-MP-06`, `CH-MP-12`, `CH-MP-13`. Several contain blocked subparts
   (`CH-AC-13` shader store, `CH-MI-13` logo sources, `CH-MP-03` store,
   `CH-MP-13` ambient sounds, `CH-LS-02` external providers).
2. **10 blocked on missing source/assets** — `CH-AC-08`, `CH-AC-14`, `CH-AC-15`,
   `CH-AC-16`, `CH-DA-02`, `CH-MP-02`, `CH-MP-08`, `CH-MP-09`, `CH-MP-10`,
   `CH-MP-11`. No authorized Chroma source or licensed asset package is present.
3. **10 blocked on authorization** — `CH-AC-09`, `CH-AC-10`, `CH-AC-12`,
   `CH-AS-01`, `CH-AS-02`, `CH-AS-03`, `CH-AS-04`, `CH-DA-03`, `CH-EI-08`,
   `CH-MI-04`. These need explicit authorization and/or server contracts; Plus
   and account gates were not imitated.
4. **4 reconstructable requirements** — `CH-DA-06` (podcasts/audiobooks) and
   `CH-MI-16` (profile page) are not implemented; `CH-MI-19` (app language) and
   `CH-MI-21` (page transitions) are partial. None satisfies its full requirement
   yet.
5. **3 unknown requirements** — `CH-MI-17` (iPad layout), `CH-MI-18` (iPhone Duo
   compatibility), `CH-MP-07` (volume and output controls). Evidence is not
   sufficient to define the requirement.
6. **1 Vitrine-classified requirement** — `CH-MI-05` (Hub, Workshop and settings
   search/discovery). The vendored Vitrine tree is Pixie download infrastructure
   with no Hub/Workshop/search module; it was not reused. Spotium's own settings
   search exists, but Hub and Workshop discovery remain server/authorization
   blocked.

## What must happen before a launch is defensible

### External requirements (cannot be solved by coding alone)

- Provide **authorized Chroma 1.2.0 source and licensed assets** for the 10
  missing-source requirements, or a written licence/asset package that covers them.
- Provide **explicit authorization and server/API contracts** for the 10
  authorization-blocked requirements (covers/clips sharing, logos, lock-screen
  style store, account/sign-in, Plus, account management, donations, recaps,
  Discord linking, Hub/Workshop store).
- Provide **authoritative documentation or captures** for the 3 unknown
  requirements and the unresolved parts of `CH-DA-06`, `CH-MI-16`, `CH-MI-19`,
  `CH-MI-21`.
- Authorize any change to the v4 scope. Phase 17 did not change the
  source-foundation threshold or reclassify unmet work. If the owner chooses a
  Spotium-owned v4 that excludes Chroma parity features, that is a separate,
  explicit scope decision; it must not be presented as a passed Chroma 1.2
  foundation gate.

### Internal engineering requirements

- Complete the 20 incomplete implementations, starting with those that need no
  external authorization, each with focused tests, source wiring evidence and
  documented limits.
- Finish the 4 reconstructable requirements (2 not started, 2 partial).
- Establish or close the 3 unknown requirements with evidence, without guessing.
- Verify features in the **Spotify 9.2.4 runtime** and on a physical device. Current
  simulator tests use standalone harnesses and stubs; they do not prove in-Spotify
  behavior.
- Build a real **candidate IPA** only when the source foundation passes, with
  Pixie 1.5, the correct plist overlay and the required notices.
- Pass all three gates on that candidate:
  1. `python3 scripts/verify-source-foundation.py --json` (needs 77/77 complete and
     the candidate IPA),
  2. `python3 scripts/verify-foundation.py <candidate.ipa> --mode v4 --json`,
  3. `python3 scripts/verify-ipa.py <candidate.ipa> --json`.
- Rerun the mandatory regression suite, Theos build, layers, branding audit and
  documentation validation after the final changes.

## What Phase 17 did achieve

- Raised complete source-level coverage from **10/77 to 29/77** (19 required
  requirements resolved by evidence; 20 records updated in the full 85-feature
  disposition).
- Added genuine source for shake-to-report, Privacy & tips, environment guards and
  Live Activity state detection; added focused host, simulator and static tests.
- Produced traceable evidence for the 19 resolved Chroma 1.2 requirements and
  documented the limitations instead of overclaiming.
- Preserved the verifier, threshold, frozen `phase8_status` and provenance rules.

That progress is real but not sufficient for launch. The v4 release candidate
remains blocked, and the planned launch date must move.
