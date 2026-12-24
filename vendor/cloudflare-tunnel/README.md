# Spotium Cloudflare Quick Tunnel engine

An on-device Cloudflare Quick Tunnel engine for the Web Player's optional public link. It runs
entirely inside the Spotium process (no `cloudflared` binary, no helper app, no companion device or
VPS) and exposes only the local Web Player at `127.0.0.1:8787`.

## Source and license

- `upstream/` is `cloudflare-quick-tunnel` v0.3.1 from
  `https://github.com/lordmacu/cloudflare-quick-tunnel-rs`, commit `0473d5d`
  (MIT OR Apache-2.0; see `upstream/LICENSE-MIT`, `upstream/LICENSE-APACHE` and
  `upstream/THIRD_PARTY_NOTICES.md`). Unused example/test/workspace files were left out; the crate
  manifest at `upstream/Cargo.toml` is a trimmed copy of the upstream manifest.
- Patch in `upstream/src/manager.rs`: adds `TunnelStatus { Connected, Reconnecting, Failed }` and a
  `status()` watch receiver on `QuickTunnelHandle`; the primary connection's reactor updates it on
  reconnect and final failure. Other behavior is unchanged.
- `src/lib.rs` and `include/SpotiumCloudflareTunnel.h` are Spotium's C ABI wrapper (MIT).
- `Cargo.lock` pins the transitive crates. Building needs Rust 1.86 or newer (tested with 1.100.1)
  and fetches crates from crates.io; the built static library needs no Rust at runtime.

## Build

```sh
make PLATFORM=ios   # aarch64-apple-ios      -> build/ios/libspotium_cloudflare_tunnel.a
make PLATFORM=sim   # x86_64-apple-ios       -> build/sim/libspotium_cloudflare_tunnel.a
make PLATFORM=mac   # x86_64-apple-darwin    -> build/mac/libspotium_cloudflare_tunnel.a
```

Install the targets with `rustup target add aarch64-apple-ios x86_64-apple-ios x86_64-apple-darwin`.
The Makefile exports `IPHONEOS_DEPLOYMENT_TARGET=16.0` to match the tweak. Output files land in
`build/`, which is ignored by git. `tweak/Makefile` rebuilds the iOS library through
`sg-cloudflare-tunnel` before the tweak link.

## Behavior

- QUIC (UDP 7844) with TLS SNI `quic.cftunnel.com`, ALPN `argotunnel`; edge discovery by SRV
  `_v2-origintunneld._tcp.argotunnel.com` with a DNS-over-TLS fallback; pinned Cloudflare edge roots
  from `upstream/cf-edge-roots.pem`.
- One HA connection. Start budget is 45 seconds; graceful shutdown waits up to 5 seconds.
- C ABI: `SGCloudflareTunnelStart(port, callback, context)`, `SGCloudflareTunnelStop(handle)`,
  `SGCloudflareTunnelRelease(handle)`. Events: `Active` (1, real base URL), `Reconnecting` (2),
  `Failed` (3, terminal, short detail), `Stopped` (4, terminal). A start gets exactly one terminal
  event; stopping during start reports `Stopped`, not `Active`.
- The wrapper installs no tracing subscriber and does not log or return API credentials. Upstream
  `tracing` calls stay silent unless the host installs a subscriber.
- `tweak/Sources/Shared/WebPlayer/WebPlayerTunnel.m` owns the URL validation, per-session access
  key, health check (`GET /state` with `X-Spotium-Key`), state machine and lifecycle. See
  `SPOTIUM-IMPLEMENTATION-RECORD.md` at the repository root for the full security and test notes.
