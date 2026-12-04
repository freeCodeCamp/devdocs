module Docs
  class Symfony < UrlScraper
    self.name = 'Symfony'
    self.slug = 'symfony'
    self.type = 'laravel'
    self.links = {
      home: 'https://symfony.com/',
      code: 'https://github.com/symfony/symfony'
    }

    html_filters.push 'symfony/entries', 'symfony/clean_html'

    # API documentation (api.symfony.com, no longer online)
    self.root_path = 'namespaces.html'
    self.initial_paths = %w(classes.html)
    options[:skip] = %w(
      panel.html
      namespaces.html
      interfaces.html
      traits.html
      doc-index.html
      search.html
      Symfony.html)

    options[:attribution] = <<-HTML
      &copy; 2004&ndash;2026 Fabien Potencier<br>
      Licensed under the MIT License.
    HTML

    version '8.2' do
      self.type = 'simple'
      self.release = '8.2.0'
      # The current version is only served at /doc/current/
      self.base_url = 'https://symfony.com/doc/current/'
      self.root_path = 'reference/index.html'
      self.initial_paths = %w(setup.html page_creation.html best_practices.html components/index.html)
      html_filters.replace 'symfony/entries', 'symfony/entries_guide'
      html_filters.replace 'symfony/clean_html', 'symfony/clean_html_guide'

      options[:skip] = []
      options[:only_patterns] = [/\.html\z/]
      options[:skip_patterns] = [%r{\A(contributing|create_framework|_images)/}]
      options[:fix_urls] = ->(url) do
        url.sub(%r{\Ahttps://symfony\.com/doc/8\.2/}, 'https://symfony.com/doc/current/')
      end
      options[:attribution] = <<-HTML
        &copy; 2004&ndash;2026 Fabien Potencier<br>
        Licensed under the Creative Commons Attribution-ShareAlike 3.0 Unported License.
      HTML
    end

    version '4.1' do
      self.release = '4.1.7'
      self.base_url = "https://api.symfony.com/#{version}/"
    end

    version '4.0' do
      self.release = '4.0.3'
      self.base_url = "https://api.symfony.com/#{version}/"
    end

    version '3.4' do
      self.release = '3.4.3'
      self.base_url = "https://api.symfony.com/#{version}/"
    end

    version '3.3' do
      self.release = '3.3.15'
      self.base_url = "https://api.symfony.com/#{version}/"
    end

    version '3.2' do
      self.release = '3.2.13'
      self.base_url = "https://api.symfony.com/#{version}/"
    end

    version '3.1' do
      self.release = '3.1.8'
      self.base_url = "https://api.symfony.com/#{version}/"
    end

    version '3.0' do
      self.release = '3.0.1'
      self.base_url = "https://api.symfony.com/#{version}/"
    end

    version '2.8' do
      self.release = '2.8.28'
      self.base_url = "https://api.symfony.com/#{version}/"
    end

    version '2.7' do
      self.release = '2.7.35'
      self.base_url = "https://api.symfony.com/#{version}/"
    end

    def get_latest_version(opts)
      get_latest_github_release('symfony', 'symfony', opts)
    end
  end
end
