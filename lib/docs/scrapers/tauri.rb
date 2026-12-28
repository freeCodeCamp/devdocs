module Docs
  class Tauri < UrlScraper
    self.type = 'simple'
    self.release = '2.13.1'
    self.base_url = 'https://v2.tauri.app/'
    self.root_path = 'start/'
    self.links = {
      home: 'https://tauri.app/',
      code: 'https://github.com/tauri-apps/tauri'
    }

    html_filters.push 'tauri/clean_html', 'tauri/entries'

    SECTIONS = %r{\A(start|concept|security|develop|distribute|learn|plugin|reference)/}
    options[:only_patterns] = [SECTIONS]
    options[:skip_patterns] = [%r{/_}]

    # Pages are linked both with and without a trailing slash
    options[:fix_urls] = ->(url) do
      url.sub(%r{\A(https://v2\.tauri\.app/[^#?.]*[^/#?])(?=\z|#)}, '\1/')
    end

    # https://github.com/tauri-apps/tauri-docs/blob/v2/LICENSE_MIT
    options[:attribution] = <<-HTML
      &copy; 2026 Tauri Programme within The Commons Conservancy<br>
      Licensed under the MIT License.
    HTML

    # Many pages are only linked from the sidebar of another section
    def initial_paths
      xml = Request.run("#{base_url}sitemap-0.xml").body
      xml.scan(%r{<loc>https://v2\.tauri\.app/([^<]*)</loc>}).flatten.grep(SECTIONS).reject { |path| path =~ %r{/_} }
    end

    def get_latest_version(opts)
      get_latest_github_release('tauri-apps', 'tauri', opts, pattern: /\Atauri-v(\d+\.\d+\.\d+)\z/)
    end
  end
end
