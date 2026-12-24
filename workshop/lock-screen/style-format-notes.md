# Lock-screen style format notes — observed in public web preview code

**Evidence:** public client chunk `https://chroma.pw/_next/static/chunks/3k6dq3b6admps.js` (142,761 bytes; SHA-256 `66bf8eb130b912df0ef87f7aadf574d9d07481d02486840a47d0fda205f2de51`), retrieved 23 December 2026. Scope note: this is the **public website preview renderer**, not a published Chroma specification. It is not verified that the native app uses the same engine, and no Workshop lock-screen style record or bundle was accessible. CSS/HTML bodies of built-ins are not copied.

Inferred partial schema: [`../schemas/inferred-lock-style.schema.json`](../schemas/inferred-lock-style.schema.json).

## 1. Engine summary

- Engine version constant: `ENGINE_VERSION 1`.
- Card canvas: **1080 × 1440** (`CARD`).
- Inputs: style `{css, template?}` plus card data and cover image; the engine returns draw commands/checks for a card.
- Rendering target: public browser previews (canvas-like card renderer), with checker diagnostics for CSS/HTML.
- **Not** a full browser engine: it implements a sandboxed CSS subset and an HTML-like template subset, with no network loading.

## 2. Limits observed

| Limit | Value | Observed client message / note |
| --- | --- | --- |
| CSS | 65,536 characters | `The CSS is over 64 KB.` |
| Template | 8,192 characters | `The template is over 8 KB.` |
| Style name | 40 characters | Editor rejects placeholder names such as "Untitled" / "Copy of" for built-in/custom naming in observed paths |
| Font families | 32 (`FONTS_MAX` exported) | Exact enforcement semantics for custom styles unverified |
| Character count caveat | JavaScript string length, not verified server byte limits | |

`@import` is an error: the observed message says a style is one file and cannot load anything. `@font-face` is not supported; the diagnostic says to use a font from the Workshop's fonts by family name. Dynamic pseudo-classes `:hover`, `:focus`, `:visited` are unsupported because nothing on a card is hovered/focused/visited.

## 3. Default template

When no template is supplied, the rendered default card structure is equivalent to:

```html
<div class="card" data-kind="{{kind}}" data-index="{{index}}" data-count="{{count}}" lang="{{lang}}" dir="{{dir}}">
  <div class="bg"></div>
  {{#title}}<div class="meta"><span class="title">{{title}}</span> <span class="artist">{{artist}}</span></div>{{/title}}
  {{#prev}}<div class="prev" data-time="{{prevTime}}">{{prev}}</div>{{/prev}}
  <div class="line" data-time="{{time}}">{{#words}}<span class="w" style="--i: {{i}}">{{word}}</span> {{/words}}</div>
  {{#translation}}<div class="tr">{{translation}}</div>{{/translation}}
  {{#next}}<div class="next" data-time="{{nextTime}}">{{next}}</div>{{/next}}
</div>
```

This markup is a factual summary of the public default template, not a style recommendation.

### Template syntax

- `{{value}}` inserts an HTML-escaped value.
- `{{#key}}...{{/key}}` is a truthy/list block (e.g. title, prev, words, translation, next). For the `words` list, inner `{{word}}` and `{{i}}` iterate over each word entry.
- `{{^key}}...{{/key}}` is an inverted block.
- Unclosed blocks are errors; unknown variables produce warnings such as the observed pattern `{{x}} is not something a card has.`
- Unknown tags are rendered as `span`. Allowed tags: `div, span, p, b, i, em, strong, small, br, section, header, footer, main, article, aside, figure, figcaption, h1–h6, blockquote, q, u, s, mark, sup, sub`; a small void-tag set includes `br, hr, img, wbr`.
- Attributes are allowed except event handlers (`on*`); inline `style` is parsed by the CSS engine.

### Card data fields

`kind, index, count, lang, dir, line, prev, next, translation, time, prevTime, nextTime, title, artist, album, progress, clock, hour, minute, period, date, weekday, day, month, year, words[{word, i}]`.

## 4. CSS surface

**Variables supplied by the host:** `--cover`, `--accent`, `--c1`, `--c2`, `--c3`, `--c4`, `--progress`, `--index`, `--count`, `--chars`, `--fit`, `--words`, `--hour`, `--minute`, `--card-width`, `--card-height`, `--safe-top`, `--safe-bottom`.

- Custom properties/`var()`, proportional container units (`cqw`/`%`/`px`), and a broad set of layout, paint, text, filter, transform and animation properties are implemented.
- Selectors include type/`#id`/`.class`, attribute selectors, `:nth-*`, `:only-*`, `:empty`, `:root`, `:lang`, `:not`, `:is`, `:where`, combinators (` `, `>`, `+`, `~`); only `::before`/`::after` pseudo-elements (not inside `:is`/`:not`/`:where`).
- At-rules: `@keyframes`/`@-webkit-keyframes` handled; nested `@media`, `@supports`, `@layer`, `@container` parsed; `@font-feature-values` skipped/handled; `@import` error; `@font-face` warning; other at-rules unsupported/warned.
- Unknown properties/values produce warnings and are ignored.
- This is a custom subset, not standards-complete CSS. Implementers should port the **observed supported subset and diagnostics**, not assume a browser engine will match.

## 5. Built-in styles in the public client

Evidence: public client chunk `3k6dq3b6admps.js` (module 565238/420211). `css_chars` is JS string length (characters), not bytes; CSS bodies are not copied. Built-in styles are preview presets, not Workshop entries.

| ID | Name | Font family | CSS chars | Note |
| --- | --- | --- | ---: | --- |
| `builtin:classic` | Classic | — | 569 | First-line comment: "The cover blurred behind bold white lines, like the lock screen lyrics have always looked." |
| `builtin:poster` | Poster | Oswald | 633 | |
| `builtin:receipt` | Receipt | Space Mono | 868 | |
| `builtin:stickers` | Stickers | Syne | 590 | |
| `builtin:vinyl` | Vinyl | Instrument Serif | 792 | |
| `builtin:messages` | Messages | — | 773 | |
| `builtin:number` | Line number | Geist | 802 | |
| `builtin:subtitles` | Subtitles | Geist Mono | 745 | |
| `builtin:duotone` | Duotone | Geist | 570 | |
| `builtin:polaroid` | Polaroid | Caveat | 979 | |
| `builtin:tiles` | Tiles | Geist | 700 | |
| `builtin:print` | Print | Playfair Display | 753 | |
| `builtin:starburst` | Starburst | Geist | 973 | |
| `builtin:cover-letters` | Cover in letters | Oswald | 648 | |
| `builtin:window` | Window | Instrument Serif | 867 | |
| `builtin:rgb` | RGB split | Space Mono | 890 | |

The homepage showcases **Vinyl, Poster, Messages, Polaroid and Stickers** (all by Chroma), with preview video/WebP pairs under `/media/home/lock-styles/`.

## 6. Unknowns and cautions

- The actual Workshop style JSON/persistence schema, bundle layout, server-side validation, size limits and versioning are unknown.
- Whether users can supply arbitrary fonts or only pick Workshop font families is only partially observed; `@font-face` is rejected in CSS, and the rendering input does not show a font upload path.
- The native Chroma app's lock-screen renderer and how it puts a custom style on the real lock screen are unverified. Do not infer native capability from the web preview.
- No title/author/license fields for custom styles were observed beyond the editor name limit.
