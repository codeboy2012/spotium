# Phase 19 Chroma roadmap inventory

Roadmap reference: spoti.pw **0.18.0–0.22.0** and Chroma **0.50.0–1.4.0 beta 1** (30 requested versions).

> **Source note.** The full Chroma changelog through 1.4.0 beta 1 was described as supplied, but no such artifact was present in the workspace. This inventory reproduces the public official release records captured on 2026-12-24 in `docs/research/chroma/changelog-through-1.4.0-beta.1.json` and records versions without a retrievable public record as source gaps. No release note is fabricated.

- Requested versions: **30**
- Versions with public release notes: **20**
- Source-gap versions (10): 1.0.0 beta 3, 1.0.0 beta 4, 1.0.0 beta 5, 1.0.1, 1.1.0 beta 1, 1.1.0 beta 2, 1.1.0 beta 3, 1.1.0 beta 4, 1.2.0 beta 2, 1.2.0 beta 3
- Total catalogued entries (features, fixes, performance, chores): **425**
- Classification counts: chore=1, feature=273, fix=144, performance=7
- Spotium status counts: Incompatible with current Spotify target=7, Not implemented=77, Partial=236, Requires authorized source=90, Requires external service=3, Unknown=12
- 9.2.4 compatibility screening counts: dependent_on_external_service=55, dependent_on_newer_spotify=2, dependent_on_unavailable_authorized_source=25, incompatible_with_current_foundation=5, independently_implementable=338

Statuses are conservative. A `Partial` entry only means a related Spotium feature exists; it does not claim parity for that release bullet. No item in this inventory is marked Spotify-runtime or physical-device verified.

## Version summary

| Version | Source | Features | Fixes | Performance | Chores | Total | Spotify target |
|---|---|---:|---:|---:|---:|---:|---|
| 0.18.0 | upstream_changelog | 42 | 13 | 3 | 0 | 58 | Not stated in the release notes |
| 0.19.0 | upstream_changelog | 4 | 5 | 0 | 0 | 9 | Not stated in the release notes |
| 0.20.0 | upstream_changelog | 8 | 9 | 0 | 0 | 17 | Not stated in the release notes |
| 0.21.0 | upstream_changelog | 3 | 12 | 0 | 0 | 15 | Not stated in the release notes |
| 0.21.1 | upstream_changelog | 3 | 3 | 0 | 1 | 7 | Not stated in the release notes |
| 0.22.0 | upstream_changelog | 7 | 5 | 0 | 0 | 12 | Not stated in the release notes |
| 0.50.0 | github_release | 79 | 44 | 1 | 0 | 124 | Not stated in the release notes |
| 0.51.0 beta 1 | github_release | 16 | 7 | 3 | 0 | 26 | Spotify 9.1.90 supported beside 9.1.78 (stated in release notes) |
| 0.51.0 | github_release | 9 | 5 | 0 | 0 | 14 | Spotify 9.1.78 and 9.1.90 (9.1.90 support carried from 0.51.0 beta 1) |
| 1.0.0 beta 1 | github_release | 6 | 3 | 0 | 0 | 9 | Not stated in the release notes |
| 1.0.0 beta 2 | github_release | 6 | 5 | 0 | 0 | 11 | Not stated in the release notes |
| 1.0.0 beta 3 | source gap | 0 | 0 | 0 | 0 | 0 | Not stated in the release notes |
| 1.0.0 beta 4 | source gap | 0 | 0 | 0 | 0 | 0 | Not stated in the release notes |
| 1.0.0 beta 5 | source gap | 0 | 0 | 0 | 0 | 0 | Not stated in the release notes |
| 1.0.0 | chroma_api | 11 | 4 | 0 | 0 | 15 | Not stated in the release notes |
| 1.0.1 | source gap | 0 | 0 | 0 | 0 | 0 | Not stated in the release notes |
| 1.1.0 beta 1 | source gap | 0 | 0 | 0 | 0 | 0 | Not stated in the release notes |
| 1.1.0 beta 2 | source gap | 0 | 0 | 0 | 0 | 0 | Not stated in the release notes |
| 1.1.0 beta 3 | source gap | 0 | 0 | 0 | 0 | 0 | Not stated in the release notes |
| 1.1.0 beta 4 | source gap | 0 | 0 | 0 | 0 | 0 | Not stated in the release notes |
| 1.1.0 | chroma_api | 12 | 3 | 0 | 0 | 15 | Spotify 9.1.98 (notes: Chroma 1.1 needs Spotify 9.1.98) |
| 1.2.0 beta 2 | source gap | 0 | 0 | 0 | 0 | 0 | Not stated in the release notes |
| 1.2.0 beta 3 | source gap | 0 | 0 | 0 | 0 | 0 | Not stated in the release notes |
| 1.2.0 beta 4 | chroma_api | 9 | 4 | 0 | 0 | 13 | Spotify 9.2.4 (notes: Chroma 1.2 needs Spotify 9.2.4) |
| 1.2.0 | chroma_api | 13 | 3 | 0 | 0 | 16 | Spotify 9.2.4 (notes: Chroma 1.2 needs Spotify 9.2.4) |
| 1.3.0 beta 1 | chroma_api | 10 | 4 | 0 | 0 | 14 | Not stated in the release notes |
| 1.3.0 beta 2 | chroma_api | 6 | 4 | 0 | 0 | 10 | Not stated in the release notes |
| 1.3.0 beta 4 | chroma_api | 6 | 5 | 0 | 0 | 11 | Spotify 9.2.8 (notes: Chroma 1.3 needs Spotify 9.2.8) |
| 1.3.0 | chroma_api | 12 | 3 | 0 | 0 | 15 | Spotify 9.2.8 (notes: Chroma 1.3 needs Spotify 9.2.8) |
| 1.4.0 beta 1 | chroma_api | 11 | 3 | 0 | 0 | 14 | Spotify 9.2.8 (associated target for Chroma 1.4.0 beta 1; not stated in its release body) |

## Version compatibility rules

- Current Spotium foundation: **Spotify 9.2.4** (verified target in `Core/SpotifySupport.h` and Pixie profile).
- **Chroma 1.2.0** is the established 9.2.4 reference; **Chroma 1.3.0** and **1.4.0 beta 1** are associated with **Spotify 9.2.8**.
- Later-version items are screened as independent, newer-Spotify-dependent, external-service-dependent, authorized-source-dependent or incompatible. Screening is not a compatibility guarantee; see `outputs/phase19-spotify-compatibility.md`.

## All entries

### 0.18.0

Source: https://raw.githubusercontent.com/skopevoj/spoti.pw/main/CHANGELOG.md · published 2026-09-18

