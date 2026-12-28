module Docs
  class Laravel
    class CleanHtmlFilter < Filter
      def call
        if current_url.host == 'api.laravel.com'
          api
        else
          other
        end

        # Remove code highlighting
        css('pre .line-number').remove
        css('pre').each do |node|
          # The code is there twice, for the light and the dark theme.
          next unless code = node.at_css('> code')
          lines = code.css('.line')
          node['data-language'] = code['data-lang'] if code['data-lang'] && !%w(nothing text).include?(code['data-lang'])
          # Prism uses `\n` to determine lines. Otherwise the lines will be
          # compacted.
          node.content = lines.any? ? lines.map(&:content).join("\n") : code.content
        end

        doc
      end

      def api
        @doc = doc.at_css('#page-content')

        css('.location').remove

        # Replace .header with <h1>
        css('.page-header > h1').each do |node|
          node.content = 'Laravel' if root_page?
          node.parent.before(node).remove
        end

        css('.container-fluid').each do |node|
          node.name = 'table'
          node.css('.row').each { |n| n.name = 'tr' }
          node.css('div[class^="col"]').each { |n| n.name = 'td' }
        end

        css('> div').each do |node|
          node.before(node.children).remove
        end

        # Remove <abbr>
        css('a > abbr').each do |node|
          node.parent['title'] = node['title']
          node.before(node.children).remove
        end

        # Clean up headings
        css('h1 > a', '.content', 'h3 > code', 'h3 strong', 'abbr').each do |node|
          node.before(node.children).remove
        end

        # Remove empty <td>
        css('td').each do |node|
          node.remove if node.content =~ /\A\s+\z/
        end
      end

      def other
        @doc = at_css('#main-content')

        # Turn the callouts into quotes. The color of the icon sets the tips apart
        # from the warnings.
        css('div.callout').each do |node|
          icon = node.at_css('svg').parent
          node['class'] = icon['class'].include?('#8D54C5') ? 'tip' : ''
          node.name = 'blockquote'
          icon.remove
          node.children = node.at_css('> div').children
        end

        # Show the tabs below each other.
        css('.tabbed-code-body > [data-tab]').each do |node|
          node.before(%(<p><strong>#{CGI.escapeHTML(node['data-tab'])}</strong></p>))
        end
        css('.tabbed-code-nav').remove
        css('.code-container', '.tabbed-code', '.tabbed-code-body').each do |node|
          node.before(node.children).remove
        end

        # Clean up headings
        css('h2 > a').each do |node|
          node.before(node.children).remove
        end

        css('p > a[name]').each do |node|
          node.parent.next_element['id'] = node['name']
        end

        css('blockquote').each do |node|
          node['class'] = 'tip' if node.inner_html.include?('{tip}')
          node.inner_html = node.inner_html.remove(/\{(tip|note)\}\s?/)
        end

        css('blockquote').each do |node|
          if node.inner_html.include?('You\'re browsing the documentation for an old version of Laravel.')
            node.remove
          end
        end
      end
    end
  end
end
