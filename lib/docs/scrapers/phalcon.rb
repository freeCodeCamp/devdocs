module Docs
  class Phalcon < UrlScraper
    self.type = 'phalcon'
    self.root_path = 'index.html'
    self.links = {
      home: 'https://phalconphp.com/',
      code: 'https://github.com/phalcon/cphalcon/'
    }

    html_filters.push 'phalcon/clean_html', 'phalcon/entries'

    options[:root_title] = 'Phalcon'
    options[:only_patterns] = [/reference\//, /api\//]
    options[:skip] = %w(
      api/index.html
      reference/license.html)

    options[:attribution] = <<-HTML
      &copy; 2011&ndash;2017 Phalcon Framework Team<br>
      Licensed under the Creative Commons Attribution License 3.0.
    HTML

    version '5' do
      self.release = '5.24.2'
      self.base_url = 'https://docs.phalcon.io/5.24/'
      self.root_path = 'introduction/'
      self.links = {
        home: 'https://phalcon.io/',
        code: 'https://github.com/phalcon/cphalcon/'
      }

      html_filters.replace 'phalcon/clean_html', 'phalcon/clean_html_v5'
      html_filters.replace 'phalcon/entries', 'phalcon/entries_v5'

      options[:only_patterns] = nil
      options[:skip] = %w(api/ changelog/ sponsors/ releases/ new-feature-request/ new-feature-request-list/ new-pull-request/ contributions/ coding-standard/ support/)
      options[:skip_patterns] = [%r{\Aenvironments-}, %r{\Atutorial-}]

      # Pages redirect to a trailing slash
      options[:fix_urls] = ->(url) do
        url.sub(%r{\A(https://docs\.phalcon\.io/5\.24/[^#?.]*[^/#?])(?=\z|#)}, '\\1/')
      end

      options[:attribution] = <<-HTML
        &copy; 2011&ndash;2026 Phalcon Framework Team<br>
        Licensed under the BSD 3-Clause License.
      HTML
    end

    # The guides are only linked from the navigation, and the API index from the API page
    def initial_paths
      return super unless self.class.version == '5'

      %w(introduction/ api/).flat_map do |path|
        html = Request.run(URI.join(root_url.to_s, "/5.24/#{path}").to_s).body
        Nokogiri::HTML(html).css('a[href^="/5.24/"]').map { |link| link['href'].delete_prefix('/5.24/').sub(%r{(?<=[^/])\z}, '/') }
      end.uniq - ['', 'introduction/', 'api/']
    end

    version '3' do
      self.release = '3.1.1'
      self.base_url = 'https://docs.phalconphp.com/en/latest/'
    end

    version '2' do
      self.release = '2.0.13'
      self.base_url = 'https://docs.phalconphp.com/en/2.0.0/'
    end

    def get_latest_version(opts)
      tags = get_github_tags('phalcon', 'cphalcon', opts)
      tags[0]['name'][1..-1]
    end
  end
end
