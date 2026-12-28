module Docs
  class D3
    # d3js.org (VitePress): one page per topic, e.g. d3-array/bisect, with an
    # h2 per function or method.
    class EntriesV7Filter < Docs::EntriesFilter
      def get_name
        at_css('h1').content.remove("\u200B").strip
      end

      def get_type
        type = slug.split('/').first.remove('d3-').titleize
        type.sub! 'Hsv', 'HSV'
        type.sub! 'Dsv', 'DSV'
        type
      end

      def additional_entries
        css('h2[id], h3[id]').each_with_object [] do |node, entries|
          name = node.content.remove("\u200B").strip
          # Functions and methods, e.g. "arc(…)" and "arc.centroid(…)"
          next unless name.include?('(') || name.match?(/\A\w+\.[\w.$]+\z/)

          name = name.sub(/\(.*\)/, '()').strip
          entries << [name, node['id']] unless entries.any? { |entry| entry.first == name }
        end
      end
    end
  end
end
