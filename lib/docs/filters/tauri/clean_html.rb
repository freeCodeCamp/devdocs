module Docs
  class Tauri
    class CleanHtmlFilter < Filter
      def call
        h1 = at_css('h1')
        content = at_css('.sl-markdown-content')
        content.prepend_child("<h1>#{h1.content.strip}</h1>")
        @doc = content

        # Label each tab panel with its tab's name, as all panels are shown
        css('starlight-tabs').each do |tabs|
          tabs.css('[role="tab"]').each do |tab|
            panel = tabs.at_css("[aria-labelledby='#{tab['id']}']") or next
            panel.prepend_child("<p><strong>#{tab.content.strip}</strong></p>")
          end
        end

        css('script', 'link', 'style', 'svg', '.sl-anchor-link', 'starlight-tabs [role="tablist"]', '.copy',
          'starlight-tabs-restore', 'card-search #search-input', 'card-search form').remove

        css('p').each do |node|
          node.remove if node.content.strip.start_with?('Use the search and filter functionality')
        end

        css('show-solution').each do |node|
          node.at_css('button')&.remove
          node.name = 'details'
          node.prepend_child('<summary>Show solution</summary>')
        end

        # Empty anchors TypeDoc puts before each heading
        css('p > a[id]:only-child').each do |node|
          node.parent.remove if node.parent.content.strip.empty?
        end

        css('.sl-heading-wrapper').each do |node|
          node.before(node.children).remove
        end

        css('.starlight-aside').each do |node|
          node['class'] = node['class'].include?('caution') || node['class'].include?('danger') ? 'note note-warning' : 'note'
          title = node.at_css('.starlight-aside__title')
          next unless title
          # Keep custom titles, not the default "Note", "Tip", "Caution" and "Danger"
          if %w(Note Tip Caution Danger).include?(title.content.strip)
            title.remove
          else
            title.replace("<p><strong>#{title.content.strip}</strong></p>")
          end
        end

        css('figure').each do |node|
          pre = node.at_css('pre')
          pre ? node.replace(pre) : node.before(node.children).remove
        end

        css('pre').each do |node|
          lines = node.css('.ec-line')
          node.content = lines.empty? ? node.content : lines.map { |line| line.content.delete("\n") }.join("\n")
          lang = node['data-language']
          node['data-language'] = case lang
            when 'js', 'ts', 'javascript', 'typescript', 'jsx', 'tsx', 'json', 'jsonc' then 'javascript'
            when 'sh', 'bash', 'shell', 'powershell', 'ps' then 'bash'
            else lang
          end
        end

        css('.expressive-code', 'starlight-tabs', '[role="tabpanel"]', 'div:not([class])', 'starlight-file-tree', 'card-search').each do |node|
          node.before(node.children).remove
        end

        css('*').each do |node|
          node.attributes.each_key do |name|
            next if name == 'class' && node['class'].start_with?('note')
            node.remove_attribute(name) if %w(class style dir tabindex role target aria-label decoding loading).include?(name) || name.start_with?('data-astro')
          end
        end

        doc
      end
    end
  end
end
