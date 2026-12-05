module Docs
  class Phaser
    class CleanHtmlFilter < Filter
      def call
        @doc = at_css('article .theme-doc-markdown')
        css('header h1').each do |node|
          node.parent.replace(node)
        end

        at_css('h1').content = 'Phaser' if root_page?

        css('footer', 'aside', '.theme-doc-version-badge', '.theme-doc-toc-mobile', '.hash-link', 'button', 'svg').remove

        css('.theme-admonition').each do |node|
          heading = node.at_css('[class*="admonitionHeading"]')
          danger = node['class'].include?('warning') || node['class'].include?('danger') || node['class'].include?('caution')
          heading&.remove
          content = node.at_css('[class*="admonitionContent"]')
          node.inner_html = content.inner_html if content
          node['class'] = danger ? 'note note-warning' : 'note'
        end

        css('pre').each do |node|
          lines = node.css('.token-line')
          node.content = lines.empty? ? node.content : lines.map(&:content).join("\n")
          lang = node['class'].to_s[/language-(\w+)/, 1]
          node.remove_attribute('style')
          node.remove_attribute('tabindex')
          node['data-language'] = %w(ts typescript js javascript tsx jsx).include?(lang) ? 'javascript' : (lang == 'bash' || lang == 'sh' ? 'bash' : lang)
          block = node.ancestors('.theme-code-block').first
          block.replace(node) if block
        end

        css('*').each do |node|
          node.remove_attribute('style')
          node.remove_attribute('target')
          node.remove_attribute('rel')
          node.remove_attribute('class') unless node['class'].to_s.start_with?('note')
        end

        doc
      end
    end
  end
end
