module Docs
  class Expo
    class CleanHtmlFilter < Filter
      def call
        css('pre > code').each do |node|
          pre = node.parent
          language = node['class']
          pre.content = node.content
          pre['data-language'] = language_for(language) if language
        end

        # Package manager commands: "# npm" headings inside a code block become a label
        css('h1:not(:first-child)').each do |node|
          node.name = 'h2'
        end

        doc
      end

      def language_for(language)
        case language
        when 'js', 'jsx', 'ts', 'tsx', 'javascript', 'typescript', 'json', 'jsonc' then 'javascript'
        when 'sh', 'bash', 'shell', 'terminal', 'zsh' then 'bash'
        when 'kt', 'kotlin' then 'kotlin'
        when 'swift' then 'swift'
        when 'xml', 'html' then 'html'
        else language
        end
      end
    end
  end
end
