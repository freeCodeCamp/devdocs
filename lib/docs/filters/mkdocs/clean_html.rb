module Docs
  class Mkdocs
    class CleanHtmlFilter < Docs::Filter
      def call
        css('.toclink').each do |node|
          node.parent.content = node.content
        end

        css('.headerlink', '.md-content__button', '.md-source-file').remove

        css('pre').each do |node|
          node.content = (node.at_css('code') || node).content
        end

        # The default theme, and the Material theme
        at_css('#main-content') || at_css('article.md-content__inner')
      end
    end
  end
end
