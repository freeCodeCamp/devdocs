module Docs
  class Gtk
    class CleanHtmlDocgenFilter < Filter
      def call
        css('header > h3', '.srclink', 'a.anchor', 'script').remove

        css('h1 .sep').each { |node| node.replace(' › ') }
        css('header').each { |node| node.before(node.children).remove }

        css('.highlight').each do |node|
          pre = Nokogiri::XML::Node.new('pre', doc.document)
          pre['data-language'] = 'c'
          pre.content = node.content.strip
          (node.ancestors('pre').first || node).replace(pre)
        end

        css('[style]').remove_attribute('style')
        css('section', '.toggle-wrapper', '.docblock').each do |node|
          node.before(node.children).remove
        end

        doc
      end
    end
  end
end
