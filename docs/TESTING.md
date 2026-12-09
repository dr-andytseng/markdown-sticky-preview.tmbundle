# Testing

## Automated checks

```sh
tests/run_checks.sh
```

Validates: plist lint, Ruby syntax, Python spawner parse, AppleScript
compilation, and renderer output against `tests/fixtures/sample.md`
(tables, task lists, strikethrough, fenced code, Mermaid, math,
front-matter stripping, theme injection, absence of scroll code).

`./install.sh` runs the same validations before installing.

## Manual acceptance matrix (TextMate 2.0.23)

Prereqs: `./install.sh`, then **Bundles ▸ Edit Bundles… ▸ Reload
Bundles** (or restart TextMate), open `tests/fixtures/sample.md`.

| # | Test | Expected |
|---|------|----------|
| 1 | Press ⌥⌘S | Preview opens right of editor, same width/height, editor unmoved, focus back in editor |
| 2 | Drag editor window | Preview follows within ~0.5 s of release |
| 3 | Resize editor window | Preview follows (new right edge, new width/height) |
| 4 | Type in editor | Preview content refreshes; no toggle-off, follower keeps running |
| 5 | Press ⌥⌘S | Preview closes, no empty window left behind, follower process gone (`~/Library/Logs/MarkdownStickyPreview.log` shows toggle OFF) |
| 6 | Press ⌥⌘S | Preview reopens and sticks again |
| 7 | Close preview manually | Follower exits on its own (log line), no zombie process |
| 8 | Plain Show Preview (menu) | Preview opens (where TextMate puts it), no stickiness until ⌥⌘S |
| 9 | Sample fixture | Table/task checkboxes/strike/code escape render; Mermaid diagram draws; math typesets |
| 10 | `./install.sh` again | Clean upgrade (previous copy backed up to Trash) |
| 11 | `./install.sh --uninstall` | Bundle, watcher, log/state files all gone; stock Markdown bundle untouched |

Automation-denied variant: revoke OpenCode/Terminal → TextMate under
System Settings ▸ Privacy & Security ▸ Automation, repeat test 1 —
preview still opens (unplaced), log shows the snapshot failure, no
dialogs or crashes. Re-allow to restore stickiness.

## Notes on test environment

- Window placement/following must be tested in a live GUI session;
  headless/CI can only cover the automated checks above.
- Toggle-off empty-window behaviour (test 5) is the one item that
  depends on TextMate creating preview windows lazily for
  output-less HTML commands, with `close_new_window` as the safety
  net — watch for a brief flicker on first toggle-off.
