#!/bin/sh
# Show Sticky Preview command body (⌥⌘S) (MIT, project LICENSE).
#
# Open-only by design: ⌥⌘S shows/focuses the sticky preview;
# closing is ⌥⌘Q (close_preview.sh, a discard-output command).
# This separation exists because TextMate sometimes delivers a
# ⌥⌘S press on an HTML-output command as a refresh/fronting of
# its existing preview window instead of a fresh manual run,
# which made toggle-off unreliable. A discard command cannot
# be intercepted that way, so close lives
# there; this command only ever opens.
#
# Behaviour:
#   * Auto-refresh (TM_REFRESH, while typing): render only.
#   * Manual press: snapshot the editor, supersede any previous
#     follower/closer, spawn a fresh sticky watcher, render.
#     If the preview is already open this just re-renders and
#     re-sticks it (and TextMate fronts its window).
#
# State: $HOME/Library/Logs/MarkdownStickyPreview.{log,pid,state,gen,lasttoggle}
set -u

LOG_DIR="$HOME/Library/Logs"
LOG="$LOG_DIR/MarkdownStickyPreview.log"
PIDFILE="$LOG_DIR/MarkdownStickyPreview.pid"
STATEFILE="$LOG_DIR/MarkdownStickyPreview.state"
GENFILE="$LOG_DIR/MarkdownStickyPreview.gen"
LOCKFILE="$LOG_DIR/MarkdownStickyPreview.lasttoggle"
CLOSERPID="$LOG_DIR/MarkdownStickyPreview-closer.pid"
REFLOGFILE="$LOG_DIR/MarkdownStickyPreview.lastrefresh"
mkdir -p "$LOG_DIR" 2>/dev/null || true

log_line() {
  echo "$(date '+%Y-%m-%d %H:%M:%S') show: $*" >>"$LOG" 2>/dev/null || true
}

run_preview() {
  RUBY=/System/Library/Frameworks/Ruby.framework/Versions/Current/usr/bin/ruby
  [ -x "$RUBY" ] || RUBY="$(command -v ruby)"
  exec "$RUBY" "$TM_BUNDLE_SUPPORT/bin/preview.rb"
}

# --- Auto-refresh (typing): render only, never touch the watcher.
if [ -n "${TM_REFRESH:-}" ]; then
  NOWR="$(date +%s)"
  LASTR="$(cat "$REFLOGFILE" 2>/dev/null || echo 0)"
  case "$LASTR" in ''|*[!0-9]*) LASTR=0 ;; esac
  if [ $((NOWR - LASTR)) -ge 2 ]; then
    echo "$NOWR" >"$REFLOGFILE" 2>/dev/null || true
    FRONT="$(/usr/bin/osascript -e 'tell application "TextMate" to get name of front window' 2>/dev/null || echo '?')"
    log_line "refresh run (TM_REFRESH set; render-only) front=$FRONT"
  fi
  run_preview
fi

# --- Manual press: debounce same-second repeats (they raced the
# still-opening window and created duplicates), then bump the
# generation so any stale closer aborts instead of closing the
# window this press is about to show.
NOW="$(date +%s)"
LAST="$(cat "$LOCKFILE" 2>/dev/null || echo 0)"
case "$LAST" in ''|*[!0-9]*) LAST=0 ;; esac
if [ "$LAST" -ne 0 ] && [ $((NOW - LAST)) -lt 1 ]; then
  log_line "debounced rapid press (ignored)"
  exit 0
fi
echo "$NOW" >"$LOCKFILE" 2>/dev/null || true
GEN="$(cat "$GENFILE" 2>/dev/null || echo 0)"
case "$GEN" in ''|*[!0-9]*) GEN=0 ;; esac
GEN=$((GEN + 1))
echo "$GEN" >"$GENFILE" 2>/dev/null || true

SNAPSHOT="$(/usr/bin/osascript -e '
tell application "TextMate"
  set ed to missing value
  try
    set fw to front window
    if (name of fw) does not contain "Preview" then set ed to fw
  end try
  if ed is missing value then
    -- Front window is a preview: prefer its paired editor from
    -- the state file over an arbitrary non-preview window.
    try
      set statePath to (system attribute "HOME") & "/Library/Logs/MarkdownStickyPreview.state"
      set stateText to do shell script "/bin/cat " & quoted form of statePath
      set AppleScript'\''s text item delimiters to "|"
      set sidText to text item 1 of stateText
      set AppleScript'\''s text item delimiters to {}
      set sid to sidText as integer
      repeat with w in windows
        if (id of w) is sid then
          set ed to w
          exit repeat
        end if
      end repeat
    end try
  end if
  if ed is missing value then
    repeat with w in windows
      if (name of w) does not contain "Preview" then
        set ed to w
        exit repeat
      end if
    end repeat
  end if
  if ed is missing value then return ""
  set eid to id of ed
  set b to bounds of ed
  set AppleScript'\''s text item delimiters to ","
  set allIds to (id of every window) as text
  set AppleScript'\''s text item delimiters to {}
  return (eid as text) & "|" & (item 1 of b as text) & "|" & (item 2 of b as text) & "|" & (item 3 of b as text) & "|" & (item 4 of b as text) & "|" & allIds
end tell' 2>>"$LOG")" || SNAPSHOT=""

if [ -n "$SNAPSHOT" ]; then
  IFS='|' read -r EDITOR_ID X1 Y1 X2 Y2 ALL_IDS <<EOF
$SNAPSHOT
EOF
  # Supersede previous follower and any still-running closer
  # (the generation bump above already neutralises the closer;
  # killing it here is the second line of defence).
  if [ -f "$PIDFILE" ]; then
    kill "$(cat "$PIDFILE" 2>/dev/null)" 2>/dev/null || true
  fi
  if [ -f "$CLOSERPID" ]; then
    kill "$(cat "$CLOSERPID" 2>/dev/null)" 2>/dev/null || true
    rm -f "$CLOSERPID"
  fi
  printf '%s|' "$EDITOR_ID" >"$STATEFILE" 2>/dev/null || true
  if /usr/bin/python3 "$TM_BUNDLE_SUPPORT/bin/spawn_detached.py" "$PIDFILE" "$LOG" \
      /usr/bin/osascript "$TM_BUNDLE_SUPPORT/bin/sticky_watcher.applescript" \
      "$EDITOR_ID" "$X1" "$Y1" "$X2" "$Y2" "$ALL_IDS" 2>>"$LOG"; then
    sleep 0.2
    log_line "sticky watcher spawned (pid $(cat "$PIDFILE" 2>/dev/null || echo '?')) editor=$EDITOR_ID"
  else
    log_line "watcher spawn FAILED; preview will open unplaced/unstuck"
  fi
else
  log_line "warning: window snapshot failed (Automation denied?); preview opens unplaced/unstuck"
fi

run_preview
