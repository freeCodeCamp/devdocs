module Docs
  class Qwik
    class CleanHtmlFilter < Filter
      def call
        doc.xpath('.//comment()').remove

        # Label each tab panel (package managers) with its tab's name, as all panels are shown
        css('[role="tablist"]').each do |list|
          list.css('[role="tab"]').each do |tab|
            panel = doc.at_css("[id='#{tab['aria-controls']}']") or next
            panel.prepend_child(%(<div class="_pre-heading">#{CGI.escape_html(tab.content.strip)}</div>))
          end
          list.remove
        end

        # Live examples, contributor avatars and edit links
        css('style', 'script', 'svg', '.browser', '.contributor', '.avatar', 'iframe', 'a[aria-hidden="true"]').remove
        css('a').each { |node| node.remove if node.content.strip =~ /\AEdit this (section|page)\z/ }
        css('p').each { |node| node.remove if node.content.strip.empty? && node.css('img').empty? }

        css('pre').each do |node|
          lines = node.css('.line')
          text = lines.empty? ? node.content : lines.map(&:content).join("\n")
          node.content = text
          node.attributes.each_key { |name| node.remove_attribute(name) }
          node['data-language'] = text =~ /\A\s*(npm|pnpm|yarn|bun|npx|pnpx|deno|cd|git|\$) / ? 'bash' : 'javascript'
        end

        css('div:not(._pre-heading)').each do |node|
          node.before(node.children).remove
        end

        css('*').each do |node|
          node.attributes.each_key do |name|
            next if name == 'class' && node['class'] == '_pre-heading'
            node.remove_attribute(name) unless %w(id href src alt colspan rowspan data-language).include?(name)
          end
        end

        doc
      end
    end
  end
end
