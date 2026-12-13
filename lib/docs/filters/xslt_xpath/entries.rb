module Docs
  class XsltXpath
    class EntriesFilter < Docs::EntriesFilter
      def get_name
        name = super
        name.remove! 'XPath.'
        name.remove! 'Reference.'
        name.remove! 'Guides.'
        name.remove! 'XSLT.'
        name.remove! 'Axes.'
        name.remove! 'Element.'
        name.prepend 'xsl:' if slug =~ /XSLT\/(Reference\/)?Element/
        name << '()' if name.gsub!('Functions.', '')
        name
      end

      def get_type
        if slug =~ /XSLT\/(Reference\/)?Element/
          'XSLT Elements'
        elsif slug =~ /\AXPath\/(Reference\/)?Axes/
          'XPath Axes'
        elsif slug =~ /\AXPath\/(Reference\/)?Functions/
          'XPath Functions'
        else
          'Miscellaneous'
        end
      end

      # The axes are documented on a single page, one <dt> per axis
      def additional_entries
        return [] unless slug =~ /\AXPath\/(Reference\/)?Axes\z/
        css('dt[id]').map { |node| [node['id'], node['id'], 'XPath Axes'] }
      end
    end
  end
end
