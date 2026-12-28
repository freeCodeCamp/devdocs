module Docs
  class Immutable
    class EntriesFilter < Docs::EntriesFilter
      def get_name
        at_css('h1').content.strip
      end

      def get_type
        return 'Guide' if slug.start_with?('get-started')
        return 'Functions' if name.end_with?('()')
        name
      end

      def additional_entries
        return [] if root_page? || type == 'Guide' || type == 'Functions'

        css('h3[id]').each_with_object [] do |node, entries|
          member = node.content.strip
          member = "#{name}.#{member}" unless member.start_with?("#{name}.") || member.start_with?("#{name}(")
          entries << [member, node['id']] unless member == "#{name}()"
        end
      end
    end
  end
end
