module Docs
  class Nuxt < UrlScraper
    self.type = 'simple'
    self.release = '4.7.1'
    self.base_url = 'https://nuxt.com/docs/4.x/'
    self.root_path = 'getting-started/introduction'
    self.links = {
      home: 'https://nuxt.com/',
      code: 'https://github.com/nuxt/nuxt'
    }

    html_filters.push 'nuxt/entries', 'nuxt/clean_html'

    SECTIONS = %r{\A(getting-started|guide|directory-structure|api|migration|errors)/}
    options[:only_patterns] = [SECTIONS]
    options[:skip_patterns] = [/\.md\z/]

    # Section pages redirect to their first page
    REDIRECTS = {
      'api/utils' => 'api/utils/$fetch',
      'api/utils/dollarfetch' => 'api/utils/$fetch',
      'api/kit' => 'api/kit/modules',
      'api/commands' => 'api/commands/overview',
      'guide/concepts' => 'guide/concepts/auto-imports',
      'guide/concepts/modules' => 'guide/modules/getting-started'
    }

    options[:fix_urls] = ->(url) do
      url = url.sub(%r{(?<=\S)/(?=\z|#)}, '')
      path = url[%r{\Ahttps://nuxt\.com/docs/4\.x/([^#?]+)}, 1]
      REDIRECTS[path] ? url.sub(path, REDIRECTS[path]) : url
    end

    options[:attribution] = <<-HTML
      &copy; 2016&ndash;present Nuxt Team<br>
      Licensed under the MIT License.
    HTML

    # Many pages are only linked from the sidebar of another section
    def initial_paths
      xml = Request.run('https://nuxt.com/sitemap.xml').body
      xml.scan(%r{<loc>https://nuxt\.com/docs/4\.x/([^<]*)</loc>}).flatten.grep(SECTIONS) - REDIRECTS.keys
    end

    def get_latest_version(opts)
      get_npm_version('nuxt', opts)
    end
  end
end
