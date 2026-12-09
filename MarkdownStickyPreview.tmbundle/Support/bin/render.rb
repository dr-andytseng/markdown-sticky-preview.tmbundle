#!/usr/bin/env ruby
# CLI renderer: Markdown in, HTML fragment out.
#
#   render.rb [file...]
#   printf '# Hi\n' | render.rb
#
# Theme selection: TM_MARKDOWN_STICKY_THEME=<name> picks
# Support/themes/<name>.css (default: sticky).
require_relative "../lib/markdown_sticky_preview"

if ARGV.include?("--help")
  puts File.read(__FILE__).lines.grep(/^# /).map { |line| line[2..-1] }
  exit 0
end

puts MarkdownStickyPreview.render_fragment(ARGF.read.to_s)
