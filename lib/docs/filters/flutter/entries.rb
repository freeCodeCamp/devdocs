module Docs
  class Flutter
    class EntriesFilter < Docs::EntriesFilter
      def get_name
        name = at_css('.main-content h1 > span').content.squish
        operator = name.start_with?('operator ')
        # e.g. "Action<T extends Intent>.overridable" > "Action.overridable"
        name = name.gsub(/<(?:[^<>]|\g<0>)*>/, '').strip unless operator
        name << '()' if kind.in?(%w(constructor function method)) && !operator
        class_name ? "#{class_name}.#{name}" : name
      end

      def get_type
        breadcrumbs[1].content.strip.delete_suffix('.dart')
      end

      # The values of an enum don't have their own page.
      def additional_entries
        css('#values dt').map { |node| ["#{name}.#{node['id']}", node['id']] }
      end

      private

      # e.g. "Flutter", "widgets.dart", "State<T>", "setState method"
      def breadcrumbs
        @breadcrumbs ||= at_css('.breadcrumbs').css('li')
      end

      def class_name
        return if breadcrumbs.length < 4 || kind == 'constructor'
        breadcrumbs[2].content.split('<').first.strip
      end

      def kind
        @kind ||= at_css('.main-content h1 > span')['class'][/kind-([\w-]+)/, 1]
      end
    end
  end
end
