module Docs
  class SpringBoot < UrlScraper
    self.name = 'Spring Boot'
    self.slug = 'spring_boot'
    self.type = 'simple'
    self.release = '4.2.0'
    self.base_url = 'https://docs.spring.io/spring-boot/'
    self.root_path = 'index.html'
    self.links = {
      home: 'https://spring.io/',
      code: 'https://github.com/spring-projects/spring-boot'
    }

    html_filters.push 'spring_boot/entries', 'spring_boot/clean_html'

    options[:container] = 'article.doc'
    # The API documentation (Javadoc) and the build plugins are left out; the
    # version switcher links to e.g. 3.5/…, which isn't matched either.
    options[:only_patterns] = [%r{\A(reference|how-to|tutorial|cli|appendix)/}]

    # https://github.com/spring-projects/spring-boot/blob/main/buildSrc/src/main/resources/NOTICE.txt
    options[:attribution] = <<-HTML
    Copyright &copy; 2012-2026 Broadcom, Inc. and contributors<br>
    Licensed under the Apache License, Version 2.0.
    HTML

    # The pages are only linked from the navigation, outside article.doc
    def initial_paths
      html = Request.run(root_url.to_s).body
      Nokogiri::HTML(html).css('.nav-menu a.nav-link[href]').map { |link| link['href'].delete_prefix('./') }.uniq
    end

    def get_latest_version(opts)
      get_latest_github_release('spring-projects', 'spring-boot', opts)
    end
  end
end
