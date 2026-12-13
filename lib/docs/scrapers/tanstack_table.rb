module Docs
  class TanstackTable < Tanstack
    self.name = 'TanStack Table'
    self.slug = 'tanstack_table'
    self.release = '9.3.1'
    self.base_url = 'https://tanstack.com/table/latest/docs/'
    self.root_path = 'overview'
    self.links = {
      home: 'https://tanstack.com/table',
      code: 'https://github.com/TanStack/table'
    }

    # React only, the other adapters duplicate the same pages
    options[:skip_patterns] = [/\.md\z/, /examples/, %r{framework/(?!react/)}]
    options[:react_reference] = true

    def get_latest_version(opts)
      get_npm_version('@tanstack/react-table', opts)
    end
  end
end
