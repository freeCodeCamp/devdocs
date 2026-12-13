module Docs
  class Meteor
    class EntriesVitepressFilter < Docs::EntriesFilter
      def get_name
        at_css('h1').content.remove("​").strip
      end

      def get_type
        case slug.split('/').first
        when 'api' then name
        when 'packages' then 'Packages'
        when 'cli' then 'CLI'
        else 'Guide'
        end
      end

      def include_default_entry?
        !root_page?
      end

      # e.g. "Collection.find" on api/collections
      def additional_entries
        return [] unless slug.start_with?('api/')

        css('h2[id], h3[id]').each_with_object [] do |node, entries|
          member = node.content.remove("​").strip.remove(/\s*(server|client|anywhere)\s+only\z/i).strip
          next unless member.match?(/\A[\w$]+(\.[\w$]+)+(\(\))?\z/)
          entries << [member, node['id']] unless entries.any? { |entry| entry[0] == member }
        end
      end
    end
  end
end
