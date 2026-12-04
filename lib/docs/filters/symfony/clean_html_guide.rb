module Docs
  class Symfony
    class CleanHtmlGuideFilter < Filter
      def call
        @doc = at_css('article.content')

        css('.doc-action', '#doc-mobile-shortcuts-bar', 'details.version', '.doc-backer', 'svg', 'script', 'span[id]:empty').remove

        css('.ui-heading').each do |node|
          node.before(node.children).remove
        end

        h1 = at_css('h1')
        h1.content = h1.content.strip if h1

        css('a.headerlink').each do |node|
          node.before(node.children).remove
        end

        # Configuration examples come in several formats (Attributes, YAML, XML, PHP)
        css('.configuration-block').each do |node|
          node.css('[role="tablist"]').remove
          node.css('[role="tabpanel"]').each do |panel|
            panel.before("<p><strong>#{panel['aria-label']}</strong></p>")
            panel.before(panel.children).remove
          end
          node.before(node.children).remove
        end

        css('div.codeblock').each do |node|
          pre = node.at_css('pre.codeblock-code')
          next node.remove unless pre
          lang = node['class'][/codeblock-(php|yaml|xml|twig|html|javascript|bash|terminal|json|ini|text|diff|css|env)\b/, 1]
          pre.content = pre.content
          pre['data-language'] = case lang
            when 'terminal' then 'bash'
            when 'twig' then 'html'
            when 'env', 'ini', 'text', nil then nil
            else lang
          end
          node.replace(pre)
        end

        css('.admonition').each do |node|
          title = node.at_css('.admonition-title')
          title.content = title.content.strip if title
          type = node['class'][/admonition-(\w+)/, 1]
          node['class'] = %w(warning deprecated).include?(type) ? 'note note-warning' : 'note'
        end

        css('div.section', '.ui-prose').each do |node|
          node.before(node.children).remove
        end

        css('code').each do |node|
          node.remove_attribute('translate')
          node.remove_attribute('class')
        end

        css('pre', 'code', 'p', 'a', 'div', 'span', 'h1', 'h2', 'h3', 'h4', 'table', 'dl').each do |node|
          node.remove_attribute('translate')
          node.remove_attribute('class') unless node['class'].to_s.start_with?('note')
        end

        doc
      end
    end
  end
end
