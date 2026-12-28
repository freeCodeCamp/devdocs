module Docs
  class Echo
    class CleanHtmlFilter < Filter
      # Notes about the website and the commercial product
      PROMOTIONS = ['Ask Echo', 'Echo Pro']

      def call
        h1 = at_css('h1')
        content = at_css('.sl-markdown-content')
        content.prepend_child("<h1>#{h1.inner_html.strip}</h1>")
        @doc = content

        css('script', 'link', 'style', 'svg', '.sl-anchor-link', '.copy').remove

        css('.sl-heading-wrapper').each do |node|
          node.before(node.children).remove
        end

        css('.starlight-aside').each do |node|
          title = node.at_css('.starlight-aside__title')
          name = title&.content.to_s.strip

          if PROMOTIONS.include?(name)
            node.remove
            next
          end

          node['class'] = node['class'].match?(/caution|danger/) ? '_note _note-red' : '_note'
          # Keep custom titles, not the default "Note", "Tip", "Caution" and "Danger"
          if %w(Note Tip Caution Danger).include?(name)
            title.remove
          elsif title
            title.name = 'p'
            title.inner_html = "<strong>#{title.inner_html.strip}</strong>"
          end
        end

        css('figure').each do |node|
          pre = node.at_css('pre')
          pre ? node.replace(pre) : node.before(node.children).remove
        end

        css('pre').each do |node|
          lines = node.css('.ec-line')
          node.content = lines.map { |line| line.content.delete("\n") }.join("\n") unless lines.empty?
          node['data-language'] = 'bash' if %w(sh shell).include?(node['data-language'])
        end

        css('.echo-config-reference').each { |node| add_function_ids(node) }

        css('.expressive-code', '.echo-config-reference', '.table-scroll', '.starlight-aside__content', 'div:not([class])').each do |node|
          node.before(node.children).remove
        end

        css('*').each do |node|
          node.attributes.each_key do |name|
            next if name == 'class' && node['class'].start_with?('_note')
            node.remove_attribute(name) if %w(class style dir tabindex role target aria-label aria-hidden).include?(name) || name.start_with?('data-astro')
          end
        end

        doc
      end

      private

      # The functions of a package are listed in a table without anchors. Name them as they are
      # called ("middleware.Gzip"), and use this name as their id for the entries.
      def add_function_ids(node)
        package = package_name(node)
        node.css('tbody th > code').each do |code|
          next unless code.content =~ /\Afunc (?:\((?:\w+ )?\*?(\w+)\) )?(\w+)/
          id = [package, $1, $2].compact.join('.')
          code.parent['id'] = id unless at_css("[id='#{id}']")
        end
      end

      # "github.com/labstack/echo/v5@v5.4.4" => "middleware"
      # "github.com/labstack/echo-jwt/v5@v5.0.0" => "echojwt"
      def package_name(node)
        repository = node.at_css('.revision').content[%r{github\.com/labstack/([\w-]+)}, 1]
        repository == 'echo' ? 'middleware' : repository.delete('-')
      end
    end
  end
end
