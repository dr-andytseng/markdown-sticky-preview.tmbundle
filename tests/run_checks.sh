#!/usr/bin/env bash
# Automated checks for Markdown Sticky Preview (see docs/TESTING.md).
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BUNDLE="$ROOT/MarkdownStickyPreview.tmbundle"
FAIL=0

check() { # check <name> <command...>
  local name="$1"; shift
  if "$@" >/dev/null 2>&1; then
    echo "PASS  $name"
  else
    echo "FAIL  $name"
    FAIL=1
  fi
}

check "plists lint" plutil -lint "$BUNDLE/info.plist" "$BUNDLE"/Commands/*.tmCommand "$BUNDLE"/Preferences/*.tmPreferences

RUBY_BIN="/System/Library/Frameworks/Ruby.framework/Versions/Current/usr/bin/ruby"
[[ -x "$RUBY_BIN" ]] || RUBY_BIN="$(command -v ruby)"
for f in "$BUNDLE"/Support/bin/*.rb "$BUNDLE"/Support/lib/*.rb; do
  check "ruby -c $f" "$RUBY_BIN" -c "$f"
done

check "spawner parses" /usr/bin/python3 -c 'import ast,sys; ast.parse(open(sys.argv[1]).read())' "$BUNDLE/Support/bin/spawn_detached.py"
for asc in "$BUNDLE"/Support/bin/*.applescript; do
  check "osacompile $asc" osacompile -o /dev/null "$asc"
done
check "show-sticky script syntax" sh -n "$BUNDLE/Support/bin/show_sticky_preview.sh"
check "close script syntax" sh -n "$BUNDLE/Support/bin/close_preview.sh"
if grep -q '~@q' "$BUNDLE"/Commands/*.tmCommand; then echo "PASS  close hotkey ⌥⌘Q bound"; else echo "FAIL  ⌥⌘Q keybinding missing"; FAIL=1; fi

OUT="$("$RUBY_BIN" "$BUNDLE/Support/bin/render.rb" "$ROOT/tests/fixtures/sample.md")"
for pat in '<table>' 'task-list-item-checkbox' '<del>struck text</del>' \
           'class="mermaid"' 'mathjax@3' 'mermaid@10' '#tm_webpreview_content'; do
  if grep -qF "$pat" <<<"$OUT"; then echo "PASS  render contains: $pat"; else echo "FAIL  render missing: $pat"; FAIL=1; fi
done
if grep -qF 'title: Sample' <<<"$OUT"; then echo "FAIL  front matter leaked into output"; FAIL=1; else echo "PASS  front matter stripped"; fi
if grep -qi 'scroll' <<<"${OUT##*</style>}"; then echo "FAIL  scroll code present (out of scope)"; FAIL=1; else echo "PASS  no scroll-sync code"; fi
if grep -q '@media (prefers-color-scheme' "$BUNDLE/Support/themes/sticky.css"; then echo "FAIL  theme has dark-mode block without background (unreadable preview)"; FAIL=1; else echo "PASS  theme has no prefers-color-scheme block"; fi
if grep -q 'background: #ffffff' "$BUNDLE/Support/themes/sticky.css"; then echo "PASS  theme sets explicit light background"; else echo "FAIL  theme missing explicit background"; FAIL=1; fi
for t in github paper calm focus bold quiet graphite dusk midnight; do
  if [ ! -f "$BUNDLE/Support/themes/$t.css" ]; then echo "FAIL  missing theme $t.css"; FAIL=1; continue; fi
  if grep -q '@media (prefers-color-scheme' "$BUNDLE/Support/themes/$t.css"; then echo "FAIL  $t.css still has media-query scheme block"; FAIL=1; else echo "PASS  $t.css is single-scheme static"; fi
  if grep -q 'background:' "$BUNDLE/Support/themes/$t.css"; then echo "PASS  $t.css sets explicit background"; else echo "FAIL  $t.css missing background"; FAIL=1; fi
done
for pat in 'id="msp-theme-select"' 'data-theme="github"' 'data-theme="paper"' 'data-theme="calm"' 'data-theme="graphite"' 'data-theme="dusk"' 'data-theme="midnight"' 'data-theme="sticky"' 'localStorage' '#tm_webpreview_header .type' 'right: 12px' 'right: auto !important' '#tm_webpreview_header .headline' 'Theme:' 'color: var(--msp-fg) !important' '--msp-chip-bg: #0C3742' '--msp-chip-bg: #ffffff'; do
  if grep -qF -- "$pat" <<<"$OUT"; then echo "PASS  switcher contains: $pat"; else echo "FAIL  switcher missing: $pat"; FAIL=1; fi
done

FONT_OUT="$(TM_MARKDOWN_STICKY_FONT_SIZE=20 "$RUBY_BIN" "$BUNDLE/Support/bin/render.rb" "$ROOT/tests/fixtures/sample.md")"
if grep -qF '#tm_webpreview_content { font-size: 20px; }' <<<"$FONT_OUT"; then echo "PASS  font-size env override emitted"; else echo "FAIL  font-size env override missing"; FAIL=1; fi
BAD_OUT="$(TM_MARKDOWN_STICKY_FONT_SIZE=999 "$RUBY_BIN" "$BUNDLE/Support/bin/render.rb" "$ROOT/tests/fixtures/sample.md")"
if grep -qF 'font-size: 999px' <<<"$BAD_OUT"; then echo "FAIL  out-of-range font-size accepted"; FAIL=1; else echo "PASS  out-of-range font-size ignored"; fi

exit "$FAIL"
