module Docs
  class TanstackStart < Tanstack
    self.name = 'TanStack Start'
    self.slug = 'tanstack_start'
    self.release = '1.170.1'
    self.base_url = 'https://tanstack.com/start/latest/docs/'
    self.root_path = 'framework/react/overview'
    self.links = {
      home: 'https://tanstack.com/start',
      code: 'https://github.com/TanStack/start'
    }

    # React only, the other adapters duplicate the same pages
    options[:skip_patterns] = [/\.md\z/, /examples/, %r{framework/(?!react/)}]

    def get_latest_version(opts)
      get_npm_version('@tanstack/react-start', opts)
    end
  end
end
