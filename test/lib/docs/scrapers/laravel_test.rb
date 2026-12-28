require_relative '../../../test_helper'
require_relative '../../../../lib/docs'

class LaravelScraperTest < Minitest::Test
  def scrape(path, body)
    scraper = Docs::Laravel.versions.find { |version| version.version == '13' }.new
    url = "https://laravel.com/php/docs/13.x/#{path}"
    stub(scraper).initial_urls { [url] }
    stub(scraper).response_cache { nil }
    Typhoeus.stub(url).and_return(Typhoeus::Response.new(
      code: 200, effective_url: url, headers: { 'Content-Type' => 'text/html' },
      body: <<~HTML
        <html><body><div id="app">
          <aside><nav><ul>
            <li><h2><button>The Basics</button></h2><ul><li><a href="/php/docs/routing">Routing</a></li></ul></li>
            <li><h2><a href="https://api.laravel.com/docs/13.x/index.html">API Documentation</a></h2></li>
          </ul></nav></aside>
          <div id="docsScreen"><div id="main-content"><h1>Routing</h1>#{body}</div></div>
        </div></body></html>
      HTML
    ))
    stub(scraper).request_all { |urls, &block| Array(urls).each { |u| block.call(Docs::Request.run(u)) if u == url } }
    pages = []
    scraper.build_pages { |page| pages << page }
    pages.first
  ensure
    Typhoeus::Expectation.clear
  end

  def test_guides_have_the_type_of_the_sidebar
    page = scrape('routing', '<p>See <a href="/docs/middleware">middleware</a>.</p>')

    assert_equal [['Routing', 'Guides: The Basics', 'routing']], page[:entries].map { |entry| [entry.name, entry.type, entry.path] }
    assert_equal 'middleware', Nokogiri::HTML.fragment(page[:output]).at_css('p a')['href']
  end

  def test_guides_have_one_copy_of_the_code_without_line_numbers
    code = '<code data-lang="php"><div class="line"><span class="line-number">1</span>echo 1;</div><div class="line"><span class="line-number">2</span>echo 2;</div></code>'
    pre = Nokogiri::HTML.fragment(scrape('routing', "<pre>#{code}#{code}</pre>")[:output]).at_css('pre')

    assert_equal "echo 1;\necho 2;", pre.content
    assert_equal 'php', pre['data-language']
  end

  def test_guides_have_quotes_for_the_callouts
    page = scrape('routing', '<div class="callout"><div class="bg-[#8D54C5]"><svg></svg></div><div><p class="callout">A tip.</p></div></div>')

    assert_equal 'A tip.', Nokogiri::HTML.fragment(page[:output]).at_css('blockquote.tip > p').content
  end
end
