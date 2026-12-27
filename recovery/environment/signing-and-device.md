# Signing, device and foundation-gate status

## Signing and installation

- **Code-signing identity:** none available on the build host (0 valid code-signing identities).
- **Provisioning:** the remaining host profile is expired; Live Activity, Links and Widget
  extension profiles are absent.
- **Preview artifact:** `Spotium-4.0.0-dev.159-handoff-final-unstable.ipa` (157,064,406 bytes,
  SHA-256 `2eadb862f20b2f0615710bc440f56b1590fc6e6fa1611c29540a2ec0af9839fb`) from the supported
  `--development-preview` pipeline, which applies the project's fakesign placeholder step and
  embedded pipeline-contract entitlements. `codesign -dv` reports "code object is not signed at
  all"; `codesign --verify --deep --strict` exits 1. It has **no Apple developer signature** and
  is **not installable as-is**. The earlier `Spotium-4.0.0-dev.159-handoff-unstable.ipa`
  (SHA-256 `98c8bbeac01747240e9fa5cae6bce0ab4de49382a343e41ff1f05717701ccf12`) is preserved in the
  same external folder.
- **Installation and runtime:** no install, launch or runtime test was performed for the preview
  artifact on a physical device, simulator or Mac. The owner's own Mac launch observation is
  separate from this record.
- **Device and account data:** device identifiers, provisioning-profile details, Sideloadly
  records and any related account data are intentionally kept out of this repository. No signing
  record, device or Sideloadly state was changed.

## Foundation gate (fail-closed)

- `scripts/verify-source-foundation.py`: **32/77 requirements complete, 45 unmet — BLOCKED**
  (exit 3). The clean recovered Spotify 9.2.4 IPA is classified as a clean Spotify base, not an
  authorized Chroma foundation.
- Production pipeline (`scripts/pipeline.sh <input> --check`): refused with exit 3. The
  production `--check` path still fails closed and no production IPA was produced.
- `--development-preview` skips only the foundation gate. It still runs the Pixie verification,
  `scripts/verify-ipa.py` and `scripts/check-publishable.sh`, and labels the output as a
  development preview (Alpha).
