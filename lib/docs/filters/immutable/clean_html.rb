module Docs
  class Immutable
    class CleanHtmlFilter < Filter
      def call
        css('.doc-breadcrumb', 'template', '.anchorLink').remove

        at_css('h1').content = 'Immutable.js' if root_page?

        # Member headings: <div id="set()"><h3><a>set()</a></h3></div>
        css('div[id] > h3').each do |node|
          node['id'] = node.parent['id']
          node.content = node.content.strip
          node.parent.before(node.parent.children).remove
        end

        css('pre').each do |node|
          node.content = node.content
          node['data-language'] = 'typescript'
        end

        css('a[target]').remove_attr('target')
        css('*[class]').remove_attr('class')

        doc
      end
    end
  end
end
