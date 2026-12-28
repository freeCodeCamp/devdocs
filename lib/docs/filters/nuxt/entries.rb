module Docs
  class Nuxt
    class EntriesFilter < Docs::EntriesFilter
      TYPES = {
        'getting-started' => 'Getting Started',
        'guide/concepts' => 'Key Concepts',
        'guide/best-practices' => 'Best Practices',
        'guide/going-further' => 'Going Further',
        'guide/modules' => 'Modules',
        'guide/recipes' => 'Recipes',
        'guide/ai' => 'AI',
        'directory-structure' => 'Directory Structure',
        'api/components' => 'Components',
        'api/composables' => 'Composables',
        'api/utils' => 'Utils',
        'api/commands' => 'Commands',
        'api/kit' => 'Kit',
        'api/advanced' => 'Advanced',
        'api/nuxt-config' => 'Configuration',
        'migration' => 'Upgrade from Nuxt 2',
        'errors' => 'Errors'
      }

      def get_name
        name = at_css('h1').content.strip
        return "Kit: #{name}" if slug.start_with?('api/kit/')
        return "Migration: #{name}" if slug.start_with?('migration/') && slug != 'migration/overview'
        name
      end

      def get_type
        key = TYPES.keys.select { |prefix| slug == prefix || slug.start_with?("#{prefix}/") }.max_by(&:length)
        TYPES[key] || 'Guide'
      end

      def additional_entries
        content = at_css('.comark-content')
        if slug == 'api/nuxt-config'
          config_entries(content)
        elsif slug.start_with?('api/kit/')
          content.css('h2[id]').map { |node| [node.content.strip, node['id']] }
        else
          []
        end
      end

      private

      def config_entries(content)
        parents = []
        content.css('h2[id], h3[id], h4[id]').map do |node|
          level = node.name[1].to_i - 2
          parents = parents[0, level] + [node.content.strip]
          ["nuxt.config: #{parents.join('.')}", node['id']]
        end
      end
    end
  end
end
