# Frequently asked questions

### Is Spotium an official release?

No. This is a temporary public development repository for Spotium v4. It is not an official
release, supported update channel or stable distribution, and it is expected to be taken down
when Spotium v4 officially releases. The upcoming Spotium v4 initial publication is intended to
be a GitHub prerelease / development preview, currently **not published yet**. Its target date
is 24 December 2026 if checks are ready; stabilization is targeted before 31 December 2026 if
testing and verification support it. Dates are targets, not guarantees. See
[release notes](release-notes.md).

### Can I download an IPA or install Spotium now?

No. No IPA or `.deb` is attached to GitHub Releases, and the project website is not a Spotium
download source. The only GitHub release is an earlier unstable test prerelease
(`v3.6.2-dev.1-preview`, from the inherited 3.6.2 line), which is **not Spotium v4**, with no
IPA asset. No Spotium v4 prerelease or stable release has been published yet. A Spotium v4
development preview, when published, may be unstable, is for testing and feedback, is not an
official stable release and should not be assumed suitable for everyday use. See
[Getting started](getting-started.md).

### What works today?

A substantial amount of source is implemented — two looks, settings, lyrics, audio effects and
Pixie downloads — and host, static and simulator tests cover parts of it. However, **no feature
has been verified inside Spotify 9.2.4 on a physical device**, so every feature is labelled
**Experimental** or **In development** in the [feature overview](features/README.md). Chroma
Plus/Hub/cloud features and public installation are **Not currently available**.

### Why are the screenshots labelled “simulator”?

Because no full-app or physical-device screenshots exist yet. The public gallery shows real
Spotium settings, Workshop and redesigned player sources rendered in iOS Simulator harnesses,
clearly labelled with their fixtures. Chroma reference media and legacy promotional images are
not used as proof of Spotium. See [media provenance](../assets/README.md).

### Does Spotium unlock Spotify Premium, remove ads or let me download anything?

No. Spotium never rewrites server-side subscription state. Client-side ad/upsell hiding filters
known surfaces, but server-controlled audio ads are not removed. Paid features remain limited by
your Spotify plan. Pixie's download tools are an independent experimental addition and do not
unlock Spotify's own paid offline features.

### Is Spotium free? How is it licensed?

The root licence is **GPL-3.0**. Spotium is the authorized successor to PwEevee; the predecessor's
copyright holder grants an additional permission for eligible PwEevee code only, not a general
relicensing. Third-party components keep their own licences. Remaining provenance questions mean
distributed compiled builds are not yet authorized. See [NOTICE.md](../NOTICE.md) and
[COMMERCIAL-USE.md](../COMMERCIAL-USE.md).

### Does Spotium work with Spotify 9.2.8 or other versions?

No. Spotify 9.2.4 is the only supported target. 9.2.8 is unsupported and fail-closed in the
pipeline, and 9.1.90 is a historical reference only. See [compatibility](compatibility.md).

### Does Spotium send my data anywhere?

There is no Spotium account or backend. Settings, listening stats, audio processing and local
files stay on the device. Lyrics, AutoEq, update checks and the optional Web Player tunnel make
network requests directly from the phone; cloud translation sends lyric text to the selected
provider only when you enable it. Read [SECURITY.md](../SECURITY.md).

### Is Spotium the same as Chroma or PwEevee?

Spotium is the authorized successor to **PwEevee** and tracks a historical Chroma compatibility
audit. It is not affiliated with Chroma, Spotify or Spotify's parent company. No Chroma private
source, compiled binaries, ODS archive or unauthorized assets are distributed here. Many Chroma
Plus/community features are not implemented.

### How do I report a bug or contact the maintainer?

GitHub Issues is disabled on the temporary repository. Email **codeboy2012@spotium.dpdns.org**
with your iOS version, Spotify version, Spotium build identifier (if any) and reproduction steps.
Do not send signing certificates, decrypted IPAs or account credentials. Security reports follow
[SECURITY.md](../SECURITY.md).

### Why does the project website look different?

[spotium.dpdns.org](https://spotium.dpdns.org/) is currently an offline predecessor PwEevee page.
It is not a Spotium v4 or Spotium download, installation or update source. Repository
documentation and GitHub metadata are the authoritative status.
