module Docs
  class Webpack
    class CleanHtmlFilter < Filter
      def call
        if version.to_f >= 5
          @doc = at_css('#main-content > .markdown')
          # The text cleanup removes empty elements, so keep fragment IDs on headings.
          css('h2 > span[id], h3 > span[id], h4 > span[id], h5 > span[id], h6 > span[id]').each do |anchor|
            anchor.parent['id'] = anchor['id']
            anchor.remove
          end
        end
        at_css('h1').content = 'webpack' if root_page?

        css('hr', '.page__edit', 'hr + h3:contains("Contributors")', 'hr + h2:contains("Contributors")',
            'td > .title', '.adjacent-links', '.contributors', '.icon-link',
            '#maintainers', '#maintainers + table',
            '#maintainer', '#maintainer + table',
            '.page-links__link', '.page-links__gap', 'a:has(> .header-link)',
            'button.copy-button', '[class*="print:hidden"]').remove

        css('> div', '.tip-content', '.header span', '.code-block-wrapper').each do |node|
          node.before(node.children).remove
        end

        css('pre > code').each do |node|
          node.parent['data-language'] = 'js'
          node.parent['data-language'] = node['class'][/language-(\w+)/, 1].sub('jsx', 'js') if node['class'] && node['class'][/language-(\w+)/, 1]
          node.parent.content = node.parent.content
        end

        # for webpack-contrib /loaders and /plugins
        shields = at_css('img[src*="shields.io"]')
        shields.ancestors('p')[0].remove if shields

        doc
      end
    end
  end
end
