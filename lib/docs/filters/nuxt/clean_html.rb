module Docs
  class Nuxt
    class CleanHtmlFilter < Filter
      CALLOUTS = {
        'i-lucide:triangle-alert' => '_note _note-red',
        'i-lucide:octagon-alert' => '_note _note-red'
      }

      def call
        title = at_css('h1').content.strip
        description = at_css('[data-slot="description"]')&.content&.strip
        @doc = at_css('.comark-content')
        doc.prepend_child("<p>#{CGI.escape_html(description)}</p>") if description.present?
        css('h1').remove
        doc.prepend_child("<h1>#{CGI.escape_html(title)}</h1>")

        # Label each tab panel with its tab's name, as all panels are shown
        css('[role="tablist"]').each do |list|
          list.css('[role="tab"]').each do |tab|
            panel = doc.at_css("[aria-labelledby='#{tab['id']}']") or next
            panel.before(pre_heading(tab.content))
          end
          list.remove
        end

        css('h2, h3, h4, h5').each do |node|
          link = node.at_css('> a')
          node.inner_html = link.inner_html if link
          node.css('.iconify').remove
        end

        css('button').remove

        css('pre').each do |node|
          header = node.previous_element
          if header&.at_css('.iconify[class*="file-type"], .iconify[class*="i-lucide"]') && header.name == 'div' && header.css('pre').empty?
            node.before(pre_heading(header.content)) if header.content.strip.present?
            header.remove
          end
          language = node['class'][/shj-lang-(\w+)/, 1]
          node.content = node.content
          node.attributes.each_key { |name| node.remove_attribute(name) }
          node['data-language'] = language_for(language) if language
        end

        # Callouts: a box with an icon, sometimes turned into a link by an empty <a>
        css('.iconify[data-slot="icon"]').each do |icon|
          box = icon.parent
          next unless box.name == 'div'
          kind = icon['class'][/i-[\w-]+:[\w-]+/]
          icon.remove
          if (link = box.at_css('> a:first-child')) && link.content.strip.empty?
            link.remove
            box.inner_html = %(<a href="#{link['href']}">#{box.inner_html}</a>) unless box.at_css('a')
          end
          box['class'] = CALLOUTS[kind] || '_note'
        end

        css('.iconify', 'svg').remove

        css('div:not([class^="_"])').each do |node|
          node.before(node.children).remove
        end

        css('*').each do |node|
          node.attributes.each_key do |name|
            next if name == 'data-language'
            next if name == 'class' && node['class'].start_with?('_')
            node.remove_attribute(name) unless %w(id href src alt colspan rowspan).include?(name)
          end
        end

        doc
      end

      private

      def pre_heading(label)
        %(<div class="_pre-heading">#{CGI.escape_html(label.strip)}</div>)
      end

      def language_for(language)
        case language
        when 'js', 'ts', 'javascript', 'typescript', 'json', 'jsonc', 'tsx', 'jsx', 'mjs' then 'javascript'
        when 'vue', 'html' then 'html'
        when 'sh', 'bash', 'shell', 'zsh' then 'bash'
        else language
        end
      end
    end
  end
end
