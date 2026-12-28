require 'tmpdir'
require_relative '../../../test_helper'
require_relative '../../../../lib/docs'

class PostgresqlScraperTest < Minitest::Test
  def test_crawls_and_indexes_the_information_schema
    scraper = Docs::Postgresql.versions.find { |version| version.version == '18' }.new
    Dir.mktmpdir do |source|
      stub(scraper).source_directory { source }
      File.write(File.join(source, 'information-schema.html'), <<~HTML)
        <div class="navheader"><table><tr><th align="center">Chapter 35. The Information Schema</th></tr></table></div>
        <h1>Chapter 35. The Information Schema</h1>
        <div class="toc"><a href="infoschema-tables.html">35.54. tables</a></div>
      HTML
      File.write(File.join(source, 'infoschema-tables.html'), <<~HTML)
        <div class="navheader"><table><tr><th align="center">Chapter 35. The Information Schema</th></tr></table>
        <a accesskey="u" href="information-schema.html">Up</a></div>
        <h1>35.54. tables</h1>
      HTML

      entries = []
      scraper.build_pages { |page| entries.concat(page.fetch(:entries)) }

      assert_equal [
        ['Information Schema', 'information-schema', 'The Information Schema'],
        ['information_schema', 'information-schema', 'The Information Schema'],
        ['information_schema.tables', 'infoschema-tables', 'The Information Schema']
      ], entries.map { |entry| [entry.name, entry.path, entry.type] }
    end
  end
end
