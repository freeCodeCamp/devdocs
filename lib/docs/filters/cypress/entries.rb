# frozen_string_literal: true

module Docs
  class Cypress
    class EntriesFilter < Docs::EntriesFilter
      TYPES = {
        'commands' => 'Commands',
        'cypress-api' => 'Cypress API',
        'node-events' => 'Node Events',
        'utilities' => 'Utilities'
      }.freeze

      def get_name
        at_css('h1').content.strip
      end

      def get_type
        TYPES[slug.split('/').first]
      end

      def include_default_entry?
        !root_page?
      end
    end
  end
end
