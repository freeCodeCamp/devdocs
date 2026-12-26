module Docs
  class Phaser < UrlScraper
    self.type = 'simple'
    self.release = '4.3.0'
    self.base_url = "https://phaser.io/oss/docs/api-documentation/"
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
      xml = Request.run('https://phaser.io/sitemap.xml').body
      xml.scan(%r{<loc>https://phaser\.io/oss/docs/api-documentation/([^<]+)</loc>}).flatten.uniq
        .grep(%r{\A(class|namespace|event|function|constant|typedef)/[^/]+\z})
    end

    def get_latest_version(opts)
      get_npm_version('phaser', opts)
    end
  end
end
