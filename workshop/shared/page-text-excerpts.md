# Short public page excerpts

Excerpts are short, attributed quotations from anonymously accessible pages on 23 December 2026. Full page bodies are not copied into this archive. All URLs are on `https://chroma.pw`.

## `/workshop/*` redirect shells — metadata only

Anonymous `GET` to each target returns HTTP 307 with `Location: /signin` and a cache-control of `private, no-cache, no-store, max-age=0, must-revalidate`. The response body is a Next.js redirect/error shell with page metadata (title, description, Open Graph title/URL/image, `robots: noindex, nofollow`). **It is not Workshop content.** Details and hashes are in each category's `redirect-metadata.json` and in `http-evidence.json`.

| Route | Title in 307 shell | Description in 307 shell | OG image |
| --- | --- | --- | --- |
| `/workshop/shaders` | `Shaders · Workshop · Chroma` | `Backgrounds for the player that move with the music.` | `/og/workshop-shaders.png` (200, 370,546 B) |
| `/workshop/lyrics` | `Lyrics · Workshop · Chroma` | `How the lyrics look as they are sung.` | `/og/workshop-lyrics.png` (200, 362,945 B) |
| `/workshop/tab-bar` | `Tab bar · Workshop · Chroma` | `Shaders drawn in the tab bar's glass, behind it, on it or in front, moving with the music and the taps.` | `/og/workshop-tab-bar.png` (404) |
| `/workshop/lock-screen` | `Lock screen · Workshop · Chroma` | `How lyrics look on the lock screen.` | `/og/workshop-lock-screen.png` (200, 438,574 B) |
| `/workshop/presets` | `Presets · Workshop · Chroma` | `Equalizer, reverb and effects, with every file they bring listed.` | `/og/workshop-presets.png` (200, 401,802 B) |
| `/workshop` | `Workshop · Chroma` | `Shaders, lyrics shaders, tab bar shaders, lock screen styles and sound presets that people make for Chroma.` | `/og/workshop.png` (200, 525,973 B) |

## `/signin` — accessible, not authenticated

Final destination of the redirects: `https://chroma.pw/signin` (HTTP 200, 17,486 bytes, `x-robots-tag: noindex, nofollow`, cache-control `no-store`).

Observed visible controls:

- Heading `Sign in`; text `A code goes to your e-mail. The first sign-in creates the account.`
- Button `Send code`; link `Use a password instead`.
- `/signin?step=password` (HTTP 200, 18,043 bytes): text `With the password set on your account page.`; button `Sign in`; link `Get a code instead`.

No credentials were entered and no sign-in attempt was made.

## Homepage `/` — accessible

HTTP 200, 273,040 bytes, SHA-256 `ed99a394637f5246b002c40c190d77ef83e5dcdae1a7dc952b6af6c0baa4ec18`.

Representative short excerpts:

- Workshop shell: `Shaders, lyrics shaders, tab bar shaders, lock screen styles and sound presets that people make for Chroma.`
- Hub: `Made by the people who use it. Shaders, lyrics shaders, lock screen styles and sound presets that people make and share. Heart the ones you like and they're one tap away on your phone.` Observed labels include `Chroma Hub` (`Everything people share, in the app`) and `One tap` (`Get a style and it's on`).
- Shader editor: `A shader is code. Write one in the browser, watch it play on a phone beside the editor, and share it in the Workshop.` and `Connect your iPhone and the editor shows what it draws as it draws it: the frame, how long it took, every value the shader got. Tilt the phone and watch the numbers follow.`
- Lock screen style copy: `From the Workshop, or your own in CSS`.
- Sound presets section: title `Sound presets`; five homepage demo cards named `Warm`, `Bass`, `Vocal`, `Electronic`, `Late night` (all shown as Chroma in preview code).
- Lyrics section: `Each word lights up as it's sung, and the lines around it blur. Tap a line to jump there.`

Homepage showcase names/authors and preview asset references are recorded in each category's `public-examples.json`, not invented as Workshop entries.

## `/terms` — last updated 30 November 2026

HTTP 200, 54,614 bytes, SHA-256 `884f2592e344f0c1290aa297188e3297ecf0034a5d22e7d8e2638c445168359c`.

Workshop-related points (see [`../references/attribution-and-licensing.md`](../references/attribution-and-licensing.md) for context and exact short quotes):

- The Workshop clause names `shaders, lyrics shaders, lock screen styles and audio presets`.
- Creators keep ownership and grant Chroma a licence to keep, show, send, promote and change what they send; deletion stops Chroma offering it.
- Other users may use Workshop items only in Chroma; downloading, copying, extracting for use elsewhere, or passing them on is prohibited. Sending for review or publishing a preset accepts this.
- Chroma's code is under PolyForm Strict 1.0.0.

## `/privacy` — last updated 22 December 2026

HTTP 200, 56,530 bytes, SHA-256 `2a3e6f0b1f98dcd63646a34654029ff4a952278a4e429e6abe97a84baa1110e7`.

Workshop-related points (paraphrase of the public policy):

- The app version-checks downloaded shaders, lyrics shaders and lock-screen styles against `chroma.pw`.
- Audio presets and AutoEq lists are downloaded from `chroma.pw`.
- Shared audio presets in Library are reported to `chroma.pw`.

## `/patch` — accessible

HTTP 200, 49,230 bytes, SHA-256 `a6b438e0977d71d4eff4921e5fd37f51a0e035643b62b8803167a99b51770599`. Public patch-notes page; not used as a primary source for Workshop format details in this pass.

## `/robots.txt` — accessible

HTTP 200, 1,248 bytes, SHA-256 `8fa3036c68bfcbd32365f6225d24333264093b7cd38d306e106b4dbdc934fd5b`. Contains content-signal explanatory comments only, with no crawl directives or sitemap link.
