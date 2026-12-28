module Docs
  class ReactRouter
    class EntriesFilter < Docs::EntriesFilter
      def get_name
        at_css('.md-prose h1').content.strip
      end

      # e.g. "Hooks" for api/hooks/useNavigate, "How To" for how-to/…
      def get_type
        parts = slug.split('/')
        section = parts.first == 'api' && parts.length > 2 ? parts.second : parts.first
        section.tr('-', ' ').titleize.sub('Rsc', 'RSC').sub('Api', 'API')
      end
    end
  end
end
