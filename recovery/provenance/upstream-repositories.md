# Upstream repositories inspected during recovery

Six external repositories were cloned on 2026-12-27 for licence and provenance research. They
were kept outside the repository as reference only; no code from these clones was imported into
this repository by the recovery work, and the clones are not committed.

| Repository | URL | Branch | Commit | Licence finding |
|---|---|---|---|---|
| Taurus | `https://gitlab.com/taurustweak/taurus.git` | `main` | `1217a959115486a5186f8ac5dac727f6bd139e99` | `LICENSE` is PolyForm Strict 1.0.0 (Required Notice: Copyright Vojtěch Škopek); README claims GPL-3.0 for Chroma-derived code and built-in Premium support. Conflict unresolved: do not import. |
| Taurus-3 | `https://gitlab.com/useriscoolb/taurus-3` | `main` | `28ce3cad3c67fbfbea63e5e44ff25188217d1e52` | Same PolyForm Strict 1.0.0 `LICENSE` and README discrepancy; supports 9.1.x only. Do not import. |
| spoti.pw (Chroma) | `https://github.com/skopevoj/spoti.pw` | `main` | `031be5df5f3bf26ee40dfbaf43b6d5c4eaed1716` | `LICENSE` PolyForm Strict 1.0.0; README states current source is PolyForm Strict while releases up to v0.21.1 remain GPL-3.0. Reference only. |
| EeveeSpotifyReincarnated | `https://github.com/SideloadLabs/EeveeSpotifyReincarnated` | `Master` | `f733e46063398fd64e86e7e520cb51652aead8af` | `LICENSE` GPL-3.0; README describes Premium spoofing and free listening, which conflicts with Spotium policy. Reference only; no Premium bypass implementation is published from this work. |
| Vitrine | `https://github.com/My-Name-Is-Jeff/vitrine` | `main` | `310e72dc60e38e8cceb65be899027d1b1015eacb` | `LICENSE` GPL-3.0; fork of spoti.pw 0.21.1 with later changes; README credits ad-blocking and "Premium state" ports from EeveeSpotifyReincarnated. Reference only. |
| Vitrine-Pixie | `https://github.com/Glongq/Vitrine-Pixie` | `main` | `72083a1cf62085e6fd1d1282df6c1bcf910997e2` | `LICENSE` GPL-3.0; fork of Vitrine with Pixie Manager 1.5 and 9.2.4 support. Reference only. |

Licence files are byte-identical inside each group:

- Taurus / Taurus-3 / spoti.pw `LICENSE` SHA-256:
  `29885bbe8c73cf6a8775f292f6021e74b6661741e0474e514cd3789c0fc92bf3`.
- EeveeSpotifyReincarnated / Vitrine / Vitrine-Pixie `LICENSE` SHA-256:
  `3972dc9744f6499f0f9b2dbf76696f2ae7ad8af9b23dde66d6af86c9dfb36986`.

Additional notices exist in vendored directories of those upstreams (for example WDL/libbs2b,
FLEX, Clover, AMLL CC0, Pixie GPL-3.0, M4A notices); attribution was not stripped. Spotium's own
component attribution lives in
[third-party components](../../docs/detailed/licensing-and-provenance/third-party-components.md),
[NOTICE.md](../../NOTICE.md) and the in-app Licenses page. Pinned revisions are in
[the revisions manifest](../manifests/upstream-revisions.txt).
