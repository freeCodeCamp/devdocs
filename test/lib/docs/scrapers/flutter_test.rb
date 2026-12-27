require_relative '../../../test_helper'
require_relative '../../../../lib/docs'

class FlutterScraperTest < Minitest::Test
  def test_names_the_entries
    assert_equal [['Icon', 'widgets']], entries('widgets/Icon-class.html', 'class', 'Icon')
    assert_equal [['State', 'widgets']], entries('widgets/State-class.html', 'class', 'State&lt;<wbr>T extends StatefulWidget&gt;')
    assert_equal [['dart:ui', 'dart:ui']], entries('dart-ui/index.html', 'library', 'dart:ui', crumbs: [])
    assert_equal [['runApp()', 'widgets']], entries('widgets/runApp.html', 'function', 'runApp')
    assert_equal [['ListView.builder()', 'widgets']], entries('widgets/ListView/ListView.builder.html', 'constructor', 'ListView.builder', crumbs: ['ListView'])
    assert_equal [['Action.overridable()', 'widgets']], entries('widgets/Action/Action.overridable.html', 'constructor', 'Action&lt;<wbr>T extends Intent&gt;.overridable', crumbs: ['Action&lt;T extends Intent&gt;'])
    assert_equal [['Foo.bar()', 'widgets']], entries('widgets/Foo/Foo.bar.html', 'constructor', 'Foo&lt;T extends State&lt;U&gt;&gt;.bar', crumbs: ['Foo&lt;T&gt;'])
    assert_equal [['State.setState()', 'widgets']], entries('widgets/State/setState.html', 'method', 'setState', crumbs: ['State&lt;T&gt;'])
    assert_equal [['Colors.red', 'material']], entries('material/Colors/red-constant.html', 'property', 'red', crumbs: ['Colors'])
    assert_equal [['Offset.operator <', 'dart:ui']], entries('dart-ui/Offset/operator_less.html', 'method', 'operator &lt;', crumbs: ['Offset'])
  end

  def test_indexes_the_values_of_enums
    result = scrape(page('dart-ui/Clip.html', 'enum', 'Clip', <<~HTML), 'dart-ui/Clip.html')
      <section class="summary" id="values"><h2>Values</h2><dl><dt id="hardEdge" class="constant"><span class="name">hardEdge</span></dt><dd>Clip</dd></dl></section>
    HTML

    assert_equal [['Clip', 'dart-ui/clip'], ['Clip.hardEdge', 'dart-ui/clip#hardEdge']], result[:entries].map { |entry| [entry.name, entry.path] }
    assert output(result).at_css('dt#hardEdge')
  end

  def test_keeps_the_parameters
    doc = output(scrape(page('widgets/runApp.html', 'function', 'runApp', <<~HTML), 'widgets/runApp.html'))
      <section class="multi-line-signature"><span class="name">runApp</span>(<wbr><ol class="parameter-list"><li><span class="parameter"><a href="widgets/Widget-class.html">Widget</a> app</span></li></ol>)</section>
    HTML

    assert_equal 'runApp(<br>  <a href="widget-class">Widget</a> app<br>)', doc.at_css('.multi-line-signature').inner_html.gsub('&nbsp;', ' ').tr("\u00a0", ' ').delete("\n")
  end

  def test_only_includes_the_libraries_of_the_framework
    urls = scrape(page('widgets/Icon-class.html', 'class', 'Icon', <<~HTML), 'widgets/Icon-class.html')[:internal_urls]
      <a href="painting/TextStyle-class.html">TextStyle</a>
      <a href="widgets/">widgets</a>
      <a href="material/Icons/add-constant.html">Icons.add</a>
      <a href="dart-core/String-class.html">String</a>
      <a href="widgets/Icon/Icon.html">Icon</a>
      <a href="widgets/Icon/icon.html">icon</a>
      <a href="widgets/Icon/iconSize.html">iconSize</a>
    HTML

    assert_equal %w(index.html widgets/index.html painting/TextStyle-class.html widgets/Icon/Icon.html widgets/Icon/iconSize.html),
                 urls.map { |url| url.remove(Docs::Flutter.base_url) }
  end

  def test_does_not_follow_overrides
    result = scrape(page('widgets/Icon-class.html', 'class', 'Icon', <<~HTML), 'widgets/Icon-class.html')
      <section class="summary" id="instance-methods"><h2>Methods</h2><dl class="callables">
        #{member('widgets/Icon/build.html', 'build', 'override')}
        #{member('widgets/Icon/show.html', 'show')}
      </dl></section>
    HTML

    assert_equal %w(index.html widgets/index.html widgets/Icon/show.html), result[:internal_urls].map { |url| url.remove(Docs::Flutter.base_url) }
    assert_equal ['https://api.flutter.dev/flutter/widgets/Icon/build.html', 'icon/show'], output(result).css('dt a').map { |node| node['href'] }
    assert_equal 'override', output(result).at_css('dt#build .feature').content
  end

  def test_removes_the_members_of_every_class
    doc = output(scrape(page('widgets/Icon-class.html', 'class', 'Icon', <<~HTML), 'widgets/Icon-class.html'))
      <section class="summary" id="instance-methods"><h2>Methods</h2><dl class="callables">
        #{member('dart-core/Object/noSuchMethod.html', 'noSuchMethod', 'inherited')}
        #{member('foundation/DiagnosticableTree/toStringDeep.html', 'toStringDeep', 'inherited')}
        #{member('widgets/Widget/createElement.html', 'createElement', 'inherited')}
      </dl></section>
      <section class="summary" id="operators"><h2>Operators</h2><dl class="callables">
        #{member('dart-core/Object/operator_equals.html', 'operator ==', 'inherited')}
      </dl></section>
    HTML

    assert_equal ['createElement'], doc.css('dt').map { |node| node['id'] }
    assert_equal ['Methods'], doc.css('h2').map(&:content)
  end

  def test_removes_the_classes_a_library_exports
    doc = output(scrape(page('widgets/index.html', 'library', 'widgets', <<~HTML, crumbs: []), 'widgets/index.html'))
      <section class="summary" id="classes"><h2>Classes</h2><dl>
        #{member('widgets/Icon-class.html', 'Icon')}
        #{member('painting/TextStyle-class.html', 'TextStyle')}
      </dl></section>
    HTML

    assert_equal ['Icon'], doc.css('dt').map { |node| node['id'] }
  end

  def test_links_to_the_library_and_the_class
    doc = output(scrape(page('widgets/State/setState.html', 'method', 'setState', '', crumbs: ['State&lt;T&gt;']), 'widgets/State/setState.html'))

    assert_equal [['widgets', '../index'], ['State<T>', '../state-class']], doc.css('._links a').map { |node| [node.content, node['href']] }
    assert_equal 'setState method', doc.at_css('h1').content
  end

  def test_cleans_examples
    doc = output(scrape(page('widgets/Icon-class.html', 'class', 'Icon', <<~HTML), 'widgets/Icon-class.html'))
      <iframe src="https://www.youtube.com/embed/1"></iframe>
      <div class="snippet"><a class="anchor-button"><i class="material-icons anchor-image">link</i></a>
        <div class="copyable-container"><button>copy</button><pre class="language-yaml"><code class="language-yaml">flutter:
        uses-material-design: true
      </code></pre></div></div>
    HTML

    assert_equal "flutter:\n  uses-material-design: true", doc.at_css('pre').content
    assert_equal 'yaml', doc.at_css('pre')['data-language']
    assert_empty doc.css('iframe, button, i, .snippet')
  end

  def test_lists_the_included_libraries_on_the_homepage
    doc = output(scrape(<<~HTML, 'index.html'))
      <base href="./flutter/">
      <ol class="breadcrumbs"></ol>
      <div class="main-content">
        <section class="desc"><h1>Flutter API</h1><h2 id="offline-documentation">Offline</h2><p>Download</p><h2 id="importing">Importing</h2><p>Text</p></section>
        <section class="summary"><h2>Flutter</h2><dl><dt><span class="name"><a href="widgets/">widgets</a></span></dt><dd>The widgets.</dd></dl></section>
        <section class="summary"><h2>Dart</h2><dl><h3>Core</h3><dt><span class="name"><a href="dart-core/">dart:core</a></span></dt><dd>Core.</dd></dl></section>
      </div>
    HTML

    assert_equal ['widgets/index'], doc.css('dt a').map { |node| node['href'] }
    assert_equal ['Importing', 'Flutter'], doc.css('h2').map(&:content)
    refute_includes doc.text, 'Download'
  end

  private

  def member(path, name, feature = nil)
    <<~HTML
      <dt id="#{name}" class="callable #{'inherited' if feature == 'inherited'}"><span class="name"><a href="#{path}">#{name}</a></span></dt>
      <dd>Text #{%(<div class="features"><span class="feature">#{feature}</span></div>) if feature}</dd>
    HTML
  end

  # `crumbs` are the parents of the page inside the library.
  def page(path, kind, name, body = '', crumbs: [])
    library = path.split('/').first
    label = library == 'dart-ui' ? 'dart:ui' : "#{library}.dart"
    library_page = path.end_with?('/index.html')

    <<~HTML
      <base href="#{'../' * path.count('/')}">
      <ol class="breadcrumbs">
        <li><a href="index.html">Flutter</a></li>
        #{%(<li><a href="#{library}/">#{label}</a></li>) unless library_page}
        #{crumbs.map { |crumb| %(<li><a href="#{path.split('/')[0..1].join('/')}-class.html">#{crumb}</a></li>) }.join}
        <li class="self-crumb">#{library_page ? label : name}</li>
      </ol>
      <div class="main-content"><div><div id="external-links"></div><h1><span class="kind-#{kind}">#{name}</span> #{kind} </h1></div>#{body}</div>
    HTML
  end

  def scrape(html, path)
    scraper = Docs::Flutter.new
    context = scraper.options.merge(url: Docs::URL.parse("#{Docs::Flutter.base_url}#{path}"), download_images: false)
    scraper.pipeline.call(Docs::Parser.new(html).html, context)
  end

  def entries(path, kind, name, crumbs: [])
    scrape(page(path, kind, name, crumbs: crumbs), path)[:entries].map { |entry| [entry.name, entry.type] }
  end

  def output(result)
    Nokogiri::HTML.fragment(result[:output])
  end
end