- **SG-RM-0-18-0-F-001** · feature · **Partial** · related CH-EI-07: add backup settings
- **SG-RM-0-18-0-F-002** · feature · **Partial** · related CH-EI-02: add live activity lyrics
- **SG-RM-0-18-0-F-003** · feature · **Partial** · related CH-LS-02: add LRCLIB as the floor under the other lyrics sources
- **SG-RM-0-18-0-F-004** · feature · **Not implemented**: add new record trees flag
- **SG-RM-0-18-0-F-005** · feature · **Partial** · related CH-LS-01: Apple Music style lyrics only in the redesign and always on there, the native karaoke copy gone, and AGENTS.md and CLAUDE.md for agents
- **SG-RM-0-18-0-F-006** · feature · **Partial** · related CH-MI-12: declutter the album page and put its blurred cover behind the header
- **SG-RM-0-18-0-F-007** · feature · **Partial** · related CH-MI-13: declutter the artist page and fade its photo into a blur
- **SG-RM-0-18-0-F-008** · feature · **Partial** · related CH-MI-08: Home's shortcut tiles hold their cover inset on a surface tinted faintly by it, instead of the stretched blur
- **SG-RM-0-18-0-F-009** · feature · **Partial** · related CH-LS-02: lyrics from a list of sources you put in order, and the word timing CJK always had
- **SG-RM-0-18-0-F-010** · feature · **Partial** · related CH-LS-02: lyrics from Musixmatch, with word timing from NetEase
- **SG-RM-0-18-0-F-011** · feature · **Partial** · related CH-LS-02: lyrics from the sources for tracks Spotify has none for
- **SG-RM-0-18-0-F-012** · feature · **Partial** · related CH-MI-06: navbar hide labels
- **SG-RM-0-18-0-F-013** · feature · **Not implemented**: now playing hide device
- **SG-RM-0-18-0-F-014** · feature · **Partial** · related CH-AC-04: one Redesigned UI switch in place of Liquid Glass UI, glowing, with what it changes behind its info button
- **SG-RM-0-18-0-F-015** · feature · **Partial** · related CH-MI-06: open Mod Settings by holding Home on the tab bar
- **SG-RM-0-18-0-F-016** · feature · **Partial** · related CH-MI-01: pick the native or the redesigned player from tabs on the Player page, and drop the artist redesign
- **SG-RM-0-18-0-F-017** · feature · **Partial** · related CH-MI-11: put the blurred cover behind the playlist header
- **SG-RM-0-18-0-F-018** · feature · **Partial** · related CH-EI-02: put the sung line in the system now playing instead of a Live Activity
- **SG-RM-0-18-0-F-019** · feature · **Not implemented**: record clean view trees screen by screen, each marked with the mod's settings
- **SG-RM-0-18-0-F-020** · feature · **Partial** · related CH-MI-01: redesigned Home, decluttered to music on black, and a hang sampler for FLEX builds
- **SG-RM-0-18-0-F-021** · feature · **Partial** · related CH-MI-01: redesigned player and artist page behind their own switches (work in progress)
- **SG-RM-0-18-0-F-022** · feature · **Partial** · related CH-AC-04: redesigned Search, the Browse page down to its categories on Liquid Glass tinted by their own colour
- **SG-RM-0-18-0-F-023** · feature · **Not implemented**: releases cut by Release Please with the .deb attached, and the … ⚠︎ truncated in source
- **SG-RM-0-18-0-F-024** · feature · **Partial** · related CH-EI-06: releases cut by Release Please with the .deb attached, and the Updates row asks GitHub for the latest one
- **SG-RM-0-18-0-F-025** · feature · **Partial** · related CH-LS-01: smooth the karaoke word sweep and lift
- **SG-RM-0-18-0-F-026** · feature · **Not implemented**: soften the iOS 27 blur band under the top bar
- **SG-RM-0-18-0-F-027** · feature · **Partial** · related CH-MP-05: speed and pitch sliders in the redesigned player's more menu, done on Spotify's audio between its mixer and its output
- **SG-RM-0-18-0-F-028** · feature · **Partial** · related CH-MI-08: split Home & Library settings into Playlists, Library, Album and Artist pages
- **SG-RM-0-18-0-F-029** · feature · **Partial** · related CH-LS-01: sweep the lyrics card under the player word by word too
- **SG-RM-0-18-0-F-030** · feature · **Partial** · related CH-EI-02: the line being sung as a Live Activity in the redesign, on the lock screen and in the Dynamic Island
- **SG-RM-0-18-0-F-031** · feature · **Partial** · related CH-EI-02: the Live Activity on a page of its own, showing the lyrics, the queue or a control menu
- **SG-RM-0-18-0-F-032** · feature · **Partial** · related CH-MI-01: the lyrics in the redesigned player itself, the way the Music app shows them, and the player one screen that does not scroll
- **SG-RM-0-18-0-F-033** · feature · **Partial** · related CH-AC-02: the redesign always black with an accent colour of its own, and a restart offered when Redesigned UI flips
- **SG-RM-0-18-0-F-034** · feature · **Partial** · related CH-MI-01: the redesigned album page, the Music app's layout laid over Spotify's own, and nothing under the tracks but the album itself
- **SG-RM-0-18-0-F-035** · feature · **Partial** · related CH-MI-01: the redesigned library, one large title and no filter pills over Spotify's own list
- **SG-RM-0-18-0-F-036** · feature · **Partial** · related CH-MI-01: the redesigned playlist page, the Music app's layout laid over Spotify's own header
- **SG-RM-0-18-0-F-037** · feature · **Partial** · related CH-MI-01: the Redesigned UI switch shows its rainbow while off, and its ⓘ says in two lines what each look is
- **SG-RM-0-18-0-F-038** · feature · **Partial** · related CH-MI-01: the welcome tour as a pick between the redesign and the legacy look, with Hold Home for settings
- **SG-RM-0-18-0-F-039** · feature · **Partial** · related CH-MI-01: the welcome tour down to one page, Redesigned UI offered switched on
- **SG-RM-0-18-0-F-040** · feature · **Partial** · related CH-MI-01: the welcome tour warns the redesign is a beta, with a link to report bugs
- **SG-RM-0-18-0-F-041** · feature · **Partial** · related CH-MI-01: turn the redesigned player's play glyph at the tap, and keep the Player page's shared rows above the player tabs
- **SG-RM-0-18-0-F-042** · feature · **Partial** · related CH-MP-14: Vibrations in the redesign, taps for the player's controls and Music Haptics played along with the song
- **SG-RM-0-18-0-X-001** · fix · **Not implemented**: clean up now playing settings
- **SG-RM-0-18-0-X-002** · fix · **Not implemented**: flashing hiding components
- **SG-RM-0-18-0-X-003** · fix · **Not implemented**: gather App Intents protocols with the flag Xcode 26 swiftc accepts
- **SG-RM-0-18-0-X-004** · fix · **Partial** · related CH-MI-08: Home's shelf headings held on Spotify's own label instead of a frame
- **SG-RM-0-18-0-X-005** · fix · **Partial** · related CH-LS-01: keep the karaoke fade over the lines as the page scrolls
- **SG-RM-0-18-0-X-006** · fix · **Partial** · related CH-MI-10: Liked Songs laid out like a playlist, its title centred, Shuffle Play in the middle with its glyph, and no blue band as it scrolls
- **SG-RM-0-18-0-X-007** · fix · **Not implemented**: pipeline issue
- **SG-RM-0-18-0-X-008** · fix · **Not implemented**: pipeline makelevel
- **SG-RM-0-18-0-X-009** · fix · **Partial** · related CH-MI-12: the album page's black band under the title as it scrolled, and its field taking Spotify's colour where Spotify has one
- **SG-RM-0-18-0-X-010** · fix · **Partial** · related CH-MI-11: the playlist's action row half arranged after opening, its buttons moved by a transform Spotify's layout leaves alone
- **SG-RM-0-18-0-X-011** · fix · **Partial** · related CH-MI-11: the playlist's colour wash and play disc back over the picture after pressing Play
- **SG-RM-0-18-0-X-012** · fix · **Partial** · related CH-MI-11: the playlist's picture stopped short of the title, and Spotify's play disc showed while the page opened
- **SG-RM-0-18-0-X-013** · fix · **Not implemented**: udpate makefile to support .swift
- **SG-RM-0-18-0-P-001** · performance · **Partial** · related CH-LS-01: karaoke line views for the lines in sight only, and no blur on the card
- **SG-RM-0-18-0-P-002** · performance · **Partial** · related CH-LS-01: let the player open and close smoothly with the karaoke card under it
- **SG-RM-0-18-0-P-003** · performance · **Partial** · related CH-LS-01: measure the karaoke song off the main thread and make its line views a few a frame

### 0.19.0

Source: https://raw.githubusercontent.com/skopevoj/spoti.pw/main/CHANGELOG.md · published 2026-09-18

- **SG-RM-0-19-0-F-001** · feature · **Partial** · related CH-MI-11: albums and singles get the playlist's header, the Kit's own view over Spotify's blanked column
- **SG-RM-0-19-0-F-002** · feature · **Partial** · related CH-MI-06: the artist page gets the playlist's and album's header and loses its videos and tab strip
- **SG-RM-0-19-0-F-003** · feature · **Partial** · related CH-MI-01: the player grows out of the now playing bar's card and the cover flies out of its artwork, the way the Music app opens its player
- **SG-RM-0-19-0-F-004** · feature · **Partial** · related CH-MI-01: the playlist header is the redesign's own, laid out like the Music app's, fed by the page's view model
- **SG-RM-0-19-0-X-001** · fix · **Not implemented**: a lyrics walk that lost a request to a failure is not kept as "no lyrics" for the session
- **SG-RM-0-19-0-X-002** · fix · **Partial** · related CH-MI-01: the artist page opens again, with more left in Spotify's row and drawn by the redesign in the top corner
- **SG-RM-0-19-0-X-003** · fix · **Partial** · related CH-MI-13: the artist page's liked row, carousels and See more fade no longer paint black bands over its colour
- **SG-RM-0-19-0-X-004** · fix · **Partial** · related CH-MI-08: the home screen widget shows what is playing again, Spotify's App Groups moved into one the re-signed IPA has
- **SG-RM-0-19-0-X-005** · fix · **Partial** · related CH-MI-06: the now playing bar and the tab bar keep their glass while the player closes, live glass behind Spotify's rendered stand-ins

### 0.20.0

Source: https://raw.githubusercontent.com/skopevoj/spoti.pw/main/CHANGELOG.md · published 2026-09-20

- **SG-RM-0-20-0-F-001** · feature · **Not implemented**: a release newer than the build says so on its own, a few seconds after Spotify comes up
- **SG-RM-0-20-0-F-002** · feature · **Partial** · related CH-MP-01: Audio effects in Mod Settings, JamesDSP's switch and a card per effect with its sliders, curve or file library
- **SG-RM-0-20-0-F-003** · feature · **Partial** · related CH-MP-01: JamesDSP's effects on everything Spotify plays, run on each buffer its output unit finishes
- **SG-RM-0-20-0-F-004** · feature · **Partial** · related CH-LS-03: lyrics sung at once lit together, dots through an instrumental break, and a line's pronunciation and translation
- **SG-RM-0-20-0-F-005** · feature · **Partial** · related CH-LS-02: Spicy Lyrics as a lyrics source, matched by Spotify's track id and timed to the syllable
- **SG-RM-0-20-0-F-006** · feature · **Partial** · related CH-MI-01: the redesign is offered only on iOS 26, and what does not need its glass works under both looks
- **SG-RM-0-20-0-F-007** · feature · **Not implemented**: the Updates page, the changelog of every release newer than the build, read from the repo's GitHub Releases
- **SG-RM-0-20-0-F-008** · feature · **Partial** · related CH-MP-14: Vibrations settings, a strength for the controls' taps and for Music Haptics, and what Music Haptics follows
- **SG-RM-0-20-0-X-001** · fix · **Partial** · related CH-MI-11: a playlist Spotify makes shows its picture again instead of a black hero
- **SG-RM-0-20-0-X-002** · fix · **Partial** · related CH-LS-04: lyrics in right-to-left scripts sit against the right edge and are sung from the right, on the lyrics page and in the Live Activity
- **SG-RM-0-20-0-X-003** · fix · **Partial** · related CH-LS-02: Spicy Lyrics gives its word timing now the request carries the desktop client's identity
- **SG-RM-0-20-0-X-004** · fix · **Partial** · related CH-LS-02: Spicy Lyrics gives its word timing now the request carries the desktop client's identity
- **SG-RM-0-20-0-X-005** · fix · **Partial** · related CH-MI-10: the add to library button shows the first time an album or playlist opens
- **SG-RM-0-20-0-X-006** · fix · **Unknown** · related CH-DA-06: the episode page and the playlist's Recommended songs no longer paint black bands over the page colour
- **SG-RM-0-20-0-X-007** · fix · **Partial** · related CH-MI-10: the library's header buttons no longer land on its title when the page first opens
- **SG-RM-0-20-0-X-008** · fix · **Partial** · related CH-MI-06: the now playing bar stays clear of the tab bar on a phone with a home button and under Offline or Private Session
- **SG-RM-0-20-0-X-009** · fix · **Partial** · related CH-MI-06: the tab bar, the now playing bar and the mod's glass stay dark when the phone is in light mode

### 0.21.0

Source: https://raw.githubusercontent.com/skopevoj/spoti.pw/main/CHANGELOG.md · published 2026-09-21

