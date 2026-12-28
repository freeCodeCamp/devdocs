module Docs

  class Hapi
    class CleanHtmlFilter < Filter
      def call

        css('.header-anchor', 'button.copy', 'span.lang').remove

        # set ids (older pages had them on an anchor inside the heading)
        css('h3 a[id]:first-of-type, h4 a[id]:first-of-type').each { |node|
          node.parent["id"] ||= node["id"]
        }

        css('div[class*="language-"]').each { |node|
          pre = node.at_css('pre')
          next node.remove unless pre
          pre.content = pre.content
          node.replace(pre)
        }

        # set highlighting language
        css('code, pre').each { |node|
          node["data-language"] = 'javascript'
          node.classes << 'language-javascript'
        }

        doc
      end
    end
  end

end
