# Phase 15B feature priorities

## Completed and verified in this phase

1. **CH-EI-05 local problem and crash reports** — local JSON store, exception capture, list/delete,
   share text, 24 host checks, branding-clean key prefix. Server upload stays unavailable.
2. **CH-MI-19 Spotium-owned app language** — Automatic plus ten languages, complete table for all
   74 keys at 86 Spotium-owned call sites, 23 host checks. Spotify-owned screens keep Spotify's locale.
3. **CH-MI-05 settings-wide search** — localized Search all settings row, precomputed folded
   token index, shared root sections including Appearance, nested result targets, five simulator
   fixture cases and 16 host checks. Hub and Workshop remain blocked; no Vitrine module is reusable.
4. **CH-LS-04 pronunciation Alphabet** — Latin and Hangul choice, ICU `Latin-Hangul` reading for
   Japanese, karaoke view wiring, 24 reading checks on the simulator (10 new, including cache-prefix
   regression) and a new simulator UI case.
5. **CH-MI-21 page transition helper** — pure start-of-transition decision with 5 host checks and
   passing compat static and simulator checks.
6. **Independent Metal shader renderer re-verified** — 66 host, 130 static, 60 simulator checks and
   12/12 screenshot files. Source integration in `PlayerField.x`; no Spotify runtime proof.
7. **Inconclusive requirement review** — CH-LS-05 and CH-EI-06 resolved with source evidence;
   CH-DA-06, CH-MI-16, CH-MI-17, CH-MI-18 and CH-MP-07 stay not implemented or unknown.
8. **Vitrine reuse audit** — confirmed no reusable Hub, Workshop or settings-search module.

## Next independent work

1. Add simulator cases for the Spotium problem-report and App Language pages. The existing Phase 14
   harness already has the doc and report page stubs.
2. Apply `SGLocalized` to the remaining hardcoded Spotium-owned strings in look pages and Mod Info,
   then raise the source check from "all used keys exist" to a full coverage check.
3. Add a Hangul reading regression for mixed Japanese/Latin lines and verify the transform on
   several real songs once device testing is possible.
4. Add a profile page (CH-MI-16) only after a stable Spotify 9.2.4 user-profile class and data
   contract are observed in a recorded view tree.
5. Add podcast and audiobook pages (CH-DA-06) only after 9.2.4 class, data and playback contracts
   are observed. The reference contact sheet shows these screens are settings-heavy, not a small
   mockup.
6. Verify the shader renderer inside Spotify 9.2.4 on a device after a candidate IPA passes the
   foundation gate; until then keep all shader UI claims labeled simulator-only.

## Deferred or blocked

- CH-MI-04 Chroma Hub and Workshop store, account and Plus services: authorization and service
  contracts unavailable.
- CH-AC-13 lyric shaders, CH-AC-15 tab-bar shaders, HDR and Visualizer: no clean-room
  implementation and no Chroma assets.
- CH-MI-17 iPad, CH-MI-18 iPhone Duo, CH-MP-07 volume/output controls: unknown evidence; MP-07 is
  a Chroma 1.3 change.
- Server problem-report upload, Genius server-side meanings, Cloud translation server behavior and
  update network calls: host/simulator stubs only; no live service proof.
- All compiled-only or proprietary Chroma assets and any feature needing unauthorized source:
  remain blocked; do not copy compiled binaries or fabricate source.
