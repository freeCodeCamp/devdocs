module Docs
  class Relay < UrlScraper
    self.type = 'simple'
    self.root_path = 'introduction-to-relay'
    self.links = {
      home: 'https://relay.dev/',
      code: 'https://github.com/facebook/relay'
    }

    html_filters.push 'relay/entries', 'relay/clean_html'

    options[:skip] = %w(videos)

    options[:attribution] = <<-HTML
      &copy; 2020&ndash;present Facebook Inc.<br>
      Licensed under the BSD License.
    HTML

    def get_latest_version(opts)
      get_latest_github_release('facebook', 'relay', opts)
    end

    version '21' do
      self.release = '21.0.1'
      self.base_url = 'https://relay.dev/docs/'
      self.root_path = 'getting-started/prerequisites/'

      html_filters.replace 'relay/entries', 'relay/entries_docusaurus'
      html_filters.replace 'relay/clean_html', 'relay/clean_html_docusaurus'

      options[:container] = 'article .theme-doc-markdown'
      options[:skip] = []
      options[:only_patterns] = [%r{\A(getting-started|guided-tour|guides|api-reference|principles-and-architecture)/}]
      options[:attribution] = <<-HTML
        &copy; Meta Platforms, Inc. and affiliates.<br>
        Licensed under the MIT License.
      HTML
    end

    # Most pages are only linked from the sidebar
    def initial_paths
      return super unless self.class.version == '21'

      xml = Request.run('https://relay.dev/sitemap.xml').body
      xml.scan(%r{<loc>https://relay\.dev/docs/((?:getting-started|guided-tour|guides|api-reference|principles-and-architecture)/[^<]*)</loc>}).flatten.uniq
    end

    version '10' do
      self.release = '10.1.0'
      self.base_url = "https://relay.dev/docs/en/"
      # For some reason, the most-recent version isn't available at a versioned URL
    end

    version '9' do
      self.release = '9.1.0'
      self.base_url = "https://relay.dev/docs/en/v#{self.release}/"
    end

    version '8' do
      self.release = '8.0.0'
      self.base_url = "https://relay.dev/docs/en/v#{self.release}/"
    end

  end
end
