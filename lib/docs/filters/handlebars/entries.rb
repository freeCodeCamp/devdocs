module Docs
  class Handlebars
    class EntriesFilter < Docs::EntriesFilter
      def get_name
        at_css('h1').content.strip
      end

      def get_type
        slug.start_with?('api-reference') ? 'API Reference' : 'Guide'
      end

      def include_default_entry?
        !slug.end_with?('api-reference/')
      end

      # API functions are documented as headings, e.g. "Handlebars.compile(template, options)"
      def additional_entries
        if slug.include?('builtin-helpers')
          return css('h2[id]').map { |node| [node.content.strip, node['id'], 'Built-in Helpers'] }
        end
        return [] unless type == 'API Reference'

        css('h2[id], h3[id]').each_with_object [] do |node, entries|
          name = node.content.strip
          next unless name.start_with?('Handlebars.')
          entries << [name.sub(/\(.*/, '()'), node['id']]
        end
      end
    end
  end
end
