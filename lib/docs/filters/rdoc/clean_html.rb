module Docs
  class Rdoc
    class CleanHtmlFilter < Filter
      def call
        return doc if context[:skip_rdoc_filters?].try(:call, self)

        root_page? ? root : other
        doc
      end

      def root
        css('#methods + ul', 'h1', 'h2', 'li > ul').remove

        # Remove skipped items
        css('li > span').each do |node|
          node.parent.remove
        end
      end

      def other
        css('hr').remove

        # Remove paragraph/up links, but not the title RDoc 8+ wraps in spans
        css('h1 > span:not(.page-title-kind):not(.page-title-name)', 'h2 > span', 'h3 > span', 'h4 > span', 'h5 > span', 'h6 > span').remove

        # Move id attributes to headings
        css('.method-detail').each do |node|
          next unless heading = node.at_css('.method-heading')
          heading['id'] = node['id']
          node.remove_attribute 'id'
        end

        # (RDoc prior to Ruby 3.4) Convert "click to toggle source" into a link
        css('.method-click-advice').each do |node|
          node.name = 'a'
          node.content = 'Show source'
        end

        # (RDoc for Ruby 3.4+) Add a "Show source" link
        css('.method-source-toggle').each do |node|
          link_node = Nokogiri::XML::Node.new('a', doc.document)
          link_node.content = 'Show source'
          link_node['class'] = 'method-click-advice'

          # Only add "Show source" if source is present
          method_root = node.ancestors('.method-detail').first
          method_root.at_css('.method-heading').add_child(link_node) if method_root.at_css('.method-source-code')
        end

        # (RDoc for Ruby 3.4+) Remove the additional "Source" toggle from the page
        css('.method-controls').remove

        # Add class to differentiate Ruby code from C code
        css('.method-source-code').each do |node|
          header = node.ancestors('.method-detail').first.at_css('.method-header')
          header.add_next_sibling(node)
          pre = node.at_css('pre')
          pre['class'] = pre.at_css('.ruby-keyword') ? 'ruby' : 'c'
        end

        # Remove code highlighting
        css('pre').each do |node|
          node.content = node.content
          node['data-language'] = 'c' if node['class'] == 'c'
          node['data-language'] = 'ruby' if node['class'] && node['class'].include?('ruby')
        end

        # Remove navigation breadcrumbs
        css('ol[role="navigation"]').remove
      end
    end
  end
end
