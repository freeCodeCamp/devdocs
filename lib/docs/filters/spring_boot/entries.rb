module Docs
  class SpringBoot
    class EntriesFilter < Docs::EntriesFilter
      def get_name
        at_css('h1').content.strip
      end

      # e.g. "Reference: Web" for reference/web/servlet.html
      def get_type
        parts = slug.split('/')
        section = parts.first.tr('-', ' ').titleize.sub('How To', 'How-to Guides').sub(/\AApi\b/, 'API').sub(/\ACli\z/, 'CLI')
        return section if parts.length < 3
        "#{section}: #{parts.second.tr('-', ' ').titleize}"
      end

      def additional_entries
        css('h2[id], h3[id]').each_with_object [] do |node, entries|
          title = node.content.strip
          next if title.blank?
          entries << ["#{name}: #{title}", node['id']]
        end
      end
    end
  end
end
