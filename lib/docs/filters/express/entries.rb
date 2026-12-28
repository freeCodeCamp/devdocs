module Docs
  class Express
    class EntriesFilter < Docs::EntriesFilter
      TYPES_BY_PATH = {
        'starter' => 'Getting started',
        'guide' => 'Guide',
        'advanced' => 'Advanced topics'
      }

      def get_name
        at_css('h1').content.strip.remove(/ Object\z/)
      end

      def get_type
        TYPES_BY_PATH[section] || name
      end

      # e.g. "starter" for 5x/starter/installing/ and advanced/best-practice-security/
      def section
        slug.split('/').reject { |part| part.match?(/\A\dx\z/) }.first
      end

      def include_default_entry?
        !root_page?
      end

      def additional_entries
        return [] unless section == 'api'

        css('h3[id]').each_with_object [] do |node, entries|
          name = node.content.strip
          next if name.include?(' ') && !name.include?('(')
          name = name.sub(/\(.+\)/, '()')
          entries << [name, node['id']]
        end
      end
    end
  end
end
