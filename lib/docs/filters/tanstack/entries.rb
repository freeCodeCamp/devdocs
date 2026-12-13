module Docs
  class Tanstack
    class EntriesFilter < Docs::EntriesFilter
      TYPES_BY_PREFIX = {
        'reference/functions/' => 'Functions',
        'reference/classes/' => 'Classes',
        'reference/interfaces/' => 'Interfaces',
        'reference/type-aliases/' => 'Type Aliases',
        'reference/variables/' => 'Variables',
        'guides/' => 'Guides',
        'guide/' => 'Guides',
        'plugins/' => 'Plugins',
        'installation/' => 'Installation',
        'routing/' => 'Routing',
        'integrations/' => 'Integrations',
        'how-to/' => 'How-to',
        'eslint/' => 'ESLint',
        'collections/' => 'Collections'
      }

      # Router symbol pages are titled "useNavigate hook", "Link component", etc.
      SYMBOL_TYPES = {
        'hook' => 'Hooks',
        'function' => 'Functions',
        'component' => 'Components',
        'type' => 'Types',
        'class' => 'Classes',
        'interface' => 'Interfaces'
      }

      GETTING_STARTED = %w(installation quick-start devtools faq comparison decisions-on-dx typescript graphql react-native)

      def get_name
        return "#{react_prefix}API Reference" if page_path == 'reference/index'
        return "#{react_prefix}#{$1} module" if page_path =~ %r{\Areference/([^/]+)/index\z}
        name = heading_text(at_css('h1'))
        symbol_type ? name.sub(/\s+\S+\z/, '') : name
      end

      def get_type
        return 'API Reference' if page_path == 'reference/index' || page_path =~ %r{\Areference/[^/]+/index\z}
        return symbol_type || 'API' if page_path.start_with?('api/')
        # Libraries with several entry points nest the reference under the module or namespace
        # ("reference/index/functions/", "reference/@tanstack/namespaces/ir/classes/").
        if page_path =~ %r{\Areference/(?:.+/)?(functions|classes|interfaces|type-aliases|variables)/}
          return TYPES_BY_PREFIX["reference/#{$1}/"]
        end
        TYPES_BY_PREFIX.each { |prefix, type| return type if page_path.start_with?(prefix) }
        GETTING_STARTED.include?(page_path) ? 'Getting Started' : 'Other'
      end

      def additional_entries
        return api_member_entries if context[:api_members] && page_path.start_with?('api/')
        return [] unless page_path.start_with?('guides/', 'guide/')

        css('.prose h2[id]').each_with_object([]) do |node, entries|
          text = heading_text(node)
          entries << ["#{name}: #{text}", node['id']] unless text.empty? || text.casecmp?('Further Reading')
        end
      end

      private

      # Libraries with options[:api_members] document an object's options and methods as "### `name`" sections.
      def api_member_entries
        css('.prose h3[id]').each_with_object([]) do |node, entries|
          # Inline code is still a styled <span> at this point.
          code = node.at_css('code, span[class*="rounded"]') or next
          entries << ["#{name}.#{code.content.strip}", node['id']]
        end
      end

      def page_path
        @page_path ||= slug.remove(%r{\Aframework/react/})
      end

      # Libraries with options[:react_reference] have the React adapter's reference next to the core one.
      def react_prefix
        'React ' if context[:react_reference] && slug.start_with?('framework/react/reference/')
      end

      def symbol_type
        return unless page_path.start_with?('api/router/')
        words = heading_text(at_css('h1')).split
        SYMBOL_TYPES[words.last.downcase] if words.length > 1
      end

      def heading_text(node)
        node.content.remove('#').squish
      end
    end
  end
end
