require_relative '../../../../test_helper'
require 'docs'

class OpenjdkCleanHtmlFilterTest < Minitest::Spec
  include FilterTestHelper
  self.filter_class = Docs::Openjdk::CleanHtmlFilter
  self.filter_type = 'html'

  def rendered_html
    Nokogiri::HTML.fragment(Docs::CleanTextFilter.new(filter_output.to_html, context, {}).call)
  end

  it 'preserves consecutive Java 8 method anchor aliases' do
    context[:version] = '8'
    context[:base_url] = 'https://docs.oracle.com/javase/8/docs/api/'
    context[:url] = 'https://docs.oracle.com/javase/8/docs/api/java/util/List.html'
    @body = <<~HTML
      <a name="add-java.lang.Object-"></a><a name="add-E-"></a>
      <ul class="blockList"><li class="blockList"><h4>add</h4></li></ul>
    HTML

    assert rendered_html.at_css('[id="add-java.lang.Object-"]')
    assert rendered_html.at_css('[id="add-E-"]')
  end

  it 'preserves Java 11 method anchors without overwriting the detail ID' do
    context[:version] = '11'
    context[:base_url] = 'https://docs.oracle.com/en/java/javase/11/docs/api/'
    context[:url] = 'https://docs.oracle.com/en/java/javase/11/docs/api/java.base/java/util/List.html'
    @body = <<~HTML
      <a id="add(java.lang.Object)"></a><a id="add(E)"></a>
      <section id="method-details"><h3>add</h3></section>
    HTML

    assert rendered_html.at_css('[id="add(java.lang.Object)"]')
    assert rendered_html.at_css('[id="add(E)"]')
    assert rendered_html.at_css('#method-details')
  end

  it 'moves a single anchor to the element that follows' do
    context[:version] = '8'
    context[:base_url] = 'https://docs.oracle.com/javase/8/docs/api/'
    context[:url] = 'https://docs.oracle.com/javase/8/docs/api/java/util/List.html'
    @body = '<a name="method.summary"></a><h3>Method Summary</h3>'

    assert_equal '<h2 id="method.summary">Methods</h2>', rendered_html.at_css('h2').to_html
  end
end
