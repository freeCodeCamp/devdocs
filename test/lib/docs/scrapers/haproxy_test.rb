require_relative '../../../test_helper'
require_relative '../../../../lib/docs'

class HaproxyScraperTest < Minitest::Test
  def scrape(body)
    scraper = Docs::Haproxy.versions.first.new
    url = "#{scraper.base_url}configuration.html"
    stub(scraper).initial_urls { [url] }
    stub(scraper).response_cache { nil }
    Typhoeus.stub(url).and_return(Typhoeus::Response.new(
      code: 200,
      effective_url: url,
      headers: { 'Content-Type' => 'text/html' },
      body: <<~HTML
        <div id="page-wrapper"><div class="row"><div class="col-lg-12">
          <div class="page-header"></div>
          <div class="text-center"><h1>HAProxy</h1><h2>Configuration Manual</h2></div>
          #{body}
        </div></div></div>
      HTML
    ))
    pages = []
    scraper.build_pages { |page| pages << page }
    pages.first
  ensure
    Typhoeus::Expectation.clear
  end

  def keyword(section, name)
    <<~HTML
      <a class="anchor" name="#{name.split.first}"></a><a class="anchor" name="#{section.to_i}-#{name}"></a>
      <div class="keyword"><b><a class="anchor" name="#{name}"></a><a href="##{section}-#{name.sub(' ', '%20')}">#{name}</a></b></div>
      <pre class="text">Text about #{name}.</pre>
    HTML
  end

  def heading(section, title)
    <<~HTML
      <a class="anchor" id="#{section}" name="#{section}"></a>
      <h2 id="chapter-#{section}" data-target="#{section}"><small><a class="small" href="##{section}">#{section}.</a></small> #{title}</h2>
    HTML
  end

  def test_links_lead_to_the_headings_and_keywords
    page = scrape(<<~HTML)
      <p><a href="#4.2">section 4.2</a> <a href="#monitor">monitor</a> <a href="#4-monitor%20fail">monitor fail</a> <a href="#9.9">elsewhere</a></p>
      #{heading('4', 'Proxies')}
      #{heading('4.2', 'Keywords')}
      <div>#{keyword('4.2', 'monitor fail')}</div>
    HTML
    links = Nokogiri::HTML(page[:output]).css('p > a').to_h { |node| [node.content, node['href']] }

    assert_equal '#chapter-4.2', links['section 4.2']
    assert_equal '#monitor%20fail', links['monitor']
    assert_equal '#monitor%20fail', links['monitor fail']
    assert_equal '#9.9', links['elsewhere']
  end

  def test_a_keyword_in_two_sections_has_two_addresses
    page = scrape(<<~HTML)
      <p><a href="#4-ssl">proxy</a> <a href="#5-ssl">server</a></p>
      #{heading('4', 'Proxies')}
      <div>#{keyword('4.2', 'ssl')}</div>
      #{heading('5', 'Servers')}
      <div>#{keyword('5.2', 'ssl')}</div>
    HTML

    paths = page[:entries].select { |entry| entry.name == 'ssl' }.map(&:path)
    assert_equal ['configuration#ssl', 'configuration#5.2-ssl'], paths
    links = Nokogiri::HTML(page[:output]).css('p > a[href^="#"]').map { |node| node['href'] }
    assert_equal ['#ssl', '#5.2-ssl'], links
  end
end
