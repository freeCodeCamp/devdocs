# frozen_string_literal: true

module Docs
  class Cypress < UrlScraper
    self.name = 'Cypress'
    self.type = 'simple'
    self.release = '16.5.0'
    self.base_url = 'https://docs.cypress.io/api/'
    self.root_path = 'table-of-contents'
    self.links = {
      home: 'https://www.cypress.io/',
      code: 'https://github.com/cypress-io/cypress'
    }

    html_filters.push 'cypress/entries', 'cypress/clean_html'

    options[:container] = 'article .theme-doc-markdown'
    options[:max_image_size] = 300_000
    options[:only_patterns] = [%r{\A(commands|cypress-api|node-events|utilities)/}]

    options[:attribution] = <<-HTML
      &copy; 2017&ndash;2026 Cypress.io<br>
      Licensed under the MIT License.
    HTML

    # Most pages are only linked from the sidebar
    def initial_paths
      xml = Request.run('https://docs.cypress.io/sitemap.xml').body
      xml.scan(%r{<loc>https://docs\.cypress\.io/api/([^<]+)</loc>}).flatten.uniq
    end

    def get_latest_version(opts)
      get_latest_github_release('cypress-io', 'cypress', opts)
    end
  end
end
