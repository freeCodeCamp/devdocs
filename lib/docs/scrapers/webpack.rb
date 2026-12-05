module Docs
  class Webpack < UrlScraper
    self.name = 'webpack'
    self.type = 'webpack'

    self.root_path = 'guides/'
    self.initial_paths = %w(
      concepts/
      guides/
      api/
      configuration/
      loaders/
      plugins/
    )
    self.links = {
      home: 'https://webpack.js.org/',
      code: 'https://github.com/webpack/webpack'
    }

    html_filters.push 'webpack/clean_html', 'webpack/entries'

    options[:container] = '.page'
    options[:trailing_slash] = false
    options[:only_patterns] = [
      /\Aconcepts\//,
      /\Aguides\//,
      /\Aapi\//,
      /\Aconfiguration\//,
      /\Aloaders\//,
      /\Aplugins\//
    ]

    options[:attribution] = <<-HTML
      &copy; JS Foundation and other contributors<br>
      Licensed under the Creative Commons Attribution License 4.0.
    HTML

    # These former docs pages are still published but no longer linked from
    # the sidebar. Keep their search entries pointing to the replacement docs.
    MOVED_DOCS = {
      'loaders/css-loader' => 'css-loader',
      'loaders/exports-loader' => 'exports-loader',
      'loaders/expose-loader' => 'expose-loader',
      'loaders/html-loader' => 'html-loader',
      'loaders/imports-loader' => 'imports-loader',
      'loaders/remark-loader' => 'remark-loader',
      'loaders/style-loader' => 'style-loader',
      'plugins/compression-webpack-plugin' => 'CompressionWebpackPlugin',
      'plugins/copy-webpack-plugin' => 'CopyWebpackPlugin',
      'plugins/css-minimizer-webpack-plugin' => 'CssMinimizerWebpackPlugin',
      'plugins/eslint-webpack-plugin' => 'EslintWebpackPlugin',
      'plugins/html-minimizer-webpack-plugin' => 'HtmlMinimizerWebpackPlugin',
      'plugins/html-webpack-plugin' => 'HtmlWebpackPlugin',
      'plugins/image-minimizer-webpack-plugin' => 'ImageMinimizerWebpackPlugin',
      'plugins/json-minimizer-webpack-plugin' => 'JsonMinimizerWebpackPlugin',
      'plugins/mini-css-extract-plugin' => 'MiniCssExtractPlugin',
      'plugins/stylelint-webpack-plugin' => 'StylelintWebpackPlugin',
      'plugins/terser-webpack-plugin' => 'TerserWebpackPlugin'
    }.freeze

    version '5' do
      self.release = '5.113.0'
      self.base_url = 'https://webpack.js.org/'
      # The sidebar links to pages that are not linked from the document body.
      self.initial_paths += MOVED_DOCS.keys
      options[:container] = 'div:has(> #main-content)'
      options[:skip_patterns] = [%r{/printable\z}]
    end

    version '4' do
      self.release = '4.44.2'
      self.base_url = 'https://v4.webpack.js.org/'
    end

    version '1' do
      self.release = '1.15.0'
      self.base_url = 'https://webpack.github.io/docs/'
      self.links = {
        home: 'https://webpack.github.io/',
        code: 'https://github.com/webpack/webpack/tree/webpack-1'
      }

      html_filters.push 'webpack/entries_old', 'webpack/clean_html_old', 'title'

      options[:title] = false
      options[:root_title] = 'webpack'

      options[:skip] = %w(list-of-tutorials.html examples.html changelog.html ideas.html roadmap.html)

      options[:attribution] = <<-HTML
        &copy; 2012&ndash;2015 Tobias Koppers<br>
        Licensed under the MIT License.
      HTML
    end

    def get_latest_version(opts)
      get_npm_version('webpack', opts)
    end

    private

    def parse(response)
      html, title = super
      return [html, title] unless self.class.version == '5'

      path = URL.parse(response.url).path.delete_prefix('/').delete_suffix('/')
      name = MOVED_DOCS[path]
      refresh = html.at_css('meta[http-equiv="refresh"]')
      target = refresh && refresh['content'].to_s[/\A0;\s*url=(.+)\z/i, 1]
      return [html, title] unless name && target
      return [html, title] unless %r{\A/(?!/)|\Ahttps://}.match?(target)

      page = Nokogiri::HTML::Builder.new do |builder|
        builder.div do
          builder.main(id: 'main-content') do
            builder.div(class: 'markdown') do
              builder.h1 name
              builder.p do
                builder.text 'This documentation has moved. '
                builder.a 'Open the current documentation', href: target
              end
            end
          end
        end
      end
      [Parser.new(page.to_html).html, name]
    end
  end
end
