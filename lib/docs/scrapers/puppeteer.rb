module Docs
  class Puppeteer < UrlScraper
    self.type = 'simple'
    self.release = '26.0.0'
    self.base_url = 'https://pptr.dev/'
    self.root_path = 'api'
    self.links = {
      home: 'https://pptr.dev/',
      code: 'https://github.com/puppeteer/puppeteer/'
    }

    html_filters.push 'puppeteer/entries', 'puppeteer/clean_html'

    options[:container] = 'article .theme-doc-markdown'
    options[:only_patterns] = [/\Aapi\z/, %r{\Aapi/puppeteer\.}, %r{\Aguides/}]

    options[:attribution] = <<-HTML
      &copy; 2017&ndash;2026 Google Inc<br>
      Licensed under the Apache License 2.0.
    HTML

    # Most guides are only linked from the sidebar
    def initial_paths
      xml = Request.run('https://pptr.dev/sitemap.xml').body
      xml.scan(%r{<loc>https://pptr\.dev/((?:api|guides)/[^<]+)</loc>}).flatten.uniq
    end

    def get_latest_version(opts)
      get_npm_version('puppeteer', opts)
    end
  end
end
