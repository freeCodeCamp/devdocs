module Docs
  class Statsmodels
    class EntriesFilter < Docs::EntriesFilter
      def get_name
        name = at_css('h1').content.strip
        name.remove! "\u{00B6}" # Remove ¶
        name.remove! %r{#\z}
        if subpath.start_with?('generated')
          name.remove! %r{\Astatsmodels\.}
          name << '()' if at_css('dl.py.method, dl.py.function, dl.py.classmethod, dl.py.staticmethod')
        else
          name.prepend 'Example: ' if type == 'Examples'
        end
        name
      end

      def get_type
        if subpath.start_with?('examples')
          'Examples'
        elsif subpath.start_with?('generated')
          crumbs = css('.bd-breadcrumbs li.breadcrumb-item:not(.breadcrumb-home):not(.active)')
          # e.g. "Linear Regression" from User Guide > Linear Regression > OLS
          crumb = crumbs[1] || crumbs[0]
          return 'Manual' unless crumb
          # "Empirical Likelihood emplike" (section title followed by the module name)
          title = crumb.content.strip
          module_name = title[/ ([a-z_.]+)\z/, 1]
          module_name && module_name != "statsmodels" && subpath.match?(%r{[./]#{Regexp.escape(module_name)}[./]}) ? title.remove(/ [a-z_.]+\z/) : title
        else
          'Manual'
        end
      end
    end
  end
end
