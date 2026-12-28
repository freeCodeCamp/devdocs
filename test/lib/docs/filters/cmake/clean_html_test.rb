require_relative '../../../../test_helper'
require 'docs'

class CmakeCleanHtmlFilterTest < Minitest::Spec
  include FilterTestHelper
  self.filter_class = Docs::Cmake::CleanHtmlFilter
  self.filter_type = 'html'

  it 'moves the IDs of the sections to their headings' do
    context[:base_url] = 'https://cmake.org/cmake/help/latest/'
    context[:url] = 'https://cmake.org/cmake/help/latest/manual/ctest.1.html'
    @body = '<section id="ctest"><h1>ctest</h1><section id="options"><h2>Options</h2></section></section>'

    assert_equal %w(ctest options), filter_output.css('h1, h2').map { |node| node['id'] }
  end

  it 'leaves the heading to the ID of the command' do
    context[:base_url] = 'https://cmake.org/cmake/help/latest/'
    context[:url] = 'https://cmake.org/cmake/help/latest/command/while.html'
    @body = '<section id="while"><span id="command:while"></span><h1>while</h1><p>Text</p></section>'

    assert_nil filter_output.at_css('h1')['id']
    assert_equal 'while', filter_output.at_css('p')['id']
  end
end
