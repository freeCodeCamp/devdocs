module Docs
  class Threejs
    class EntriesFilter < Docs::EntriesFilter
      PAGES = { 'global' => 'Global', 'TSL' => 'TSL' }

      def get_name
        PAGES[slug] || at_css('h1').content.strip
      end

      # Grouped by the directory of the source file, e.g. src/math/Vector3.js
      # is "Math" and examples/jsm/loaders/GLTFLoader.js is "Addons: Loaders".
      def get_type
        return PAGES[slug] if PAGES[slug]

        source = at_css('a[href*="github.com/mrdoob/three.js/blob/"]')&.content.to_s
        if source =~ %r{\Aexamples/jsm/([^/]+)/}
          "Addons: #{$1.titleize}"
        elsif source =~ %r{\Asrc/([^/]+)/}
          $1 == 'nodes' ? 'Nodes' : $1.titleize
        else
          'Other'
        end
      end

      def additional_entries
        css('h3.name[id]').each_with_object [] do |node, entries|
          id = node['id']
          next if id == name # the constructor

          member = node.at_css('a')&.content&.strip || id
          if id.start_with?('event:')
            entries << ["#{name}: #{member} (event)", id]
          elsif PAGES[slug]
            entries << [member, id]
          else
            suffix = node['class'].include?('name-method') ? '()' : ''
            entries << ["#{name}.#{member}#{suffix}", id]
          end
        end
      end
    end
  end
end
