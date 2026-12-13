module Docs
  class Tauri
    class EntriesFilter < Docs::EntriesFilter
      TYPES = {
        'start' => 'Getting Started',
        'concept' => 'Core Concepts',
        'security' => 'Security',
        'develop' => 'Develop',
        'distribute' => 'Distribute',
        'learn' => 'Learn',
        'plugin' => 'Plugins'
      }

      # TypeDoc's sections of a module page
      KINDS = ['Enumerations', 'Classes', 'Interfaces', 'Type Aliases', 'Variables', 'Functions']

      def get_name
        name = at_css('h1').content.strip
        return js_module if js_module
        slug.start_with?('reference/acl/') ? "#{name} (ACL)" : name
      end

      def get_type
        return js_module if js_module
        return 'CLI' if slug == 'reference/cli/'
        return 'Configuration' if slug == 'reference/config/'
        TYPES[slug.split('/').first] || 'Reference'
      end

      def additional_entries
        if js_module
          js_entries
        elsif slug == 'reference/cli/'
          css('h3[id], h4[id], h5[id]').map { |node| ["tauri #{node.content.strip}", node['id']] }
        elsif slug == 'reference/config/'
          config_entries
        else
          []
        end
      end

      private

      # "@tauri-apps/api/window" or "@tauri-apps/plugin-fs"
      def js_module
        return unless slug.start_with?('reference/javascript/')
        @js_module ||= if slug =~ %r{\Areference/javascript/api/namespace([^/]+)/}
          "@tauri-apps/api/#{at_css('h1').content.strip}"
        elsif slug == 'reference/javascript/api/'
          '@tauri-apps/api'
        else
          at_css('h1').content.strip
        end
      end

      def js_entries
        prefix = js_module.split('/').last.sub('plugin-', '')
        entries = []
        kind = nil
        item = nil
        section = nil
        css('h2, h3, h4, h5').each do |node|
          text = node.content.strip
          case node.name
          when 'h2'
            kind = KINDS.include?(text) ? text : nil
            item = nil
          when 'h3'
            next unless kind
            item = text
            entries << ["#{prefix}.#{text}", node['id']]
          when 'h4'
            section = text
          when 'h5'
            next unless item && %w(Methods Accessors Properties).include?(section) && %w(Classes Interfaces).include?(kind)
            next if section == 'Properties' && kind == 'Interfaces'
            entries << ["#{item}.#{text}", node['id']]
          end
        end
        entries.uniq(&:first)
      end

      def config_entries
        entries = []
        definition = nil
        in_structure = false
        css('h2, h3, h5').each do |node|
          text = node.content.strip
          case node.name
          when 'h2'
            definition = nil
            in_structure = text == 'Definitions'
          when 'h3'
            next if %w(File\ Formats Platform-Specific\ Configuration Configuration\ Structure).include?(text)
            definition = in_structure ? text : nil
            entries << [in_structure ? text : "config.#{text}", node['id']]
          when 'h5'
            entries << ["#{definition}.#{text}", node['id']] if definition
          end
        end
        entries
      end
    end
  end
end
