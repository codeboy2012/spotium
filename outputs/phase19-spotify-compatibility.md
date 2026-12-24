# Phase 19 Spotify compatibility assessment (9.2.4 foundation vs later Chroma releases)

Date: 2026-12-24. This is a screening assessment for the existing **Spotify 9.2.4** foundation. It does not change the target, does not claim 9.2.8 support, and does not turn any roadmap bullet into a verified feature.

## 1. Current foundation and reference points

| Item | Status in this repository |
|---|---|
| Current Spotify target | **9.2.4** (build `920402656`), declared in `tweak/Sources/Core/SGSpotifySupport.h` and verified by the v4 foundation/preflight tooling |
| Pixie target profile | `discovered-spotify-9.2.4-d7a6a3ae1b3a3f7c9f9029d39340d28e` (Spotify 9.2.4, arm64) |
| Chroma 1.2.0 | Established **9.2.4** reference (release note: “Chroma 1.2 needs Spotify 9.2.4”) |
| Chroma 1.3.0 | Associated with **Spotify 9.2.8** (release note: “Chroma 1.3 needs Spotify 9.2.8”) |
| Chroma 1.4.0 beta 1 | Associated with **Spotify 9.2.8** (task framing; its release body does not state a Spotify version) |
| Target change in Phase 19 | **None.** The 9.2.4 target and the blocked v4 foundation gate remain unchanged. |

Chroma 1.3.0 and 1.4.0 beta 1 behavior must not be ported blindly onto 9.2.4: a matching UI description is not evidence that the underlying Spotify hooks, player state, audio routes, token or metadata calls exist in 9.2.4. Chroma 1.2.0 remains the 77-requirement source foundation for 9.2.4.

## 2. Roadmap screening (all 30 requested versions)

Source snapshot: `docs/research/chroma/changelog-through-1.4.0-beta.1.json`; machine inventory: `outputs/phase19-roadmap-inventory.json`; human inventory: `outputs/phase19-roadmap-inventory.md`.

- Requested versions: **30** (spoti.pw 0.18.0–0.22.0, Chroma 0.50.0–1.4.0 beta 1).
- Versions with public official release notes retrieved on 2026-12-24: **20**.
- Source-gap versions (no retrievable public release record; the stated supplied full changelog was not present as a workspace artifact): **10** — `1.0.0 beta 3`, `1.0.0 beta 4`, `1.0.0 beta 5`, `1.0.1`, `1.1.0 beta 1`–`1.1.0 beta 4`, `1.2.0 beta 2`, `1.2.0 beta 3`. No bullets were invented for these.
- Catalogued entries from the available release notes: **425** (273 feature, 144 fix, 7 performance, 1 chore).
- **Later-version entries** (Chroma 1.3.0 beta 1 through 1.4.0 beta 1): **64**, screened as follows:

| Screening class (for 9.2.4) | Count (1.3.0/1.4.0 entries) |
|---|---:|
| 1 — Independently implementable (screening only; confirm contracts on 9.2.4) | 30 |
| 2 — Dependent on a newer Spotify implementation (9.2.8) | 2 |
| 3 — Dependent on an external service | 2 |
| 4 — Dependent on unavailable authorized source | 25 |
| 5 — Incompatible with current 9.2.4 foundation | 5 |

These five categories answer the Phase 19 requirement for each later-version item. Category 1 is deliberately labelled “screening only”: release prose that names a UI change does not prove the 9.2.4 hooks or data contracts needed to implement it are present. Every inventory entry records its class, status, related Chroma ID where confident, blocker and test requirements.

### 1.3.0 / 1.4.0 beta 1 features that need separate 9.2.8 work

- **Explicit target dependency:** “Supports Spotify 9.2.8” and “Spotify 9.2.8 support. Chroma 1.3 needs Spotify 9.2.8”.
- **Authorized-source / Plus / server work:** Stage and spatial voice, Music Recognition, community Looks and logo effects, Chroma Hub / Shared by You, Sing Studio separation, lyric-timing sharing, AutoMix and shader HDR/performance changes, lyric picture/video sharing, chorus jump markers, remembered Sing cache. These need authorized source or legal clean-room contracts and, in several cases, an external service; they are not implementable from release prose alone.
- **External-service dependencies:** Plus account/entitlements, Chroma Hub/Workshop/community sharing, Apple Music artwork endpoints, lyric providers (Genius, Musixmatch, LRCLIB, KuGou, QQ Music, Spicy Lyrics, NetEase), AutoEq index, GitHub Releases.
- **Screened as independently implementable against 9.2.4 (still needs contract review):** UI-only refinements described in the notes such as player/lyrics/mini-player layout adjustments, more artist/album/Home options, playlist search opening, full-screen cover fades, tab-bar glass colour and light-tap behavior, album countdown, iOS 17/18 redesign opt-in, Home arrangement/pinning, account panel shell, and iPad/iPhone Duo layout shells. None is claimed implemented or compatible here.
- **Incompatible with the current foundation:** Chroma 1.3 Music Recognition (`CH-DA-01`), rhyme highlighting (`CH-LS-10`), and other disposition records marked `incompatible_with_current_target`; Plus locks that require Chroma entitlement infrastructure; any 9.2.8-only runtime patch.

### 1.4.0 beta 1 (first public 1.4.0 record, 2026-12-23)

The release body lists 11 features and 3 fixes:
`Home, Search, Your Library, albums, playlists, artists, podcasts and profiles are now Chroma's own pages`; a new full-screen player with a single Customize sheet; iOS 17/18 Redesigned opt-in; Home arrangement with custom shortcuts and Library pin reordering; a new account panel; iPad/iPhone Duo layouts; sharing up to five lyric lines as a picture/video (Plus); chorus jump and chorus markers on the progress bar (Plus); faster Sing on previously sung songs (Plus); system light/dark themes (Plus); a shader Performance page; and fixes for AutoMix, lyrics, animated covers, tab bar, iPhone Duo and crashes. The current inventory records these as 7 independently implementable screening items and 7 authorized-source-dependent items, with zero runtime/device claims.

## 3. Implementation boundary for Phase 19

Phase 19 did **not**:

- change the 9.2.4 target or support header;
- add a 9.2.8 Pixie profile or claim Pixie works on 9.2.8;
- port Chroma 1.3/1.4 behavior by similarity;
- alter the v4 foundation gate or relabel blocked requirements;
- claim any Chroma 1.3/1.4 feature is implemented or Spotify-runtime verified.

The one roadmap implementation added in Phase 19, **CH-MP-06 per-song speed/pitch/reverb memory**, is a 9.2.4-scope feature from Chroma 1.0.0 beta 1/1.2.0, clean-room implemented in Spotium source and host/static tested only.

## 4. Path to a future Spotify 9.2.8 target (not started)

If 9.2.8 support is authorized later, treat it as a separate foundation phase:

1. Preserve 9.2.4 as a working baseline and branch the target explicitly; bump `SGSpotifySupport` only with evidence.
2. Inventory 9.2.8 hooks/selectors against the 9.2.4 source contract and add a dedicated support header and Pixie target profile (new profile, not generic patching).
3. Re-run foundation/preflight on a clean 9.2.8 input IPA and require a passing v4 foundation gate before any release candidate.
4. Port only independently implementable items with authorized source or clean-room contracts; keep Plus/server-dependent features separate.
5. Verify on a physical device with Spotify 9.2.8, recording device, iOS version, IPA/package hashes and exact results. Until then, 9.2.8 remains **not supported**.
