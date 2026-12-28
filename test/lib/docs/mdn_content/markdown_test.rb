require_relative '../../../test_helper'
require_relative '../../../../lib/docs'
require 'docs/mdn_content/markdown'

class MdnContentMarkdownTest < Minitest::Test
  def render(source)
    Docs::MdnContent::Markdown.render(source)
  end

  def test_render_keeps_a_link_with_a_pipe_in_its_label
    html = render("- [Understanding WCAG | W3C](https://www.w3.org/)\n- [`a || b` | JS](/js)\n")

    assert_includes html, '<a href="https://www.w3.org/">Understanding WCAG | W3C</a>'
    assert_includes html, '<a href="/js"><code>a || b</code> | JS</a>'
    refute_includes html, '<table'
  end

  def test_render_keeps_tables
    html = render("| A | B |\n| --- | --- |\n| [a](/a) | c |\n")

    assert_includes html, '<th>A</th>'
    assert_includes html, '<td><a href="/a">a</a></td>'
  end

  def test_render_renders_the_markdown_in_details
    html = render("<details>\n<summary>Values</summary>\n\n- `caret`\n\n</details>\n\n## Next\n")

    assert_includes html, '<summary>Values</summary>'
    assert_includes html, '<li><code>caret</code></li>'
    assert_includes html, '<h2>Next</h2>'
    refute_includes html, 'markdown='
  end

  def test_render_renders_the_markdown_in_a_list_of_pages
    html = render("<div class=\"index\">\n\n### Basics\n\n- [a](/a)\n\n</div>\n\n## Next\n")

    assert_includes html, '<h3>Basics</h3>'
    assert_includes html, '<li><a href="/a">a</a></li>'
    assert_includes html, '<h2>Next</h2>'
    refute_includes html, 'markdown='
  end

  def test_render_renders_the_code_fences_in_a_note
    html = render("> [!WARNING]\n> Don't:\n>\n> ```js example-bad\n> // [a | b](c)\n> <details>\n> ```\n>\n> Text\n")

    assert_includes html, %(<pre><code class="language-js">// [a | b](c)\n&lt;details&gt;\n</code></pre>)
    assert_includes html, '<p>Text</p>'
  end
end
