module Docs
  class TanstackForm < Tanstack
    self.name = 'TanStack Form'
    self.slug = 'tanstack_form'
    self.release = '1.33.6'
    self.base_url = 'https://tanstack.com/form/latest/docs/'
    self.root_path = 'overview'
    self.links = {
      home: 'https://tanstack.com/form',
      code: 'https://github.com/TanStack/form'
    }

    # React only, the other adapters duplicate the same pages
    options[:skip_patterns] = [/\.md\z/, /examples/, %r{framework/(?!react/)}]
    options[:react_reference] = true

    def get_latest_version(opts)
      get_npm_version('@tanstack/react-form', opts)
    end
  end
end
