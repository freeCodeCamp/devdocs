module Docs
  # Shares HashiCorp's developer site, and with it the filters, with Terraform.
  class Vagrant < UrlScraper
    self.name = 'Vagrant'
    self.type = 'terraform'
    self.release = '2.4.9'
    self.base_url = 'https://developer.hashicorp.com/vagrant/'
    self.root_path = 'docs'
    self.links = {
      home: 'https://developer.hashicorp.com/vagrant',
      code: 'https://github.com/hashicorp/vagrant'
    }

    html_filters.push 'vagrant/entries', 'terraform/clean_html'

    options[:trailing_slash] = false

    options[:skip_patterns] = [
      /vagrant-cloud/,
      # The version switcher links to every past release of the same page
      %r{(\A|/)v\d+\.\d+\.(x|\d+)(/|\z)},
    ]

    options[:attribution] = <<-HTML
      &copy; 2010&ndash;2026 HashiCorp, an IBM Company<br>
      Licensed under the MIT License.
    HTML

    def get_latest_version(opts)
      get_github_tags('hashicorp', 'vagrant', opts)[0]['name'][1..-1]
    end
  end
end
