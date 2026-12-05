module Docs
  class Meteor
    class CleanHtmlVitepressFilter < Filter
      def call
        css('.header-anchor', 'button.copy', 'span.lang', 'div[hidden]', '.vp-code-group .tabs').remove

        at_css('h1').content = 'Meteor' if root_page?

        css('div[class*="language-"]').each do |node|
          pre = node.at_css('pre')
          next node.remove unless pre
          lang = node['class'][/language-(\w+)/, 1]
          pre.content = pre.content
          pre['data-language'] = %w(js ts javascript typescript).include?(lang) ? 'javascript' : (lang == 'sh' || lang == 'shell' ? 'bash' : lang)
          node.replace(pre)
        end

        css('.custom-block').each do |node|
          node['class'] = node['class'].include?('warning') || node['class'].include?('danger') ? 'note note-warning' : 'note'
        end

        css('.vp-code-group', '.blocks', 'div:not([class])', 'header').each do |node|
          node.before(node.children).remove
        end

        css('*').each do |node|
          node.remove_attribute('tabindex')
          node.attributes.each_key { |name| node.remove_attribute(name) if name.start_with?('data-v-') }
          node.remove_attribute('style')
          node.remove_attribute('class') unless node['class'].to_s.start_with?('note')
        end

        doc
      end
    end
  end
end
