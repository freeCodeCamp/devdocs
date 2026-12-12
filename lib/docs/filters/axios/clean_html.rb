module Docs
  class Axios
    class CleanHtmlFilter < Filter
      def call
        css('.header-anchor', 'button.copy', 'span.lang', 'div[hidden]', '.vp-code-group .tabs').remove

        # Badges ("New", "Node.js only", "Deprecated") become plain labels.
        css('.VPBadge').each do |node|
          node.name = 'small'
          node.content = " #{node.content.strip}"
        end

        css('div[class*="language-"]').each do |node|
          pre = node.at_css('pre')
          next node.remove unless pre
          lang = node['class'][/language-(\w+)/, 1]
          pre.content = pre.content
          pre['data-language'] = case lang
            when 'js', 'ts', 'javascript', 'typescript' then 'javascript'
            when 'sh', 'shell', 'bash' then 'bash'
            else lang
          end
          node.replace(pre)
        end

        css('.custom-block').each do |node|
          node.css('.custom-block-title').each { |title| title.name = 'strong' }
          node['class'] = node['class'] =~ /warning|danger/ ? 'note note-warning' : 'note'
        end

        css('.vp-code-group', 'div:not([class])').each do |node|
          node.before(node.children).remove
        end

        css('*').each do |node|
          node.remove_attribute('tabindex')
          node.remove_attribute('style')
          node.remove_attribute('class') unless node['class'].to_s.start_with?('note')
          node.attributes.each_key { |name| node.remove_attribute(name) if name.start_with?('data-v-') }
        end

        doc
      end
    end
  end
end
