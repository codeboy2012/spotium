# Networking

Spotium changes Spotify's network traffic for privacy and cleanup, routes Pixie's downloads through
the engine, adds lyrics/translation/update/artwork requests of its own, and can expose a local Web
Player with an optional Cloudflare Quick Tunnel. All network code runs inside Spotify's process
under its sandbox; Spotium has no backend of its own.

## Where network hooks live

`Shared/AdBlock` is the network-hook layer. It is also used by the Pixie integration and therefore
installs when ads/upsell filtering or a Pixie capability is active.

- `AdNetwork.x` hooks Spotify's `NSURLSession` data-loading methods (delegate, one-argument
  `dataTaskWithRequest:` and completion-handler `dataTaskWithRequest:completionHandler:`; the
  `__NSURLSessionLocal` variants only when that class overrides the selector itself) plus the
  session delegate methods. It decides per request:
  - Ads/upsell/sponsor endpoints → return an empty/ad-free synthetic reply.
  - `spclient`/`color-lyrics` responses → apply lyrics swaps (`LyricsHook.x`), ad/upsell removals
    and Pixie attribute/remote-config rewrites (`PixieNetwork.m`) when the corresponding capability
    is present.
  - Requests Spotium itself makes (lyrics sources, translations, artwork, updates, AutoEq) are not
    intercepted (they bypass the hook or carry `SGLyricsOwnRequestKey`).
- Hook installation covers two request paths: the Objective-C session/data-task path and a
  `NSURLProtocol`-style final interception in `AdBlock.m`/`BlockTelemetry` as applicable. The
  9.2-only URL shapes (account attributes, remote-config, download capability paths) are selected
  with `SGSpotifyUses92Architecture()`; otherwise the conservative 9.1 shape is used. Version
  `9.2.8` never reaches here through a supported build.
- Response rewriting limits: bodies above 4 MiB pass through untouched; a pinned 304 replay returns
  the previously rewritten body rather than an empty response; Content-Length is recalculated for
  changed bodies. The last rewritten body for each patched path is cached for a 304 replay and
  cleared when a rewrite fails. Unknown shapes pass through.
- **This is static architecture documentation.** The actual hook selectors and every URL shape are
  reverse-engineered, and no request capture has been verified on a device in Phases 5–8.

## Privacy, telemetry and ads

| Feature | Key(s) | Behaviour |
|---|---|---|
| Block telemetry | `spotifyglass.blockTelemetry` | Drops Spotify's telemetry/event-log upload endpoints; does **not** block Spotify login, playback or metadata APIs. |
| Block ads/sponsors | `spotifyglass.adblock` family (`AdBlock.m`, `Clutter.m`, `FlagPages.m`) | Filters app ad requests on this device (ad slots, upsell banners, sponsored cards and flags); `spotifyglass.adblock.*` sub-switches choose surfaces. Server-controlled audio ads between songs are not blocked. |
| Clutter removal | `spotifyglass.hide.*` keys, `Clutter.m` and `ClutterSettings.m` | Hides home/section clutter through response shape and UI; the response edits depend on the same 9.2 shapes. |
| Update check | `spotipw.usage` (default on, outside reset prefix) | One daily GitHub releases request when About checks for updates; turning it off disables the update check. It is the only first-party Spotium network request besides feature requests the user triggers. |
| Blocked artists | `spotifyglass.artistBlock*` | Filters blocked artists/tracks out of Spotify's responses and skips them in playback; the image/API shapes are reverse-engineered and unverified on a device. |

`Flags.x` (see [Settings](settings-and-preferences.md)) also forces certain Spotify config flags
locally; this is separate from network response rewriting.

## Pixie network integration

`PixieNetwork.m` is called from the AdNetwork hook and rewrites what Pixie needs:

- Offline account attributes (`SAPRewriteOfflineAccountAttributes`) so Spotify's offline mode points
  at Pixie's native offline service.
- Download/offline capability flags and remote configuration, using engine capability checks.
- The host does not parse download URLs and does not intercept Pixie's download traffic; only the
  Spotify-facing responses are adjusted. See [Pixie](pixie.md) and
  `docs/detailed/research-and-evidence/pixie/pixie-integration-architecture.md` for the full boundary.

## Outbound requests from Spotium

