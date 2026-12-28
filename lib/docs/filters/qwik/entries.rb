module Docs
  class Qwik
    class EntriesFilter < Docs::EntriesFilter
      TYPES = {
        'getting-started' => 'Getting Started',
        'project-structure' => 'Getting Started',
        'faq' => 'Getting Started',
        'core' => 'Components',
        'concepts' => 'Concepts',
        'guides' => 'Guides',
        'cookbook' => 'Cookbook',
        'integrations' => 'Integrations',
        'deployments' => 'Deployments',
        'advanced' => 'Advanced',
        'deprecated-features' => 'Advanced'
      }

      def get_name
        name = at_css('h1').content.strip
        api_package || name
      end

      def get_type
        return api_package if api_package
        section = slug.split('/')[1]
        TYPES[section] || 'Qwik City'
      end

      def additional_entries
        return [] unless api_package
        css('h2[id]').map do |node|
          [node.content.strip.delete('"'), node['id']]
        end
      end

      private

      # "API › @builder.io/qwik-city"
      def api_package
        return unless slug.start_with?('api/')
        @api_package ||= at_css('h1').content.strip.sub(/\AAPI\s*›\s*/, '')
      end
    end
  end
end
