module Docs
  class Flutter
    class CleanHtmlFilter < Filter
      ICONS = %w(material/Icons-class.html cupertino/CupertinoIcons-class.html)

      def call
        parents = at_css('.breadcrumbs').css('li:not(.self-crumb) > a').drop(1) unless root_page?

        @doc = at_css('.main-content')

        css('#external-links', '#source', '.anchor-button', '.copy-button', 'button', 'iframe', 'i[class^="material-"]').remove

        # The same image follows for the light theme
        css('img[src$="#gh-dark-mode-only"]').remove

        # The parser puts the content that follows a <wbr> inside it
        css('wbr').each { |node| node.before(node.children).remove }

        if root_page?
          clean_homepage
        else
          title = at_css('h1')
          title.content = title.content.squish
          title.parent.replace(title) if title.parent != doc

          # Link to the library and the class
          if parents.any?
            links = parents.map { |node| %(<a href="#{node['href']}" class="_links-link">#{CGI.escapeHTML(node.content.delete_suffix('.dart'))}</a>) }
            title.before(%(<p class="_links">#{links.join}</p>))
          end
        end

        # The names of the icons are of little use without the icons
        css('#constants').remove if ICONS.include?(subpath)

        remove_members
        clean_code

        # Move the features (e.g. "final", "inherited") to the header of the member
        css('dd > .features').each do |node|
          node.parent.previous_element.add_child(node) if node.parent.previous_element
        end

        css('section:not(.multi-line-signature)').each do |node|
          node.first_element_child['id'] ||= node['id'] if node['id'] && node.first_element_child
          node.before(node.children).remove
        end

        css('.snippet', '.snippet-description', '.copyable-container', 'span:not(.feature)').each do |node|
          node.before(node.children).remove
        end

        # Show the parameters as code, one per line, instead of as a numbered list
        css('.parameter-list').reverse_each do |list|
          nested = list.ancestors('.parameter-list').any?
          list.element_children.each do |node|
            node.before('<br>&nbsp;&nbsp;') unless nested
            node.before(node.children).remove
          end
          list.after('<br>') unless nested
          list.before(list.children).remove
        end

        css('a[name]:not([href])').remove
        css('.properties', '.property', '.callables', '.callable', '.constant').remove_attr('class')

        doc
      end

      private

      # Keep the introduction and the libraries that are included.
      def clean_homepage
        css('#more-documentation', '#offline-documentation').each do |heading|
          node = heading.next_element
          while node && node.name != 'h2'
            following = node.next_element
            node.remove
            node = following
          end
          heading.remove
        end

        css('dt').each do |node|
          link = node.at_css('a')
          next if link && !link['href'].start_with?('http')
          node.next_element.remove if node.next_element.try(:name) == 'dd'
          node.remove
        end

        css('dl > h3').remove
        remove_empty_sections
      end

      def remove_members
        library = slug.split('/').first

        css('dl:not(.dl-horizontal) > dt').each do |node|
          next unless href = node.at_css('.name > a').try(:[], 'href')

          # Every class has the members of Object, and most have those of
          # Diagnosticable. Every library lists the classes it exports from others.
          next unless node['class'].to_s.include?('inherited') && href =~ /dart-core\/Object\/|foundation\/diagnostic/i ||
                      slug == "#{library}/index" && href =~ /\A\.\.\//

          node.next_element.remove
          node.remove
        end

        remove_empty_sections unless root_page?
      end

      def remove_empty_sections
        css('section.summary').each do |node|
          node.remove if node.at_css('dl') && node.at_css('dt').nil?
        end
      end

      def clean_code
        css('pre').each do |node|
          node['data-language'] = node['class'].to_s[/language-(\w+)/, 1] || 'dart'
          node.remove_attribute('class')
          node.content = node.content.strip
        end
      end
    end
  end
end
