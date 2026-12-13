module Docs
  class Alpine
    class CleanHtmlFilter < Filter
      def call
        # Live examples, which need Alpine.js to work
        css('.demo', 'script', 'style', 'button', 'input').remove

        css('span').each do |node|
          node.parent.remove if node.content.strip == 'Ecosystem sponsor'
        end

        css('iframe[src*="youtube.com/embed/"]').each do |node|
          url = node['src'][%r{embed/([\w-]+)}, 1].then { |id| "https://www.youtube.com/watch?v=#{id}" }
          node.replace(%(<a href="#{url}">#{url}</a>))
        end

        # Footer: previous/next links and highlighting credits
        css('a').each { |node| node.remove if node.content.strip =~ /\A←|→\z/ }
        css('p').each { |node| node.remove if node.content.strip.start_with?('Code highlighting provided by') }

        css('h2 > a:only-child, h3 > a:only-child').each do |node|
          node.before(node.children).remove
        end

        # Cloudflare hides anything that looks like an email address ("alpinejs@3.x.x")
        css('.__cf_email__').each do |node|
          node.replace(Nokogiri::XML::Text.new(decode_email(node['data-cfemail']), doc.document))
        end

        css('pre > code').each do |node|
          pre = node.parent
          lines = node.css('.line')
          pre.content = lines.empty? ? node.content : lines.map(&:content).join("\n")
          pre['data-language'] = node['data-lang'] == 'js' || node['data-lang'] == 'javascript' ? 'javascript' : (node['data-lang'] == 'shell' || node['data-lang'] == 'bash' ? 'bash' : 'html')
        end

        css('div').each do |node|
          node.before(node.children).remove
        end

        css('*').each do |node|
          node.attributes.each_key do |name|
            node.remove_attribute(name) unless %w(id href src alt data-language).include?(name)
          end
        end

        doc
      end

      def decode_email(hex)
        bytes = [hex].pack('H*').bytes
        key = bytes.shift
        bytes.map { |byte| (byte ^ key).chr }.join
      end
    end
  end
end
