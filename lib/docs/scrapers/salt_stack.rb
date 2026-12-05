module Docs
  class SaltStack < UrlScraper
    self.type = 'simple'
    self.slug = 'saltstack'
    self.release = '3008.6'
    self.base_url = 'https://docs.saltproject.io/en/latest/'
    self.root_path = 'ref/index.html'
    self.links = {
      home: 'https://www.saltproject.io/',
      code: 'https://github.com/saltstack/salt'
    }

    html_filters.push 'salt_stack/clean_html', 'salt_stack/entries'

    options[:only_patterns] = [/all\//]
    options[:container] = 'article.bd-article'

    options[:attribution] = <<-HTML
      &copy; 2011&ndash;2026 VMware, Inc. and the Salt Project contributors.<br>
      Licensed under the Apache License, Version 2.0.
    HTML

    def get_latest_version(opts)
      get_latest_github_release('saltstack', 'salt', opts)
    end
  end
end
