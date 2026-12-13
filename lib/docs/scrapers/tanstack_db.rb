module Docs
  class TanstackDb < Tanstack
    self.name = 'TanStack DB'
    self.slug = 'tanstack_db'
    self.release = '1.0.0-rc.1.8'
    self.base_url = 'https://tanstack.com/db/latest/docs/'
    self.root_path = 'overview'
    self.links = {
      home: 'https://tanstack.com/db',
      code: 'https://github.com/TanStack/db'
    }

    # React only, the other adapters duplicate the same pages
    options[:skip_patterns] = [/\.md\z/, /examples/, %r{framework/(?!react/)}, %r{\Acontributing/}]
    # These serve the package index instead of the function's page.
    options[:skip] = %w(
      reference/supabase-db-collection/functions/supabasecollectionoptions
      reference/supabase-db-collection/functions/experimental_queryonce)
    options[:react_reference] = true
    # The reference links to the "@tanstack" namespace both encoded and not.
    options[:fix_urls] = ->(url) { url.gsub('%40', '@') }

    def get_latest_version(opts)
      get_npm_version('@tanstack/db', opts)
    end
  end
end
