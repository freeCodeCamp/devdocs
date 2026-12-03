module Docs
  class Redis
    class CleanHtmlFilter < Filter
      def call
        if root_page?
          if root_page?
            slug_types = {}
            css('article[data-group]').each do |node|
              slug_types[node.at_css('a')['href']] = node['data-group']
            end
            # binding.pry
          end
        else
          # The syntax comes as text, as a railroad diagram and as client API
          # methods; only the text is kept.
          if syntax = at_css('#syntax-tabs')
            syntax.replace(syntax.at_css('pre.command-syntax') || '')
          end

          # Examples are given for every client library; keep redis-cli.
          css('.codetabs .panel-hidden', '.codetabs-header').remove

          # Other tabs (e.g. RESP2 / RESP3 replies) are shown one after another
          css('.generic-tabs').each do |tabs|
            labels = tabs.css('.tab-label').map { |label| label.content.strip }
            tabs.css('.tab-content').each_with_index do |panel, index|
              panel.before("<h4>#{labels[index]}</h4>") if labels[index]
            end
            tabs.css('.tab-nav').remove
          end
        end

        css('nav', 'aside', '.page-feedback', '.anchor-link').remove

        css('> article', '.article-main', 'pre > code', '.container').each do |node|
          node.before(node.children).remove
        end

        css('.example > pre').each do |node|
          node.name = 'code'
        end

        doc
      end
    end
  end
end
