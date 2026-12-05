module Docs
  class Phaser
    class EntriesFilter < Docs::EntriesFilter
      LIST_KINDS = { 'function' => 'functions', 'constant' => 'constants', 'event' => 'events', 'typedef' => 'type definitions' }
      FULL_NAME = /\APhaser(\.[\w$]+)*\z/

      def kind
        slug.split('/').first
      end

      # e.g. "Phaser.GameObjects.Sprite"
      def full_name
        @full_name ||= begin
          description = at_css('#phaser-full-name')&.[]('data-name').to_s.remove(/\A-\s*/).strip
          heading = at_css('h1')&.content.to_s.remove("​").strip
          if description.match?(FULL_NAME) && !LIST_KINDS[kind]
            description
          elsif heading.match?(FULL_NAME)
            heading
          else
            "Phaser.#{heading}"
          end
        end
      end

      def short_name
        full_name.remove(/\APhaser\./)
      end

      def get_name
        LIST_KINDS[kind] ? "#{short_name} (#{LIST_KINDS[kind]})" : short_name
      end

      # e.g. "GameObjects" for Phaser.GameObjects.Sprite
      def get_type
        parts = full_name.split('.')
        parts[1] || 'Phaser'
      end

      def include_default_entry?
        !root_page?
      end

      def additional_entries
        return [] if root_page?

        if LIST_KINDS[kind]
          suffix = kind == 'function' ? '()' : ''
          css('h2[id], h3[id]').map do |node|
            ["#{short_name}.#{node.content.remove("​").strip}#{suffix}", node['id']]
          end.uniq(&:first)
        else
          section = nil
          css('h2[id], h3[id]').each_with_object [] do |node, entries|
            text = node.content.remove("​").strip
            if node.name == 'h2'
              section = node['id']
            elsif section == 'public-methods'
              entries << ["#{short_name}##{text}()", node['id']]
            elsif %w(public-members static-members).include?(section)
              entries << ["#{short_name}##{text}", node['id']]
            end
          end
        end
      end
    end
  end
end
