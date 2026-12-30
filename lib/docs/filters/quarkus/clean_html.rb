module Docs
  class Quarkus
    class CleanHtmlFilter < Filter
      def call
        if root_page?
          clean_index_page
        else
          clean_guide_page
        end

        doc
      end

      private

      def clean_index_page
        # Remove the pinned group duplicating All configuration options (skipped).
        css('qs-guide-group[pinned]').remove

        # Unwrap nested subcategory groups as <h3> headings first so every
        # guide link is preserved inside its parent category group.
        css('qs-guide-group[subgroup]').each do |subgroup|
          heading = doc.document.create_element('h3', subgroup['title']) if subgroup['title']
          subgroup.before(heading) if heading
          subgroup.before(subgroup.children)
          subgroup.remove
        end

        css('qs-guide-group').each do |group|
          heading = doc.document.create_element('h2', group['title']) if group['title']
          group.before(heading) if heading
          group.before(group.children)
          group.remove
        end

        css('qs-guide').each do |card|
          card.before(card.children).remove
        end

        css('ul.guide-list').each do |ul|
          ul.remove_attribute('class')
        end

        css('li .guide-summary').each do |summary|
          text = summary.content.strip
          if text.empty?
            summary.remove
          else
            # Some upstream summaries contain raw Markdown links.
            summary.inner_html = summary.inner_html.gsub(/\[([^\]]+)\]\((https?:\/\/[^\s)]+)\)/) do
              %(<a href="#{$2}">#{$1}</a>)
            end
            summary.before(' — ')
            summary.remove_attribute('class')
          end
        end

        doc.prepend_child('<h1>Quarkus</h1>')
      end

      def clean_guide_page
        main = at_css('.guide-main')
        @doc = main if main

        # Remove anchors, copy buttons, UI decorations, and collapsible toggles.
        css('a.anchor', 'button.btn-copy', '.inline-btn-copy', '.description-decoration', 'i.fa-chevron-down').remove

        css('h1').each { |node| node.remove_attribute('class') }

        # Reveal collapsed configuration property descriptions so they are
        # readable without JavaScript toggles.
        css('.row-collapsed').each { |node| node.remove_class('row-collapsed') }
        css('.description-collapsed').each { |node| node.remove_class('description-collapsed') }

        # Replace FontAwesome build-time lock icons with readable badges.
        css('i.fa-lock').each do |node|
          badge = doc.document.create_element('span', 'build-time', class: '_quarkus-build-time', title: node['title'] || 'Fixed at build time')
          node.replace(badge)
        end

        # Drop empty icon elements whose text/value is already next to them.
        css('i.conum', 'i.fa-question-circle').remove

        # Normalize syntax-highlighted code blocks for DevDocs' Prism highlighter.
        css('pre').each do |node|
          code = node.at_css('code')
          lang = code && (code['data-lang'] || code['class'].to_s[/language-([\w-]+)/, 1])
          node['data-language'] = lang if lang && lang != 'none'
          node.content = node.content
          node.remove_attribute('class')
        end

        # Convert AsciiDoc admonition blocks to blockquotes styled by _simple.
        css('.admonitionblock').each do |node|
          label = node.at_css('td.icon i')&.[]('title') ||
                  (node['class'].to_s.split - ['admonitionblock']).first&.capitalize
          content = node.at_css('td.content')
          next unless content

          node.name = 'blockquote'
          node.children = content.children
          node.css('.title').each do |title|
            title.name = 'strong'
            title.remove_attribute('class')
            title.after(doc.document.create_element('br'))
          end
          if label && !label.empty?
            heading = doc.document.create_element('h5', label)
            node.prepend_child(heading)
          end
          node.remove_attribute('class')
        end

        # Convert AsciiDoc sidebar blocks (also used for CLI/Maven/Gradle tabs).
        css('.sidebarblock').each do |node|
          node.name = 'blockquote'
          node.css('.title').each do |title|
            title.name = 'h5'
            title.remove_attribute('class')
          end
          node.remove_attribute('class')
        end

        # Wrap wide tables for horizontal scrolling.
        css('table').each do |node|
          next if node.ancestors('.colist').any?
          node.before('<div class="_table"></div>')
          node.previous_element << node
        end

        # Unwrap redundant AsciiDoc layout containers.
        css('#preamble', '.sect1', '.sect2', '.sect3', '.sect4', '.sectionbody', '.listingblock', '.openblock', '.paragraph', '.ulist', '.olist', '.dlist', '.content', '.icon').each do |node|
          node.before(node.children).remove
        end

        css('.tableblock').each do |node|
          node.remove_attribute('class')
        end
      end
    end
  end
end
