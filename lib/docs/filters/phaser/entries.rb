module Docs
  class Phaser
    class EntriesFilter < Docs::EntriesFilter
      LIST_KINDS = { 'function' => 'functions', 'constant' => 'constants', 'event' => 'events', 'typedef' => 'type definitions' }
      FULL_NAME = /\APhaser(\.[\w$]+)*\z/

      def kind
        slug.split('/').first
      end

      # e.g. "Phaser.GameObjects.Sprite". Only given below the heading when they differ.
      def full_name
        @full_name ||= begin
          name = (at_css('[class*="Docs_symbol"]') || at_css('h1')).content.strip
          name.match?(FULL_NAME) ? name : "Phaser.#{name}"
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
          # The h3 of a type definition repeats the name in the h2
          css('h2[id], h3[id]:not([id^="static-"])').map do |node|
            ["#{short_name}.#{node.content.strip}#{suffix}", node['id']]
          end.uniq(&:first)
        else
          section = nil
          css('h2[id], h3[id]').each_with_object [] do |node, entries|
            text = node.content.strip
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
