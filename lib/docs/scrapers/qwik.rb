module Docs
  class Qwik < UrlScraper
    self.type = 'simple'
    self.release = '1.20.5'
    self.base_url = 'https://qwik.dev/'
    self.root_path = 'docs/'
    self.links = {
      home: 'https://qwik.dev/',
      code: 'https://github.com/QwikDev/qwik'
    }

    html_filters.push 'qwik/entries', 'qwik/clean_html'

    options[:container] = 'main article'
    options[:only_patterns] = [%r{\Adocs/}, %r{\Aapi/[^/]+/\z}]
    options[:skip_patterns] = [%r{\Adocs/labs/}]

    # Pages are linked both with and without a trailing slash, and some still
    # under docs/components/, which redirects to docs/core/
    options[:fix_urls] = ->(url) do
      url = url.sub(%r{\A(https://qwik\.dev/(?:docs|api)/[^#?.]*[^/#?])(?=\z|#)}, '\1/')
      url.sub(%r{\Ahttps://qwik\.dev/docs/components/(\w+)/}) do
        "https://qwik.dev/docs/core/#{$1 == 'resource' ? 'state' : $1}/"
      end
    end

    # https://github.com/QwikDev/qwik/blob/main/LICENSE
    options[:attribution] = <<-HTML
      &copy; 2021&ndash;present BuilderIO and Qwik contributors<br>
      Licensed under the MIT License.
    HTML

    # Most guides are only linked from the sidebar, and the API reference
    # packages from the API index
    def initial_paths
      docs = Request.run("#{base_url}docs/").body.scan(%r{href="/(docs/[^"#?]+/)"}).flatten
      api = Request.run("#{base_url}api/").body.scan(%r{href="/api/([a-z-]+)[/#"]}).flatten.map { |name| "api/#{name}/" }
      (docs.map { |path| CGI.unescapeHTML(path) } + api).uniq.reject { |path| path.start_with?('docs/labs/') }
    end

    def get_latest_version(opts)
      get_npm_version('@builder.io/qwik', opts)
    end
  end
end
