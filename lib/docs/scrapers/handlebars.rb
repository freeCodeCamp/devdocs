module Docs
  class Handlebars < UrlScraper
    self.name = 'Handlebars.js'
    self.slug = 'handlebars'
    self.type = 'simple'
    self.release = '4.7.10'
    self.base_url = 'https://handlebarsjs.com/'
    self.root_path = 'guide/'
    # Most pages are only linked from the sidebar
    self.initial_paths = %w(
      guide/installation/ guide/installation/when-to-use-handlebars.html
      guide/installation/integrations.html guide/installation/precompilation.html
      guide/expressions.html guide/partials.html guide/block-helpers.html
      guide/builtin-helpers.html guide/hooks.html guide/security.html
      api-reference/ api-reference/compilation.html api-reference/runtime.html
      api-reference/data-variables.html api-reference/helpers.html api-reference/utilities.html)
    self.links = {
      home: 'https://handlebarsjs.com/',
      code: 'https://github.com/handlebars-lang/handlebars.js'
    }

    html_filters.push 'handlebars/clean_html', 'handlebars/entries'

    options[:container] = '.vp-doc'
    options[:only_patterns] = [/\Aguide\//, /\Aapi-reference\//]

    options[:attribution] = <<-HTML
      &copy; 2011&ndash;2026 by Yehuda Katz<br>
      Licensed under the MIT License.
    HTML

    def get_latest_version(opts)
      get_npm_version('handlebars', opts)
    end
  end
end
