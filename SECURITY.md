# Security policy

## Supported scope

Spotium is a development source tree, not a published or distributed product. Security reports are
accepted for the current working tree with **Spotify 9.2.4** as the primary target. Spotify 9.2.8 is
unsupported and fail-closed; other versions are unsupported. There is no bug bounty, no security
certification and no guarantee that every subsystem has been audited.

## Reporting a vulnerability

- Email **codeboy2012@spotium.dpdns.org** with a short description, affected files, steps to
  reproduce and impact. Mark the subject as a security report.
- Security reports are accepted by email only. GitHub Issues is enabled for ordinary bug and
  feature reports, but GitHub private vulnerability reporting is disabled on this temporary
  testing repository. Do not open a public GitHub issue about a vulnerability or publish exploit
  details, credentials, tokens or personal data; if email is not possible, wait for a private
  channel. This repository restriction is temporary and not a
  Spotium product limitation. The predecessor PwEevee repository has GitHub private vulnerability
  reporting enabled; the
  [planned repository transition](docs/detailed/development/repository-transition.md) rechecks this
  setting and requires this section to be updated if the repository is renamed.
- Do not include signing certificates, `.signing.env`, provisioning profiles, Spotify account
  tokens or reference IPL/IPA files in a report.
- Please allow time for review before public disclosure. This is a volunteer project; no response
  time or fix deadline is promised.

## Security boundaries and known risks

- **Injected tweak:** Spotium runs inside Spotify's process with the permissions of the Spotify
  app. It uses Objective-C runtime swizzling, C import-slot rebinding and runtime symbol lookup.
  A bug in a hook can crash Spotify or affect its network/audio behaviour.
- **No Spotium account or backend:** the current tree has no Spotium sign-in, payment or server
  account. Chroma account/Plus features are blocked and not implemented.
- **Local data:** settings live in Spotify's `NSUserDefaults`; local files live in Spotify's
  Documents folder; audio-effect libraries and fonts live under `Application Support`; listening
  stats log to `Application Support/Spotium/Listening.tsv`; Pixie's offline lyrics write to
  `Application Support/lyrics_offline.sqlite3`. Do not put secrets in those locations or in setting
  backups exported through the share sheet.
- **Network access:** the tweak contacts lyrics providers, Apple Music, GitHub (updates and AutoEq),
  Cloudflare (optional Web Player Quick Tunnel) and Pixie's download services. Requests are made
  from the device; no Spotium server proxies them. TLS is provided by Apple's networking stack.
- **Web Player:** when enabled, it listens on the local network at port 8787 and serves a page with
  playback state, artwork and controls. The optional public link uses a Cloudflare Quick Tunnel
  with a random per-session access key validated through `GET /state`; the link is off at every
  launch and exists only after the user confirms it. Treat anyone who has a shared public URL and
  key as able to view/control playback until the tunnel is stopped.
- **Pixie Download Manager:** the vendored engine (`vendor/vitrine-pixie/`) patches Spotify's
  executable and downloads/export media at the user's request. Exported files and shared URLs can
  contain personal listening/account data. Review exports before sharing them.
- **Signing material:** `.signing.env`, `Developer/`, `.p12` files, `.mobileprovision` files and
  generated signed IPAs are gitignored and must never be committed, pasted into issues or shared.
  Build logs can include paths; redact them before posting.
- **Workflow/build scripts:** `.github/workflows/validate.yml` runs read-only static checks on
  pushes and pull requests. `.github/workflows/build-ipa.yml` is manual only, uses read-only
  permissions, runs no release or upload step, and expects a maintainer-supplied clean Spotify
  9.2.4 IPA input; it fails closed at the foundation gate (exit 3). No `chroma.pw/patcher.mjs`
  download remains. Optional signing secrets are referenced only by name and never echoed.
  `scripts/pipeline.sh` runs local tools (`cyan`, `ldid`, `dpkg-deb`, `gmake`, `xcrun`, Python,
  Rust builds). Treat build inputs and downloaded assets as untrusted until verified.
- **Third-party code:** GPL-3.0 Pixie/Vitrine components, MIT/zlib/Apache-2.0 vendored libraries and
  AutoFLEX/FLEX inspector code carry their own security posture. FLEX builds expose extra
  inspection surfaces and are not part of the release tweak.
- **Licence/distribution status:** distribution of the combined work is blocked pending the
  unresolved licence decision; this is a legal/operational blocker, not a security guarantee.

## Handling secrets in the repository

Never commit credentials. If a secret is exposed, revoke it with the issuing service first, then
remove it from history with owner approval. Do not rewrite git history as part of a normal fix.

## Disclosure

After a fix is available, we may add a short note to `CHANGELOG.md` or a security record. No
particular disclosure timeline is promised. Good-faith research that respects user data and this
policy is welcome.
