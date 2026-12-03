module Docs
  class Threejs
    class CleanHtmlFilter < Filter
      def call
        css('script', 'link', 'meta').remove
        css('[translate]').remove_attribute('translate')

        css('section', 'header', 'article', '.container-overview', '.class-description').each do |node|
          node.before(node.children).remove
        end

        # Signatures sit next to the member name; keep them in the heading
        css('h3.name').each do |node|
          node.css('a[href^="#"]').each { |link| link.before(link.children).remove }
          node.remove_attribute('class')
        end

        css('pre').each do |node|
          code = node.at_css('code')
          language = code && code['class'].to_s[/language-(\w+)/, 1]
          node['data-language'] = language == 'js' ? 'javascript' : (language || 'javascript')
          node.content = node.content
          node.remove_attribute('class')
        end

        doc
      end
    end
  end
end
