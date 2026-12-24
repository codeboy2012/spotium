# Phase 20 — Roadmap audit and prioritized implementation queue

Date: 2026-12-24. Inputs: `outputs/phase19-roadmap-inventory.json`, `docs/research/chroma/changelog-through-1.4.0-beta.1.json`, `outputs/phase8-chroma-disposition.json`. Machine-readable output: `outputs/phase20-roadmap-priorities.json`.

**Audit result: PASS** — 20/20 audit checks passed.

> A Chroma/spoti.pw release note is not proof that implementation source is available, and no entry below is Spotify-runtime or physical-device verified. All independently implemented equivalents must be Spotium-native clean-room work; Chroma Plus, Hub, Workshop promotions and donation prompts are not reintroduced.

## Inventory summary

- Requested versions: **30**; versions represented: **30**; with public release records: **20**; source gaps preserved: **10** (1.0.0 beta 3, 1.0.0 beta 4, 1.0.0 beta 5, 1.0.1, 1.1.0 beta 1, 1.1.0 beta 2, 1.1.0 beta 3, 1.1.0 beta 4, 1.2.0 beta 2, 1.2.0 beta 3).
- Catalogued entries: **425** — chore 1, feature 273, fix 144, performance 7.
- Spotium status: Incompatible with current Spotify target 7, Not implemented 77, Partial 236, Requires authorized source 90, Requires external service 3, Unknown 12.
- 9.2.4 compatibility screening: dependent_on_external_service 55, dependent_on_newer_spotify 2, dependent_on_unavailable_authorized_source 25, incompatible_with_current_foundation 5, independently_implementable 338.
- Mapped to an existing 85-ID feature: **343**; unmapped: **82**; mapped Partial entries: **236** (related implementation exists; parity unproven).

### Audit checks

| Check | Result | Detail |
|---|---|---|
| all_30_requested_versions_represented | PASS | requested=30, inventory=30, snapshot=30; order and names match |
| requested_version_set_complete | PASS | no missing or extra requested versions |
| source_gaps_match_snapshot_without_invention | PASS | inventory gaps=10, snapshot missing_public_release_notes=10; identical ordered list |
| source_gap_versions_have_no_invented_entries | PASS | 10 gaps have 0 changes, source_kind=null and source_status=missing_public_release_notes; invented entries=0 |
| available_versions_count_20 | PASS | available versions=20; every available version has at least one parsed entry |
| version_source_metadata_matches_snapshot | PASS | compared source_status/source_kind/published_at/prerelease for 30 versions; mismatches=0; source_url: 9 chroma_api versions use the public https://chroma.pw/patch page while the snapshot records the https://chroma.pw/api/releases capture endpoint |
| entry_total_425_and_classification_counts | PASS | total=425, classes={'chore': 1, 'feature': 273, 'fix': 144, 'performance': 7} |
| inventory_matches_recorded_counts | PASS | inventory top-level counts equal recomputed counts |
| spotium_status_counts_recorded | PASS | statuses={'Incompatible with current Spotify target': 7, 'Not implemented': 77, 'Partial': 236, 'Requires authorized source': 90, 'Requires external service': 3, 'Unknown': 12} |
| compatibility_counts_recorded | PASS | compatibility={'dependent_on_external_service': 55, 'dependent_on_newer_spotify': 2, 'dependent_on_unavailable_authorized_source': 25, 'incompatible_with_current_foundation': 5, 'independently_implementable': 338} |
| entry_source_urls_match_version_source | PASS | every one of 425 entries has a non-empty source_url equal to its version's recorded source URL; mismatches=0 |
| every_entry_has_clear_classification_status_source_and_priority | PASS | schema problems=0, entries missing compatibility classification/label=0 |
| original_version_attribution_preserved_for_all_entries | PASS | entry.chroma_version equals parent version for all 425 entries; mismatches=0 |
| roadmap_ids_unique | PASS | unique roadmap IDs=425/425 |
| every_partial_entry_has_known_implemented_feature_id | PASS | Partial without mapping=0; unknown/invalid feature links=0 |
| source_references_checked | PASS | 466 existing_source_references checked against the working tree; 465 exist; 1 stale; 3226 evidence_references recorded |
| duplicates_checked_and_attribution_retained | PASS | 9 exact normalized-description groups covering 28 entries; 4 near-duplicate pairs at Jaccard>=0.80; independent inventory preservation=True; duplicate groups match independent recompute=True; all occurrences and version attribution preserved |
| mapped_and_unmapped_entry_counts | PASS | mapped=343, unmapped=82; mapped entry's related feature current status counts={'blocked_authorization': 24, 'blocked_missing_source': 66, 'implemented_in_vitrine_reusable': 1, 'implemented_incomplete_in_spotium': 87, 'implemented_unverified_in_spotium': 148, 'incompatible_with_current_target': 5, 'missing_reconstructable': 10, 'unknown': 2} |
| manual_link_review_evidence_valid | PASS | 5 unmapped entries reviewed against current Spotium source; 5 have valid evidence paths/feature IDs; original inventory statuses left unchanged |
| not_implemented_reason_queue_accounting | PASS | Not implemented=77 = queued candidates 46 + excluded/deferred 31 ({'build_or_release_meta': 7, 'already_implemented_or_internal_review': 5, 'branding_or_donation_excluded': 1, 'release_chore': 1, 'needs_definition': 1, 'spotify_target_platform_meta': 4, 'generic_release_bullet': 12}) |

