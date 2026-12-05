module Docs
  class Phalcon
    class CleanHtmlV5Filter < Filter
      def call
        title = at_css('h1').content.strip
        @doc = at_css('article.docs-content')
        doc.prepend_child("<h1>#{root_page? ? 'Phalcon' : CGI.escapeHTML(title)}</h1>")

        css('script', 'style', 'button', 'svg', '.copy-button', 'a.heading-anchor', 'a.anchor').remove

        css('pre').each do |node|
          lang = node['data-language'] || node.at_css('code')&.[]('class').to_s[/language-(\w+)/, 1]
          lines = node.css('.line')
          node.content = lines.empty? ? node.content : lines.map(&:content).join("\n")
          node['data-language'] = lang == 'sh' || lang == 'shell' ? 'bash' : lang
        end

        css('*').each do |node|
          node.remove_attribute('style')
          node.remove_attribute('tabindex')
          node.attributes.each_key { |name| node.remove_attribute(name) if name.start_with?('data-astro') }
          node.remove_attribute('class') unless node.name == 'pre'
        end
        css('pre').each { |node| node.remove_attribute('class') }

        doc
      end
    end
  end
end
