module Docs
  class Echo < UrlScraper
    self.type = 'simple'
    self.release = '5.4.4'
    self.base_url = 'https://echo.labstack.com/'
    self.root_path = 'guide/quickstart/'
    self.links = {
      home: 'https://echo.labstack.com/',
      code: 'https://github.com/labstack/echo'
    }

    html_filters.push 'echo/clean_html', 'echo/entries'

    # Leaves out the translations, the docs of the next version (/next/) and those of Echo Pro (/pro/)
    SECTIONS = %r{\A(guide|middleware|cookbook)/}
    options[:only_patterns] = [SECTIONS]

    # Pages are linked both with and without a trailing slash
    options[:fix_urls] = ->(url) do
      url.sub(%r{\A(https://echo\.labstack\.com/[^#?.]*[^/#?])(?=\z|#)}, '\1/')
    end

    # https://github.com/labstack/echox/blob/master/LICENSE
    options[:attribution] = <<-HTML
      &copy; 2019 LabStack LLC<br>
      Licensed under the MIT License.
    HTML

    # Many pages are only linked from the sidebar
    def initial_paths
      xml = Request.run("#{base_url}sitemap-0.xml").body
      xml.scan(%r{<loc>https://echo\.labstack\.com/([^<]*)</loc>}).flatten.grep(SECTIONS)
    end

    # The docs can be behind the latest release of Echo, so use the version they are written for
    def get_latest_version(opts)
      contents = get_github_file_contents('labstack', 'echox', 'go.mod', opts)
      contents[%r{github\.com/labstack/echo/v\d+ v(\d+\.\d+\.\d+)}, 1]
    end
  end
end
