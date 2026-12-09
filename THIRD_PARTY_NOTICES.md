# Third-party notices

Markdown Sticky Preview is MIT-licensed (see `LICENSE`). It uses the
following third-party software, included or referenced as noted. Their
licences are shipped with the bundle / referenced below.

## Bundled with the bundle (in `Support/vendor/`)

- **kramdown** 2.4.0 — pure-Ruby Markdown converter (GFM parsing).
  MIT licence; see `Support/vendor/kramdown-2.4.0/LICENSE`.
  Copyright (C) 2009–2013 Thomas Leitner and contributors.
- **kramdown-parser-gfm** 1.1.0 — GitHub Flavored Markdown parser for
  kramdown. MIT licence; see
  `Support/vendor/kramdown-parser-gfm-1.1.0/LICENSE`.

## Bundled themes (adapted, in `Support/themes/`)

- **github-markdown-css** — GitHub-style Markdown stylesheet by
  Sindre Sorhus, MIT licence (see
  `Support/themes/github-markdown-css.LICENSE.txt`).
  `github.css` / `github-dark.css` are adapted from it: `.markdown-body`
  selectors retargeted to `#tm_webpreview_content`, and its
  light/dark `prefers-color-scheme` blocks resolved statically into
  the two single-scheme files. The original `sticky.css` theme is
  authored for this project.

## Theme inspiration (no code copied)

The `paper`, `calm`, `focus`, `bold`, `quiet`, `graphite`, `dusk`, and
`midnight` themes (`tools/generate_themes.py`) use palettes and font
pairings inspired by the built-in presets of **Markdown Preview**
(https://github.com/pluk-inc/markdown-preview, MIT licence). The CSS
itself is authored for this project; a couple of link accents are
lightened derivatives for contrast, as noted in the generator.

## Loaded from CDN at preview time (not redistributed)

- **MathJax** 3 (Apache License 2.0) — typesets `$…$` / `$$…$$` math.
  Loaded from jsDelivr only when a document contains math.
- **Mermaid** 10 (MIT) — renders ` ```mermaid ` diagrams. Loaded from
  jsDelivr only when a document contains a Mermaid block.
  If you are offline, math/Mermaid source is shown inert and everything
  else still renders.

## Runtime environment (not redistributed)

- **TextMate** (Macromates) Bundle Support libraries
  (`tm/htmloutput`, `tm/markdown`) are used at runtime when available,
  as documented for TextMate bundle development. No TextMate code is
  included in this repository beyond the standard bundle format files
  written for this project.
