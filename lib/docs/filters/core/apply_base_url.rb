module Docs
  class ApplyBaseUrlFilter < Filter
    URL_ATTRIBUTES = { 'a': 'href', 'img': 'src', 'iframe': 'src' }
    SCHEME_RGX = /\A[^:\/?#]+:/

    def call
      base_url = at_css('base').try(:[], 'href')
      return doc if base_url.blank?

      # Relative paths replace the last segment of the base, e.g. "page" in "/docs/page"
      base_dir = "#{base_url.sub(%r{(?<!/)/[^/]*\z}, '')}/"

      URL_ATTRIBUTES.each_pair do |tag, attribute|
        css(tag).each do |node|
          next unless value = node[attribute]
          next if !relative_url_string?(value) || value[0] == '/'.freeze
          base = value.empty? || value.start_with?('?') ? base_url : base_dir
          node[attribute] = "#{base}#{value}"
        end
      end

      doc
    end
  end
end
