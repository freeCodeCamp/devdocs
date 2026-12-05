module Docs
  class Phaser < UrlScraper
    self.type = 'simple'
    self.release = '4.2.0'
    self.base_url = "https://docs.phaser.io/api-documentation/#{release}/"
    self.root_path = 'api-documentation'
    self.links = {
      home: 'https://phaser.io/',
      code: 'https://github.com/phaserjs/phaser'
    }

    html_filters.push 'phaser/entries', 'phaser/clean_html'

    options[:skip] = %w(class/ class/index constant/ event/ function/ namespace/ typedef/ gameobjects/)
    options[:only_patterns] = [%r{\A(class|namespace|event|function|constant|typedef)/(?!index\z).}]

    options[:attribution] = <<-HTML
      &copy; 2013&ndash;2026 Phaser Studio Inc.<br>
      Licensed under the MIT License.
    HTML

    # Most pages are only linked from the sidebar
    def initial_paths
      xml = Request.run('https://docs.phaser.io/sitemap.xml').body
      xml.scan(%r{<loc>https://docs\.phaser\.io/api-documentation/#{Regexp.escape(self.class.release)}/([^<]+)</loc>}).flatten.uniq
        .grep(%r{\A(class|namespace|event|function|constant|typedef)/[^/]+\z})
    end

    # The full name (e.g. Phaser.GameObjects.Sprite) is only in the page's meta description
    def parse(response)
      html, title = super
      name = html.at_css('meta[name="description"]')&.[]('content')
      html.at_css('body')&.prepend_child(%(<div id="phaser-full-name" data-name="#{CGI.escapeHTML(name)}"></div>)) if name
      [html, title]
    end

    def get_latest_version(opts)
      get_npm_version('phaser', opts)
    end
  end
end