| Purpose | Destination | Trigger | Notes |
|---|---|---|---|
| Lyrics | Spicy Lyrics, BiniLyrics, AMLL, Musixmatch, Unison, NetEase, LRCLIB, PetitLyrics, QQ Music, KuGou, Genius (and imported local LRC files) | Track change / lyrics view when source enabled | No Spotify token is sent to a lyrics source; the Spotify authorization header is only attached to Spotify's own `spotify.canvaz.cache` request. Spicy Lyrics uses the user's own key from Keychain and requires provider/sync-maker credit; failed/timed-out requests are not cached as “no lyrics”. |
| Translations | Apple's on-device translation where available; configured cloud provider via `CloudTranslation.m` | User enables translation or every-song translation | Text sent depends on provider and language; documented in the translation section. |
| AutoEq headphone data | `raw.githubusercontent.com`/`cdn.jsdelivr.net` AutoEq `INDEX.md` and result files | Opening Headphones/AutoEq page; cached one month in Caches | The only non-lyrics third-party data fetch besides Apple Music artwork. |
| Animated lock-screen artwork | Apple Music catalog / artwork CDN; Spotify Canvas metadata | Track on lock screen with animated artwork on (iOS 26+) | Caches clips up to 120 MB. |
| Updates | Production: GitHub releases API for `codeboy2012/PwEevee` (legacy compatible feed). Development previews: `codeboy2012/spotium` prereleases only, in separate caches | About/Mod Settings check (at most every 6 h) if `spotipw.usage` on | No account data is sent. Production and preview state stay isolated. |
| Web Player | Local HTTP server on the phone (`0.0.0.0:8787` while enabled on Wi-Fi) and, only after confirmation, a Cloudflare Quick Tunnel | User turns Web Player on; user turns Quick Tunnel on | See below. |
| Live Activity | None | — | Widget updates are local via App Groups/user defaults; no push server. |

## Web Player

`Shared/WebPlayer` serves a self-contained HTML page from a small HTTP server inside Spotify:

- **Enable:** `spotifyglass.webplayer` (off by default). When on and Spotify is in the foreground
  on Wi-Fi, the runtime starts the listener on port 8787 and shows `http://<wifi-ip>:8787` in the
  settings page; when no Wi-Fi address is available the status reads waiting. Port 8787 can be
  taken by another app; the page then reports “Could not start the server on port 8787”. The
  runtime stops the listener in the background and restarts it on return.
- **Endpoints:** the server handles `GET /` (page), `GET /state`, `GET /artwork` and `POST
  /control` (play/pause, skip, seek, volume, shuffle/repeat according to
  `SGPlayerControlCapabilities()`), plus a small static asset surface. Page polling is adaptive
  and pauses when hidden. `NSLocalNetworkUsageDescription` is set in `plist/liquid-glass.plist`.
- **Optional public link:** `spotifyglass.webplayer.tunnel` is forced off at every launch. Turning
  it on asks for confirmation (anyone with the link can view and control playback), starts the
  on-device Rust Quick Tunnel crate under `vendor/cloudflare-tunnel/` (Cloudflare Quick Tunnel;
  vendored engine MIT/Apache-2.0, wrapper MIT, requires Rust 1.86+ to build), and generates a
  random per-session access key. While the tunnel is active the HTTP server requires
  `X-Spotium-Key` (or the matching key on the `/state` health check) for loopback requests to
  `/state`, `/artwork` and `/control`. The public URL is shown as `https://<name>.trycloudflare.com/#k=<key>`
  **only after** `https://<name>.trycloudflare.com/state` answers 200 with the key. Replacing a
  tunnel stops the old engine and waits for its terminal event before starting a new one. The link
  dies when the tunnel stops, Web Player is turned off, Spotify closes or the connection drops;
  returning to the foreground re-checks it and creates a new link if the old one is dead.
- **Trust boundary:** anyone who has the full public link can control playback until the tunnel is
  stopped. Share it like a password. The local network server is visible to devices on the same
  network (e.g. Wi-Fi at home or a venue); do not enable it on untrusted networks.
- **Tests:** `harness/web-player` (simulator/static tests of server routes, access-key gating and
  page runtime; recorded passing in `outputs/test-results.md`). The Rust engine is unchanged from
  its crate and is not modified by Spotium. Real-device tunneling is unverified.

## Failure behaviour and limits

- Requests that cannot be parsed or exceed limits pass through; Spotify's connectivity is not
  replaced. If a rewrite throws, the original response is used.
- A missing network class (Spotify refactor) logs via `SGRequireClasses`; the hook stays inactive.
- Update checks fail silently and are throttled to once every six hours.
- AutoEq's index fetch falls back to the cached copy; no cached copy leaves Headphones empty with
  an error row.
- Web Player server and tunnel errors are shown as status text on its settings page; the tunnel
  never enables itself after a relaunch.
- **No traffic capture, TLS inspection or firewall test has been performed on a device.** All hook
  shapes and endpoint behaviours are static/unverified on Spotify 9.2.4.

## Related documents

- [Pixie](pixie.md)
- [Lyrics](lyrics.md)
- [Settings and preferences](settings-and-preferences.md)
- [Spotify compatibility](spotify-compatibility.md)
- [SECURITY.md](../../../SECURITY.md)
