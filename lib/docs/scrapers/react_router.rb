module Docs
  class ReactRouter < UrlScraper
    self.name = 'React Router'
    self.slug = 'react_router'
    self.type = 'simple'
    self.release = '8.5.3'
    self.base_url = 'https://reactrouter.com/'
    self.root_path = 'home'

    self.links = {
      home: 'https://reactrouter.com/',
      code: 'https://github.com/remix-run/react-router'
    }

    html_filters.push 'react_router/entries', 'react_router/clean_html'

    options[:trailing_slash] = false
    options[:only_patterns] = [%r{\A(start|how-to|explanation|tutorials|api)/}]
    options[:skip_patterns] = [/upgrading/, /changelog/]

    options[:attribution] = <<-HTML
      &copy; React Training 2015-2019<br>
      &copy; Remix Software 2020-2026<br>
      Licensed under the MIT License (MIT).
    HTML

    def get_latest_version(opts)
      get_npm_version('react-router', opts)
    end
  end
end
