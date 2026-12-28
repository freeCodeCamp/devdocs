module Docs
  class Axios
    class EntriesFilter < Docs::EntriesFilter
      TYPES = {
        'getting-started' => 'Getting Started',
        'advanced' => 'Advanced',
        'misc' => 'Miscellaneous'
      }

      def get_name
        heading_text(at_css('h1'))
      end

      def get_type
        TYPES[subpath.split('/').first] || 'Miscellaneous'
      end

      def include_default_entry?
        true
      end

      def additional_entries
        # The root page gets no default entry.
        return [[get_name, at_css('h1')['id'], get_type]] if root_page?

        case slug
        when 'advanced/api-reference'
          api_entries
        when 'advanced/request-method-aliases'
          css('h3[id]').map do |node|
            name = heading_text(node)
            [name == 'axios' ? 'axios()' : "axios.#{name}()", node['id'], 'API']
          end
        when 'advanced/request-config'
          css('h3[id]').select { |node| node.at_css('code') }.map do |node|
            node.css('code').map { |code| ["config.#{code.content}", node['id'], 'Request Config'] }
          end.flatten(1)
        else
          []
        end
      end

      private

      # Classes, functions and constants, with the methods of the classes.
      def api_entries
        klass = nil
        css('h3[id], h4[id]').each_with_object([]) do |node, entries|
          name = heading_text(node)
          if node.name == 'h3'
            klass = name
            entries << [name, node['id'], 'API']
          elsif klass && !%w(constructor properties).include?(name)
            entries << ["#{klass}##{name}()", node['id'], 'API']
          end
        end
      end

      # The heading without its anchor and badges ("Deprecated", "Node.js only").
      def heading_text(node)
        node = node.dup
        node.css('.header-anchor', '.VPBadge').remove
        node.content.strip
      end
    end
  end
end
