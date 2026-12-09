#!/usr/bin/env bash
# Install the Markdown Sticky Preview bundle for TextMate.
#
# Portable and idempotent: uses $HOME only, touches only
#   ~/Library/Application Support/TextMate/Bundles/MarkdownStickyPreview.tmbundle
# plus its own state files in ~/Library/Logs/. Never modifies
# TextMate's Managed bundles, installs no packages, uses no network.
#
#   ./install.sh              install or upgrade in place
#   ./install.sh --uninstall  remove bundle + watcher state
set -euo pipefail

SRC_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BUNDLE_SRC="$SRC_DIR/MarkdownStickyPreview.tmbundle"
DEST="$HOME/Library/Application Support/TextMate/Bundles/MarkdownStickyPreview.tmbundle"
LOG_DIR="$HOME/Library/Logs"
PIDFILE="$LOG_DIR/MarkdownStickyPreview.pid"
TS="$(date +%Y%m%d-%H%M%S)"
BACKUP_DIR="$HOME/.Trash/TextMate-MarkdownStickyPreview-backups-$TS"

kill_watcher() {
  if [[ -f "$PIDFILE" ]]; then
    local pid
    pid="$(cat "$PIDFILE" 2>/dev/null || true)"
    if [[ -n "${pid:-}" ]] && kill -0 "$pid" 2>/dev/null; then
      kill "$pid" 2>/dev/null || true
      echo "[OK] Stopped sticky watcher (pid $pid)"
    fi
  fi
}

if [[ "${1:-}" == "--uninstall" ]]; then
  kill_watcher
  if [[ -d "$DEST" ]]; then
    rm -rf "$DEST"
    echo "[OK] Removed $DEST"
  else
    echo "[OK] Bundle not installed (nothing at $DEST)"
  fi
  rm -f "$PIDFILE" "$LOG_DIR/MarkdownStickyPreview.state" \
        "$LOG_DIR/MarkdownStickyPreview-closer.pid" \
        "$LOG_DIR/MarkdownStickyPreview.gen" \
        "$LOG_DIR/MarkdownStickyPreview.lasttoggle"
  echo "[OK] Removed watcher state/log files in $LOG_DIR (log kept only if you deleted it manually)"
  echo "[OK] In TextMate: Bundles > Edit Bundles... > Reload Bundles (or restart TextMate)"
  exit 0
fi

[[ -d "$BUNDLE_SRC" ]] || { echo "[ERROR] Bundle not found: $BUNDLE_SRC" >&2; exit 1; }

# --- Validate before touching the installed copy ----------------------------
for f in "$BUNDLE_SRC/info.plist" "$BUNDLE_SRC"/Commands/*.tmCommand \
         "$BUNDLE_SRC"/Preferences/*.tmPreferences; do
  plutil -lint "$f" >/dev/null || { echo "[ERROR] Invalid plist: $f" >&2; exit 1; }
done

RUBY_BIN="/System/Library/Frameworks/Ruby.framework/Versions/Current/usr/bin/ruby"
[[ -x "$RUBY_BIN" ]] || RUBY_BIN="$(command -v ruby || true)"
if [[ -n "${RUBY_BIN:-}" ]]; then
  for f in "$BUNDLE_SRC"/Support/bin/*.rb "$BUNDLE_SRC"/Support/lib/*.rb; do
    "$RUBY_BIN" -c "$f" >/dev/null || { echo "[ERROR] Ruby syntax error: $f" >&2; exit 1; }
  done
  if [[ -f "$SRC_DIR/tests/fixtures/sample.md" ]]; then
    SMOKE="$("$RUBY_BIN" "$BUNDLE_SRC/Support/bin/render.rb" "$SRC_DIR/tests/fixtures/sample.md")"
  else
    SMOKE="$(printf '# Smoke\n\n| a |\n|---|\n| 1 |\n' | "$RUBY_BIN" "$BUNDLE_SRC/Support/bin/render.rb")"
  fi
  grep -q '<table>' <<<"$SMOKE" || { echo "[ERROR] Renderer smoke test failed (no <table>)" >&2; exit 1; }
  grep -q 'class="mermaid"' <<<"$SMOKE" || { echo "[ERROR] Renderer smoke test failed (no mermaid)" >&2; exit 1; }
  echo "[OK] Plists lint and renderer smoke test passed"
else
  echo "[WARN] No ruby found; skipping syntax checks" >&2
fi

/usr/bin/python3 -c 'import ast,sys; ast.parse(open(sys.argv[1]).read())' \
  "$BUNDLE_SRC/Support/bin/spawn_detached.py" \
  || { echo "[ERROR] spawn_detached.py does not parse" >&2; exit 1; }
for asc in "$BUNDLE_SRC"/Support/bin/*.applescript; do
  osacompile -o /dev/null "$asc" || { echo "[ERROR] AppleScript does not compile: $asc" >&2; exit 1; }
done
echo "[OK] Python spawner parses and AppleScripts compile"

# --- Install (user bundle only) ----------------------------------------------
mkdir -p "$(dirname "$DEST")"
if [[ -d "$DEST" ]]; then
  mkdir -p "$BACKUP_DIR"
  mv "$DEST" "$BACKUP_DIR/MarkdownStickyPreview.tmbundle"
  echo "[INFO] Previous version backed up to $BACKUP_DIR/MarkdownStickyPreview.tmbundle"
fi
cp -R "$BUNDLE_SRC" "$DEST"
chmod +x "$DEST/Support/bin/preview.rb" "$DEST/Support/bin/render.rb" \
         "$DEST/Support/bin/toggle_preview.sh" "$DEST/Support/bin/spawn_detached.py"

echo "[OK] Installed: $DEST"
echo "[OK] In TextMate: Bundles > Edit Bundles... > Reload Bundles (or restart TextMate)"
echo "[OK] Open a Markdown file, then press Option+Command+S to toggle the sticky preview."
echo "[OK] If macOS prompts to let osascript control TextMate (Automation), click Allow once."
echo "[OK] Log: $LOG_DIR/MarkdownStickyPreview.log"
