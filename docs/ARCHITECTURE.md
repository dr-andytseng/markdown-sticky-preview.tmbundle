# Architecture

How Markdown Sticky Preview fits together, and why it's built the way
it is. Configuration (themes/font size/custom styles): see
[`CONFIGURATION.md`](CONFIGURATION.md).

## Components

```
TextMate
├─ Commands/
│   ├─ Show Preview            → Support/bin/preview.rb (render only)
│   ├─ Show Sticky Preview   → Support/bin/show_sticky_preview.sh (⌥⌘S, open-only)
│   │     snapshot editor → spawn sticky watcher (detached) → exec preview.rb
│   └─ Close Sticky Preview  → Support/bin/close_preview.sh (⌥⌘Q, discard output)
│         close every visible preview, kill follower, spawn safety closer
├─ Support/bin/sticky_watcher.applescript
│     find preview window → place beside editor → bidirectional follow loop
├─ Support/bin/close_new_window.applescript
│     brief generation-guarded safety watcher used after ⌥⌘Q (see below)
├─ Support/bin/spawn_detached.py
│     double-fork spawner: own session, reparented to launchd
└─ Support/lib/markdown_sticky_preview.rb
      front-matter strip → math/Mermaid protection → GFM render
      (vendored kramdown) → restore → theme + conditional CDN scripts
```

State lives in `~/Library/Logs/`:
`MarkdownStickyPreview.log` (every watcher/toggle step),
`MarkdownStickyPreview.pid` (current follower pid, for supersede/kill),
`MarkdownStickyPreview.state` (`editor_id|preview_id` for toggle decisions).

## Why these design choices

**Show command is itself an HTML-output command.** TextMate opens
(or reuses) the preview window for HTML-output commands, so opening
the preview needs no menu clicks and no Accessibility permission.
Closing is deliberately *not* this command's job: TextMate
sometimes delivers ⌥⌘S presses on an HTML command as a refresh /
fronting of its existing output window instead of a fresh run
(observed in logs: a press with the preview frontmost produced no
execution at all), which made toggle-off unreliable. So ⌥⌘S only
opens/focuses; the discard-output ⌥⌘Q command (below) closes.
After a close, a generation-guarded `close_new_window.applescript`
safety watcher removes any window a pending refresh re-shows
during the next ~4 s.

**The watcher must be detached.** Empirically (and logged during
development), TextMate terminates a bundle command's whole process
tree when the command finishes. A plain `nohup … &` watcher therefore
dies right after placing the preview. `spawn_detached.py` double-forks:
the grandchild gets a new session, is reparented to launchd, writes
its own pid to the pidfile, and execs `osascript` — surviving the
command that spawned it indefinitely (until superseded, window
closed, or a ~2 h self-imposed cap).

**Placement and following.** The editor is identified as the front
(non-preview) window at toggle time; its id and bounds are snapshotted
before rendering. The watcher polls for the first window id not in
the snapshot (new preview), falling back after ~2 s to an existing
window named *…Preview* (TextMate reusing the preview window).
Placement: `{editor_right + 0, editor_top, +editor_width, editor_bottom}`
(flush — window edges touch),
editor bounds restored, focus returned to the editor. The follow loop
then tracks *both* windows every ~0.5 s bidirectionally: whichever
window the user moves/resizes carries the other along (own moves are
recorded first, so the follower never reacts to itself); transient
AppleScript errors are logged and tolerated.
Placement is deliberately **unclamped**: Finder's `bounds of desktop`
returns the desktop icon grid on tested machines, not the screen size,
and there is no reliable screen-size query without Accessibility.

**Two hotkeys, by design.** ⌥⌘S is the HTML *show* command
(auto-refresh on, so the preview live-updates while typing; it
never closes anything). ⌥⌘Q is a *discard-output* close command
(`close_preview.sh`): with no output window, it always runs,
closes every visible preview, and needs no Accessibility.
Split this way, neither hotkey depends on TextMate's refresh
delivery semantics. The follower writes `editor_id|preview_id`
to the state file once placed, which the show command uses to
identify the paired editor when the preview is frontmost; close
decisions use a visible-only window snapshot (TextMate keeps
closed previews in its window list with `visible=false`).
Auto-refresh (`TM_REFRESH`) renders only and never respawns
the follower.

**Permissions.** Opening + following need only Automation
(`osascript` → TextMate), granted once. Nothing uses System Events,
so Accessibility is never required. If Automation is denied, every
AppleScript call fails gracefully: the preview still renders (the
command's own HTML output doesn't depend on it), placement/stickiness
is skipped, and the log records why.

**Why no scroll sync.** TextMate bundle commands receive no
caret-move or document-open events (the app's bundled help lists
`event.document.did_save` as the only event). Caret-following sync
from a bundle is therefore impossible; one-shot sync on open was
considered and deliberately dropped from scope to keep the project
small — the preview opens at the top and auto-refresh may reset
scroll while typing.