### Classification and compatibility

| Classification | Entries | Not implemented | Partial | Requires authorized source | Requires external service | Incompatible | Unknown |
|---|---:|---:|---:|---:|---:|---:|---:|
| feature | 273 | 25 | 166 | 69 | 1 | 6 | 6 |
| fix | 144 | 49 | 65 | 21 | 2 | 1 | 6 |
| performance | 7 | 2 | 5 | 0 | 0 | 0 | 0 |
| chore | 1 | 1 | 0 | 0 | 0 | 0 | 0 |

Every entry has one classification (feature, fix, performance or chore), one Spotium status, one 9.2.4 compatibility class with label, and a source URL. Entry version attribution matches its parent version for all 425 entries.

## Duplicate and overlap findings

- Exact normalized-description duplicates: **9 groups / 28 entries**. No entry was deleted or merged; each keeps its roadmap ID, source URL and version attribution.
- Near-duplicate pairs (same classification, distinct wording, token Jaccard >= 0.80): **4**.
- The 0.20.0 'Spicy Lyrics gives its word timing now…' bullet is duplicated inside the same release (SG-RM-0-20-0-X-003 and SG-RM-0-20-0-X-004).
- The generic bullet 'many smaller fixes and improvements' recurs in 12 release records; it is excluded from concrete implementation candidates.

| Duplicate group | Entries | Versions / roadmap IDs |
|---|---:|---|
| Many smaller fixes and improvements. | 12 | 0.51.0 `SG-RM-0-51-0-X-005`; 1.0.0 beta 1 `SG-RM-1-0-0-beta-1-X-003`; 1.0.0 beta 2 `SG-RM-1-0-0-beta-2-X-005`; 1.0.0 `SG-RM-1-0-0-X-004`; 1.1.0 `SG-RM-1-1-0-X-003`; 1.2.0 beta 4 `SG-RM-1-2-0-beta-4-X-004`; 1.2.0 `SG-RM-1-2-0-X-003`; 1.3.0 beta 1 `SG-RM-1-3-0-beta-1-X-004`; 1.3.0 beta 2 `SG-RM-1-3-0-beta-2-X-004`; 1.3.0 beta 4 `SG-RM-1-3-0-beta-4-X-005`; 1.3.0 `SG-RM-1-3-0-X-003`; 1.4.0 beta 1 `SG-RM-1-4-0-beta-1-X-002` |
| A landscape player with side by side and cinema layouts (Plus) | 2 | 1.2.0 beta 4 `SG-RM-1-2-0-beta-4-F-003`; 1.2.0 `SG-RM-1-2-0-F-008` |
| A light theme, with pages coloured from their covers the way the Music app does it (Plus) | 2 | 1.3.0 beta 1 `SG-RM-1-3-0-beta-1-F-002`; 1.3.0 `SG-RM-1-3-0-F-005` |
| KuGou and QQ Music lyrics, pronunciation for most scripts, and lyrics kept for offline listening | 2 | 1.0.0 beta 1 `SG-RM-1-0-0-beta-1-F-005`; 1.0.0 `SG-RM-1-0-0-F-008` |
| Podcasts in the redesign: show and episode pages, and an episode player with skip 15, speed, a sleep timer, chapters, th | 2 | 1.2.0 beta 4 `SG-RM-1-2-0-beta-4-F-002`; 1.2.0 `SG-RM-1-2-0-F-002` |
| Sing lets you choose between cleaner and faster vocal separation, with a new Studio option (Plus) | 2 | 1.3.0 beta 1 `SG-RM-1-3-0-beta-1-F-005`; 1.3.0 `SG-RM-1-3-0-F-007` |
| Six games made from a playlist's songs, in its ⋯ menu: Pairs for everyone, the other five with Plus | 2 | 1.3.0 beta 1 `SG-RM-1-3-0-beta-1-F-003`; 1.3.0 `SG-RM-1-3-0-F-008` |
| Spicy Lyrics gives its word timing now the request carries the desktop client's identity | 2 | 0.20.0 `SG-RM-0-20-0-X-003`; 0.20.0 `SG-RM-0-20-0-X-004` |
| Stage places a song's instruments around you in a club, a concert hall or an arena, and can follow your head with AirPod | 2 | 1.3.0 beta 4 `SG-RM-1-3-0-beta-4-F-002`; 1.3.0 `SG-RM-1-3-0-F-002` |

