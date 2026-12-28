module Docs
  class Echo
    class EntriesFilter < Docs::EntriesFilter
      def get_name
        at_css('h1').content.strip
      end

      def get_type
        slug.split('/').first.capitalize
      end

      def additional_entries
        css('th[id]').map { |node| ["#{node['id']}()", node['id']] }
      end
    end
  end
end
