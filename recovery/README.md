# Spotium recovery records

Sanitized recovery records for Spotium v4 (Development Build 159 handoff, December 2026). This
directory is a curated record, not a copy of the external recovery folder. The recovered Spotify
input, IPA and DEB binaries, signing certificates and profiles, Sideloadly data, device
identifiers, raw Chroma evidence, upstream Git clones, temporary build directories, simulator
caches and build logs stay outside Git.

## Contents

- [environment/toolchain.md](environment/toolchain.md) — host, Xcode, SDK, compiler and tool
  versions used for the build and checks.
- [environment/signing-and-device.md](environment/signing-and-device.md) — signing, provisioning,
  device and foundation-gate status; why the preview is unsigned and untested on a device.
- [provenance/spotify-9.2.4-input.md](provenance/spotify-9.2.4-input.md) — public source, size,
  SHA-256 and identity of the clean Spotify 9.2.4 input.
- [provenance/upstream-repositories.md](provenance/upstream-repositories.md) — the six upstream
  repositories inspected during recovery, their commits, licences and findings.
- [manifests/spotify-input.sha256](manifests/spotify-input.sha256) — checksum manifest for the
  Spotify input (the binary is kept externally).
- [manifests/upstream-revisions.txt](manifests/upstream-revisions.txt) — pinned upstream revisions.
- [manifests/preview-artifacts.sha256](manifests/preview-artifacts.sha256) — checksums of the
  externally stored Development Preview artifacts.
- [reports/build-159-handoff.md](reports/build-159-handoff.md) — final audit, verification and
  preview-artifact report for this handoff.

Build and test instructions live in the normal documentation:
[building](../docs/detailed/development/building.md),
[testing](../docs/detailed/development/testing.md),
[versioning](../docs/detailed/development/versioning.md) and
[compatibility](../docs/compatibility.md).