Near-duplicate pairs (preserved separately):

- 1.00 — 1.0.0 beta 2 `SG-RM-1-0-0-beta-2-X-004` (Fewer freezes and crashes) ↔ 1.0.0 `SG-RM-1-0-0-X-001` (Fewer crashes and freezes)
- 0.95 — 1.3.0 beta 2 `SG-RM-1-3-0-beta-2-F-001` (Looks: artist and album pages made by the community, with a picture, a logo and a logo eff) ↔ 1.3.0 `SG-RM-1-3-0-F-004` (Looks: artist and album pages made by the community, with a picture, a logo and a logo eff)
- 0.95 — 1.3.0 beta 1 `SG-RM-1-3-0-beta-1-F-001` (Music Recognition finds the song playing nearby, from Search or a tab of its own, and show) ↔ 1.3.0 `SG-RM-1-3-0-F-003` (Music Recognition finds the song playing nearby, from Search or a tab of its own, and show)
- 0.92 — 1.0.0 beta 1 `SG-RM-1-0-0-beta-1-X-001` (Pages open with their picture instead of black, and scrolling is smoother) ↔ 1.0.0 `SG-RM-1-0-0-X-002` (Smoother scrolling, and pages open with their picture instead of black)

## Existing Spotium implementations and manual links

- 343 entries already link to an 85-ID feature; mapped feature-status counts: `blocked_authorization` 24, `blocked_missing_source` 66, `implemented_in_vitrine_reusable` 1, `implemented_incomplete_in_spotium` 87, `implemented_unverified_in_spotium` 148, `incompatible_with_current_target` 5, `missing_reconstructable` 10, `unknown` 2.
- Source-reviewed manual links for previously unmapped entries (inventory statuses left unchanged):

| Roadmap entry | Version | Inventory status | Link | Evidence | Rationale |
|---|---|---|---|---|---|
| `SG-RM-0-20-0-F-001` | 0.20.0 | Not implemented | `CH-EI-06` (existing_spotium_update_flow) | `tweak/Sources/App/About/UpdateNotice.m`, `tweak/Sources/App/About/Update.m` | UpdateNotice.m runs the update check six seconds after Spotify comes up (kSettle = 6) and offers a sheet once per release through the told key. |
| `SG-RM-0-20-0-F-007` | 0.20.0 | Not implemented | `CH-EI-06` (existing_spotium_update_flow) | `tweak/Sources/App/About/UpdatePage.m`, `tweak/Sources/App/About/UpdateParser.m` | UpdatePage.m renders the GitHub Releases changelog for every release newer than the build through SGUpdateParseChanges. |
| `SG-RM-0-21-0-F-001` | 0.21.0 | Not implemented | `CH-EI-06` (existing_spotium_update_flow) | `tweak/Sources/App/About/UpdateChannel.m`, `tweak/Sources/App/About/UpdateParser.m`, `tweak/Sources/App/About/Update.m` | UpdateChannel.m and Update.m implement the channel-owned update check endpoint with policy-aware parsing. |
| `SG-RM-0-18-0-F-019` | 0.18.0 | Not implemented | Spotium tooling (existing_spotium_tooling) | `scripts/record-session.py` | scripts/record-session.py is documented as recording clean view trees screen by screen from a FLEX build whose '== mod' section records the mod's settings; this is a developer tool, not an 85-ID user feature. |
| `SG-RM-0-50-0-X-020` | 0.50.0 | Not implemented | `CH-EI-06` (chroma_internal_fix_not_present_in_spotium) | `tweak/Sources/App/About/UpdateNotice.m`, `tweak/Sources/App/About/Update.m` | Spotium's own update notice has no leftover debug line: it uses a once-per-run guard and the channel-scoped told key. This is a Chroma-internal defect note, not a missing Spotium feature. |

