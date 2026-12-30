module Docs
  class Quarkus < UrlScraper
    self.name = 'Quarkus'
    self.slug = 'quarkus'
    self.type = 'quarkus'
    self.release = '4.0.2.1'
    self.base_url = 'https://quarkus.io/guides/'
    self.links = {
      home: 'https://quarkus.io/',
      code: 'https://github.com/quarkusio/quarkus'
    }

    html_filters.push 'quarkus/entries', 'quarkus/clean_html'

    # On the root index page (/guides/), #all-docs lists every guide link.
    # On guide pages, .guide includes both #guide-nav-wrapper (used by
    # EntriesFilter to resolve each guide's category) and .guide-main (kept
    # by CleanHtmlFilter).
    options[:container] = ->(filter) { filter.root_page? ? '#all-docs' : '.guide' }
    options[:trailing_slash] = true

    # Skip generated mega-reference tables: all-config is ~8.5 MB of HTML and
    # all-builditems is ~1 MB, and neither uses the standard guide layout.
    # Links to them remain pointing to quarkus.io.
    options[:skip] = %w[all-config/ all-builditems/]

    # https://github.com/quarkusio/quarkus.io/blob/main/README.md
    # https://github.com/quarkusio/quarkus/blob/main/LICENSE
    options[:attribution] = <<-HTML
      &copy; Quarkus authors<br>
      Documentation licensed under the Creative Commons Attribution 3.0 License.<br>
      Code licensed under the Apache License, Version 2.0.
    HTML

    def get_latest_version(opts)
      get_latest_github_release('quarkusio', 'quarkus', opts)
    end
  end
end
