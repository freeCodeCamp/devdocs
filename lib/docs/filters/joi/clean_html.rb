module Docs

  class Joi
    class CleanHtmlFilter < Filter
      def call

        css('.header-anchor', 'button.copy', 'span.lang', '.api-outline-marker').remove

        at_css('h1').content = 'Joi'

        # npm / yarn / pnpm tabs: keep npm
        css('.vp-code-group').each do |node|
          pre = node.at_css('pre')
          pre ? node.replace(pre) : node.remove
        end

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

        css('*').each do |node|
          node.remove_attribute('style')
          node.remove_attribute('tabindex')
          node.remove_attribute('dir')
          node.remove_attribute('class') unless node.name == 'code' || node.name == 'pre'
        end
        css('pre').each { |node| node.remove_attribute('class') }

        doc
      end
    end
  end

end