These links identify existing related Spotium source/tooling only. They do not prove exact release-bullet parity or Spotify 9.2.4 behavior.

## Source-reference findings

- Checked **466** `existing_source_references`: **465** exist, **1** stale.
- Recorded **3226** `evidence_references`.
- `SG-RM-1-3-0-beta-1-F-007` (1.3.0 beta 1): `tweak/Sources/Shared/Links` does not exist; current matching source: `tweak/Sources/Shared/Navigation/Links.h`, `tweak/Sources/Shared/Navigation/Links.x`. The historical inventory is unchanged; this audit records the stale path.

## Spotify 9.2.8 and blocked entries

- Explicit `dependent_on_newer_spotify` entries: **2** — `SG-RM-1-3-0-beta-4-F-001` (1.3.0 beta 4: Supports Spotify 9.2.8), `SG-RM-1-3-0-F-001` (1.3.0: Spotify 9.2.8 support. Chroma 1.3 needs Spotify 9.2.8).
- Associated releases whose target states Spotify 9.2.8: 1.3.0 beta 4, 1.3.0, 1.4.0 beta 1 — **40** entries, compatibility: dependent_on_external_service 1, dependent_on_newer_spotify 2, dependent_on_unavailable_authorized_source 16, incompatible_with_current_foundation 2, independently_implementable 19. Release association alone does not prove every bullet requires 9.2.8.
- Requires authorized source: **90** entries have that Spotium status; **25** entries have the authorized-source compatibility class.
- Requires external service: **3** entries have that Spotium status; **55** entries have the external-service compatibility class.
- Incompatible with current foundation: **5** entries; Unknown: **12** entries (need evidence before implementation).

## Prioritized new-candidate queue

Of **77** `Not implemented` entries, **46** are independent, concrete candidates; **31** are excluded/deferred with reasons: already_implemented_or_internal_review 5, branding_or_donation_excluded 1, build_or_release_meta 7, generic_release_bullet 12, needs_definition 1, release_chore 1, spotify_target_platform_meta 4. Full ranked JSON list: `outputs/phase20-roadmap-priorities.json`.

Ranking heuristic: inventory priority (high 30 / medium 10 / low 0) + classification (feature 12 / fix 8 / performance 6) + description specificity (up to 4) + existing-module surface hint (3). It is triage only; each item still needs a Spotify 9.2.4 contract/view tree before clean-room implementation.

