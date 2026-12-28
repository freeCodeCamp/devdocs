module Docs
  class Expo < UrlScraper
    self.type = 'simple'
    self.release = '58'
    self.base_url = 'https://docs.expo.dev/'
    self.root_path = 'get-started/create-a-project.md'
    self.links = {
      home: 'https://expo.dev/',
      code: 'https://github.com/expo/expo'
    }

    html_filters.push 'expo/entries', 'expo/clean_html'

    # https://github.com/expo/expo/blob/main/docs/LICENSE
    options[:attribution] = <<-HTML
      &copy; 2015&ndash;present 650 Industries, Inc. (aka Expo)<br>
      Licensed under the MIT License.
    HTML

    # Links to the HTML pages point to their Markdown version instead
    options[:fix_urls] = ->(url) do
      if url =~ %r{\Ahttps://docs\.expo\.dev/(?!static/)([^#?.]+?)/?(\#.*)?\z}
        "https://docs.expo.dev/#{$1}.md#{$2}"
      else
        url
      end
    end

    # The llms.txt sections that are scraped. Expo's hosted services (Build,
    # Submit, Update, Workflows…), accounts, billing and the tutorials are left out.
    SECTIONS = [
      'Get started', 'Develop', 'Review', 'Deploy', 'More', 'Development process', 'Expo Router',
      'Expo Modules API', 'Push notifications', 'Integrations', 'Distribution', 'Configuration files',
      'Expo UI', 'Expo SDK', 'Third-party libraries', 'Technical specs'
    ]

    # docs.expo.dev serves every page as Markdown at its path plus `.md`, and
    # lists them by section in llms.txt, which gives the pages, their names and
    # their types. The Markdown is much lighter than the HTML pages.
    # Only the pages listed in llms.txt (see #initial_paths) are scraped
    options[:only] = []

    def initial_paths
      llms_pages.keys
    end

    def llms_pages
      @llms_pages ||= fetch_llms_pages
    end

    def get_latest_version(opts)
      get_npm_version('expo', opts).split('.').first
    end

    private

    def additional_options
      super.merge!(pages: llms_pages)
    end

    def fetch_llms_pages
      pages = {}
      section = nil
      Request.run("#{base_url}llms.txt").body.force_encoding(Encoding::UTF_8).each_line do |line|
        case line
        when /\A## (.+)/ then section = $1.strip
        when %r{\A- \[(.+?)\]\(https://docs\.expo\.dev/(\S+\.md)\)}
          next unless SECTIONS.include?(section)
          path = $2
          type = path.start_with?('versions/latest/sdk/router') ? 'Expo Router API' : section
          pages[path] ||= [$1, type]
        end
      end
      pages
    end

    def process_response?(response)
      return super unless response.mime_type.include?('markdown')
      raise "Error status code (#{response.code}): #{response.url}" if response.error?
      response.success? && process_url?(response.effective_url)
    end

    def parse(response)
      return super unless response.mime_type.include?('markdown')
      body = response.body.dup.force_encoding(Encoding::UTF_8)
      title = body[/\A---\n.*?^title: *(.+?)\n.*?^---\n/m, 1]&.delete("'\"")
      body = body.sub(/\A---\n.*?^---\n/m, '')
      body = body.sub(/^This documentation is available as Markdown for AI agents[^\n]*\n/, '')
      body = body.gsub(%r{<AgentInstructions>.*?</AgentInstructions>\n?}m, '')
      # Fences that name a file ("```json app.json") aren't understood by Redcarpet
      body = body.gsub(/^( *)```(\w*) +(\S[^\n]*)$/) do
        indent, language, label = $1, $2, $3
        %(#{indent}PRE-HEADING: #{label}\n\n#{indent}```#{language})
      end
      # Raw HTML is escaped, as the text has TypeScript generics outside of
      # code ("Promise<Options>"); line breaks in table cells are kept.
      html = markdown.render(body).gsub(%r{&lt;br */?&gt;}, '<br>')
      html = html.gsub(%r{<p>PRE-HEADING: (.+?)</p>}, '<div class="_pre-heading">\\1</div>')
      [Nokogiri::HTML.fragment(html, 'UTF-8'), title]
    end

    def markdown
      @markdown ||= Redcarpet::Markdown.new(
        Redcarpet::Render::HTML.new(with_toc_data: true, escape_html: true),
        autolink: true, fenced_code_blocks: true, no_intra_emphasis: true,
        strikethrough: true, tables: true, lax_spacing: true
      )
    end
  end
end
