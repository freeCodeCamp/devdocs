module Docs
  class Relay
    class EntriesDocusaurusFilter < Docs::EntriesFilter
      TYPES = {
        'getting-started' => 'Getting Started',
        'guided-tour' => 'Guided Tour',
        'guides' => 'Guides',
        'api-reference' => 'API Reference',
        'principles-and-architecture' => 'Principles & Architecture'
      }

      def get_name
        at_css('h1').content.strip
      end

      def get_type
        TYPES[slug.split('/').first] || 'Other'
      end

      def include_default_entry?
        !root_page?
      end
    end
  end
end
