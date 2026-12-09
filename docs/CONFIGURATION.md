# Configuration — themes, font size, custom styles

*Optional. Most users never need this page: open a preview with
⌥⌘S and pick a theme from the dropdown in the preview window —
your choice is remembered automatically.*

## Themes

Every preview has a small **Theme** dropdown pinned at the
top-right corner (the filename pill is pinned top-left instead);
both stay put while you scroll. Switching is instant (no re-render).

Shipped themes:

| Name | Look |
|------|------|
| `github` (default) | GitHub-style light, system sans |
| `sticky` | This project's own light theme |
| `paper` | Warm light grey, Charter serif |
| `calm` | Cream, Georgia serif |
| `focus` | Warm white, New York serif |
| `bold` | White, heavier text |
| `quiet` | Soft dark grey, system sans |
| `graphite` | Near-black, system sans |
| `dusk` | Deep teal, system sans |
| `midnight` | Slate indigo, system sans |

The generated presets (`paper` … `midnight`) come from
`tools/generate_themes.py`, from palettes/font pairings inspired by
Markdown Preview's presets (see `../THIRD_PARTY_NOTICES.md`).

**Default theme** — in `~/.tm_properties` or a project
`.tm_properties`:

```
TM_MARKDOWN_STICKY_THEME = dusk
```

This only sets the *initial* selection; the dropdown overrides it
(and the override is remembered across previews, refreshes, and
restarts, via the preview's local storage).

## Font size

Add to the same `.tm_properties` file:

```
TM_MARKDOWN_STICKY_FONT_SIZE = 18
```

Values 10–32 (px) are accepted; anything else is ignored. The size
overrides the active theme's font size and keeps applying when you
switch themes in the dropdown.

## Your own theme

Drop a `.css` file into:

```
~/Library/Application Support/TextMate/MarkdownStickyPreview/themes/
```

- It appears in the dropdown automatically, by filename.
- It survives bundle reinstalls (it lives outside the bundle).
- A file with the same name as a shipped theme overrides it.

Easiest starting point: copy a shipped theme from the bundle's
`Support/themes/` directory (in the installed bundle or this repo)
and tweak colours, fonts, or `font-size` in
`#tm_webpreview_content`.

**Important:** your CSS should set its own explicit
`body` / `#tm_webpreview_content` **background and text colour**.
A theme that only changes text colour per colour-scheme can end up
light-on-white (this actually happened in development — see
`ARCHITECTURE.md`). Theme rules are scoped to
`#tm_webpreview_content` (plus `body` for the page background);
the filename pill and theme dropdown use `--msp-fg`,
`--msp-chip-bg`, and `--msp-chip-border` variables if you want to
restyle them consistently — copy how the shipped themes set them.
