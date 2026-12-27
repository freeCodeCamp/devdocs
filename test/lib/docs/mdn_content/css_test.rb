require_relative '../../../test_helper'
require_relative '../../../../lib/docs'
require 'docs/mdn_content/generator'
require 'docs/mdn_content/pages'

class MdnContentCssTest < Minitest::Test
  Data = Struct.new(:properties, :strings) do
    def css(kind, name)
      properties[name] if kind == 'properties'
    end

    def css_string(key)
      strings[key]
    end
  end

  def info(entry, strings = {})
    page = Docs::MdnContent::Page.new('Properties/letter-spacing', nil, { 'page-type' => 'css-property' })
    html = Docs::MdnContent::Css.new(Data.new({ 'letter-spacing' => entry }, strings)).info(page)
    Nokogiri::HTML.fragment(html)
  end

  def test_info_keeps_the_html_of_the_strings
    doc = info({ 'appliesto' => 'someElements', 'animationType' => 'length' },
               'someElements' => 'all elements, except <code>table-row</code> and &lt;window&gt;',
               'length' => 'a <a href="/en-US/docs/Web/CSS/Reference/Values/length">length</a>')

    assert_equal ['all elements, except table-row and <window>', 'a length'], doc.css('td').map(&:text)
    assert_equal 'table-row', doc.at_css('td code').text
    assert_equal '/en-US/docs/Web/CSS/Reference/Values/length', doc.at_css('td a')['href']
  end

  def test_info_escapes_the_types_in_the_strings
    doc = info({ 'computed' => 'aValue' }, 'aValue' => 'a computed <length-percentage> or <angle> value')

    assert_equal 'a computed <length-percentage> or <angle> value', doc.at_css('td').text
  end

  def test_info_escapes_the_values_without_a_string
    doc = info({ 'initial' => '<color>' })

    assert_equal '<color>', doc.at_css('td').text
  end
end
