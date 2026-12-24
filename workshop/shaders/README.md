# Shaders — Workshop category research

**Access status: gated.** `https://chroma.pw/workshop/shaders` returns HTTP 307 to `/signin` for anonymous requests. No Workshop shader entries, listings, authors, categories, download bundles or counts were accessible. The 307 body supplies only redirect metadata:

- Title: `Shaders · Workshop · Chroma`
- Description: `Backgrounds for the player that move with the music.`
- OG image: `https://chroma.pw/og/workshop-shaders.png` — HEAD 200, 370,546 bytes, `image/png`
- Redirect body: 12,529 bytes, SHA-256 `58e66c653a18159e9bb27090a62c00e0a71e84914780a964a9daa2d75498036b`
- Meta robots in redirect shell: `noindex, nofollow`

## What is in this folder

| File | Contents |
| --- | --- |
| `redirect-metadata.json` | Exact target URL, status, Location/final URL, redirect body hash and metadata |
| `public-examples.json` | Homepage showcase shaders/styles, editor demo metadata, preview media references |
| `contract-notes.md` | Facts about shader manifest/source contract 1 observed in public client JS, with limits and unknowns |
| `../schemas/inferred-shader-manifest.schema.json` | Inferred JSON Schema for player/tab-bar/logo manifests — **not official** |

## Publicly visible examples (homepage, not Workshop entries)

The public homepage (`https://chroma.pw/`) shows these curated player shaders: Prism, Ribbons, Caustics (Chroma); Waterfall (Brodes); Kinetic Type (Lush); Pulse (Darkk).

It also shows six player-shader styles with taglines: Frutiger Aero ("Bubbles and sky, early-2000s glass"), Campfire ("Sparks on every kick"), Car Radio ("The song on a dashboard stereo"), Skywriting ("The lyrics written across the sky"), Kinetic Type ("Big moving words, line by line"), Depth ("The lyrics sit in the room"). Only Frutiger Aero has a dedicated preview media pair in the public asset list (`/media/home/shaders/frutiger-aero.mp4` and `.webp`); other styles are presented in the shader reel (`/media/shaders/reel.mp4`, `.webp`). These are showcase items, not a scraped Workshop catalogue.

## Shader categories and features (what is actually known)

- **Visible categories on the public site:** player shaders (homepage copy: "Backgrounds for the player that move with the music"), lyrics shaders (separate category with its own contract), tab bar shaders (drawn behind/in/on/in front of the bar glass; see `../tab-bar/`), and logo shaders (observed in client code and the shell's New menu optional Look/Logo/Cover items, though there is no `/workshop/logo` target in this task).
- **Formats:** contract 1 WGSL shader source plus a JSON manifest; player/tab-bar/logo share one validator wrapper, lyrics shaders have a separate contract. The only evidence is publicly served website client code (chunks `2h482blayqju-.js` and `2mm5szijxrxoy.js`).
- **Running examples / downloadable bundles:** none retrieved. No original shader source or upload bundle from the Workshop was accessible.
- **Editor demo metadata:** homepage shows tabs `jewel-case.wgsl` and `manifest.json`, title "Jewel Case", by Darkk, on an "iPhone 17 Pro", with variable groups time, tilt, track, params, colours and panels Problems, Console, Performance, Device. Only metadata is recorded; the sample source is not copied.
- **Performance:** client preview code includes performance panels/FPS controls; manifest fields `fps`, `scale`, `images` budgets and bar `idle`/`overflow` exist. No device benchmark was run and no official performance guarantees were obtained.
- **Import/export expectations:** not observable without entries. The public shell points at "Publish" and client server-action names exist, but no upload or download behaviour was inspected. Versioning beyond `contract: 1` is unknown.

## Compatibility warning

Nothing here demonstrates that Chroma shaders run in Spotium or vice versa. Spotium's current shader stack is a separate clean-room declarative Metal renderer (see `../compatibility/feature-compatibility.md`). Do not claim shader compatibility without independent tests against legitimate, authorized samples.
