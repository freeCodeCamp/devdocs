module Docs
  class Nix
    class CleanHtmlFilter < Filter
      def call
        if current_url.host == 'nixos.org'
          # The manual is a flat list of div.page blocks; keep the sections
          # of the library reference, e.g. "asserts" with lib.asserts.* in it.
          new_root = Nokogiri::XML::Node.new 'div', doc.document
          doc.css('div.page').each do |page|
            heading = page.at_css('> .titlepage h2[id^="sec-functions-library-"]')
            next unless heading

            heading.name = 'h1'
            page.css('h3[id^="function-library-"]').each do |title|
              title.name = 'h2'
            end
            page.css('.titlepage').each do |node|
              node.replace(node.at_css('h1, h2, h3, h4, h5, h6') || '')
            end
            new_root.add_child(page.children)
          end

          new_root.css('pre.programlisting').attr('data-language', 'nix')

          new_root
        elsif subpath.end_with?('builtins.html')
          @doc = doc.at_css('main dl')

          # strip out the first entry, `derivation`, the actual documentation
          # exists in a separate page
          derivation_dt = doc.children.at_css('dt')
          if derivation_dt.content.starts_with?('derivation')
            derivation_dt.remove
            doc.children.at_css('dd').remove
          else
            raise RuntimeError.new('First entry is not derivation, update the scraper')
          end

          doc.css('dt').each do |title|
            title.name = 'h2'
            unwrap(title.at_css('a'))
            title.at_css('code').children.first.before('builtins.')
          end
          doc.css('dd').each do |description|
            description.name = 'div'
          end

          doc.css('pre > code').each do |code|
            code.parent['data-language'] = 'nix' if code['class'] == 'language-nix'
            code.parent['data-language'] = 'xml' if code['class'] == 'language-xml'
            unwrap(code)
          end

          doc
        else
          doc
        end
      end

      def strip_section_number(title_children)
        while title_children.first.content == ''
          title_children.shift.remove
        end
        first_text = title_children.first
        return unless first_text.text?
        first_text.content = first_text.content.sub(/[0-9.]+ ?/, '')
        first_text.remove if first_text.blank?
      end

      def prefix_with(title_node, text)
        title_node.css('code').each do |code|
          code.content = "#{text}.#{code.content}" unless code.content.starts_with?("#{text}.")
        end
      end

      def unwrap(node)
        node.replace(node.inner_html)
      end
    end
  end
end
