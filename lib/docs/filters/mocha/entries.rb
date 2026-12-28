module Docs
  class Mocha
    class EntriesFilter < Docs::EntriesFilter
      API = {
        'features/asynchronous-code/' => %w(done()),
        'features/hooks/' => %w(before() after() beforeEach() afterEach()),
        'features/timeouts/' => %w(this.timeout()),
        'declaring/exclusive-tests/' => %w(.only()),
        'declaring/inclusive-tests/' => %w(.skip()),
        'declaring/retrying-tests/' => %w(this.retries()),
        'interfaces/bdd/' => %w(describe() context() it() specify()),
        'interfaces/tdd/' => %w(suite() test() suiteSetup() suiteTeardown() setup() teardown()),
        'running/browsers/' => %w(mocha.setup() mocha.run())
      }

      def get_name
        at_css('h1').content.strip
      end

      def get_type
        slug.split('/').first.split('-').join(' ').capitalize
      end

      def include_default_entry?
        !root_page?
      end

      def additional_entries
        entries = (API[slug] || []).map { |name| [name, nil, 'API'] }

        if slug == 'running/cli/'
          css('h3[id]').each do |node|
            name = node.content.strip
            entries << [name, node['id'], 'CLI'] if name.start_with?('-')
          end
        end

        entries
      end
    end
  end
end
