module Docs
  class Sinon
    class EntriesVitepressFilter < Docs::EntriesFilter
      def get_name
        clean_name(at_css('h1').content)
      end

      def clean_name(name)
        name.strip.remove(/;\z/).sub(/\(.*\)\z/m, '()')
      end

      # e.g. "Stubs" for concepts/stubs/ and concepts/stubs/api/returns
      def get_type
        parts = slug.split('/')
        if parts.first == 'concepts' && parts[1]
          parts[1].split('-').map(&:capitalize).join(' ')
        else
          'Guides'
        end
      end

      def include_default_entry?
        !root_page?
      end

      # API pages without a page per member, e.g. concepts/fakes/
      def additional_entries
        return [] if slug.include?('/api/') || !slug.start_with?('concepts/')

        css('h2[id] > code:first-child, h3[id] > code:first-child').each_with_object [] do |node, entries|
          name = clean_name(node.content)
          next unless name.match?(/\A[a-z][\w.]*(\(\))?\z/i) && (name.include?('.') || name.end_with?('()'))
          next if entries.any? { |entry| entry[0] == name }
          entries << [name, node.parent['id']]
        end
      end
    end
  end
end
