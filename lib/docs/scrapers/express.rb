module Docs
  class Express < UrlScraper
    self.name = 'Express'
    self.type = 'express'
    self.base_url = 'https://expressjs.com/en/'
    self.links = {
      home: 'https://expressjs.com/',
      code: 'https://github.com/expressjs/express'
    }

    html_filters.push 'express/clean_html', 'express/entries', 'title'

    options[:title] = false
    options[:root_title] = 'Express'
    options[:container] = 'article'

    # The versioned pages, and the guides shared by all versions
    PAGES = %w(api/express/ api/application/ api/request/ api/response/ api/router/
               starter/installing/ guide/routing/ advanced/developing-template-engines/)

    # Unversioned copies of versioned pages
    options[:skip_patterns] = [
      %r{\Aguide/(error-handling|behind-proxies|overriding-express-api)/},
      %r{\Aadvanced/developing-template-engines/} ]

    # Pages are linked both with and without a trailing slash
    options[:fix_urls] = ->(url) do
      url.sub(%r{\A(https://expressjs\.com/en/[^#?.]*[^/#?])(?=\z|#)}, '\1/')
    end

    options[:attribution] = <<-HTML
      &copy; 2017&ndash;2026 StrongLoop, IBM, and other expressjs.com contributors.<br>
      Licensed under the Creative Commons Attribution-ShareAlike License v3.0.
    HTML

    version do
      self.release = '5.3.0'
      self.root_path = '5x/api/'
      self.initial_paths = PAGES.map { |path| "5x/#{path}" }
      options[:only_patterns] = [%r{\A5x/(api|starter|guide|advanced)/}, %r{\A(guide|advanced)/}]
    end

    version '4' do
      self.release = '4.21.2'
      self.root_path = '4x/api/'
      self.initial_paths = PAGES.map { |path| "4x/#{path}" }
      options[:only_patterns] = [%r{\A4x/(api|starter|guide|advanced)/}, %r{\A(guide|advanced)/}]
    end

    def get_latest_version(opts)
      get_npm_version('express', opts)
    end
  end
end
