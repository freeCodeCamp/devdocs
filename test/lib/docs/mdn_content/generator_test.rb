require_relative '../../../test_helper'
require_relative '../../../../lib/docs'
require 'docs/mdn_content/generator'
require 'docs/mdn_content/pages'

class MdnContentGeneratorTest < Minitest::Test
  def title(title)
    page = Docs::MdnContent::Page.new('Page', nil, { 'title' => title })
    Nokogiri::HTML.fragment(Docs::MdnContent::Generator.new(nil).header(page)).at_css('h1').inner_html
  end

  def test_header_renders_the_code_of_the_title
    assert_equal '<code>letter-spacing</code> CSS property', title('`letter-spacing` CSS property')
    assert_equal '<code>&lt;color&gt;</code> CSS type', title('`<color>` CSS type')
  end

  def test_header_escapes_the_title
    assert_equal 'Array &lt;T&gt;', title('Array <T>')
  end
end
