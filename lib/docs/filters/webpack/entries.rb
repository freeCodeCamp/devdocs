module Docs
  class Webpack
    class EntriesFilter < Docs::EntriesFilter
      def get_name
        name = at_css('h1').content
        name.sub! ' - ', ': '
        name
      end

      TYPE_BY_DIRECTORY = {
        'concepts'      => 'Concepts',
        'guides'        => 'Guides',
        'api'           => 'API',
        'configuration' => 'Configuration',
        'loaders'       => 'Loaders',
        'plugins'       => 'Plugins'
      }

      def get_type
        TYPE_BY_DIRECTORY[slug.split('/').first]
      end

      CONFIG_OPTION = /\A(?:[a-z_$][\w$]*|[A-Z][\w$]*(?=\.))(?:\.[\w$]+)*\z/
      CONFIG_TYPES = %w[array boolean false function null number object string true undefined].freeze
      API_MEMBER = /\A[\w$]+(?:\.[\w$]+)*(?:\(.*\))?\z/

      def additional_entries
        if slug.start_with?('configuration')
          if version.to_f >= 5
            css('h2[id], h3[id]').filter_map do |heading|
              title = heading.content.strip
              [title, heading['id']] if CONFIG_OPTION.match?(title) && !CONFIG_TYPES.include?(title)
            end
          else
            css('h2 > [id]').each_with_object [] do |node, entries|
              next if node.previous.try(:content).present?
              entries << [node.parent.content, node['id']]
            end
          end
        elsif slug.start_with?('api') && slug != 'api/parser'
          prefix = name.split(':').first
          if version.to_f >= 5
            css('h2[id], h3[id]').filter_map do |heading|
              title = heading.content.strip
              next unless API_MEMBER.match?(title)
              next unless heading.at_css('> code') || title.include?('(') || api_hook?(title)

              ["#{prefix}: #{title.sub(/\(.*\)/, '()')}", heading['id']]
            end
          else
            css('.header[id] code').each_with_object [] do |node, entries|
              next if node.previous.try(:content).present? || node.next.try(:content).present?
              heading = node.content.sub(/\(.*\)/, '()')
              entries << ["#{prefix}: #{heading}", node['id']]
            end
          end
        else
          []
        end
      end

      private

      def api_hook?(title)
        slug.end_with?('-hooks') && /\A[a-z]/.match?(title)
      end
    end
  end
end

