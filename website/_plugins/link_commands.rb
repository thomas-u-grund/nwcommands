# frozen_string_literal: true

# Every command mentioned on a page links to its reference page (website/reference/<name>.md).
# Done when the site is built, so the pages themselves stay plain Markdown.
#   inline code    `nwbackbone`, `nwbackbone net, method(mst)`, `help nwbackbone`
#   code blocks    the command at the start of a line
#   running text   command names written without code marks (package names excepted)
# Not linked: text that is a link already, headings, a page's mentions of itself.
module LinkCommands
  # package names: in running text they mean the package, not the command
  PACKAGES = %w[nwcommands nwsaom nwergm nwdynam nwrem nwalaam nwlsm nwsbm nwknotly].freeze
  # commands described on another command's page
  ALIASES = {
    /\Anwapi_\w*\z/ => "nwapi",
    /\Anwdynam(i|isim|sim|prep|pool)\z/ => "nwdynam",
    /\Anw(lsmselect|lsmplot|lsmhier|ame)\z/ => "nwlsm",
    /\Anwsbmplot\z/ => "nwsbm"
  }.freeze
  NAME = /nw[a-z0-9_]+/
  SKIP = %w[a h1 h2 h3 h4 h5 h6 script style svg button textarea select summary].freeze
  CODE_START = /\A\s*(?:\.\s+)?(?:(?:help|db)\s+)?(#{NAME})(?![\w.\-\/])/
  # start of a line in a code block, allowing highlighter tags, the prompt and prefixes
  LINE_START = /((?:\A|\n)(?:<[^>]*>|[ \t]|\.(?=[ \t<])|(?:quietly|qui|capture|cap|noisily|help)\b)*)(#{NAME})(?![\w.\-\/])/

  class << self
    def pages_of(site)
      @cache ||= {}
      @cache[site.object_id] ||= site.pages.each_with_object({}) do |p, h|
        m = p.relative_path.sub(%r{\A/}, "").match(%r{\Areference/(nw[a-z0-9_]+)\.md\z})
        h[m[1]] = "#{site.baseurl}#{p.url}" if m
      end
    end

    def target(name, pages)
      return nil if name == "nwcommands"
      return pages[name] if pages[name]

      _, parent = ALIASES.find { |re, _| re.match?(name) }
      parent && pages[parent]
    end

    def anchor(url, inner)
      %(<a class="cmd-ref" href="#{url}">#{inner}</a>)
    end

    def process(html, pages, own)
      head, open, rest = html.partition(/<main[^>]*>/)
      return html if open.empty?

      body, close, tail = rest.partition("</main>")
      head + open + link_body(body, pages, own) + close + tail
    end

    def link_body(body, pages, own)
      url_for = lambda do |name|
        u = target(name, pages)
        u unless u == own
      end
      # code blocks and inline code are taken whole; everything else tag by tag
      parts = body.split(%r{(<pre\b.*?</pre>|<code\b[^>]*>.*?</code>|<!--.*?-->|<[^>]*>)}m)
      depth = Hash.new(0)
      parts.map do |part|
        skipping = SKIP.any? { |t| depth[t].positive? }
        if part.start_with?("<pre")
          skipping ? part : link_block(part, url_for)
        elsif part.start_with?("<code")
          skipping ? part : link_inline(part, url_for)
        elsif part.start_with?("<")
          if (m = part.match(%r{\A<(/?)([a-zA-Z0-9]+)}))
            tag = m[2].downcase
            if SKIP.include?(tag) && !part.end_with?("/>")
              depth[tag] += m[1].empty? ? 1 : -1
            end
          end
          part
        elsif skipping
          part
        else
          part.gsub(/(?<![\w\/.\-@])(#{NAME})(?![\w\/\-]|\.\w)/) do |name|
            u = !PACKAGES.include?(name) && url_for.call(name)
            u ? anchor(u, name) : name
          end
        end
      end.join
    end

    def link_inline(code, url_for)
      text = code.sub(/\A<code[^>]*>/, "").sub(%r{</code>\z}, "").gsub(/<[^>]*>/, "")
      m = text.match(CODE_START)
      u = m && url_for.call(m[1])
      u ? anchor(u, code) : code
    end

    def link_block(pre, url_for)
      open = pre[/\A<pre[^>]*>(?:<code[^>]*>)?/]
      inner = pre[open.length..]
      open + inner.gsub(LINE_START) do
        before = Regexp.last_match(1)
        name = Regexp.last_match(2)
        u = url_for.call(name)
        before + (u ? anchor(u, name) : name)
      end
    end
  end
end

Jekyll::Hooks.register :pages, :post_render do |page|
  next unless page.output_ext == ".html"

  pages = LinkCommands.pages_of(page.site)
  page.output = LinkCommands.process(page.output, pages, "#{page.site.baseurl}#{page.url}")
end