- **SG-RM-0-21-0-F-001** · feature · **Not implemented**: add check update endpoint
- **SG-RM-0-21-0-F-002** · feature · **Not implemented**: line-timed lyrics light line by line, plain lyrics show unsynced
- **SG-RM-0-21-0-F-003** · feature · **Not implemented**: the download button shows waiting, progress and downloaded, and shuffle is white when off
- **SG-RM-0-21-0-X-001** · fix · **Partial** · related CH-MI-06: a navbar tab opens its page instead of "can't open this type of link"
- **SG-RM-0-21-0-X-002** · fix · **Partial** · related CH-MI-11: a playlist with the Mix feature on shows its picture instead of a black header
- **SG-RM-0-21-0-X-003** · fix · **Partial** · related CH-MI-11: an artist, album or playlist opened for the first time fills its hero when the picture lands
- **SG-RM-0-21-0-X-004** · fix · **Partial** · related CH-MI-13: artisti skip performance optimizations
- **SG-RM-0-21-0-X-005** · fix · **Not implemented**: nothing of the mod ticks against a screen that is off
- **SG-RM-0-21-0-X-006** · fix · **Not implemented**: rename auto update
- **SG-RM-0-21-0-X-007** · fix · **Not implemented**: rename built ipa from workflow
- **SG-RM-0-21-0-X-008** · fix · **Not implemented**: Sort and Mix are on the ⋯ sheet the first time it opens
- **SG-RM-0-21-0-X-009** · fix · **Partial** · related CH-MP-05: the ⋯ menu's Speed and pitch row is white from its first frame
- **SG-RM-0-21-0-X-010** · fix · **Partial** · related CH-MI-10: the library sorts again, the entity pages keep their ⋯, and a creator opens from the line that names them
- **SG-RM-0-21-0-X-011** · fix · **Not implemented**: the player's background follows the playing track, and moves in its colours (#58, #59)
- **SG-RM-0-21-0-X-012** · fix · **Partial** · related CH-MI-15: the player's lyrics, connect and queue row sits lower

### 0.21.1

Source: https://raw.githubusercontent.com/skopevoj/spoti.pw/main/CHANGELOG.md · published 2026-09-21

- **SG-RM-0-21-1-F-001** · feature · **Partial** · related CH-MI-20: a replayed welcome tour brings the donate sheet too
- **SG-RM-0-21-1-F-002** · feature · **Partial** · related CH-MI-20: offer the donate sheet after the first tour
- **SG-RM-0-21-1-F-003** · feature · **Not implemented**: support the project on Ko-fi
- **SG-RM-0-21-1-X-001** · fix · **Partial** · related CH-EI-02: Recents with Block telemetry on, lyrics cache eviction, protobuf length overflow, Set rule types, Live Activity update order
- **SG-RM-0-21-1-X-002** · fix · **Not implemented**: trim the Lyrics settings page
- **SG-RM-0-21-1-X-003** · fix · **Not implemented**: trim the Mod Settings descriptions
- **SG-RM-0-21-1-C-001** · chore · **Not implemented**: release 0.21.1

### 0.22.0

Source: https://raw.githubusercontent.com/skopevoj/spoti.pw/main/CHANGELOG.md · published 2026-09-23