| Rank | Score | Roadmap ID | Version | Class | Priority | Description | Triage reason |
|---:|---:|---|---|---|---|---|---|
| 1 | 49 | `SG-RM-0-21-0-F-002` | 0.21.0 | feature | high | line-timed lyrics light line by line, plain lyrics show unsynced | inventory priority high (+30); classification feature (+12); description specificity >=6 tokens (+4); mentions an existing Spotium module area (+3; surface hint only) |
| 2 | 49 | `SG-RM-0-50-0-F-003` | 0.50.0 | feature | high | a scroll through the player's lyrics hides the controls, and hiding them after a few seconds is a switch of its own | inventory priority high (+30); classification feature (+12); description specificity >=6 tokens (+4); mentions an existing Spotium module area (+3; surface hint only) |
| 3 | 49 | `SG-RM-0-50-0-F-056` | 0.50.0 | feature | high | Switch to video can be hidden from the player, under either look | inventory priority high (+30); classification feature (+12); description specificity >=6 tokens (+4); mentions an existing Spotium module area (+3; surface hint only) |
| 4 | 49 | `SG-RM-0-50-0-F-065` | 0.50.0 | feature | high | the Lyrics page leads with a live preview of the lyrics, presets under it and their sliders in a sheet, and a held word's letters rise in a wave | inventory priority high (+30); classification feature (+12); description specificity >=6 tokens (+4); mentions an existing Spotium module area (+3; surface hint only) |
| 5 | 45 | `SG-RM-0-19-0-X-001` | 0.19.0 | fix | high | a lyrics walk that lost a request to a failure is not kept as "no lyrics" for the session | inventory priority high (+30); classification fix (+8); description specificity >=6 tokens (+4); mentions an existing Spotium module area (+3; surface hint only) |
| 6 | 45 | `SG-RM-0-22-0-X-003` | 0.22.0 | fix | high | the player's more menu no longer hangs on loading and greys out lyrics for tracks no source has lyrics for | inventory priority high (+30); classification fix (+8); description specificity >=6 tokens (+4); mentions an existing Spotium module area (+3; surface hint only) |
| 7 | 45 | `SG-RM-0-50-0-X-004` | 0.50.0 | fix | high | a tapped lyrics line glides into place at once instead of back to the line sung and then jumping | inventory priority high (+30); classification fix (+8); description specificity >=6 tokens (+4); mentions an existing Spotium module area (+3; surface hint only) |
| 8 | 45 | `SG-RM-0-50-0-X-014` | 0.50.0 | fix | high | lyrics come back after the track changes while Spotify is in the background | inventory priority high (+30); classification fix (+8); description specificity >=6 tokens (+4); mentions an existing Spotium module area (+3; surface hint only) |
| 9 | 45 | `SG-RM-0-50-0-X-016` | 0.50.0 | fix | high | lyrics scrolled by hand no longer run into each other when their room changes meanwhile | inventory priority high (+30); classification fix (+8); description specificity >=6 tokens (+4); mentions an existing Spotium module area (+3; surface hint only) |
| 10 | 45 | `SG-RM-0-50-0-X-029` | 0.50.0 | fix | high | synced lyrics whose lines go back in time no longer crash the lyrics page | inventory priority high (+30); classification fix (+8); description specificity >=6 tokens (+4); mentions an existing Spotium module area (+3; surface hint only) |
| 11 | 45 | `SG-RM-0-51-0-X-004` | 0.51.0 | fix | high | Lyrics and artwork load faster, and Chroma does less work in the background | inventory priority high (+30); classification fix (+8); description specificity >=6 tokens (+4); mentions an existing Spotium module area (+3; surface hint only) |
| 12 | 45 | `SG-RM-1-0-0-beta-2-X-003` | 1.0.0 beta 2 | fix | high | Fixes for the player, lyrics and CarPlay, and the screen stays on while the lyrics are open | inventory priority high (+30); classification fix (+8); description specificity >=6 tokens (+4); mentions an existing Spotium module area (+3; surface hint only) |
| 13 | 43 | `SG-RM-0-21-1-X-002` | 0.21.1 | fix | high | trim the Lyrics settings page | inventory priority high (+30); classification fix (+8); description specificity <6 tokens (+2); mentions an existing Spotium module area (+3; surface hint only) |
| 14 | 42 | `SG-RM-1-1-0-X-001` | 1.1.0 | fix | high | Fewer crashes, and pages open faster without going black or jumping | inventory priority high (+30); classification fix (+8); description specificity >=6 tokens (+4) |
| 15 | 40 | `SG-RM-1-0-0-beta-2-X-004` | 1.0.0 beta 2 | fix | high | Fewer freezes and crashes | inventory priority high (+30); classification fix (+8); description specificity <6 tokens (+2) |
| 16 | 40 | `SG-RM-1-0-0-X-001` | 1.0.0 | fix | high | Fewer crashes and freezes | inventory priority high (+30); classification fix (+8); description specificity <6 tokens (+2) |
| 17 | 29 | `SG-RM-0-21-0-F-003` | 0.21.0 | feature | medium | the download button shows waiting, progress and downloaded, and shuffle is white when off | inventory priority medium (+10); classification feature (+12); description specificity >=6 tokens (+4); mentions an existing Spotium module area (+3; surface hint only) |
| 18 | 29 | `SG-RM-0-50-0-F-024` | 0.50.0 | feature | medium | holding either side of the cover plays faster until the finger lifts | inventory priority medium (+10); classification feature (+12); description specificity >=6 tokens (+4); mentions an existing Spotium module area (+3; surface hint only) |
| 19 | 29 | `SG-RM-0-50-0-F-045` | 0.50.0 | feature | medium | restore Connect discovery without multicast entitlement | inventory priority medium (+10); classification feature (+12); description specificity >=6 tokens (+4); mentions an existing Spotium module area (+3; surface hint only) |
| 20 | 29 | `SG-RM-1-3-0-beta-4-F-003` | 1.3.0 beta 4 | feature | medium | The line being sung can show over full-screen covers and clips | inventory priority medium (+10); classification feature (+12); description specificity >=6 tokens (+4); mentions an existing Spotium module area (+3; surface hint only) |

