module Docs
  class Haproxy
    class CleanHtmlFilter < Filter
      def call
        css('br, hr, .text-right, .dropdown-menu, table.summary').remove
        css('.alert-success > img[src$="check.png"]').remove
        css('.alert-error > img[src$="cross.png"]').remove

        at_css('.page-header').remove

        css('h1, h2, h3, h4').each do |node|
          node.name = node.name.sub(/\d/) { |i| i.to_i + 1 }
          node.remove_attribute('data-target')
        end

        header = at_css('.text-center')
        header.name = 'h1'
        header.content = header.at_css('h3').content

        css('small > a').each do |node|
          node.parent.content = node.content
        end

        css('.page-header').each do |node|
          node.replace node.children
        end

        # A keyword that's documented in several sections has the same anchor in each of them.
        # Its permalink includes the section, e.g. "5.2-ssl".
        ids = Set.new
        css('.keyword').each do |node|
          id = node.at_css('.anchor')['name']
          permalink = node.at_css('a[href^="#"]')
          id = CGI.unescape(permalink['href'].delete_prefix('#')) if permalink && ids.include?(id)
          node['id'] = id
          ids << id
        end

        fix_links

        css('.keyword > b', '.keyword > span').each do |node|
          node.content = node.content
          node.remove_attribute('style')
        end

        css('.dropdown').each do |node|
          node.content = node.content
        end

        css('table').each do |node|
          node.keys.each do |attribute|
            node.remove_attribute(attribute)
          end
        end

        doc
      end

      # The page's links point to empty anchors in front of the headings and keywords, which
      # get removed with the other empty tags. Point them to the heading or keyword instead.
      def fix_links
        targets = {}
        names = []

        xpath('.//a[@class="anchor"] | .//*[self::h2 or self::h3 or self::h4 or self::h5][@id] | .//*[@class="keyword"]').each do |node|
          if node.name == 'a'
            names << node['name']
          else
            targets[node['id']] = node['id']
            names.each { |name| targets[name] ||= node['id'] }
            names.clear
          end
        end

        css('a[href^="#"]').each do |node|
          id = targets[CGI.unescape(node['href'].delete_prefix('#'))]
          node['href'] = "##{ERB::Util.url_encode(id)}" if id
        end
      end
    end
  end
end
