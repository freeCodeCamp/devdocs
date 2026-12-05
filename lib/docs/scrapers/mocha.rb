module Docs
  class Mocha < UrlScraper
    self.type = 'simple'
    self.release = '12.0.3'
    self.base_url = 'https://mochajs.org/'
    self.root_path = 'getting-started/'
    self.links = {
      home: 'https://mochajs.org/',
      code: 'https://github.com/mochajs/mocha'
    }

    html_filters.push 'mocha/clean_html', 'mocha/entries', 'title'

    options[:container] = 'main'
    options[:title] = false
    options[:root_title] = 'Mocha'
    SECTIONS = %r{\A(getting-started|declaring|features|interfaces|reporters|running|explainers)/}
    options[:only_patterns] = [SECTIONS]

    # Pages are linked both with and without a trailing slash
    options[:fix_urls] = ->(url) do
      url.sub(%r{\A(https://mochajs\.org/[^#?.]*[^/#?])(?=\z|#)}, '\1/')
    end

    options[:attribution] = <<-HTML
      &copy; 2011&ndash;2026 OpenJS Foundation and contributors<br>
      Licensed under the Creative Commons Attribution 4.0 International License.
    HTML

    # Most pages are only linked from the sidebar, outside main
    def initial_paths
      html = Request.run(root_url.to_s).body
      Nokogiri::HTML(html).css('nav.sidebar a[href^="/"]').map { |link| link['href'].delete_prefix('/') }.uniq.grep(SECTIONS)
    end

    def get_latest_version(opts)
      get_npm_version('mocha', opts)
    end
  end
end
