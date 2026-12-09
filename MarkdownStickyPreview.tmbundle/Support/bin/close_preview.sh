#!/bin/sh
# Close Sticky Preview command body (⌥⌘Q) (MIT, project LICENSE).
#
# Discard-output command: it has no HTML output window, so TextMate
# can never deliver this hotkey as a preview refresh or swallow it
# to front an existing window — it always runs, from any focus.
# That makes ⌥⌘Q the reliable "close" key, including from inside
# the preview window itself (where ⌥⌘S is sometimes only a refresh).
#
# Behaviour: close every *visible* Markdown Preview window, kill
# the sticky follower, clear toggle state, and spawn the brief
# safety closer (generation-guarded) in case a pending refresh
# re-shows a preview window just after closing.
set -u

LOG_DIR="$HOME/Library/Logs"
LOG="$LOG_DIR/MarkdownStickyPreview.log"
PIDFILE="$LOG_DIR/MarkdownStickyPreview.pid"
STATEFILE="$LOG_DIR/MarkdownStickyPreview.state"
GENFILE="$LOG_DIR/MarkdownStickyPreview.gen"
CLOSERPID="$LOG_DIR/MarkdownStickyPreview-closer.pid"
mkdir -p "$LOG_DIR" 2>/dev/null || true

log_line() {
  echo "$(date '+%Y-%m-%d %H:%M:%S') close: $*" >>"$LOG" 2>/dev/null || true
}

SNAPSHOT="$(/usr/bin/osascript -e '
tell application "TextMate"
  set eid to 0
  try
    set fw to front window
    if (name of fw) does not contain "Preview" then set eid to id of fw
  end try
  set AppleScript'\''s text item delimiters to ","
  set allIds to (id of every window) as text
  set prevList to {}
  repeat with w in windows
    if (visible of w) is true and (name of w) contains "Preview" then
      set end of prevList to (id of w as text)
      if eid is 0 then set eid to id of w
    end if
  end repeat
  set prevIds to prevList as text
  set AppleScript'\''s text item delimiters to {}
  return (eid as text) & "|" & allIds & "|" & prevIds
end tell' 2>>"$LOG")" || SNAPSHOT=""

if [ -z "$SNAPSHOT" ]; then
  log_line "window snapshot failed (Automation denied?); nothing closed"
  exit 0
fi

IFS='|' read -r EDITOR_ID ALL_IDS PREVIEW_IDS <<EOF
$SNAPSHOT
EOF

if [ -z "$PREVIEW_IDS" ]; then
  log_line "no visible preview to close"
  exit 0
fi

# Increment generation: any closer/watcher from an earlier toggle
# that is still running must now abort (its expected gen is stale).
GEN="$(cat "$GENFILE" 2>/dev/null || echo 0)"
case "$GEN" in ''|*[!0-9]*) GEN=0 ;; esac
GEN=$((GEN + 1))
echo "$GEN" >"$GENFILE" 2>/dev/null || true

if [ -f "$PIDFILE" ]; then
  kill "$(cat "$PIDFILE" 2>/dev/null)" 2>/dev/null || true
fi
for PREV_ID in $(printf '%s' "$PREVIEW_IDS" | tr ',' ' '); do
  /usr/bin/osascript -e "tell application \"TextMate\" to close (first window whose id is $PREV_ID)" 2>>"$LOG" || true
done
rm -f "$STATEFILE" "$PIDFILE"

KNOWN_AFTER=""
for WID in $(printf '%s' "$ALL_IDS" | tr ',' ' '); do
  case ",$PREVIEW_IDS," in
    *",$WID,"*) ;;
    *) KNOWN_AFTER="${KNOWN_AFTER:+$KNOWN_AFTER,}$WID" ;;
  esac
done
/usr/bin/python3 "$TM_BUNDLE_SUPPORT/bin/spawn_detached.py" \
  "$CLOSERPID" "$LOG" \
  /usr/bin/osascript "$TM_BUNDLE_SUPPORT/bin/close_new_window.applescript" \
  "$EDITOR_ID" "$KNOWN_AFTER" "$GENFILE" "$GEN" 2>>"$LOG" || true

log_line "closed previews [$PREVIEW_IDS]"
exit 0
