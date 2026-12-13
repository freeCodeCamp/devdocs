module Docs
  class TanstackVirtual < Tanstack
    self.name = 'TanStack Virtual'
    self.slug = 'tanstack_virtual'
    self.release = '3.14.34'
    self.base_url = 'https://tanstack.com/virtual/latest/docs/'
    self.root_path = 'introduction'
    self.links = {
      home: 'https://tanstack.com/virtual',
      code: 'https://github.com/TanStack/virtual'
    }

    # React only, the other adapters duplicate the same pages
    options[:skip_patterns] = [/\.md\z/, /examples/, %r{framework/(?!react/)}]
    options[:api_members] = true

    def get_latest_version(opts)
      get_npm_version('@tanstack/react-virtual', opts)
    end
  end
end
