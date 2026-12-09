# Markdown Sticky Preview — rendering library.
#
# Written fresh for this project under the MIT licence (see the
# project LICENSE). Markdown parsing itself is done by the vendored
# kramdown + kramdown-parser-gfm libraries (MIT, see
# Support/vendor/*/LICENSE and THIRD_PARTY_NOTICES.md); themes are
# original CSS except the github/github-dark pair adapted from
# github-markdown-css (MIT, see Support/themes/github-markdown-css.LICENSE.txt).
# Everything else in this file — front-matter handling and the
# protection of math/Mermaid source from the parser — is original.
#
# Compatibility: Ruby 2.6 (macOS system Ruby used by TextMate).
require "cgi"

module MarkdownStickyPreview
  SUPPORT_DIR = File.expand_path("..", __dir__)
  VENDOR_DIRS = [
    File.join(SUPPORT_DIR, "vendor", "kramdown-2.4.0", "lib"),
    File.join(SUPPORT_DIR, "vendor", "kramdown-parser-gfm-1.1.0", "lib"),
  ].freeze
  DEFAULT_THEME = "github"
  THEME_STORAGE_KEY = "msp-theme"

  module_function

  # Remove a leading YAML front-matter block ("---" ... "---"/"..."),
  # capped at 200 lines of scanning so a stray "---" in prose is safe.
  def strip_front_matter(source)
    lines = source.lines
    return source if lines.empty? || lines.first.to_s.strip != "---"

    closing = nil
    (1..[lines.count - 1, 200].min).each do |i|
      token = lines[i].to_s.strip
      if token == "---" || token == "..."
        closing = i
        break
      end
    end
    return source unless closing

    lines[(closing + 1)..-1].to_a.join
  end

  # All themes available, as [name, css] pairs sorted by name:
  # the shipped Support/themes/*.css plus any .css in the user's
  # own themes directory (which survives bundle reinstalls and
  # overrides a shipped theme of the same name):
  #   ~/Library/Application Support/TextMate/MarkdownStickyPreview/themes/
  # The in-preview dropdown switches between them on the fly;
  # TM_MARKDOWN_STICKY_THEME only sets the initial one.
  def themes
    by_name = {}
    [File.join(SUPPORT_DIR, "themes"),
     File.join(ENV["HOME"].to_s, "Library", "Application Support", "TextMate", "MarkdownStickyPreview", "themes")].each do |dir|
      next unless File.directory?(dir)

      Dir[File.join(dir, "*.css")].sort.each do |path|
        begin
          by_name[File.basename(path, ".css")] = File.read(path, encoding: "UTF-8")
        rescue StandardError
          next
        end
      end
    end
    by_name.sort.map { |name, css| [name, css] }
  rescue StandardError
    []
  end

  # Optional font-size override: TM_MARKDOWN_STICKY_FONT_SIZE=20 in
  # .tm_properties emits a late, always-enabled rule that beats the
  # active theme's font-size (and keeps working across theme
  # switches). Values outside 10-32px are ignored.
  def font_size_css
    raw = ENV["TM_MARKDOWN_STICKY_FONT_SIZE"].to_s.strip
    return "" unless raw =~ /\A\d+(\.\d+)?\z/

    size = raw.to_f
    return "" unless size >= 10 && size <= 32

    "<style>\n#tm_webpreview_content { font-size: #{raw}px; }\n</style>\n"
  end

  def default_theme_name(available)
    return nil if available.empty?

    wanted = ENV["TM_MARKDOWN_STICKY_THEME"].to_s.strip.downcase
    wanted = DEFAULT_THEME if wanted.empty?
    return wanted if available.include?(wanted)
    return DEFAULT_THEME if available.include?(DEFAULT_THEME)

    available.first
  end

  SWITCHER_CSS = <<~CSS.freeze
    /* Corner swap requested by users: TextMate's filename pill
       (.type in the preview header) pinned top-left, and this
       theme selector pinned top-right — small, and fixed so it
       stays in the corner while the document scrolls. The
       !important flags keep any stock header theme from floating
       the filename back to the right. The stock "Markdown Preview"
       headline is hidden (the window title bar already says it and
       the filename pill occupies its place). Both controls sit
       inside the header strip's height. */
    #tm_webpreview_header .headline {
      visibility: hidden !important;
    }
    /* Filename pill styled to match the theme selector box:
       same translucent background, border, radius, padding, font. */
    #tm_webpreview_header .type {
      position: fixed !important;
      top: 7px !important;
      left: 12px !important;
      right: auto !important;
      width: auto !important;
      max-width: 42vw;
      float: none !important;
      margin: 0 !important;
      padding: 4px 8px !important;
      border: 1px solid var(--msp-chip-border, rgba(127, 127, 127, 0.45)) !important;
      border-radius: 6px !important;
      background: var(--msp-chip-bg, rgba(127, 127, 127, 0.22)) !important;
      font-family: -apple-system, "Helvetica Neue", Helvetica, Arial, sans-serif !important;
      font-size: 12px !important;
      font-weight: 400 !important;
      line-height: 1.5 !important;
      color: #888888 !important;
      color: var(--msp-fg) !important;
      overflow: hidden;
      text-overflow: ellipsis;
      white-space: nowrap;
      z-index: 10001;
    }
    .msp-theme-switcher {
      position: fixed;
      top: 6px;
      right: 12px;
      z-index: 9999;
      padding: 4px 8px;
      border-radius: 6px;
      border: 1px solid var(--msp-chip-border, rgba(127, 127, 127, 0.45));
      background: var(--msp-chip-bg, rgba(127, 127, 127, 0.22));
      font-family: -apple-system, "Helvetica Neue", Helvetica, Arial, sans-serif;
      font-size: 12px;
      font-weight: 400;
      line-height: 1.5;
    }
    /* Custom-styled select: without this, macOS renders a native
       white dropdown button in every theme — invisible on white
       pages, glaring on dark ones. appearance:none + theme chip
       background + theme text colour keeps it consistent. */
    .msp-theme-switcher select {
      -webkit-appearance: none;
      appearance: none;
      font-size: 12px;
      font-weight: 400;
      color: var(--msp-fg);
      background-color: var(--msp-chip-bg);
      background-image: url("data:image/svg+xml,%3Csvg%20xmlns='http://www.w3.org/2000/svg'%20width='10'%20height='6'%20viewBox='0%200%2010%206'%3E%3Cpath%20d='M1%201l4%204%204-4'%20fill='none'%20stroke='%23888888'%20stroke-width='1.5'/%3E%3C/svg%3E");
      background-repeat: no-repeat;
      background-position: right 6px center;
      background-size: 10px 6px;
      border: 0;
      border-radius: 4px;
      padding: 2px 22px 2px 8px;
      margin: 0;
    }
  CSS

  THEME_SWITCHER_JS = <<~JS.freeze
    <script>(function(){
      var KEY = "#{THEME_STORAGE_KEY}";
      var sel = document.getElementById("msp-theme-select");
      function apply(name){
        var styles = document.querySelectorAll("style.msp-theme");
        var ok = false;
        for (var i = 0; i < styles.length; i++) {
          var on = styles[i].getAttribute("data-theme") === name;
          styles[i].disabled = !on;
          if (on) ok = true;
        }
        if (!ok) return;
        if (sel) sel.value = name;
        try { localStorage.setItem(KEY, name); } catch (e) {}
      }
      var saved = null;
      try { saved = localStorage.getItem(KEY); } catch (e) {}
      if (saved) apply(saved);
      if (sel) sel.addEventListener("change", function(){ apply(sel.value); });
    })();</script>
  JS

  # Theme <style> block(s) + dropdown + switching script, emitted
  # before the document body. Exactly one theme style is enabled
  # (the default); the script immediately restores the user's last
  # choice from localStorage and wires the dropdown for instant,
  # no-rerender switching.
  def theme_switcher_html(all_themes)
    return "" if all_themes.empty?

    default_name = default_theme_name(all_themes.map(&:first))
    out = +"<style>\n#{SWITCHER_CSS}</style>\n"
    out << %(<div class="msp-theme-switcher"><label>Theme:&#160;<select id="msp-theme-select">)
    all_themes.each do |name, _css|
      selected = name == default_name ? %( selected="selected") : ""
      out << %(<option value="#{CGI.escapeHTML(name)}"#{selected}>#{CGI.escapeHTML(name)}</option>)
    end
    out << %(</select></label></div>\n)
    all_themes.each do |name, css|
      disabled = name == default_name ? "" : " disabled"
      out << %(<style class="msp-theme" data-theme="#{CGI.escapeHTML(name)}"#{disabled}>\n#{css}\n</style>\n)
    end
    out << THEME_SWITCHER_JS << "\n"
    out
  end

  # Mermaid fences and TeX math must survive the GFM parser verbatim:
  # stash them behind tokens, render, then restore as
  # <pre class="mermaid"> / MathJax \(...\) \[...\] source.
  def protect(source)
    stash = []

    text = source.gsub(/^[ \t]{0,3}(```+|~~~+)[ \t]*mermaid[ \t]*\n(.*?)^[ \t]{0,3}\1[ \t]*$/m) do
      code = Regexp.last_match(2)
      stash << "<pre class=\"mermaid\">#{CGI.escapeHTML(code.to_s)}</pre>"
      "\nMSPSTASH#{stash.length - 1}TOKEN\n"
    end

    text = text.gsub(/\$\$(.+?)\$\$/m) do
      stash << "\\[#{Regexp.last_match(1).strip}\\]"
      "MSPSTASH#{stash.length - 1}TOKEN"
    end

    # Inline math: $ not bracketed by spaces (heuristic against currency).
    text = text.gsub(/(?<!\$)\$(?!\$)([^\s$](?:[^$\n]*?[^\s$])?)\$(?!\$)/) do
      stash << "\\(#{Regexp.last_match(1).strip}\\)"
      "MSPSTASH#{stash.length - 1}TOKEN"
    end

    [text, stash]
  end

  def restore(html, stash)
    stash.each_with_index do |replacement, i|
      html = html.gsub("<p>MSPSTASH#{i}TOKEN</p>", replacement)
      html = html.gsub("MSPSTASH#{i}TOKEN", replacement)
    end
    html
  end

  def render_with_kramdown(text)
    VENDOR_DIRS.each { |dir| $LOAD_PATH.unshift(dir) unless $LOAD_PATH.include?(dir) }
    require "kramdown"
    Kramdown::Document.new(text, input: "GFM", hard_wrap: false).to_html
  end

  def render_body(source)
    body = strip_front_matter(source.to_s)
    protected_text, stash = protect(body)
    html =
      begin
        render_with_kramdown(protected_text)
      rescue StandardError, LoadError => e
        warn "[MarkdownStickyPreview] GFM library failed (#{e.class}: #{e.message}); falling back"
        render_with_stock(body) || "<pre>#{CGI.escapeHTML(body)}</pre>"
      end
    restore(html, stash)
  end

  # Last-resort fallback via TextMate's Bundle Support, if present.
  def render_with_stock(body)
    support = ENV["TM_SUPPORT_PATH"]
    return nil if support.nil? || support.empty?

    require "#{support}/lib/tm/markdown"
    TextMate::Markdown.to_html(body)
  rescue StandardError, LoadError
    nil
  end

  MATHJAX = <<~HTML.freeze
    <script>
      window.MathJax = {
        tex: {
          inlineMath: [["\\\\(", "\\\\)"], ["$", "$"]],
          displayMath: [["\\\\[", "\\]"], ["$$", "$$"]],
          processEscapes: true
        }
      };
    </script>
    <script async src="https://cdn.jsdelivr.net/npm/mathjax@3/es5/tex-mml-chtml.js"></script>
  HTML

  MERMAID = <<~HTML.freeze
    <script src="https://cdn.jsdelivr.net/npm/mermaid@10/dist/mermaid.min.js"></script>
    <script>
      if (typeof mermaid !== "undefined") {
        mermaid.initialize({ startOnLoad: true, securityLevel: "loose" });
      }
    </script>
  HTML

  # HTML fragment: theme switcher + body + conditional scripts.
  def render_fragment(source)
    html = render_body(source)
    out = +""
    out << theme_switcher_html(themes)
    out << font_size_css
    out << html
    out << "\n" << MATHJAX if html.include?("\\(") || html.include?("\\[")
    out << "\n" << MERMAID if html.include?('class="mermaid"')
    out
  end
end
