module Docs
  class SpringBoot
    class CleanHtmlFilter < Filter
      def call
        css('a.anchor', '.toc', 'nav', 'script', 'button').remove

        css('pre').each do |node|
          code = node.at_css('code')
          node['data-language'] = code['data-lang'] if code && code['data-lang']
          node.content = node.content
          node.remove_attribute('class')
        end

        # Antora wraps every block in a couple of divs
        css('.listingblock', '.content', '.paragraph', '.sectionbody').each do |node|
          node.before(node.children).remove
        end

        doc
      end
    end
  end
end