Ranks 21–46 are in the JSON (`priority_queue.new_candidates`).

### Excluded / deferred Not implemented entries

- **already_implemented_or_internal_review** (5): `SG-RM-0-18-0-F-019`; `SG-RM-0-20-0-F-001`; `SG-RM-0-20-0-F-007`; `SG-RM-0-21-0-F-001`; `SG-RM-0-50-0-X-020`
- **branding_or_donation_excluded** (1): `SG-RM-0-21-1-F-003`
- **build_or_release_meta** (7): `SG-RM-0-18-0-F-004`; `SG-RM-0-18-0-F-023`; `SG-RM-0-18-0-X-007`; `SG-RM-0-18-0-X-008`; `SG-RM-0-18-0-X-013`; `SG-RM-0-21-0-X-007`; `SG-RM-1-4-0-beta-1-X-003`
- **generic_release_bullet** (12): `SG-RM-0-51-0-X-005`; `SG-RM-1-0-0-beta-1-X-003`; `SG-RM-1-0-0-beta-2-X-005`; `SG-RM-1-0-0-X-004`; `SG-RM-1-1-0-X-003`; `SG-RM-1-2-0-beta-4-X-004`; `SG-RM-1-2-0-X-003`; `SG-RM-1-3-0-beta-1-X-004` …
- **needs_definition** (1): `SG-RM-0-50-0-F-039`
- **release_chore** (1): `SG-RM-0-21-1-C-001`
- **spotify_target_platform_meta** (4): `SG-RM-0-51-0-F-005`; `SG-RM-1-1-0-F-001`; `SG-RM-1-2-0-beta-4-F-001`; `SG-RM-1-2-0-F-001`

## Existing-implementation verification track

These are the top related feature IDs by number of `Partial` roadmap entries. This is a verification/extension queue, not a claim that the release bullets are already matched. Each bullet still needs manual comparison and Spotify 9.2.4 runtime evidence.

