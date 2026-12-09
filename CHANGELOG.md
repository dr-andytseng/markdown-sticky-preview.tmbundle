# Changelog

All notable changes to this project will be documented in this file.
Format follows [Keep a Changelog](https://keepachangelog.com/); versioning
aims at [Semantic Versioning](https://semver.org/).

## [1.0.0] — 2026-12-09

### Added
- Initial release: standalone TextMate bundle providing a sticky,
  side-by-side Markdown preview.
- **⌥⌘S** shows the preview (HTML-output command with live
  typing-refresh); **⌥⌘Q** closes it (discard-output command that
  always runs, from any focus).
- **Bidirectional stickiness:** preview opens flush against the
  editor at equal size; moving/resizing either window mirrors the
  other (~0.2s polling, detached watcher process).
- GFM rendering (tables, fenced code, task lists, strikethrough,
  autolinks) via vendored kramdown libraries (MIT); MathJax and
  Mermaid support (CDN, only when used); YAML front-matter stripping.
- Ten preview themes switchable on the fly from a dropdown in the
  preview window (choice remembered): `github` (default, adapted
  from github-markdown-css MIT), generated presets inspired by
  Markdown Preview — `paper`, `calm`, `focus`, `bold`, `quiet`,
  `graphite`, `dusk`, `midnight` — plus this project's own `sticky`.
- Font-size override via `TM_MARKDOWN_STICKY_FONT_SIZE`, and user
  themes from `~/Library/Application Support/TextMate/MarkdownStickyPreview/themes/`.
- Idempotent installer (`install.sh`, plus `--uninstall`) that only
  touches the user bundle; no packages or network required.
- No Accessibility permission required (Automation only, for
  window placement/following).

### Known limitations
- No scroll sync (TextMate bundles receive no caret-move or
  document-open events); the preview opens at the top.
- Stickiness tracks one editor↔preview pair at a time.
