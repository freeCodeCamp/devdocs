module Docs
  # Since r180 the documentation is generated with JSDoc: one page per class in
  # docs/pages/, listed in docs/search.json, plus a page for the global
  # constants and one for TSL (the shading language).
  class Threejs < UrlScraper
    self.name = 'Three.js'
    self.type = 'simple'
    self.slug = 'threejs'
    self.release = '187'
    self.base_url = 'https://threejs.org/docs/pages/'
    self.links = {
      home: 'https://threejs.org/',
      code: 'https://github.com/mrdoob/three.js'
    }

    html_filters.push 'threejs/entries', 'threejs/clean_html'

    options[:container] = 'body'
    options[:follow_links] = false

    options[:attribution] = <<-HTML
      &copy; 2010&ndash;#{Time.current.year} Three.js Authors<br>
      Licensed under the MIT License.
    HTML

    def get_latest_version(opts)
      get_github_tags('mrdoob', 'three.js', opts).first['name'][1..]
    end

    def initial_paths
      index = JSON.parse(Request.run('https://threejs.org/docs/search.json').body)
      classes = index.values.flatten.select { |item| item['kind'] == 'class' }.map { |item| "#{item['title']}.html" }
      (classes + %w(global.html TSL.html)).uniq
    end
  end
end
