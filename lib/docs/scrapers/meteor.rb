module Docs
  class Meteor < UrlScraper
    include MultipleBaseUrls

    self.type = 'meteor'
    self.root_path = 'index.html'
    self.links = {
      home: 'https://www.meteor.com/',
      code: 'https://github.com/meteor/meteor/'
    }

    html_filters.push 'meteor/entries', 'meteor/clean_html'

    options[:skip_patterns] = [/\Av\d/]
    options[:skip] = %w(
      CONTRIBUTING.html
      CHANGELOG.html
      using-packages.html
      writing-packages.html
    )

    options[:fix_urls] = ->(url) {
      url.sub! %r{\Ahttps://docs\.meteor\.com/(v[\d\.]*\/)?api/blaze\.html}, 'http://blazejs.org/api/blaze.html'
      url.sub! %r{\Ahttps://docs\.meteor\.com/(v[\d\.]*\/)?api/templates\.html}, 'http://blazejs.org/api/templates.html'
      url
    }

    options[:attribution] = <<-HTML
      &copy; 2011&ndash;2017 Meteor Development Group, Inc.<br>
      Licensed under the MIT License.
    HTML

    version '3' do
      self.release = '3.6.2'
      self.base_urls = ['https://docs.meteor.com/']
      self.root_path = 'api/'
      self.initial_paths = %w(api/meteor.html)

      html_filters.replace 'meteor/entries', 'meteor/entries_vitepress'
      html_filters.replace 'meteor/clean_html', 'meteor/clean_html_vitepress'

      options[:container] = '.vp-doc'
      options[:skip] = []
      options[:skip_patterns] = []
      options[:fix_urls] = nil
      options[:only_patterns] = [%r{\A(api|packages|cli)/}]
      options[:attribution] = <<-HTML
        &copy; 2011&ndash;2026 Meteor Software Ltd.<br>
        Licensed under the MIT License.
      HTML
    end

    # Most pages are only linked from the sidebar
    def initial_paths
      return super unless self.class.version == '3'

      xml = Request.run('https://docs.meteor.com/sitemap.xml').body
      xml.scan(%r{<loc>https://(?:v3-)?docs\.meteor\.com/((?:api|packages|cli)/[^<]*)</loc>}).flatten.uniq
    end

    version '1.5' do
      self.release = '1.5.2'
      self.base_urls = ['https://docs.meteor.com/', 'https://guide.meteor.com/', 'http://blazejs.org/']
    end

    version '1.4' do
      self.release = '1.4.4'
      self.base_urls = ['https://guide.meteor.com/', "https://docs.meteor.com/v#{self.release}/", 'http://blazejs.org/']
    end

    version '1.3' do
      self.release = '1.3.5'
      self.base_urls = ['https://guide.meteor.com/v1.3/', "https://docs.meteor.com/v#{self.release}/"]
      options[:fix_urls] = nil
    end

    def get_latest_version(opts)
      get_npm_version('meteor', opts)
    end
  end
end
