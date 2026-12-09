#!/usr/bin/env ruby
# "Show Preview" / sticky-preview command body (MIT, project LICENSE).
#
# Renders the current document to a TextMate HTML-output window.
# Deliberately contains no scroll manipulation whatsoever: the
# preview opens at the top of the document (scroll sync is out of
# scope for this project).
#
# Without TM_SUPPORT_PATH (terminal use/tests) it prints just the
# HTML fragment.
require "uri"
require_relative "../lib/markdown_sticky_preview"

source = $stdin.read.to_s
fragment = MarkdownStickyPreview.render_fragment(source)

support = ENV["TM_SUPPORT_PATH"]
unless support && File.directory?(support)
  puts fragment
  exit 0
end

require "#{support}/lib/tm/htmloutput"

TextMate::HTMLOutput.show(title: "Markdown Preview", sub_title: ENV["TM_FILENAME"]) do |io|
  if ENV["TM_FILEPATH"] && File.exist?(ENV["TM_FILEPATH"])
    escaped = URI::DEFAULT_PARSER.escape(ENV["TM_FILEPATH"])
    io << "<base href='file://#{escaped}'>\n"
  end
  io << fragment
end
