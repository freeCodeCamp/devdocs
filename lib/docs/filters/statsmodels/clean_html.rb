module Docs
  class Statsmodels
    class CleanHtmlFilter < Filter
      def call
        @doc = at_css('article.bd-article', '.body', '#notebook-container')

        if root_page?
          at_css('h1').content = 'Statsmodels'
        end

        css('div.cell', 'div.inner_cell', 'div.text_cell_render', 'div.input_area', 'div.nbinput', 'div.nboutput').each do |node|
          node.before(node.children).remove
        end

        css('.prompt').remove

        doc
      end
    end
  end
end
