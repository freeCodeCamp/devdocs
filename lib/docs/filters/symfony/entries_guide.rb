module Docs
  class Symfony
    class EntriesGuideFilter < Docs::EntriesFilter
      REFERENCE_TYPES = {
        'constraints' => 'Reference: Constraints',
        'forms' => 'Reference: Form Types',
        'configuration' => 'Reference: Configuration',
        'attributes' => 'Reference: Attributes'
      }

      def get_name
        at_css('h1').content.strip
      end

      TOPICS = {
        'setup' => 'Getting Started',
        'page_creation' => 'Getting Started',
        'introduction' => 'Getting Started',
        'forms' => 'Forms',
        'form' => 'Forms',
        'http_cache' => 'HTTP Cache',
        'http_client' => 'HTTP Client',
        'html_sanitizer' => 'HTML Sanitizer',
        'mime_types' => 'MIME Types',
        'web_link' => 'WebLink',
        'mercure' => 'Mercure'
      }

      # e.g. "Routing" for routing.html and routing/custom_route_loader.html
      def get_type
        parts = slug.split('/')
        topic = parts.first.remove(/\.html\z/)
        case topic
        when 'reference'
          REFERENCE_TYPES[parts[1]] || 'Reference'
        when 'components'
          'Components'
        else
          TOPICS[topic] || topic.split('_').map(&:capitalize).join(' ')
        end
      end

      def include_default_entry?
        !root_page?
      end
    end
  end
end
