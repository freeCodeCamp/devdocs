module Docs
  class Express
    class CleanHtmlFilter < Filter
      def call
        css('script', 'link', 'style', 'nav', 'aside').remove

        css('h1 > a[href^="#"]', 'h2 > a[href^="#"]', 'h3 > a[href^="#"]', 'h4 > a[href^="#"]').each do |node|
          node.before(node.children).remove
        end

        # Examples come as CommonJS, ESM and TypeScript; keep the first one
        css('.code-tabs').each do |node|
          panel = node.at_css('.code-tabs__panel')
          panel ? node.replace(panel.children) : node.remove
        end

        css('figure').each do |node|
          pre = node.at_css('pre')
          pre ? node.replace(pre) : node.before(node.children).remove
        end

        css('pre').each do |node|
          lines = node.css('.ec-line')
          node.content = lines.empty? ? node.content : lines.map(&:content).join("\n")
          node['data-language'] = 'javascript' if %w(js ts cjs mjs).include?(node['data-language'])
        end

        css('.expressive-code', 'div:not([class])').each do |node|
          node.before(node.children).remove
        end

        css('*').each do |node|
          node.attributes.each_key do |name|
            node.remove_attribute(name) if name.start_with?('data-astro') || name == 'class' || name == 'style'
          end
        end

        doc
      end
    end
  end
end
