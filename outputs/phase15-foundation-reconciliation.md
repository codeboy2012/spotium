# Phase 15 Foundation Requirement Reconciliation

`python3 scripts/verify-source-foundation.py --json` exits **3 (BLOCKED)**. Its 10/77 figure is calculated from 77 disposition records whose `phase7_origin.exists_in_chroma_1_2` is true. A record passes only when its `phase7_status` is exactly `implemented_unverified_in_spotium`. The other 67 are status failures or inconclusive records, not 67 missing ZIP entries.

The 77 status counts are **10 implemented_unverified_in_spotium, 36 implemented_incomplete_in_spotium, 10 blocked_missing_source, 10 blocked_authorization, 5 missing_reconstructable, 5 unknown, and 1 implemented_in_vitrine_reusable**.

The independently hashed archive is `~/Downloads/spoti.pw-1.2.0-kit.zip`, size 118084424 bytes, SHA-256 `b40cc2d6f1c08e2e8e74e65c714f29960c9fe5630f890c47ba4cb477d28932fe`, with 63 entries. `kit.json` declares Chroma 1.2.0 for Spotify 9.2.4. It contains compiled dylibs, a Live Activity extension, app-intent metadata and binary icon resources. It contains no source files, headers, Makefile, Xcode project, README or license entry. A compiled dylib is not a source equivalent.

The complete 77-record inventory is in [phase15-foundation-reconciliation.json](phase15-foundation-reconciliation.json).

Independently reproduced commands and exits were `python3 scripts/verify-source-foundation.py --json` → 3, `python3 scripts/verify-foundation.py ~/Downloads/chroma-1.2.0.ipa --mode v4 --json` → 5, and `python3 scripts/verify-ipa.py ~/Downloads/chroma-1.2.0.ipa --json` → 1. No verifier or project files were changed.
