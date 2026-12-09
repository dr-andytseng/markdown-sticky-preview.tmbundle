# Markdown Sticky Preview for TextMate

A side-by-side Markdown preview for [TextMate](https://macromates.com/)
(macOS) that **sticks to your editor window**: press **⌥⌘S** and the
preview opens to the right of the editor at the same size — then
*follows* the editor whenever you move or resize it, live-updating
as you type. **⌥⌘S** shows/focuses the preview; **⌥⌘Q** closes it
from any window, including inside the preview itself.

<!-- TODO: add docs/screenshot.png (editor + sticky preview side by side) before release. -->

## Features

- **Instant sticky windows (bidirectional)** — the preview opens
  flush against the editor's right edge at the same size, then the
  two are glued: move or resize *either* window and the other
  mirrors it (editor resize → preview follows; preview resize →
  editor follows), with ~0.2s response. Close the preview to unstick.
- **⌥⌘S shows, ⌥⌘Q closes** — one press each, from any window.
- **GitHub Flavored Markdown** — tables, fenced code blocks, task
  lists with checkboxes, strikethrough, autolinks.
- **Math and diagrams** — `$…$` / `$$…$$` via MathJax, ` ```mermaid `
  blocks via Mermaid (loaded from CDN only when used).
- **Live content refresh** — the preview re-renders as you type.
- **No Accessibility permission needed** — only standard Automation
  (see [Permissions](#permissions)).
- YAML front matter is stripped from the preview.

## Requirements

- macOS
- TextMate 2.x (developed and tested on **2.0.23**)
- No package installation at install time; rendering runs on Ruby
  (system Ruby preferred, otherwise `ruby` on your PATH) and
  `/usr/bin/python3` (standard on macOS) for the detached watcher.
- Network is only used *inside the preview* for MathJax/Mermaid CDNs,
  and only for documents that use math or Mermaid.

## Install

From a release download or a clone of this repo:

```sh
./install.sh
```

This copies the bundle to
`~/Library/Application Support/TextMate/Bundles/MarkdownStickyPreview.tmbundle`
(a previous install, if any, is backed up to `~/.Trash/` first).
It never modifies TextMate's Managed bundles.

Then in TextMate: **Bundles ▸ Edit Bundles… ▸ Reload Bundles**
(or restart TextMate). You should now see
**Bundles ▸ Markdown Sticky Preview**.

## Usage

1. Open a Markdown file.
2. Press **⌥⌘S** — the preview opens to the right of the editor and
   sticks there.
3. Drag or resize the editor — the preview follows.
4. Press **⌥⌘Q** to close the preview and unstick — from any window,
   including inside the preview. ⌥⌘S only ever opens/focuses the
   preview; it never closes it (by design: TextMate sometimes
   delivers ⌥⌘S presses on the preview command as refreshes, which
   made toggle-off unreliable — ⌥⌘Q, a discard-output command,
   always runs).

**Bundles ▸ Markdown Sticky Preview ▸ Show Preview** opens a plain
(unplaced) preview without stickiness. To unstick while the preview
is open, simply close the preview window.

Notes:

- The follower runs for up to ~2 hours; press ⌥⌘S to restart it.
- If you drag the preview away yourself, it snaps back while the
  follower lives — that is the point of “sticky”. Close the preview
  to stop following.
- There is **no scroll sync**: the preview opens at the top of the
  document, and auto-refresh while typing may reset its scroll.
  (TextMate bundles receive no caret-move or document-open events,
  so caret-following sync isn't possible from a bundle.)

## Configuration

Themes, font size, and custom user styles are optional extras —
see **[docs/CONFIGURATION.md](docs/CONFIGURATION.md)**. Short
version: pick a theme from the dropdown inside the preview window
(top-right; your choice is remembered), set the default theme or
font size in `.tm_properties`, or drop your own `.css` file into
the user themes directory described there.

## Permissions

- **Automation — yes, once.** The sticky watcher talks to TextMate
  via AppleScript. The first ⌥⌘S may prompt
  *“osascript would like to control TextMate”* — click **Allow**.
  If you decline, the preview still opens; it just isn't placed or
  stuck, and the failure is written to the log below.
- **Accessibility — no.** Nothing in this bundle clicks menus or
  sends keystrokes. You do **not** need to enable TextMate (or your
  terminal) under System Settings ▸ Privacy & Security ▸
  Accessibility for this bundle.

## How it works (short version)

`Show Sticky Preview` (⌥⌘S) is an HTML-output command, and
`Close Sticky Preview` (⌥⌘Q) is a discard-output command, so TextMate
opens the preview buffer itself. Before rendering, the command
snapshots the editor window and spawns a detached watcher
(double-forked into its own session, because TextMate kills a
command's process tree when the command ends). The watcher finds
the preview window, places it beside the editor, then keeps
carrying it along as the editor moves. Full details:
[`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md).

## Troubleshooting

- **Menu entry missing** — run **Bundles ▸ Edit Bundles… ▸ Reload
  Bundles** or restart TextMate; check the bundle isn't disabled
  in Preferences ▸ Bundles.
- **Preview opens but doesn't follow** — check the log
  `~/Library/Logs/MarkdownStickyPreview.log`. Usual cause: Automation
  permission denied (re-allow under System Settings ▸ Privacy &
  Security ▸ Automation).
- **Preview opens far off-screen** — if the editor is at the very
  right edge of the screen the preview may land partly off-screen;
  move the editor left and press ⌥⌘S again.
- **Math/Mermaid shown as raw text** — you're likely offline (CDNs
  unreachable). Everything else still renders.
- **Command errors** — open Console.app filtered on `TextMate`, and
  try `MarkdownStickyPreview.tmbundle/Support/bin/render.rb yourfile.md`
  in Terminal; renderer errors print to stderr there.

## Uninstall

```sh
./install.sh --uninstall
```

This stops the watcher, removes the installed bundle, and removes
its state/log files. Then reload bundles as above.

## Development

See `docs/ARCHITECTURE.md` for design decisions and
`docs/TESTING.md` for checks. Quick checks:

```sh
tests/run_checks.sh
./install.sh            # (re)install from this checkout
```

## Licence & credits

MIT — see `LICENSE`. Third-party software (kramdown, kramdown-parser-gfm,
MathJax, Mermaid) is credited in `THIRD_PARTY_NOTICES.md` with licences
shipped in `Support/vendor/`.

This is an independent project, not affiliated with Macromates or
TextMate. “TextMate” is a trademark of Macromates.
