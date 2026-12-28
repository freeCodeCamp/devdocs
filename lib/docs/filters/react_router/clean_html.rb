module Docs
  class ReactRouter
    class CleanHtmlFilter < Filter
      def call
        @doc = at_css('.md-prose')
        css('a[aria-hidden="true"] .icon-link').each { |node| node.parent.remove }
        css('svg').remove
        css('pre').each do |node|
          lines = node.css('.codeblock-line')
          node.content = lines.empty? ? node.content : lines.map(&:content).join('')
          node['data-language'] = %w(ts tsx js jsx).include?(node['data-lang']) ? 'javascript' : (node['data-lang'] || 'javascript')
          node.remove_attribute('style')
          node.remove_attribute('data-line-numbers')
          node.remove_attribute('data-lang')
        end
        doc
      end
    end
  end
end
