require_relative '../../../test_helper'
require_relative '../../../../lib/docs'

class EchoScraperTest < Minitest::Test
  def test_uses_the_section_as_type
    assert_equal [['Routing', 'Guide']], entries(scrape('', 'guide/routing/', 'Routing'))
    assert_equal [['Gzip', 'Middleware']], entries(scrape('', 'middleware/gzip/', 'Gzip'))
    assert_equal [['CRUD', 'Cookbook']], entries(scrape('', 'cookbook/crud/', 'CRUD'))
  end

  def test_indexes_the_functions_of_the_package
    result = scrape(reference('echo/v5@v5.4.4', <<~HTML), 'middleware/gzip/', 'Gzip')
      <tr><th scope="row"><code>func Gzip() echo.MiddlewareFunc</code></th></tr>
      <tr><th scope="row"><code>func (config GzipConfig) ToMiddleware() (echo.MiddlewareFunc, error)</code></th></tr>
    HTML

    assert_equal ['Gzip', 'middleware.Gzip()', 'middleware.GzipConfig.ToMiddleware()'], result[:entries].map(&:name)
    assert_equal 'middleware/gzip/index#middleware.Gzip', result[:entries][1].path
    assert output(result).at_css('th[id="middleware.Gzip"]')
  end

  def test_names_the_package_of_external_middleware
    result = scrape(reference('echo-jwt/v5@v5.0.0', <<~HTML), 'middleware/jwt/', 'JWT')
      <tr><th scope="row"><code>func JWT(signingKey any) echo.MiddlewareFunc</code></th></tr>
    HTML

    assert_equal ['JWT', 'echojwt.JWT()'], result[:entries].map(&:name)
  end

  def test_removes_promotions_and_keeps_notes
    doc = output(scrape(aside('note', 'Echo Pro') + aside('tip', 'Ask Echo') + aside('caution', 'Security') + aside('tip', 'Tip'), 'guide/binding/', 'Binding'))

    assert_equal ['_note _note-red', '_note'], doc.css('aside').map { |node| node['class'] }
    assert_equal ['Security'], doc.css('aside strong').map(&:content)
    assert_empty doc.css('aside div, [aria-hidden]')
    refute_includes doc.text, 'Echo Pro'
  end

  def test_keeps_the_lines_and_the_language_of_code
    doc = output(scrape(<<~HTML, 'guide/routing/', 'Routing'))
      <div class="expressive-code"><figure class="frame"><pre data-language="go"><code><div class="ec-line"><div class="code"><span>if ok {</span></div></div><div class="ec-line"><div class="code"><span class="indent">  </span><span>return</span></div></div></code></pre><div class="copy"><button>Copy</button></div></figure></div>
    HTML

    assert_equal "if ok {\n  return", doc.at_css('pre').content
    assert_equal 'go', doc.at_css('pre')['data-language']
    assert_empty doc.css('button, figure')
  end

  private

  def aside(kind, title)
    %(<aside aria-label="#{title}" class="starlight-aside starlight-aside--#{kind}"><p class="starlight-aside__title" aria-hidden="true"><svg></svg>#{title}</p><div class="starlight-aside__content"><p>Text</p></div></aside>)
  end

  def reference(package, rows)
    <<~HTML
      <div class="echo-config-reference">
        <p class="revision"><a href="https://github.com/labstack/echo">Config</a> · <a href="https://github.com/labstack/echo">github.com/labstack/#{package}</a></p>
        <div class="table-scroll"><table><tbody>#{rows}</tbody></table></div>
      </div>
    HTML
  end

  def scrape(body, path, title)
    html = <<~HTML
      <main><h1 id="_top">#{title}</h1><div class="sl-markdown-content">#{body}</div><footer>Edit page</footer></main>
    HTML
    scraper = Docs::Echo.new
    context = scraper.options.merge(url: Docs::URL.parse("#{Docs::Echo.base_url}#{path}"), download_images: false)
    scraper.pipeline.call(Docs::Parser.new(html).html, context)
  end

  def entries(result)
    result[:entries].map { |entry| [entry.name, entry.type] }
  end

  def output(result)
    Nokogiri::HTML.fragment(result[:output])
  end
end
