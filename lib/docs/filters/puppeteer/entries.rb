module Docs
  class Puppeteer
    class EntriesFilter < Docs::EntriesFilter
      KINDS = {
        'interface' => 'Interfaces',
        'type' => 'Types',
        'function' => 'Functions',
        'variable' => 'Variables',
        'enum' => 'Enums',
        'namespace' => 'Namespaces'
      }

      # e.g. "Page class", "Page.goto() method", "Cookie interface"
      def heading
        @heading ||= at_css('h1').content.strip
      end

      def kind
        heading[/ (\w+)\z/, 1]
      end

      def get_name
        return heading unless slug.start_with?('api/')
        heading.sub(/ \w+\z/, '')
      end

      def get_type
        return 'Guides' if slug.start_with?('guides/')

        case kind
        when 'class' then name
        when 'method', 'property', 'event', 'constructor'
          # e.g. "Page" for Page.goto()
          name.split('.').first
        else
          KINDS[kind] || 'Other'
        end
      end

      def include_default_entry?
        !root_page?
      end
    end
  end
end
