require_relative '../../../test_helper'
require_relative '../../../../lib/docs'

class MdnScraperTest < Minitest::Test
  def test_drops_the_markers_of_the_renderer
    response = Struct.new(:body).new(+'<!doctype html><title>Title</title><details></details><?> <p>a &lt;?&gt; b</p><?>')
    html, title = Docs::Html.new.send(:parse, response)

    assert_equal 'Title', title
    assert_equal 'a <?> b', html.at_css('body').text.strip
  end
end
