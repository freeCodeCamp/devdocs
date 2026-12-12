module Docs
  class Axios < UrlScraper
    self.type = 'simple'
    self.links = {
      home: 'https://axios.rest/',
      code: 'https://github.com/axios/axios'
    }
    self.release = '1.22.0'
    self.base_url = 'https://axios.rest/pages/'
    self.root_path = 'getting-started/first-steps'

    html_filters.push 'axios/entries', 'axios/clean_html'

    options[:container] = '.vp-doc'
    options[:only_patterns] = [%r{\A(getting-started|advanced|misc)/}]
    options[:skip] = %w(misc/sponsors misc/partners)

    # https://github.com/axios/axios-docs/blob/master/LICENSE
    options[:attribution] = <<-HTML
      &copy; 2020-present John Jakob "Jake" Sarjeant<br>
      Licensed under the MIT License.
    HTML

    def get_latest_version(opts)
      get_latest_github_release('axios', 'axios', opts)
    end

    private

    # The pages only link to each other through the sidebar, which is outside
    # of the content.
    def initial_paths
      html = Request.run(root_url.to_s).body
      sidebar = Nokogiri::HTML(html).at_css('.VPSidebar')
      sidebar.css('a[href^="/pages/"]').map { |a| a['href'].delete_prefix('/pages/') }.uniq - [self.class.root_path]
    end
  end
end
