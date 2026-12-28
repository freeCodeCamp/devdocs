module Docs
  class D3
    class CleanHtmlV7Filter < Filter
      def call
        css('.header-anchor', 'button.copy', 'span.lang', 'script', 'style').remove

        css('div[class*="language-"]').each do |node|
          pre = node.at_css('pre')
          next node.remove unless pre
          pre['data-language'] = node['class'][/language-(\w+)/, 1].then { |lang| lang == 'js' ? 'javascript' : lang }
          pre.content = pre.css('.line').map(&:content).join("\n").presence || pre.content
          pre.remove_attribute('class')
          pre.remove_attribute('tabindex')
          node.replace(pre)
        end

        css('[tabindex]').remove_attribute('tabindex')
        css('[style]').remove_attribute('style')

        doc
      end
    end
  end
end
