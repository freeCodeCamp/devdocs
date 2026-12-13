module Docs
  class Mocha
    class CleanHtmlFilter < Filter
      def call
        h1 = at_css('h1')
        content = at_css('.sl-markdown-content')
        content.prepend_child("<h1>#{root_page? ? 'Mocha' : h1.content.strip}</h1>")
        @doc = content

        css('script', 'link', 'style', 'svg', '.sl-anchor-link', 'starlight-tabs [role="tablist"]').remove

        css('.sl-heading-wrapper').each do |node|
          node.before(node.children).remove
        end

        css('.starlight-aside').each do |node|
          node['class'] = node['class'].include?('caution') || node['class'].include?('danger') ? 'note note-warning' : 'note'
          node.at_css('.starlight-aside__title')&.remove
        end

        css('figure').each do |node|
          pre = node.at_css('pre')
          pre ? node.replace(pre) : node.before(node.children).remove
        end

        css('pre').each do |node|
          lines = node.css('.ec-line')
          node.content = lines.empty? ? node.content : lines.map { |line| line.content.delete("\n") }.join("\n")
          lang = node['data-language']
          node['data-language'] = %w(js ts cjs mjs javascript typescript).include?(lang) ? 'javascript' : (%w(sh bash shell).include?(lang) ? 'bash' : lang)
        end

        css('.expressive-code', 'starlight-tabs', '[role="tabpanel"]', 'div:not([class])').each do |node|
          node.before(node.children).remove
        end

        css('*').each do |node|
          node.attributes.each_key do |name|
            next if name == 'class' && node['class'].start_with?('note')
            node.remove_attribute(name) if %w(class style dir tabindex).include?(name) || name.start_with?('data-astro')
          end
        end

        doc
      end
    end
  end
end
