module Docs
  class Alpine
    class EntriesFilter < Docs::EntriesFilter
      def get_name
        at_css('h1').content.strip
      end

      def get_type
        section = slug.split('/').first
        slug.include?('/') ? section.capitalize : 'Guides'
      end

      def additional_entries
        entries = []
        modifiers = false
        directive = name
        css('h2, h3').each do |node|
          text = node.content.strip
          if node.name == 'h2'
            modifiers = text == 'Modifiers'
            # Directives and magics provided by plugins
            if type == 'Plugins' && text =~ /\A(x-|\$)\S+\z/
              directive = text
              entries << [text, node['id']]
            end
          elsif text.start_with?('.') && (modifiers || type == 'Plugins')
            entries << ["#{directive}#{text}", node['id']]
          end
        end
        entries
      end
    end
  end
end
