require_relative '../../../test_helper'
require_relative '../../../../lib/docs'

class WebpackScraperTest < Minitest::Test
  def test_crawls_sidebar_links_and_keeps_only_document_content
    result = scrape('configuration/module', <<~HTML)
      <h1>Module</h1>
      <div>
        <h3><span id="useentrysourcetest"></span>UseEntry.sourceTest<a href="#useentrysourcetest"><span class="header-link"></span></a></h3>
        <div class="code-block-wrapper">
          <button class="copy-button">Copy</button>
          <pre><code class="hljs language-js"><span>const</span> options = {};</code></pre>
        </div>
      </div>
      <div class="print:hidden">Edit this page</div>
    HTML

    assert_includes result[:internal_urls], 'https://webpack.js.org/guides/getting-started'
    refute_includes result[:internal_urls], 'https://webpack.js.org/guides/printable'
    entry = result[:entries].find { |item| item.name == 'UseEntry.sourceTest' }
    assert_equal 'configuration/module#useentrysourcetest', entry.path
    assert_equal 'Configuration', entry.type

    output = Nokogiri::HTML.fragment(result[:output])
    assert output.at_css('#useentrysourcetest')
    assert_equal 'const options = {};', output.at_css('pre').content
    assert_equal 'js', output.at_css('pre')['data-language']
    refute_includes output.text, 'Getting Started'
    refute_includes output.text, 'Edit this page'
    assert_empty output.css('h3 > a, button, .code-block-wrapper')
  end

  def test_indexes_v5_api_headings_with_the_page_name
    result = scrape('api/compiler', <<~HTML)
      <h1>Compiler</h1>
      <div><h2><span id="run"></span><code>run(callback)</code></h2></div>
    HTML

    entry = result[:entries].find { |item| item.name == 'Compiler: run()' }
    assert_equal 'api/compiler#run', entry.path
    assert_equal 'API', entry.type
  end

  private

  def scrape(path, body)
    html = <<~HTML
      <div>
        <nav>
          <a href="/guides/getting-started/">Getting Started</a>
          <a href="/guides/printable/">Printable guides</a>
        </nav>
        <main id="main-content"><div class="markdown">#{body}</div></main>
      </div>
    HTML
    scraper = Docs::Webpack.versions.find { |version| version.version == '5' }.new
    context = scraper.options.merge(url: Docs::URL.parse("https://webpack.js.org/#{path}"), download_images: false)
    scraper.pipeline.call(Docs::Parser.new(html).html, context)
  end
end
