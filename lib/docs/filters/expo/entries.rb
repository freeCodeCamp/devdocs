module Docs
  class Expo
    class EntriesFilter < Docs::EntriesFilter
      # The sections of an API reference whose items get an entry
      API_SECTIONS = ['Components', 'Component', 'Hooks', 'Methods', 'Static methods', 'Classes', 'Event subscriptions']

      def get_name
        page ? page[0] : at_css('h1').content.strip
      end

      def get_type
        page ? page[1] : 'Other'
      end

      def additional_entries
        return [] unless slug.start_with?('versions/latest/sdk/')
        # "Video (expo-video)" is Video, "Calendar (legacy)" a variant of Calendar
        prefix = name.sub(/ \(.*\)\z/, '')
        suffix = name[/ \((?:legacy|next)\)\z/]
        section = nil
        css('h2, h3').each_with_object([]) do |node, entries|
          text = node.content.strip
          if node.name == 'h2'
            section = text
          elsif API_SECTIONS.include?(section)
            # Props are listed after their component, in lower case
            next if section.start_with?('Component', 'Classes') && text !~ /\A[A-Z]/
            text = text.remove(' (legacy)').sub(/(?<=\w)\(.*\)\z/, '()')
            # Methods are often already qualified ("Calendar.getCalendarsAsync()")
            text = "#{prefix}.#{text}" unless text =~ /\A[\w$]+\./
            entries << ["#{text}#{suffix}", node['id']]
          end
        end.uniq(&:first)
      end

      private

      def page
        context[:pages][root_page? ? context[:root_path] : slug]
      end
    end
  end
end
