module Docs
  class Immutable < UrlScraper
    self.name = 'Immutable.js'
    self.slug = 'immutable'
    self.type = 'simple'
    self.release = '5.2.1'
    self.base_url = 'https://immutable-js.com/docs/v5/'
    self.links = {
      home: 'https://immutable-js.com/',
      code: 'https://github.com/facebook/immutable-js'
    }

    html_filters.push 'immutable/clean_html', 'immutable/entries'

    options[:container] = 'article.doc-article'
    options[:root_title] = 'Immutable.js'

    # Pages are linked both with and without a trailing slash
    options[:fix_urls] = ->(url) do
      url.sub(%r{\A(https://immutable-js\.com/docs/v5/[^#?]*[^/#?])(?=\z|#)}, '\\1/')
    end

    options[:attribution] = <<-HTML
      &copy; 2014–present, Lee Byron and other contributors<br>
      Licensed under the 3-clause BSD License.
    HTML

    # Some pages are only linked from the sidebar, outside the article
    def initial_paths
      html = Request.run(root_url.to_s).body
      Nokogiri::HTML(html).css('aside a[href^="/docs/v5/"]').map { |link| link['href'].delete_prefix('/docs/v5/').sub(%r{(?<=[^/])\z}, '/') }.uniq - ['']
    end

    def get_latest_version(opts)
      get_npm_version('immutable', opts)
    end
  end
end
