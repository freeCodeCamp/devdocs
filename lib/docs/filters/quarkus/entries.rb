module Docs
  class Quarkus
    class EntriesFilter < Docs::EntriesFilter
      def get_name
        node = at_css('.guide-main h1') || at_css('h1')
        node ? node.content.strip : super
      end

      def get_type
        # Resolve the guide's category from the sidebar navigation before
        # CleanHtmlFilter discards #guide-nav-wrapper. Quarkus marks the
        # current guide's <li> with class="active", and InternalUrlsFilter
        # rewrites its link to href="index".
        active = at_css('#guide-nav-wrapper .guide-nav-cat li.active') ||
                 at_css('#guide-nav-wrapper .guide-nav-cat a[href="index"]')
        cat = active&.ancestors('.guide-nav-cat')&.first
        title = cat&.at_css('summary')&.content&.strip
        title.presence || 'Guides'
      end

      def additional_entries
        return [] if root_page?

        seen = Set.new
        container = at_css('.guide-main') || doc
        container.css('h2[id]').each_with_object([]) do |node, entries|
          title = node.content.strip.sub(/\A\d+(?:\.\d+)*\.\s*/, '')
          next if title.blank?

          entry_name = "#{name}: #{title}"
          next unless seen.add?(entry_name)

          entries << [entry_name, node['id']]
        end
      end
    end
  end
end
