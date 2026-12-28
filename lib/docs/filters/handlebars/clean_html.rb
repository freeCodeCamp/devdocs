module Docs
  class Handlebars
    class CleanHtmlFilter < Filter
      def call
        css('.header-anchor', 'button.copy', 'span.lang', 'script', 'style').remove
        css('h1, h2, h3, h4').each { |node| node.content = node.content.remove("​").strip }

        css('div[class*="language-"]').each do |node|
          pre = node.at_css('pre')
          next node.remove unless pre
          language = node['class'][/language-(\w+)/, 1]
          pre['data-language'] = { 'js' => 'javascript', 'hbs' => 'handlebars' }.fetch(language, language)
          pre.content = pre.content
          pre.remove_attribute('class')
          node.replace(pre)
        end

        css('[tabindex]').remove_attribute('tabindex')
        css('[style]').remove_attribute('style')
        doc
      end
    end
  end
end
