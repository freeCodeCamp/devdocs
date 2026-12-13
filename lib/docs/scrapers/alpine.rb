module Docs
  class Alpine < UrlScraper
    self.name = 'Alpine.js'
    self.slug = 'alpine'
    self.type = 'simple'
    self.release = '3.17.6'
    self.base_url = 'https://alpinejs.dev/'
    self.root_path = 'start-here'
    self.links = {
      home: 'https://alpinejs.dev/',
      code: 'https://github.com/alpinejs/alpine'
    }

    html_filters.push 'alpine/entries', 'alpine/clean_html'

    options[:container] = '.markdown'
    options[:only_patterns] = [%r{\A(essentials|directives|magics|globals|plugins|advanced)/}, /\Aupgrade-guide\z/]

    # https://github.com/alpinejs/alpine/blob/main/LICENSE.md
    options[:attribution] = <<-HTML
      &copy; 2019&ndash;present Caleb Porzio and contributors<br>
      Licensed under the MIT License.
    HTML

    def get_latest_version(opts)
      get_npm_version('alpinejs', opts)
    end
  end
end
