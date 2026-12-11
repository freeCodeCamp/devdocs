require_relative '../../../test_helper'
require_relative '../../../../lib/docs'

class PhoenixScraperTest < Minitest::Test
  def test_indexes_ecto_sql_migrations
    scraper = Docs::Phoenix.new
    url = 'https://ecto-sql.hexdocs.pm/Ecto.Migration.html'
    assert_includes scraper.initial_urls, url

    stub(scraper).initial_urls { [url] }
    stub(scraper).response_cache { nil }
    Typhoeus.stub(url).and_return(Typhoeus::Response.new(
      code: 200,
      effective_url: url,
      headers: { 'Content-Type' => 'text/html' },
      body: <<~HTML
        <div id="content">
          <header class="top-heading"><h1>Ecto.Migration</h1></header>
          <section class="detail" id="create/2">
            <div class="detail-header">
              <span class="signature">create(object, opts)</span>
              <a class="icon-action" aria-label="View Source" href="https://github.com/elixir-ecto/ecto_sql">Source</a>
            </div>
          </section>
        </div>
      HTML
    ))

    pages = []
    scraper.build_pages { |page| pages << page }
    assert_equal 1, pages.size
    page = pages.first
    entries = page.fetch(:entries).map { |entry| [entry.name, entry.path] }
    assert_includes entries, ['Ecto.Migration', 'ecto.migration']
    assert_includes entries, ['Ecto.Migration.create (2)', 'ecto.migration#create/2']
    assert_includes page.fetch(:output), 'Ecto SQL contributors'
  ensure
    Typhoeus::Expectation.clear
  end
end
