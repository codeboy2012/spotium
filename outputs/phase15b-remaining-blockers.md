# Phase 15B remaining blockers

## Foundation gate

The source foundation remains **BLOCKED at 10/77** with exit code 3 from
`python3 scripts/verify-source-foundation.py --json`. Nine contract checks pass; two are blocked:

- `features.chroma_1_2`: 10/77 records meet the required `implemented_unverified_in_spotium`
  source-level status. The foundation verifier reads the frozen `phase7_status` field of
  `outputs/phase8-chroma-disposition.json` for every record with
  `phase7_origin.exists_in_chroma_1_2 == true`.
- `candidate.ipa`: no candidate IPA was supplied. No source-built arm64 candidate IPA exists in
  the workspace.

Phase 15B deliberately did not rewrite the frozen Phase 7/8 statuses. `scripts/validate-docs.py`
requires `phase8_status` to equal the Phase 7 baseline, and `scripts/generate-feature-matrix.py
--check` regenerates from the same data. Rewriting history to raise the count would break those
checks and would not create a real source foundation. Phase 15B therefore records new
classifications in `outputs/phase15b-feature-status.json` only.

### The 67 unmet records in the frozen disposition

- **blocked_authorization (10):** CH-AC-09 (own covers, clips, sharing), CH-AC-10 (artist/album
  logos and editor), CH-AC-12 (lock-screen styles), CH-AS-01 (Chroma account and sign-in),
  CH-AS-02 (Chroma Plus), CH-AS-03 (account management, devices, data rights), CH-AS-04 (support
  and donations), CH-DA-03 (Recaps), CH-EI-08 (Discord linking), CH-MI-04 (Chroma Hub and
  Workshop store). These need authorization or service contracts.
- **blocked_missing_source (10):** CH-AC-08 (animated covers/artwork), CH-AC-14 (player shaders,
  Visualizer, HDR), CH-AC-15 (tab-bar shaders and HDR), CH-AC-16 (shader authoring and debugging),
  CH-DA-02 (ambient sounds), CH-MP-02 (audio effect files), CH-MP-08 (AutoMix), CH-MP-09 (Sing),
  CH-MP-10 (stem mixer), CH-MP-11 (Stage and spatial voice). The Chroma 1.2 ZIP is compiled-only
  and supplies no source tree or headers. CH-AC-14 and CH-AC-16 now have partial Spotium-owned
  clean-room implementations verified on host, static and simulator checks, but the frozen bucket
  still says missing Chroma source and no Spotify runtime proof exists.
- **implemented_incomplete_in_spotium (36):** partial Spotium source; not complete source-level
  replacement for the Chroma feature.
- **implemented_in_vitrine_reusable (1):** CH-MI-05. Audited: the vendored tree is Pixie download
  infrastructure and contains no reusable Hub, Workshop or settings-search module. A Spotium-owned
  settings search now exists, but Hub and Workshop do not.
- **missing_reconstructable (5):** CH-DA-06 (podcasts/audiobooks), CH-EI-05 (problem/crash reports),
  CH-MI-16 (profile), CH-MI-19 (app language), CH-MI-21 (page transitions). CH-EI-05, CH-MI-19 and
  CH-MI-21 now have partial Spotium implementations, but CH-DA-06 and CH-MI-16 remain
  unimplemented because no safe Spotify 9.2.4 contracts are known.
- **unknown (5):** CH-EI-06, CH-LS-05, CH-MI-17, CH-MI-18, CH-MP-07. CH-EI-06 and CH-LS-05 are
  resolved for Phase 15B from existing Spotium source (update flow; line meanings). CH-MI-17
  (iPad), CH-MI-18 (iPhone Duo) and CH-MP-07 (volume/output controls, a Chroma 1.3 change) remain
  unknown evidence.

The 10 passing records are CH-AC-02, CH-AC-03, CH-AC-05, CH-DA-04, CH-DA-07, CH-EI-09, CH-LS-01,
CH-MI-02, CH-MP-05 and CH-MP-14.

## IPA gate

No candidate IPA is available. The old `outputs/Spotium-v4-test.ipa` is rejected:

- `python3 scripts/verify-ipa.py outputs/Spotium-v4-test.ipa --json` → exit 1, FAIL
  (`plist.overlay` MusicHapticsSupported missing; Pixie engine, injection and notices missing).
- `python3 scripts/verify-foundation.py outputs/Spotium-v4-test.ipa --mode v4 --json` → exit 4,
  FAIL (already-built Spotium output, not a Chroma foundation).

No IPA was built, signed, installed, deployed or fabricated. The project still needs an
authorized, buildable source kit or separately authorized source implementations/assets for the
unmet records, plus a source-built candidate IPA that passes both gates.

## Runtime and service limits

- No feature was verified in Spotify 9.2.4 or on a physical device. All simulator checks use a
  standalone harness with Spotify/network/audio stubs.
- No valid candidate IPA exists, so runtime hooks in `PlayerField.x` (shader view), lyric view,
  settings pages and transition hook are source- and simulator-checked only.
- Live network behavior is unverified for Genius line meanings, Cloud translation, lyrics
  providers, update checks and problem-report upload. Local diagnostics do not upload; account
  report history and server-side reports remain unavailable.
- Spotify-owned screens are not localized by the Spotium-owned language table; the table covers
  Spotium-owned pages only. CH-MI-19 therefore stays partial.
- Shader renderer limits: no HDR, Visualizer, tab-bar shaders, lyric shaders, remote shader store
  or Chroma shader assets. Local manifests are validated JSON only; no scripts run.
- The Hangul pronunciation transform is approximate and uses ICU transliteration, not a Korean
  pronunciation dictionary. Right-to-left lyrics remain unverified.

## Feature gaps that need contracts or evidence

- **CH-DA-06 Podcasts and audiobooks:** no Spotify 9.2.4 podcast/episode/audiobook page or playback
  contract observed. Raw flags in `SGFlagList.m` are not a contract. The reference podcast contact
  sheet shows settings entries only, not implementation data.
- **CH-MI-16 Profile page:** no Spotify 9.2.4 user-profile data contract or view tree observed.
- **CH-MI-17 iPad layout / CH-MI-18 iPhone Duo:** no reference captures or device evidence.
- **CH-MP-07:** frozen route is `introduced_or_changed_in_chroma_1_3` with no source evidence.
- **Vitrine:** GPL-3.0 Pixie companion tree; its playlist picker does not implement settings-wide
  search or Hub/Workshop. Do not integrate unrelated download UI.
- **Chroma proprietary/server features:** Hub, Workshop, Plus, Genius server reports, shader
  stores, logo assets, proprietary effect files and compiled-only behavior stay blocked; do not
  extract binaries or claim parity.