- **SG-RM-0-22-0-F-001** · feature · **Requires authorized source** · related CH-AC-08: Apple Music's animated album cover on the lock screen where the track has no Canvas
- **SG-RM-0-22-0-F-002** · feature · **Partial** · related CH-MP-01: audio effects run on the mod's own engine, libjamesdsp is gone
- **SG-RM-0-22-0-F-003** · feature · **Partial** · related CH-MI-09: find in playlist as a glass search bar above the header, shown on pull-down
- **SG-RM-0-22-0-F-004** · feature · **Partial** · related CH-LS-05: line meanings from Genius on the lyrics, a bubble for the artist's own and an underline for the rest, opened in a sheet
- **SG-RM-0-22-0-F-005** · feature · **Not implemented**: Mod > Licenses shows the mod's license and the full text of the third-party ones
- **SG-RM-0-22-0-F-006** · feature · **Requires authorized source** · related CH-AC-08: play the track's Canvas as the lock screen's animated artwork
- **SG-RM-0-22-0-F-007** · feature · **Partial** · related CH-MI-10: the artist's Follow is a glyph that turns into a checkmark, as add to library does
- **SG-RM-0-22-0-X-001** · fix · **Not implemented**: a long note under a settings section shows in full instead of ending in an ellipsis
- **SG-RM-0-22-0-X-002** · fix · **Partial** · related CH-MI-10: add to library turns into a checkmark, and Follow no longer flips from a glyph to a word (#86, #88)
- **SG-RM-0-22-0-X-003** · fix · **Not implemented**: the player's more menu no longer hangs on loading and greys out lyrics for tracks no source has lyrics for
- **SG-RM-0-22-0-X-004** · fix · **Partial** · related CH-MI-11: the playlist's cover keeps its size and its fade after the page is pulled down past the top
- **SG-RM-0-22-0-X-005** · fix · **Partial** · related CH-MI-01: the redesigned player can no longer be scrolled up

### 0.50.0

Source: https://github.com/skopevoj/spoti.pw/releases/tag/v0.50.0 · published 2026-10-05T09:13:30Z

- **SG-RM-0-50-0-F-001** · feature · **Partial** · related CH-MP-05: a Reverb slider joins speed and pitch in the player's ⋯ menu, with Plus
- **SG-RM-0-50-0-F-002** · feature · **Partial** · related CH-MI-06: a scroll back up expands the minimized tab bar anywhere in the list
- **SG-RM-0-50-0-F-003** · feature · **Not implemented**: a scroll through the player's lyrics hides the controls, and hiding them after a few seconds is a switch of its own
- **SG-RM-0-50-0-F-004** · feature · **Not implemented**: a setting that waits on a switch stays greyed out under it instead of vanishing, and a tap on it nudges the switch
- **SG-RM-0-50-0-F-005** · feature · **Partial** · related CH-MI-12: a switch hides the artists in an album's track list
- **SG-RM-0-50-0-F-006** · feature · **Partial** · related CH-MI-01: a tap on the redesigned player's progress bar seeks there
- **SG-RM-0-50-0-F-007** · feature · **Partial** · related CH-EI-06: a What's new sheet on the first launch after an update lists what the version brought, and the Mod page opens it again
- **SG-RM-0-50-0-F-008** · feature · **Partial** · related CH-MI-06: Add a tab is a sheet with a name, a link and an icon picked from Spotify's glyphs or SF Symbols
- **SG-RM-0-50-0-F-009** · feature · **Partial** · related CH-EI-10: AirPods gestures learn how you nod and shake your head
- **SG-RM-0-50-0-F-010** · feature · **Partial** · related CH-EI-10: AirPods gestures, a double nod likes the song and a shake of the head skips it
- **SG-RM-0-50-0-F-011** · feature · **Partial** · related CH-MI-01: Albums and Artists get their own settings, with a switch for each section the redesign hides
- **SG-RM-0-50-0-F-012** · feature · **Requires authorized source** · related CH-AC-08: an album's page plays Apple Music's animated cover at its top where the album has one
- **SG-RM-0-50-0-F-013** · feature · **Requires authorized source** · related CH-AC-08: Animated artwork blurs under the player's controls and behind the lyrics, and switches on and off from the player's ⋯ menu
- **SG-RM-0-50-0-F-014** · feature · **Requires authorized source** · related CH-AC-08: animated artwork downloads in Low Data Mode too, from a switch on the Lock screen, Player and Albums pages
- **SG-RM-0-50-0-F-015** · feature · **Requires authorized source** · related CH-AC-08: Animated artwork draws the player the Music app's way, the artwork edge to edge fading into its colour
- **SG-RM-0-50-0-F-016** · feature · **Requires authorized source** · related CH-AC-08: Animated artwork, the track's Canvas or Apple Music's animated cover behind the redesigned player
- **SG-RM-0-50-0-F-017** · feature · **Partial** · related CH-AC-02: Apple Music's red joins Spotify's green under the accent colour, under either look
- **SG-RM-0-50-0-F-018** · feature · **Partial** · related CH-MP-04: audio effects presets and AutoEq headphone corrections from chroma.pw
- **SG-RM-0-50-0-F-019** · feature · **Partial** · related CH-EI-06: beta builds update to beta pre-releases
- **SG-RM-0-50-0-F-020** · feature · **Partial** · related CH-MP-12: Edit Info changes a local file's title, artist, album and cover
- **SG-RM-0-50-0-F-021** · feature · **Requires authorized source** · related CH-AC-08: Fluid artwork, the cover itself blurred and slowly warped behind the redesigned player
- **SG-RM-0-50-0-F-022** · feature · **Partial** · related CH-LS-06: full-screen lyrics on the lock screen are a choice beside animated artwork
- **SG-RM-0-50-0-F-023** · feature · **Partial** · related CH-MP-04: Headphones sits next to Presets on the Audio effects page
- **SG-RM-0-50-0-F-024** · feature · **Not implemented**: holding either side of the cover plays faster until the finger lifts
- **SG-RM-0-50-0-F-025** · feature · **Partial** · related CH-MP-01: implement spatial audio
- **SG-RM-0-50-0-F-026** · feature · **Not implemented**: installs signed with a free Apple ID are offered a certificate
- **SG-RM-0-50-0-F-027** · feature · **Requires authorized source** · related CH-MP-09: Karaoke and Lyrics have their own rows on Mod Settings' main page, Karaoke's saying whether Sing is on or how far its model has come
- **SG-RM-0-50-0-F-028** · feature · **Requires authorized source** · related CH-MP-09: Karaoke's Ignore heat warnings switch keeps Sing going on a hot iPhone
- **SG-RM-0-50-0-F-029** · feature · **Partial** · related CH-LS-07: landscape lyrics show the cover on the left, with the title and the controls under it and the lines beside it
- **SG-RM-0-50-0-F-030** · feature · **Partial** · related CH-DA-04: listening stats kept on the phone, with Spotify's own export imported
- **SG-RM-0-50-0-F-031** · feature · **Partial** · related CH-EI-02: live activity
- **SG-RM-0-50-0-F-032** · feature · **Partial** · related CH-EI-02: Live Activity gets its own Plus category in Mod Settings instead of a section on the Lock screen page
- **SG-RM-0-50-0-F-033** · feature · **Partial** · related CH-MP-12: local files get lyrics in the redesigned player
- **SG-RM-0-50-0-F-034** · feature · **Partial** · related CH-LS-06: lyrics can play as the lock screen's animated artwork, a clip per line
- **SG-RM-0-50-0-F-035** · feature · **Partial** · related CH-LS-02: lyrics translate into any language, from Musixmatch's community or, with your own Gemini key, any song on a tap
- **SG-RM-0-50-0-F-036** · feature · **Partial** · related CH-MI-06: mini player in the tab bar, Apple Music style
- **SG-RM-0-50-0-F-037** · feature · **Requires authorized source** · related CH-AC-10: Mod > App icon changes the home screen icon to a Liquid Glass one or the logo in another colour, on iOS 26
- **SG-RM-0-50-0-F-038** · feature · **Partial** · related CH-MI-03: Mod Settings in the system Settings' style, with its own Account page
- **SG-RM-0-50-0-F-039** · feature · **Not implemented**: more visualisations
- **SG-RM-0-50-0-F-040** · feature · **Partial** · related CH-MP-14: Music Haptics keep going in the background and on the lock screen, through iOS's own Music Haptics
- **SG-RM-0-50-0-F-041** · feature · **Partial** · related CH-AC-05: one font for the whole app, picked on a new Appearance page beside the accent colour and the app icon
- **SG-RM-0-50-0-F-042** · feature · **Partial** · related CH-MP-05: Pitch follows speed is on until it is turned off
- **SG-RM-0-50-0-F-043** · feature · **Requires authorized source** · related CH-AS-02: Plus features lock the same way everywhere, under a Mod Settings split into free and Plus
- **SG-RM-0-50-0-F-044** · feature · **Requires authorized source** · related CH-AS-02: Plus offer with the glass mark and what else Plus brings
- **SG-RM-0-50-0-F-045** · feature · **Not implemented**: restore Connect discovery without multicast entitlement
- **SG-RM-0-50-0-F-046** · feature · **Partial** · related CH-MI-10: save on someone else's playlist turns into download once saved, Remove from Your Library in its ⋯ menu
- **SG-RM-0-50-0-F-047** · feature · **Partial** · related CH-EI-11: say when EeveeSpotify is injected alongside the mod
- **SG-RM-0-50-0-F-048** · feature · **Partial** · related CH-EI-11: say when Spotify isn't the version the mod is made for
- **SG-RM-0-50-0-F-049** · feature · **Requires authorized source** · related CH-MP-09: Sing downloads its voice model from Lyrics > Karaoke, and its switch there turns the microphone on and off at once
- **SG-RM-0-50-0-F-050** · feature · **Requires authorized source** · related CH-MP-09: Sing gets its own Plus category at the top of Mod Settings instead of a section on the Lyrics page
- **SG-RM-0-50-0-F-051** · feature · **Requires authorized source** · related CH-MP-09: Sing goes up to vocals only, at the top of the mic's slider
- **SG-RM-0-50-0-F-052** · feature · **Requires authorized source** · related CH-MP-09: Sing turns a song's vocals down from the redesigned player's lyrics
- **SG-RM-0-50-0-F-053** · feature · **Requires authorized source** · related CH-MP-09: Sing's microphone shows what Sing is doing on the button itself instead of in words beside it
- **SG-RM-0-50-0-F-054** · feature · **Partial** · related CH-MP-05: Speed and pitch has a Pitch follows speed switch that plays a song faster and higher together, like a record, without the time stretch's smearing
- **SG-RM-0-50-0-F-055** · feature · **Partial** · related CH-LS-02: Spicy Lyrics is a lyrics source again, through its Developer Platform with a key of your own
- **SG-RM-0-50-0-F-056** · feature · **Not implemented**: Switch to video can be hidden from the player, under either look
- **SG-RM-0-50-0-F-057** · feature · **Partial** · related CH-MI-01: tapping the cover beside the redesigned lyrics brings the full player back
- **SG-RM-0-50-0-F-058** · feature · **Partial** · related CH-MI-06: the Apple Music style player keeps the first and last Navbar tabs beside it
- **SG-RM-0-50-0-F-059** · feature · **Partial** · related CH-MI-11: the artist's and the owner's picture are back beside their names on album and playlist pages
- **SG-RM-0-50-0-F-060** · feature · **Requires authorized source** · related CH-AC-10: the certificate offer rises in the Ko-fi sheet's card, with Arctic Sign's logo and two short lines
- **SG-RM-0-50-0-F-061** · feature · **Partial** · related CH-LS-03: the Live Activity carries the cover in its colours and a progress bar, sizes, centres and translates the lyrics, and comes to Apple Watch, CarPlay and StandBy
- **SG-RM-0-50-0-F-062** · feature · **Requires authorized source** · related CH-AC-08: the lock screen can animate every song, its cover over a moving Fluid artwork
- **SG-RM-0-50-0-F-063** · feature · **Requires authorized source** · related CH-AC-08: the lock screen widget's star switches between animated artwork and full-screen lyrics
- **SG-RM-0-50-0-F-064** · feature · **Partial** · related CH-MI-01: the lyrics in the redesigned player take the whole screen while they play untouched
- **SG-RM-0-50-0-F-065** · feature · **Not implemented**: the Lyrics page leads with a live preview of the lyrics, presets under it and their sliders in a sheet, and a held word's letters rise in a wave
- **SG-RM-0-50-0-F-066** · feature · **Partial** · related CH-LS-03: the lyrics' translate button goes with the player's controls when the lines take the whole player
- **SG-RM-0-50-0-F-067** · feature · **Unknown** · related CH-DA-06: the pinned ⋯ of the playlist, album, artist, show and episode pages opens the system menu the player's does
- **SG-RM-0-50-0-F-068** · feature · **Partial** · related CH-LS-07: the player's lyrics turn sideways with the phone onto a landscape screen of their own, controls coming and going as in the player
- **SG-RM-0-50-0-F-069** · feature · **Partial** · related CH-MI-01: the redesign can be turned on below iOS 26, after a warning that it is untested there
- **SG-RM-0-50-0-F-070** · feature · **Partial** · related CH-MI-01: the redesign's device button and background rows sit on the Player page itself
- **SG-RM-0-50-0-F-071** · feature · **Requires authorized source** · related CH-AC-08: the redesign's Player page leads with a showcase of the player over Fluid or Animated artwork, its sliders in a sheet above it
- **SG-RM-0-50-0-F-072** · feature · **Partial** · related CH-MI-01: the redesign's Tab bar page shows the bar it makes, and Spotify's own tabs take a name and icon of your own
- **SG-RM-0-50-0-F-073** · feature · **Requires authorized source** · related CH-AC-10: the redesigned artist page shows Apple Music's artist logo in place of the name
- **SG-RM-0-50-0-F-074** · feature · **Partial** · related CH-MI-01: the redesigned player's ⋯ opens a menu the way the Music app draws one
- **SG-RM-0-50-0-F-075** · feature · **Partial** · related CH-MI-01: the redesigned player's ⋯ opens the system menu
- **SG-RM-0-50-0-F-076** · feature · **Partial** · related CH-MI-01: the redesigned playlist, album and artist pages come in whole instead of a piece at a time
- **SG-RM-0-50-0-F-077** · feature · **Partial** · related CH-LS-01: the sung word glows in the redesign's lyrics, the more the longer it is held
- **SG-RM-0-50-0-F-078** · feature · **Partial** · related CH-MI-01: the welcome tour calls the redesign stable and warns Legacy is no longer developed
- **SG-RM-0-50-0-F-079** · feature · **Requires authorized source** · related CH-AC-10: the welcome tour opens on the logo in glass, its four pieces flying in and landing before the page comes in under it
- **SG-RM-0-50-0-X-001** · fix · **Partial** · related CH-MI-01: a paused cover keeps its size while the redesigned player opens and closes
- **SG-RM-0-50-0-X-002** · fix · **Partial** · related CH-MI-01: a redesigned album, playlist or artist page takes its colour from the cover's main colour, not its bottom edge
- **SG-RM-0-50-0-X-003** · fix · **Partial** · related CH-MI-01: a tab of the mod's own stays lit on the redesign's glass bar while its page is open
- **SG-RM-0-50-0-X-004** · fix · **Not implemented**: a tapped lyrics line glides into place at once instead of back to the line sung and then jumping
- **SG-RM-0-50-0-X-005** · fix · **Partial** · related CH-MI-12: album track artists hide only the album's own artists
- **SG-RM-0-50-0-X-006** · fix · **Not implemented**: an always animated lock screen gets its clip in time, the cover over a blur flowing round it
- **SG-RM-0-50-0-X-007** · fix · **Requires authorized source** · related CH-AC-08: Animated artwork keeps its clip sharp to near its foot, and the field under it blurs in from the seam
- **SG-RM-0-50-0-X-008** · fix · **Requires authorized source** · related CH-AC-08: Animated artwork lays its clip over its own foot drawn on down, as the Music app does, and a track without one keeps the square cover
- **SG-RM-0-50-0-X-009** · fix · **Partial** · related CH-AC-06: app icons
- **SG-RM-0-50-0-X-010** · fix · **Partial** · related CH-MI-01: fade the pages to black under the redesign's tab bar and now playing bar
- **SG-RM-0-50-0-X-011** · fix · **Not implemented**: harden Connect discovery bridge
- **SG-RM-0-50-0-X-012** · fix · **Partial** · related CH-MP-12: local files at another sample rate no longer make playback speed up and distort, or go silent
- **SG-RM-0-50-0-X-013** · fix · **Partial** · related CH-LS-05: lyric meanings sheet can be pulled down in landscape lyrics
- **SG-RM-0-50-0-X-014** · fix · **Not implemented**: lyrics come back after the track changes while Spotify is in the background
- **SG-RM-0-50-0-X-015** · fix · **Partial** · related CH-LS-06: lyrics on the lock screen are drawn only when the lock screen asks for them, and Still is their default
- **SG-RM-0-50-0-X-016** · fix · **Not implemented**: lyrics scrolled by hand no longer run into each other when their room changes meanwhile
- **SG-RM-0-50-0-X-017** · fix · **Partial** · related CH-MI-01: no dark flash over the screen as the redesigned player's ⋯ menu opens
- **SG-RM-0-50-0-X-018** · fix · **Partial** · related CH-AS-05: Privacy & clutter drops Hide social proof, and the video carousel switch shows only in the native look
- **SG-RM-0-50-0-X-019** · fix · **Not implemented**: record injected Connect replies before sending them
- **SG-RM-0-50-0-X-020** · fix · **Not implemented**: Remove leftover debug line that reshows update notice every launch
- **SG-RM-0-50-0-X-021** · fix · **Not implemented**: restore Mod Settings row when drawer relayouts
- **SG-RM-0-50-0-X-022** · fix · **Requires authorized source** · related CH-MP-09: seeking hands Spotify back the result of its seek instead of whatever Sing's hook left behind
- **SG-RM-0-50-0-X-023** · fix · **Partial** · related CH-MI-06: SF Symbol tab icons are drawn at Spotify's glyph size and no longer redraw as the bar expands
- **SG-RM-0-50-0-X-024** · fix · **Requires authorized source** · related CH-MP-09: sing limit
- **SG-RM-0-50-0-X-025** · fix · **Requires authorized source** · related CH-MP-09: Sing runs from iOS 18, the floor of its Core ML model, instead of iOS 27, a leftover of the Core AI backend
- **SG-RM-0-50-0-X-026** · fix · **Requires authorized source** · related CH-MP-09: Sing says which of iOS 27, the voice model or the iPhone it was built for is missing, instead of naming all three
- **SG-RM-0-50-0-X-027** · fix · **Requires authorized source** · related CH-MP-09: Sing's model download leaves other background sessions' events to their owners
- **SG-RM-0-50-0-X-028** · fix · **Requires authorized source** · related CH-LS-09: Spotify no longer freezes after launch when EeveeSpotify is injected with its own lyrics on
- **SG-RM-0-50-0-X-029** · fix · **Not implemented**: synced lyrics whose lines go back in time no longer crash the lyrics page
- **SG-RM-0-50-0-X-030** · fix · **Requires authorized source** · related CH-AS-02: the Apple Music style player follows Plus starting or ending without a restart
- **SG-RM-0-50-0-X-031** · fix · **Requires external service**: the Apple Music style player's bar minimizes on every page, and a scroll back up anywhere brings it back
- **SG-RM-0-50-0-X-032** · fix · **Requires external service**: the Apple Music style player's bar no longer expands on a scroll back up mid-list
- **SG-RM-0-50-0-X-033** · fix · **Partial** · related CH-MI-12: the cards of a section shown under an album's tracks sit on the page's colour, not on black
- **SG-RM-0-50-0-X-034** · fix · **Partial** · related CH-MI-01: the fade under the redesigned tab bar ends at half black
- **SG-RM-0-50-0-X-035** · fix · **Unknown** · related CH-DA-06: the lock screen settings keep only the like and dislike buttons' flag; the podcast and audiobook ones stay in All flags
- **SG-RM-0-50-0-X-036** · fix · **Partial** · related CH-LS-06: the lock screen's progress bar no longer jumps back when lock screen lyrics leave a line
- **SG-RM-0-50-0-X-037** · fix · **Not implemented**: the player's ⋯ menu opens at once, every time, on Spotify's rows as last read
- **SG-RM-0-50-0-X-038** · fix · **Partial** · related CH-MI-01: the player's ⋯ menu opens at once, with no flash of black, and is always on in the redesign
- **SG-RM-0-50-0-X-039** · fix · **Partial** · related CH-MI-11: the playlist's Mix can be turned off again after the page reloads
- **SG-RM-0-50-0-X-040** · fix · **Partial** · related CH-MI-01: the redesigned player also opens for Spotify Free accounts
- **SG-RM-0-50-0-X-041** · fix · **Partial** · related CH-MI-01: the redesigned player's ⋯ menu waits for Spotify's rows as long as it is open instead of turning into Spotify's sheet after 4 s
- **SG-RM-0-50-0-X-042** · fix · **Partial** · related CH-MI-01: the redesigned player's cover no longer shrinks to make room for lyrics it never shows
- **SG-RM-0-50-0-X-043** · fix · **Partial** · related CH-LS-02: the Spicy Lyrics credit follows Show source, like every other source's
- **SG-RM-0-50-0-X-044** · fix · **Partial** · related CH-EI-06: the update sheet is offered once per release again, not on every launch
- **SG-RM-0-50-0-P-001** · performance · **Not implemented**: less work on the main thread as Spotify starts and as a tab first opens

### 0.51.0 beta 1

Source: https://github.com/skopevoj/spoti.pw/releases/tag/v0.51.0-beta.1 · published 2026-10-10T10:19:44Z

- **SG-RM-0-51-0-beta-1-F-001** · feature · **Requires authorized source** · related CH-AC-14: the Visualizer, a background for the redesigned player that moves with the music, from built-in shaders or ones shared on chroma.pw, with Plus
- **SG-RM-0-51-0-beta-1-F-002** · feature · **Requires authorized source** · related CH-AC-14: the Workshop in Mod Settings, with shaders, audio presets, headphone corrections and fonts to download, with Plus
- **SG-RM-0-51-0-beta-1-F-003** · feature · **Requires authorized source** · related CH-MP-08: AutoMix blends each song into the next on playlists, albums and radio, beat-matched or as a crossfade, with Plus
- **SG-RM-0-51-0-beta-1-F-004** · feature · **Requires external service**: Spotify 9.1.90 is supported beside 9.1.78, and the player opens with the Apple Music style morph there too
- **SG-RM-0-51-0-beta-1-F-005** · feature · **Partial** · related CH-LS-05: Apple Music's animated artwork in the player and on the lock screen, animated album covers, artist logos and line meanings no longer need Plus
- **SG-RM-0-51-0-beta-1-F-006** · feature · **Partial** · related CH-MP-14: Vibrations no longer need Plus, Controls and Music Haptics included
- **SG-RM-0-51-0-beta-1-F-007** · feature · **Partial** · related CH-MI-01: Top picks on the redesigned Home, one of Home's shelves drawn large the way the Music app does
- **SG-RM-0-51-0-beta-1-F-008** · feature · **Partial** · related CH-EI-03: Home's shortcuts sit on glass tinted by their covers
- **SG-RM-0-51-0-beta-1-F-009** · feature · **Partial** · related CH-MI-01: a volume slider under the redesigned player's controls, for this iPhone or the Connect device playing
- **SG-RM-0-51-0-beta-1-F-010** · feature · **Partial** · related CH-AC-02: the player's accent colour can follow the cover of the song playing
- **SG-RM-0-51-0-beta-1-F-011** · feature · **Partial** · related CH-MP-03: audio presets get a Library in the Workshop, and the current effects save as a new preset, with Plus
- **SG-RM-0-51-0-beta-1-F-012** · feature · **Partial** · related CH-AC-05: 31 fonts to download from the Workshop for the whole app, with Plus
- **SG-RM-0-51-0-beta-1-F-013** · feature · **Partial** · related CH-MI-01: the DJ's player takes the redesign's look and the player's ⋯ menu
- **SG-RM-0-51-0-beta-1-F-014** · feature · **Partial** · related CH-AC-02: a Plain checkmark option on the Appearance page swaps Spotify's circled tick for a plain one in the accent colour
- **SG-RM-0-51-0-beta-1-F-015** · feature · **Requires authorized source** · related CH-MP-09: a lighter voice model for Sing on older iPhones, picked beside the full one, with Plus
- **SG-RM-0-51-0-beta-1-F-016** · feature · **Requires authorized source** · related CH-MP-09: Sing can ignore memory warnings, with Plus
- **SG-RM-0-51-0-beta-1-X-001** · fix · **Requires authorized source** · related CH-MP-09: Sing keeps going through rewinds, relative seeks and Previous
- **SG-RM-0-51-0-beta-1-X-002** · fix · **Not implemented**: a raised playback speed no longer pauses for a rebuffer
- **SG-RM-0-51-0-beta-1-X-003** · fix · **Partial** · related CH-LS-03: Translate is hidden for a song already in the target language
- **SG-RM-0-51-0-beta-1-X-004** · fix · **Partial** · related CH-LS-07: landscape lyrics centre a bigger cover when the song has no lines
- **SG-RM-0-51-0-beta-1-X-005** · fix · **Not implemented**: the player's footer row is placed again once the player settles
- **SG-RM-0-51-0-beta-1-X-006** · fix · **Requires authorized source** · related CH-AC-08: Always animated covers wait for their render budget instead of staying still
- **SG-RM-0-51-0-beta-1-X-007** · fix · **Partial** · related CH-MI-06: a lighter black fade under the tab bar
- **SG-RM-0-51-0-beta-1-P-001** · performance · **Partial** · related CH-LS-02: lyrics sources are asked with a head start, and the next song's lyrics and animated artwork are fetched ahead
- **SG-RM-0-51-0-beta-1-P-002** · performance · **Partial** · related CH-MI-08: Home scrolls more smoothly
- **SG-RM-0-51-0-beta-1-P-003** · performance · **Not implemented**: less work in the background and on the lock screen

### 0.51.0

Source: https://github.com/skopevoj/spoti.pw/releases/tag/v0.51.0 · published 2026-10-14T10:35:30Z

- **SG-RM-0-51-0-F-001** · feature · **Requires authorized source** · related CH-AC-14: Visualizer: a player background that moves with the music (Plus)
- **SG-RM-0-51-0-F-002** · feature · **Requires authorized source** · related CH-AC-14: The Workshop: shaders, audio presets, headphone corrections and fonts to download (Plus)
- **SG-RM-0-51-0-F-003** · feature · **Requires authorized source** · related CH-MP-08: AutoMix blends each song into the next on playlists, albums and radio (Plus)
- **SG-RM-0-51-0-F-004** · feature · **Partial** · related CH-MP-14: Animated artwork, artist logos, lyric meanings and Vibrations are now free for everyone
- **SG-RM-0-51-0-F-005** · feature · **Not implemented**: Spotify 9.1.90 support
- **SG-RM-0-51-0-F-006** · feature · **Partial** · related CH-AC-02: A volume slider in the player, and an accent colour that can follow the song playing
- **SG-RM-0-51-0-F-007** · feature · **Requires authorized source** · related CH-MP-09: A lighter Sing voice model for older iPhones (Plus)
- **SG-RM-0-51-0-F-008** · feature · **Partial** · related CH-EI-03: The DJ gets the redesigned player, Home's shortcuts sit on tinted glass, and more Appearance options
- **SG-RM-0-51-0-F-009** · feature · **Requires authorized source** · related CH-AS-01: Sign in to your account in the browser, with passkeys
- **SG-RM-0-51-0-X-001** · fix · **Requires authorized source** · related CH-MP-09: Sing keeps going through rewinds and Previous
- **SG-RM-0-51-0-X-002** · fix · **Requires authorized source** · related CH-AC-08: Fixes for lyrics, animated covers, menus and Home on Spotify 9.1.90
- **SG-RM-0-51-0-X-003** · fix · **Not implemented**: A raised playback speed no longer stalls
- **SG-RM-0-51-0-X-004** · fix · **Not implemented**: Lyrics and artwork load faster, and Chroma does less work in the background
- **SG-RM-0-51-0-X-005** · fix · **Not implemented**: Many smaller fixes and improvements.

### 1.0.0 beta 1

Source: https://github.com/skopevoj/spoti.pw/releases/tag/v1.0.0-beta.1 · published 2026-10-17T11:50:51Z

- **SG-RM-1-0-0-beta-1-F-001** · feature · **Requires authorized source** · related CH-AC-08: The player grows out of the mini player and follows your finger, and square animated covers play inside the cover
- **SG-RM-1-0-0-beta-1-F-002** · feature · **Partial** · related CH-MI-01: Album, artist and playlist pages laid out like the Music app
- **SG-RM-1-0-0-beta-1-F-003** · feature · **Partial** · related CH-MI-03: Chroma Settings, regrouped and searchable
- **SG-RM-1-0-0-beta-1-F-004** · feature · **Partial** · related CH-EI-03: Web Player, Siri and Shortcuts, and settings backup to your account (Plus)
- **SG-RM-1-0-0-beta-1-F-005** · feature · **Partial** · related CH-LS-02: KuGou and QQ Music lyrics, pronunciation for most scripts, and lyrics kept for offline listening
- **SG-RM-1-0-0-beta-1-F-006** · feature · **Partial** · related CH-AC-03: Your own photo or pure black behind the player, an automatic accent colour, more Appearance options and lock screen styles
- **SG-RM-1-0-0-beta-1-X-001** · fix · **Not implemented**: Pages open with their picture instead of black, and scrolling is smoother
- **SG-RM-1-0-0-beta-1-X-002** · fix · **Requires authorized source** · related CH-MP-08: Fixes for lyrics, the player, Sing, AutoMix and local files
- **SG-RM-1-0-0-beta-1-X-003** · fix · **Not implemented**: Many smaller fixes and improvements.

### 1.0.0 beta 2

Source: https://github.com/skopevoj/spoti.pw/releases/tag/v1.0.0-beta.2 · published 2026-10-20T10:27:01Z

- **SG-RM-1-0-0-beta-2-F-001** · feature · **Partial** · related CH-EI-06: Chroma Settings pages show a live preview of what they change, pictures to pick from, and a New mark on what's new
- **SG-RM-1-0-0-beta-2-F-002** · feature · **Partial** · related CH-MI-01: The Music app's top bar and queue in the player, and a line of the lyrics under the cover
- **SG-RM-1-0-0-beta-2-F-003** · feature · **Partial** · related CH-EI-03: On iPad, a full screen player with the lyrics beside the cover, and keyboard shortcuts
- **SG-RM-1-0-0-beta-2-F-004** · feature · **Partial** · related CH-MI-03: Search and Playlists settings pages, with a full screen playlist cover
- **SG-RM-1-0-0-beta-2-F-005** · feature · **Requires authorized source** · related CH-AC-14: Visualizer shaders that set the song's lyrics in the player's background (Plus)
- **SG-RM-1-0-0-beta-2-F-006** · feature · **Partial** · related CH-EI-05: Record the screen with a problem report, then see where your reports stand and add to them
- **SG-RM-1-0-0-beta-2-X-001** · fix · **Partial** · related CH-MI-06: iPad: the player, mini player, album pages and settings fit the screen and answer taps
- **SG-RM-1-0-0-beta-2-X-002** · fix · **Partial** · related CH-MI-11: Album, artist and playlist pages keep steady colours and covers and scroll more smoothly
- **SG-RM-1-0-0-beta-2-X-003** · fix · **Not implemented**: Fixes for the player, lyrics and CarPlay, and the screen stays on while the lyrics are open
- **SG-RM-1-0-0-beta-2-X-004** · fix · **Not implemented**: Fewer freezes and crashes
- **SG-RM-1-0-0-beta-2-X-005** · fix · **Not implemented**: Many smaller fixes and improvements.

### 1.0.0 beta 3

Source: not available

**Source gap:** No public release record was retrievable from the upstream CHANGELOG, GitHub Releases or chroma.pw/api/releases on 2026-12-24; the full supplied changelog artifact was not present in the workspace. No changes are invented for this version.

### 1.0.0 beta 4

Source: not available

**Source gap:** No public release record was retrievable from the upstream CHANGELOG, GitHub Releases or chroma.pw/api/releases on 2026-12-24; the full supplied changelog artifact was not present in the workspace. No changes are invented for this version.

### 1.0.0 beta 5

Source: not available

**Source gap:** No public release record was retrievable from the upstream CHANGELOG, GitHub Releases or chroma.pw/api/releases on 2026-12-24; the full supplied changelog artifact was not present in the workspace. No changes are invented for this version.

### 1.0.0

Source: https://chroma.pw/patch · published 2026-10-30T19:57:56Z

- **SG-RM-1-0-0-F-001** · feature · **Partial** · related CH-MI-01: A redesign that follows the Music app: the player grows out of the mini player, and album, artist and playlist pages take their colour from the artwork and blur it as you scroll
- **SG-RM-1-0-0-F-002** · feature · **Requires authorized source** · related CH-MP-08: AutoMix with the Music app's transitions, shown in the progress bar and the queue (Plus)
- **SG-RM-1-0-0-F-003** · feature · **Partial** · related CH-EI-06: Chroma updates itself from Chroma Settings, no computer needed (iOS 18 and later)
- **SG-RM-1-0-0-F-004** · feature · **Unknown** · related CH-MI-17: iPad and iPhone Duo support
- **SG-RM-1-0-0-F-005** · feature · **Requires authorized source** · related CH-DA-02: Ambient: rain, fire, sea and more, mixed in with your music or on their own
- **SG-RM-1-0-0-F-006** · feature · **Partial** · related CH-MP-12: Your files: a home for your own songs, with ratings, tags and their own pages (Plus)
- **SG-RM-1-0-0-F-007** · feature · **Requires authorized source** · related CH-MP-09: Lyrics looks from the Workshop, and a new microphone for Sing (Plus)
- **SG-RM-1-0-0-F-008** · feature · **Partial** · related CH-LS-02: KuGou and QQ Music lyrics, pronunciation for most scripts, and lyrics kept for offline listening
- **SG-RM-1-0-0-F-009** · feature · **Partial** · related CH-DA-04: Redesigned listening stats, the Web Player, Siri and Shortcuts, and settings backup to your account (Plus)
- **SG-RM-1-0-0-F-010** · feature · **Partial** · related CH-EI-06: Chroma Settings rebuilt: regrouped, searchable, with live previews and a New mark on what's new
- **SG-RM-1-0-0-F-011** · feature · **Partial** · related CH-AC-03: Your own photo or pure black behind the player, an automatic accent colour, Chroma's own app icons and more Appearance options
- **SG-RM-1-0-0-X-001** · fix · **Not implemented**: Fewer crashes and freezes
- **SG-RM-1-0-0-X-002** · fix · **Not implemented**: Smoother scrolling, and pages open with their picture instead of black
- **SG-RM-1-0-0-X-003** · fix · **Requires authorized source** · related CH-MP-08: Fixes for the player, queue, lyrics, Sing, AutoMix, CarPlay and the lock screen
- **SG-RM-1-0-0-X-004** · fix · **Not implemented**: Many smaller fixes and improvements.

### 1.0.1

Source: not available

**Source gap:** No public release record was retrievable from the upstream CHANGELOG, GitHub Releases or chroma.pw/api/releases on 2026-12-24; the full supplied changelog artifact was not present in the workspace. No changes are invented for this version.

### 1.1.0 beta 1

Source: not available

**Source gap:** No public release record was retrievable from the upstream CHANGELOG, GitHub Releases or chroma.pw/api/releases on 2026-12-24; the full supplied changelog artifact was not present in the workspace. No changes are invented for this version.

### 1.1.0 beta 2

Source: not available

**Source gap:** No public release record was retrievable from the upstream CHANGELOG, GitHub Releases or chroma.pw/api/releases on 2026-12-24; the full supplied changelog artifact was not present in the workspace. No changes are invented for this version.

### 1.1.0 beta 3

Source: not available

**Source gap:** No public release record was retrievable from the upstream CHANGELOG, GitHub Releases or chroma.pw/api/releases on 2026-12-24; the full supplied changelog artifact was not present in the workspace. No changes are invented for this version.

### 1.1.0 beta 4

Source: not available

**Source gap:** No public release record was retrievable from the upstream CHANGELOG, GitHub Releases or chroma.pw/api/releases on 2026-12-24; the full supplied changelog artifact was not present in the workspace. No changes are invented for this version.

### 1.1.0

Source: https://chroma.pw/patch · published 2026-11-19T10:47:33Z

- **SG-RM-1-1-0-F-001** · feature · **Not implemented**: Spotify 9.1.98 support. Chroma 1.1 needs Spotify 9.1.98
- **SG-RM-1-1-0-F-002** · feature · **Requires authorized source** · related CH-DA-03: Recaps: your week, month or year of listening played as a story you can share. The yearly recap is for everyone, weekly and monthly ones come with Plus
- **SG-RM-1-1-0-F-003** · feature · **Partial** · related CH-DA-04: Listening stats are free for everyone, and your top artists, songs and albums open a chart of how they moved
- **SG-RM-1-1-0-F-004** · feature · **Partial** · related CH-LS-03: Chroma in nine more languages. You can help translate at chroma.pw/translate
- **SG-RM-1-1-0-F-005** · feature · **Partial** · related CH-MI-05: Chroma Hub replaces the Workshop, with news, the latest release and what the community shares
- **SG-RM-1-1-0-F-006** · feature · **Requires authorized source** · related CH-MP-10: Stem mixer: Sing splits a song into vocals, drums, bass and melody and mixes each one on its own (Plus)
- **SG-RM-1-1-0-F-007** · feature · **Requires authorized source** · related CH-AC-14: The Visualizer keeps favourites and collections, can pin a shader to a playlist or album, and can shuffle what it draws (Plus)
- **SG-RM-1-1-0-F-008** · feature · **Partial** · related CH-MI-15: In the player: Up Next in the cover's place, and Track Info with the song's tempo, key, credits, samples and story
- **SG-RM-1-1-0-F-009** · feature · **Requires authorized source** · related CH-AC-10: Album, artist and playlist pages: header styles, logos in place of names, a With CD cover that slides out, and pages that zoom out of the cover you tap
- **SG-RM-1-1-0-F-010** · feature · **Partial** · related CH-AC-04: Liquid Glass options, new app icons, and Chroma Settings regrouped with pictures of what each choice does
- **SG-RM-1-1-0-F-011** · feature · **Partial** · related CH-MP-12: Import your own lyrics for any song, and local files show the lyrics saved in them
- **SG-RM-1-1-0-F-012** · feature · **Partial** · related CH-MI-06: iPad: a mini player with more buttons, the lyrics or the queue beside the cover, and pages with the cover beside the title
- **SG-RM-1-1-0-X-001** · fix · **Not implemented**: Fewer crashes, and pages open faster without going black or jumping
- **SG-RM-1-1-0-X-002** · fix · **Requires authorized source** · related CH-MP-08: Fixes for AutoMix, lyrics, Sing, the lock screen, widgets, the tab bar and Your Files
- **SG-RM-1-1-0-X-003** · fix · **Not implemented**: Many smaller fixes and improvements.

### 1.2.0 beta 2

Source: not available

**Source gap:** No public release record was retrievable from the upstream CHANGELOG, GitHub Releases or chroma.pw/api/releases on 2026-12-24; the full supplied changelog artifact was not present in the workspace. No changes are invented for this version.

### 1.2.0 beta 3

Source: not available

**Source gap:** No public release record was retrievable from the upstream CHANGELOG, GitHub Releases or chroma.pw/api/releases on 2026-12-24; the full supplied changelog artifact was not present in the workspace. No changes are invented for this version.

### 1.2.0 beta 4

Source: https://chroma.pw/patch · published 2026-12-02T15:41:16Z

- **SG-RM-1-2-0-beta-4-F-001** · feature · **Not implemented**: Supports Spotify 9.2.4
- **SG-RM-1-2-0-beta-4-F-002** · feature · **Unknown** · related CH-DA-06: Podcasts in the redesign: show and episode pages, and an episode player with skip 15, speed, a sleep timer, chapters, the transcript and the queue
- **SG-RM-1-2-0-beta-4-F-003** · feature · **Partial** · related CH-LS-07: A landscape player with side by side and cinema layouts (Plus)
- **SG-RM-1-2-0-beta-4-F-004** · feature · **Partial** · related CH-MI-08: Home and Your Library can take the playing song's colours as a slowly drifting background
- **SG-RM-1-2-0-beta-4-F-005** · feature · **Partial** · related CH-MI-09: Search results take the top result's colour, with suggestions as you type and a top result card
- **SG-RM-1-2-0-beta-4-F-006** · feature · **Partial** · related CH-MI-01: The Music app style tab bar moves like the system's, and the player opens out of the mini player
- **SG-RM-1-2-0-beta-4-F-007** · feature · **Requires authorized source** · related CH-AC-15: Shaders around the tab bar, playing live on your own bar while you pick one (Plus)
- **SG-RM-1-2-0-beta-4-F-008** · feature · **Partial** · related CH-AC-06: A Disco app icon in eleven colours
- **SG-RM-1-2-0-beta-4-F-009** · feature · **Partial** · related CH-EI-05: Taking a screenshot or ending a screen recording offers to report a problem
- **SG-RM-1-2-0-beta-4-X-001** · fix · **Partial** · related CH-MI-09: A crash when liking a song and a freeze in Search on iOS 27.2
- **SG-RM-1-2-0-beta-4-X-002** · fix · **Unknown** · related CH-DA-06: Fixes for search, Home, the tab bar, the mini player, the DJ player, podcasts and playlists
- **SG-RM-1-2-0-beta-4-X-003** · fix · **Partial** · related CH-MI-09: Faster search results and lyrics
- **SG-RM-1-2-0-beta-4-X-004** · fix · **Not implemented**: Many smaller fixes and improvements.

### 1.2.0

Source: https://chroma.pw/patch · published 2026-12-03T10:31:14Z

- **SG-RM-1-2-0-F-001** · feature · **Not implemented**: Spotify 9.2.4 support. Chroma 1.2 needs Spotify 9.2.4
- **SG-RM-1-2-0-F-002** · feature · **Unknown** · related CH-DA-06: Podcasts in the redesign: show and episode pages, and an episode player with skip 15, speed, a sleep timer, chapters, the transcript and the queue
- **SG-RM-1-2-0-F-003** · feature · **Requires authorized source** · related CH-AC-08: Hold an album's cover to pick what shows there, an animated cover from another edition or your own picture or clip, and animated covers can move everywhere, from the now playing bar to Home and Search
- **SG-RM-1-2-0-F-004** · feature · **Requires authorized source** · related CH-AC-10: Give any album or artist your own logo, still or animated, with an editor to remove the background, trim, recolour and resize it
- **SG-RM-1-2-0-F-005** · feature · **Requires authorized source** · related CH-AC-09: Share your covers and logos, and pick from covers, logos and artist clips other people shared (Plus)
- **SG-RM-1-2-0-F-006** · feature · **Partial** · related CH-MI-01: The Music app style tab bar and mini player are now free for everyone: arrange the tabs and controls, and open the player out of the mini player
- **SG-RM-1-2-0-F-007** · feature · **Requires authorized source** · related CH-AC-15: Shaders around the tab bar (Plus)
- **SG-RM-1-2-0-F-008** · feature · **Partial** · related CH-LS-07: A landscape player with side by side and cinema layouts (Plus)
- **SG-RM-1-2-0-F-009** · feature · **Requires authorized source** · related CH-AC-14: The player comes closer to the Music app: one sheet for background, cover and shader, a full screen cover, and a devices button that shows what plays
- **SG-RM-1-2-0-F-010** · feature · **Partial** · related CH-LS-02: Hold the lyrics button to pick the song's lyrics source and adjust its timing
- **SG-RM-1-2-0-F-011** · feature · **Partial** · related CH-MI-08: Search results take the top result's colour and suggest as you type, and Home and Your Library can take the playing song's colours
- **SG-RM-1-2-0-F-012** · feature · **Partial** · related CH-AC-04: Album, playlist and artist pages get new header layouts with Liquid Glass controls, and albums not out yet get a countdown
- **SG-RM-1-2-0-F-013** · feature · **Partial** · related CH-MP-06: A left and right balance for each output in Audio effects, a Disco app icon, a new welcome screen, and a problem report offered after a screenshot or screen recording
- **SG-RM-1-2-0-X-001** · fix · **Partial** · related CH-MI-09: Fewer crashes, no more freeze in Search on iOS 27.2, and faster search results and lyrics
- **SG-RM-1-2-0-X-002** · fix · **Unknown** · related CH-DA-06: Fixes for animated covers, album, artist and playlist pages, podcasts, the queue, the tab bar and the mini player
- **SG-RM-1-2-0-X-003** · fix · **Not implemented**: Many smaller fixes and improvements.

### 1.3.0 beta 1

Source: https://chroma.pw/patch · published 2026-12-08T16:02:43Z

- **SG-RM-1-3-0-beta-1-F-001** · feature · **Incompatible with current Spotify target** · related CH-DA-01: Music Recognition finds the song playing nearby, from Search or a tab of its own, and shows its lyrics in time
- **SG-RM-1-3-0-beta-1-F-002** · feature · **Requires authorized source** · related CH-AC-01: A light theme, with pages coloured from their covers the way the Music app does it (Plus)
- **SG-RM-1-3-0-beta-1-F-003** · feature · **Requires authorized source** · related CH-DA-05: Six games made from a playlist's songs, in its ⋯ menu: Pairs for everyone, the other five with Plus
- **SG-RM-1-3-0-beta-1-F-004** · feature · **Partial** · related CH-LS-01: The player, its background, its karaoke lyrics and the mini player come closer to the Music app
- **SG-RM-1-3-0-beta-1-F-005** · feature · **Requires authorized source** · related CH-MP-09: Sing lets you choose between cleaner and faster vocal separation, with a new Studio option (Plus)
- **SG-RM-1-3-0-beta-1-F-006** · feature · **Partial** · related CH-MI-06: Liked Songs gets a blue look of its own, and the tab bar and mini player a glass colour you pick
- **SG-RM-1-3-0-beta-1-F-007** · feature · **Partial** · related CH-EI-01: Spotify links from Safari open in Chroma
- **SG-RM-1-3-0-beta-1-F-008** · feature · **Partial** · related CH-MI-08: More options for artist pages, album covers, Home and the player
- **SG-RM-1-3-0-beta-1-F-009** · feature · **Requires authorized source** · related CH-AC-14: Shaders can shine brighter than white on HDR screens (Plus)
- **SG-RM-1-3-0-beta-1-F-010** · feature · **Requires authorized source** · related CH-AS-02: A new look for Chroma Hub with filters on its store pages, and Shared by You lists everything you shared (Plus)
- **SG-RM-1-3-0-beta-1-X-001** · fix · **Unknown** · related CH-DA-06: A freeze on playlists with podcast episodes, and stutter at speeds above 1.2x
- **SG-RM-1-3-0-beta-1-X-002** · fix · **Partial** · related CH-MI-12: Album and artist pages open faster
- **SG-RM-1-3-0-beta-1-X-003** · fix · **Requires authorized source** · related CH-MP-09: Fixes for Sing downloads, lyrics, animated covers, Home, iPhone Duo, the landscape player, search, Hub search and the mini player
- **SG-RM-1-3-0-beta-1-X-004** · fix · **Not implemented**: Many smaller fixes and improvements.

### 1.3.0 beta 2

Source: https://chroma.pw/patch · published 2026-12-12T15:39:08Z

- **SG-RM-1-3-0-beta-2-F-001** · feature · **Requires authorized source** · related CH-AC-10: Looks: artist and album pages made by the community, with a picture, a logo and a logo effect, and twelve new effects to make your own (Plus)
- **SG-RM-1-3-0-beta-2-F-002** · feature · **Partial** · related CH-LS-01: Your iPhone can time a song's lyrics word by word while it plays and share the timing with everyone (Plus)
- **SG-RM-1-3-0-beta-2-F-003** · feature · **Incompatible with current Spotify target** · related CH-LS-10: Rhyming words in English lyrics can get a soft colour of their own (Plus)
- **SG-RM-1-3-0-beta-2-F-004** · feature · **Partial** · related CH-MI-09: Search in playlists and Liked Songs opens at once, and pulling a playlist down can open it
- **SG-RM-1-3-0-beta-2-F-005** · feature · **Requires authorized source** · related CH-AC-14: Songs change in the full-screen player in one smooth move, whether it shows a cover, a clip or a shader
- **SG-RM-1-3-0-beta-2-F-006** · feature · **Partial** · related CH-MI-01: Full-screen covers on album and playlist pages fade into the page the way the Music app does it
- **SG-RM-1-3-0-beta-2-X-001** · fix · **Requires authorized source** · related CH-MP-09: Sing's Studio option runs faster
- **SG-RM-1-3-0-beta-2-X-002** · fix · **Incompatible with current Spotify target** · related CH-DA-01: Music Recognition finds more TV show openings and tells you when Spotify can't be reached
- **SG-RM-1-3-0-beta-2-X-003** · fix · **Partial** · related CH-LS-03: Fixes for the light theme, the mini player, artist pages, animated covers, search, translations, the tab bar and iPhone Duo
- **SG-RM-1-3-0-beta-2-X-004** · fix · **Not implemented**: Many smaller fixes and improvements.

### 1.3.0 beta 4

Source: https://chroma.pw/patch · published 2026-12-16T14:04:18Z

- **SG-RM-1-3-0-beta-4-F-001** · feature · **Incompatible with current Spotify target**: Supports Spotify 9.2.8
- **SG-RM-1-3-0-beta-4-F-002** · feature · **Requires authorized source** · related CH-MP-11: Stage places a song's instruments around you in a club, a concert hall or an arena, and can follow your head with AirPods (Plus)
- **SG-RM-1-3-0-beta-4-F-003** · feature · **Not implemented**: The line being sung can show over full-screen covers and clips
- **SG-RM-1-3-0-beta-4-F-004** · feature · **Partial** · related CH-EI-10: More player options: Apple's icon for AirPods and other devices on the device button, and hiding the "Don't play this" button
- **SG-RM-1-3-0-beta-4-F-005** · feature · **Partial** · related CH-MI-06: Chroma's own tab bar is on by default from iOS 26, and tabs can give a light tap when you press them
- **SG-RM-1-3-0-beta-4-F-006** · feature · **Incompatible with current Spotify target** · related CH-DA-01: Plus features show a lock if you don't have Plus, and Music Recognition now needs it (Plus)
- **SG-RM-1-3-0-beta-4-X-001** · fix · **Requires authorized source** · related CH-MP-09: Turning Sing on no longer silences the song
- **SG-RM-1-3-0-beta-4-X-002** · fix · **Partial** · related CH-MI-03: A crash when picking an option in Chroma Settings
- **SG-RM-1-3-0-beta-4-X-003** · fix · **Partial** · related CH-AC-02: Pages opened from your own tabs come back at once, and buttons stay readable on light accent colours
- **SG-RM-1-3-0-beta-4-X-004** · fix · **Partial** · related CH-MP-03: Fixes for artist and album pages, the light theme, Liked Songs, Looks, lyrics timing, audio presets, the landscape player, covers in the car and the tab bar on iPad
- **SG-RM-1-3-0-beta-4-X-005** · fix · **Not implemented**: Many smaller fixes and improvements.

### 1.3.0

Source: https://chroma.pw/patch · published 2026-12-17T10:28:05Z

- **SG-RM-1-3-0-F-001** · feature · **Incompatible with current Spotify target**: Spotify 9.2.8 support. Chroma 1.3 needs Spotify 9.2.8
- **SG-RM-1-3-0-F-002** · feature · **Requires authorized source** · related CH-MP-11: Stage places a song's instruments around you in a club, a concert hall or an arena, and can follow your head with AirPods (Plus)
- **SG-RM-1-3-0-F-003** · feature · **Incompatible with current Spotify target** · related CH-DA-01: Music Recognition finds the song playing nearby, from Search or a tab of its own, and shows its lyrics in time (Plus)
- **SG-RM-1-3-0-F-004** · feature · **Requires authorized source** · related CH-AC-10: Looks: artist and album pages made by the community, with a picture, a logo and a logo effect, and new effects to make your own (Plus)
- **SG-RM-1-3-0-F-005** · feature · **Requires authorized source** · related CH-AC-01: A light theme, with pages coloured from their covers the way the Music app does it (Plus)
- **SG-RM-1-3-0-F-006** · feature · **Partial** · related CH-LS-01: Your iPhone can time a song's lyrics word by word and share the timing with everyone, and rhyming words can get a colour of their own (Plus)
- **SG-RM-1-3-0-F-007** · feature · **Requires authorized source** · related CH-MP-09: Sing lets you choose between cleaner and faster vocal separation, with a new Studio option (Plus)
- **SG-RM-1-3-0-F-008** · feature · **Requires authorized source** · related CH-DA-05: Six games made from a playlist's songs, in its ⋯ menu: Pairs for everyone, the other five with Plus
- **SG-RM-1-3-0-F-009** · feature · **Partial** · related CH-MI-01: The player, its lyrics, its song changes and the mini player come closer to the Music app, with more player options
- **SG-RM-1-3-0-F-010** · feature · **Partial** · related CH-MI-06: Liked Songs gets a blue look of its own, the tab bar a glass colour you pick, and tabs can give a light tap
- **SG-RM-1-3-0-F-011** · feature · **Partial** · related CH-MI-06: Chroma's own tab bar is on by default from iOS 26, and Spotify links from Safari open in Chroma
- **SG-RM-1-3-0-F-012** · feature · **Requires authorized source** · related CH-AC-14: More options for artist pages, album covers, Home and playlist search, a new look for Chroma Hub, and HDR shaders (Plus)
- **SG-RM-1-3-0-X-001** · fix · **Unknown** · related CH-DA-06: A freeze on playlists with podcast episodes, stutter at speeds above 1.2x, and a crash in Chroma Settings
- **SG-RM-1-3-0-X-002** · fix · **Requires authorized source** · related CH-MP-09: Fixes for Sing, lyrics, animated covers, album, artist and playlist pages, search, the tab bar, the mini player, iPhone Duo and iPad
- **SG-RM-1-3-0-X-003** · fix · **Not implemented**: Many smaller fixes and improvements.

### 1.4.0 beta 1

Source: https://chroma.pw/patch · published 2026-12-23T22:18:11Z

- **SG-RM-1-4-0-beta-1-F-001** · feature · **Unknown** · related CH-DA-06: Home, Search, Your Library, albums, playlists, artists, podcasts and profiles are now Chroma's own pages, with much smoother scrolling
- **SG-RM-1-4-0-beta-1-F-002** · feature · **Partial** · related CH-MI-06: A new full-screen player that opens straight out of the mini player, with one Customize sheet for its whole look
- **SG-RM-1-4-0-beta-1-F-003** · feature · **Partial** · related CH-MI-01: On iOS 17 and 18 the new look is off until you turn on Redesigned look in Appearance
- **SG-RM-1-4-0-beta-1-F-004** · feature · **Partial** · related CH-EI-03: Arrange Home the way you like and add your own shortcuts, and drag your pins in Your Library into order
- **SG-RM-1-4-0-beta-1-F-005** · feature · **Requires authorized source** · related CH-AS-01: A new account panel with your plan, settings, friends and messages together
- **SG-RM-1-4-0-beta-1-F-006** · feature · **Unknown** · related CH-MI-17: Layouts made for iPad and iPhone Duo
- **SG-RM-1-4-0-beta-1-F-007** · feature · **Requires authorized source** · related CH-AS-02: Share up to five lines of a song's lyrics as a picture, or as a video (Plus)
- **SG-RM-1-4-0-beta-1-F-008** · feature · **Requires authorized source** · related CH-AS-02: The player can jump to a song's chorus and show choruses on the progress bar (Plus)
- **SG-RM-1-4-0-beta-1-F-009** · feature · **Requires authorized source** · related CH-MP-09: Sing is ready sooner on songs you've sung before (Plus)
- **SG-RM-1-4-0-beta-1-F-010** · feature · **Requires authorized source** · related CH-AC-01: Themes can follow the system's light and dark mode (Plus)
- **SG-RM-1-4-0-beta-1-F-011** · feature · **Requires authorized source** · related CH-AC-14: Shaders can use less battery, from the new Performance page
- **SG-RM-1-4-0-beta-1-X-001** · fix · **Requires authorized source** · related CH-MP-08: Fixes for AutoMix, lyrics, animated covers, the tab bar, iPhone Duo and several crashes
- **SG-RM-1-4-0-beta-1-X-002** · fix · **Not implemented**: Many smaller fixes and improvements.
- **SG-RM-1-4-0-beta-1-X-003** · fix · **Not implemented**: This is a beta of a big change. If something looks wrong or doesn't work, shake your phone to report it.
