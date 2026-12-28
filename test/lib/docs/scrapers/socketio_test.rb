require_relative '../../../test_helper'
require_relative '../../../../lib/docs'

class SocketioScraperTest < Minitest::Test
  def test_indexes_v4_api_members_without_the_group_headings
    result = scrape('4', <<~HTML)
      <h3 id="iourl">io([url][, options])</h3>
      <h3 id="methods">Methods</h3>
      <h4 id="socketemitwithackeventname-args">socket.emitWithAck(eventName[, ...args])</h4>
    HTML

    entries = result[:entries].map { |entry| [entry.name, entry.path, entry.type] }
    assert_equal [
      ['Client API', 'client-api', 'Guides'],
      ['io([url][, options])', 'client-api#iourl', 'Client'],
      ['socket.emitWithAck(eventName[, ...args])', 'client-api#socketemitwithackeventname-args', 'Client']
    ], entries
    assert Nokogiri::HTML.fragment(result[:output]).at_css('h4#socketemitwithackeventname-args')
  end

  def test_keeps_v3_api_members_indexed_at_their_existing_heading_level
    result = scrape('3', '<h3 id="socketemit">socket.emit()</h3>')

    member = result[:entries].last
    assert_equal 'socket.emit()', member.name
    assert_equal 'client-api#socketemit', member.path
    assert_equal 'Client', member.type
  end

  private

  def scrape(version, headings)
    scraper = Docs::Socketio.versions.find { |item| item.version == version }.new
    context = scraper.options.merge(url: Docs::URL.parse("https://socket.io/docs/v#{version}/client-api"), download_images: false)
    html = "<article><div class=\"theme-doc-markdown\"><h1>Client API</h1>#{headings}</div></article>"
    scraper.pipeline.call(Docs::Parser.new(html).html, context)
  end
end
