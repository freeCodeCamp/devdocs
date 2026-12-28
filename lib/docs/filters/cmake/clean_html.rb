module Docs
  class Cmake
    class CleanHtmlFilter < Filter
      def call
        if root_page?
          css('#release-notes', '#index-and-search').remove

          css('h1').each do |node|
            node.name = 'h2'
          end
        end

        css('section').each do |node|
          # The links to the section lead to its heading, or to what follows if
          # the heading gets the ID of an empty element (see Sphinx::CleanHtmlFilter).
          if heading = node.element_children.find { |child| child.name.match?(/\Ah[1-6]\z/) }
            target = empty_target?(heading.previous_element) ? heading.next_element : heading
            target['id'] ||= node['id'] if target && node['id'] && !empty_target?(target)
          end

          node.children.each do |subnode|
            node.previous = subnode
          end
        end

        doc
      end

      private

      def empty_target?(node)
        node && node.name == 'span' && node['id'] && node.children.empty?
      end
    end
  end
end
