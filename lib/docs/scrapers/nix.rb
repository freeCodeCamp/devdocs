module Docs
  class Nix < UrlScraper
    include MultipleBaseUrls

    self.type = 'simple'
    self.release = '2.34.9'
    # The Nix manual moved to nix.dev; the Nixpkgs manual stayed on nixos.org
    self.base_urls = [
      "https://nix.dev/manual/nix/#{release[/\A\d+\.\d+/]}/language/",
      'https://nixos.org/manual/'
    ]
    self.root_path = 'builtins.html'
    self.links = {
      home: 'https://nixos.org/',
      code: 'https://github.com/NixOS/nix'
    }

    html_filters.push 'nix/clean_html', 'nix/entries'

    options[:skip_links] = true

    options[:attribution] = <<-HTML
      &copy; 2022&ndash;2026 NixOS Contributors<br>
      Licensed under the LGPL License.
    HTML

    # Both pages would be "index" otherwise
    def initial_urls
      [root_url.to_s, 'https://nixos.org/manual/nixpkgs/stable/index.html']
    end

    def get_latest_version(opts)
      doc = fetch_doc('https://nixos.org/manual/nix/stable/', opts)
      doc.at_css('h1.menu-title').content.scan(/([0-9.]+)/).first.first
    end
  end
end
