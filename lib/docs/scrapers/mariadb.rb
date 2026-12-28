module Docs
  # The MariaDB documentation moved from the knowledge base (mariadb.com/kb) to
  # GitBook (mariadb.com/docs). GitBook serves every page as markdown when ".md"
  # is appended to its URL and lists all pages in llms.txt, so the reference
  # pages are built from that markdown instead of from the HTML, which weighs
  # megabytes per page.
  class Mariadb < UrlScraper
    self.name = 'MariaDB'
    self.type = 'mariadb'
    self.release = '13.1.2'
    self.base_url = 'https://mariadb.com/docs/server/reference/'
    self.links = {
      home: 'https://mariadb.com/',
      code: 'https://github.com/MariaDB/server'
    }

    # The parts of the server reference that are included, in this order
    SECTIONS = %w(sql-statements sql-functions sql-structure data-types system-tables plugins)

    INDEX_URL = 'https://mariadb.com/docs/llms.txt'

    options[:attribution] = <<-HTML
      &copy; 2026 MariaDB<br>
      Licensed under the Creative Commons Attribution 3.0 Unported License and the GNU Free Documentation License.
    HTML

    def get_latest_version(opts)
      api = 'https://downloads.mariadb.org/rest-api/mariadb/'
      major = fetch_json(api, opts)['major_releases'].find { |r| r['release_status'] == 'Stable' }
      fetch_json("#{api}#{major['release_id']}/", opts)['releases'].keys.max_by { |v| Gem::Version.new(v) }
    end

    def build_pages
      titles = page_titles
      paths = titles.keys.select { |path| SECTIONS.include?(path.split('/').first) && path.include?('/') }
      instrument 'running.scraper', urls: paths

      paths.each_slice(20) do |slice|
        requests = slice.map { |path| [path, Request.new("#{base_url}#{path}.md")] }
        hydra = Typhoeus::Hydra.new(max_concurrency: 10)
        requests.each { |_, request| hydra.queue(request) }
        hydra.run

        requests.each do |path, request|
          response = request.response
          unless response.success?
            instrument 'warn.doc', msg: "Skipped #{path} (HTTP #{response.code})"
            next
          end

          name, html = render(response.body, path)
          yield path: path, store_path: "#{path}.html", output: html,
                entries: [Entry.new(name, path, type_for(path, titles))]
        end
      end
    end

    private

    # Maps the path of every reference page (e.g. "sql-functions/string-functions/concat")
    # to its title, as listed in llms.txt.
    def page_titles
      body = Request.run(INDEX_URL).body
      body.scan(/\[([^\]]+)\]\(#{Regexp.escape(base_url.to_s)}([^)]+)\.md\)/).each_with_object({}) do |(title, path), titles|
        titles[path] = title.strip
      end
    end

    def type_for(path, titles)
      parts = path.split('/')
      section = titles[parts.first] || parts.first.titleize
      return section if parts.length <= 2
      "#{section}: #{titles[parts.first(2).join('/')] || parts.second.titleize}"
    end

    def render(markdown, path)
      markdown = markdown.dup
      # The notice pointing to llms.txt and to the markdown version of the page
      markdown.sub!(/\A>.*?\n\n/m, '')
      name = markdown[/^# (.+)$/, 1].to_s.strip.gsub(/\\(.)/, '\\1')

      # GitBook blocks, e.g. {% hint style="info" %} and {% tab title="..." %}
      markdown.gsub!(/^\{%\s*tab\s+title="([^"]*)"\s*%\}\s*$/) { "#### #{$1}" }
      markdown.gsub!(/\{%-?.*?-?%\}/, '')
      # Escaped underscores in link texts, e.g. [CONCAT\_WS()](...)
      markdown.gsub!('\\_', '_')

      html = self.class.markdown.render(markdown)
      doc = Nokogiri::HTML.fragment(html)

      # The summary GitBook shows below the title
      doc.at_css('h1 + p')&.remove

      doc.css('pre > code').each do |node|
        language = node['class'].to_s[/\A(?:language-)?(\w+)/, 1]
        pre = node.parent
        pre['data-language'] = language == 'bnf' ? 'sql' : language if language
        pre.content = node.content
      end

      doc.css('a[href]').each do |link|
        link['href'] = rewrite_link(link['href'], path)
      end

      [name, doc.to_html]
    end

    def rewrite_link(href, from)
      url = href.sub(%r{\.md(?=#|\z)}, '')
      return url unless url.start_with?(base_url.to_s)

      target = url.delete_prefix(base_url.to_s)
      return url unless SECTIONS.include?(target.split('/').first)

      target_path, fragment = target.split('#', 2)
      relative = Pathname.new(target_path).relative_path_from(Pathname.new(from).dirname).to_s
      fragment ? "#{relative}##{fragment}" : relative
    end

    def self.markdown
      @markdown ||= Redcarpet::Markdown.new(Redcarpet::Render::HTML,
        autolink: true, fenced_code_blocks: true, tables: true, strikethrough: true)
    end
  end
end
