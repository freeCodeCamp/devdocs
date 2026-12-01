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

      def additional_entries
        if slug.start_with?('configuration')
          if version.to_f >= 5
            css('h2[id], h3[id]').map { |heading| [heading.content.strip, heading['id']] }
          else
            css('h2 > [id]').each_with_object [] do |node, entries|
              next if node.previous.try(:content).present?
              entries << [node.parent.content, node['id']]
            end
          end
        elsif slug.start_with?('api') && slug != 'api/parser'
          prefix = name.split(':').first
          if version.to_f >= 5
            css('h2[id]').map do |heading|
              title = heading.content.strip.sub(/\(.*\)/, '()')
              ["#{prefix}: #{title}", heading['id']]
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
    end
  end
end