| Rank | Feature | Current status | Related Partial entries | High priority | Versions | Example roadmap IDs |
|---:|---|---|---:|---:|---|---|
| 1 | `CH-MI-01` Redesigned UI (Liquid Glass look) | `implemented_unverified_in_spotium` | 49 | 23 | 0.18.0, 0.19.0, 0.20.0, 0.22.0, 0.50.0, 0.51.0 beta 1, 1.0.0 beta 1, 1.0.0 beta 2, 1.0.0, 1.2.0 beta 4, 1.2.0, 1.3.0 beta 2, 1.3.0, 1.4.0 beta 1 | `SG-RM-0-18-0-F-016`, `SG-RM-0-18-0-F-020`, `SG-RM-0-18-0-F-021` |
| 2 | `CH-MI-06` Tab bar and mini player | `implemented_incomplete_in_spotium` | 20 | 10 | 0.18.0, 0.19.0, 0.20.0, 0.21.0, 0.50.0, 0.51.0 beta 1, 1.0.0 beta 2, 1.1.0, 1.3.0 beta 1, 1.3.0 beta 4, 1.3.0, 1.4.0 beta 1 | `SG-RM-0-18-0-F-012`, `SG-RM-0-18-0-F-015`, `SG-RM-0-19-0-F-002` |
| 3 | `CH-LS-02` Lyrics sources and source picker | `implemented_incomplete_in_spotium` | 14 | 13 | 0.18.0, 0.20.0, 0.50.0, 0.51.0 beta 1, 1.0.0 beta 1, 1.0.0, 1.2.0 | `SG-RM-0-18-0-F-003`, `SG-RM-0-18-0-F-009`, `SG-RM-0-18-0-F-010` |
| 4 | `CH-MI-11` Playlist pages | `implemented_incomplete_in_spotium` | 12 | 0 | 0.18.0, 0.19.0, 0.20.0, 0.21.0, 0.22.0, 0.50.0, 1.0.0 beta 2 | `SG-RM-0-18-0-F-017`, `SG-RM-0-18-0-X-010`, `SG-RM-0-18-0-X-011` |
| 5 | `CH-LS-01` Word-by-word lyrics and karaoke | `implemented_unverified_in_spotium` | 11 | 6 | 0.18.0, 0.50.0, 1.3.0 beta 1, 1.3.0 beta 2, 1.3.0 | `SG-RM-0-18-0-F-005`, `SG-RM-0-18-0-F-025`, `SG-RM-0-18-0-F-029` |
| 6 | `CH-MI-08` Home redesign and settings | `implemented_incomplete_in_spotium` | 8 | 5 | 0.18.0, 0.19.0, 0.51.0 beta 1, 1.2.0 beta 4, 1.2.0, 1.3.0 beta 1 | `SG-RM-0-18-0-F-008`, `SG-RM-0-18-0-F-028`, `SG-RM-0-18-0-X-004` |
| 7 | `CH-EI-06` In-app updates and What's New | `implemented_unverified_in_spotium` | 7 | 5 | 0.18.0, 0.50.0, 1.0.0 beta 2, 1.0.0 | `SG-RM-0-18-0-F-024`, `SG-RM-0-50-0-F-007`, `SG-RM-0-50-0-F-019` |
| 8 | `CH-EI-02` Live Activity | `implemented_unverified_in_spotium` | 7 | 3 | 0.18.0, 0.21.1, 0.50.0 | `SG-RM-0-18-0-F-002`, `SG-RM-0-18-0-F-018`, `SG-RM-0-18-0-F-030` |
| 9 | `CH-MI-10` Library redesign and settings | `implemented_unverified_in_spotium` | 7 | 0 | 0.18.0, 0.20.0, 0.21.0, 0.22.0, 0.50.0 | `SG-RM-0-18-0-X-006`, `SG-RM-0-20-0-X-005`, `SG-RM-0-20-0-X-007` |
| 10 | `CH-MI-09` Search redesign and settings | `implemented_incomplete_in_spotium` | 6 | 6 | 0.22.0, 1.2.0 beta 4, 1.2.0, 1.3.0 beta 2 | `SG-RM-0-22-0-F-003`, `SG-RM-1-2-0-beta-4-F-005`, `SG-RM-1-2-0-beta-4-X-001` |
| 11 | `CH-LS-03` Lyrics translation | `implemented_unverified_in_spotium` | 6 | 3 | 0.20.0, 0.50.0, 0.51.0 beta 1, 1.1.0, 1.3.0 beta 2 | `SG-RM-0-20-0-F-004`, `SG-RM-0-50-0-F-061`, `SG-RM-0-50-0-F-066` |
| 12 | `CH-AC-02` Accent colour | `implemented_unverified_in_spotium` | 6 | 2 | 0.18.0, 0.50.0, 0.51.0 beta 1, 0.51.0, 1.3.0 beta 4 | `SG-RM-0-18-0-F-033`, `SG-RM-0-50-0-F-017`, `SG-RM-0-51-0-beta-1-F-010` |

## Branding and licensing constraints

- All independent equivalents must be Spotium-native. Do not copy Chroma source, proprietary assets, private Workshop content, branding or server-backed functionality without authorization.
- Chroma Plus, Chroma Hub promotions and donation prompts are excluded; the Ko-fi entry is flagged `branding_or_donation_excluded` and is not in the queue.
- Third-party dependencies need their own licence review; Chroma binaries remain PolyForm Strict reference-only.

## What Phase 20 did not do

- No bulk implementation of roadmap items.
- No Chroma source, proprietary assets, Workshop content, Plus/Hub promotions or donation prompts were copied or reintroduced.
- No roadmap entry was marked implemented or verified from release-note text.
