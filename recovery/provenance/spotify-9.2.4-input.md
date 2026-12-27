# Spotify 9.2.4 input provenance

The build and tests use a clean, decrypted Spotify 9.2.4 IPA. The binary is stored only in the
external recovery folder; this page and the checksum manifest record its provenance.

| Field | Value |
|---|---|
| Source release | `https://github.com/ShawnHarmony/SpotifyArchive/releases/tag/spotifyarchive` |
| Asset | `com.spotify.client-9.2.4-Decrypted.ipa` |
| Asset URL | `https://github.com/ShawnHarmony/SpotifyArchive/releases/download/spotifyarchive/com.spotify.client-9.2.4-Decrypted.ipa` |
| Release publisher / date | `ShawnHarmony`, 2026-12-04T02:30:14Z |
| Nature | Public third-party decrypted archive for modding/testing; not an official Spotify distribution, no repository licence declared |
| Retrieved | 2026-12-27 (HTTP 200) |
| Size | 153,511,393 bytes |
| SHA-256 | `4d15221d2f5e3ffa54f97d58cab765aa98859d464ceb6a686876b6b90cd20764` |
| Digest check | Matches the GitHub release asset digest and the recorded dev.3 input hash |
| Bundle / version / build | `com.spotify.client` / `9.2.4` / `920402656` |
| Architecture | arm64 (thin), minimum iOS 16.1, `UIDeviceFamily` 1 and 2 |
| Executable UUID | `D7A6A3AE-1B3A-3F7C-9F90-29D39340D28E` |
| Encryption | `LC_ENCRYPTION_INFO_64 cryptid 0` |
| Archive check | Valid ZIP; 845 files under `Payload/`; no `__MACOSX`, no `decrypt.day`, no Spotium/SpotifyGlass/PwEevee artifacts or injected dylibs |

Clean-input checks:

- `scripts/verify-preflight.py <input> --json`: exit 0, 27/27 PASS.
- `scripts/verify-foundation.py <input> --mode identify`: exit 0, `kind=clean-spotify`,
  `integration=not-a-chroma-foundation`.
- `scripts/pipeline.sh <input> --check`: exit 3 (foundation gate BLOCKED, as required); writes no
  IPA.

A different earlier 9.2.4 archive (`com.spotify.client_v9.2.4_und3fined.ipa`, 165,540,314 bytes)
was referenced in older phase records and is not this input. This input is the one used for the
Development Preview builds. See [the manifest](../manifests/spotify-input.sha256).
