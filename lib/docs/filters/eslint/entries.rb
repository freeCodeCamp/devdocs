module Docs
  class Eslint
    class EntriesFilter < Docs::EntriesFilter
      # The types of the pages that are missing from the sidebar, by directory.
      TYPES = {
        'contribute' => 'Contribute to ESLint',
        'extend' => 'Extend ESLint',
      }

      def get_name
        name = at_css('h1').content.strip
        name
      end

      def get_type
        if subpath.start_with?('rules')
          return 'Rules'
        else
          current = at_css('nav.docs-index [aria-current="true"]')
          return TYPES.fetch(subpath.split('/').first) unless current
          type = current.ancestors('li')[-1].at_css('a').content
          # This specific entry is misspelled with a lowercase 'i'
          if type.start_with?('integrate')
            type = type.sub('integrate', 'Integrate')
          end
          return type
        end
      end
    end
  end
end
