module Docs
  class Phalcon
    class EntriesV5Filter < Docs::EntriesFilter
      def get_name
        at_css('h1').content.strip
      end

      # e.g. "Mvc" for api/phalcon_mvc/
      def get_type
        if slug.start_with?('api/')
          name.remove(/\APhalcon /)
        else
          'Guides'
        end
      end

      def include_default_entry?
        !root_page? && !slug.start_with?('api/')
      end

      # Classes (h2) and their methods (h4)
      def additional_entries
        return [] unless slug.start_with?('api/')

        klass = nil
        css('h2[id], h4[id]').each_with_object [] do |node, entries|
          text = node.content.strip
          if node.name == 'h2'
            klass = "Phalcon\\#{text}"
            entries << [klass, node['id']]
          elsif klass && text.end_with?('()')
            entries << ["#{klass}::#{text}", node['id']]
          end
        end
      end
    end
  end
end
