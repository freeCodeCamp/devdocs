module Docs
  class Phaser
    class CleanHtmlFilter < Filter
      def call
        heading = at_css('h1')
        heading.content = 'Phaser' if root_page?
        @doc = at_css('article [class*="Prose_prose"]')
        doc.prepend_child(heading)

        css('.hash-link', 'button', 'svg').remove

        # "static", "protected", etc.
        css('.scope').each { |node| node.replace("<code>#{node.content.strip}</code> ") }

        css('.table-scroll').each { |node| node.replace(node.children) }

        css('pre').each do |node|
          node['data-language'] = 'javascript'
          node.content = node.content
        end

        css('*').each do |node|
          %w(style class target rel).each { |name| node.remove_attribute(name) }
        end

        doc
      end
    end
  end
end
