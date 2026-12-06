require_relative '../../../test_helper'
require_relative '../../../../lib/docs'

class KoaScraperTest < Minitest::Test
  def test_crawls_and_indexes_the_koa_3_migration_guide
    scraper = Docs::Koa.versions.find { |version| version.version == '' }.new
    url = 'https://github.com/koajs/koa/blob/v3.3.0/docs/migration-v2-to-v3.md'
    title = 'Migrating from Koa v2.x to v3.x'
    data = { payload: { codeViewBlobRoute: { richText: "<article class='markdown-body'><h1>#{title}</h1></article>" } } }

    stub(scraper).response_cache { nil }
    Typhoeus.stub(url).and_return(Typhoeus::Response.new(
      code: 200,
      effective_url: url,
      headers: { 'Content-Type' => 'text/html' },
      body: %(<script data-target="react-app.embeddedData">#{JSON.generate(data)}</script>)
    ))
    Typhoeus.stub(%r{https://github.com/koajs/koa/}).and_return(Typhoeus::Response.new(code: 404, body: 'Not found'))

    entries = []
    scraper.build_pages { |page| entries.concat(page.fetch(:entries)) }

    assert_includes entries.map { |entry| [entry.name, entry.path, entry.type] },
                    [title, 'migration-v2-to-v3', 'Guides']
  ensure
    Typhoeus::Expectation.clear
  end
end
