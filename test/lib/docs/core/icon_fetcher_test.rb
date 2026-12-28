require_relative '../../../test_helper'
require_relative '../../../../lib/docs'
require 'tmpdir'
require 'chunky_png'

class DocsIconFetcherTest < Minitest::Spec
  GM = system('gm', 'version', out: File::NULL, err: File::NULL)
  Fetcher = Docs::IconFetcher
  Color = ChunkyPNG::Color

  def solid(width, color, height = width)
    ChunkyPNG::Image.new(width, height, color)
  end

  def rgba(image, x, y)
    Color.to_truecolor_alpha_bytes(image[x, y])
  end

  # An ICO file holding the given [width, data] images.
  def ico(entries)
    offset = 6 + entries.length * 16
    header = [0, 1, entries.length].pack('vvv')
    entries.each do |width, data|
      header << [width == 256 ? 0 : width, 0, 0, 0, 1, 32, data.bytesize, offset].pack('CCCCvvVV')
      offset += data.bytesize
    end
    header + entries.map(&:last).join
  end

  describe ".convert" do
    before { skip 'GraphicsMagick (gm) is not installed' unless GM }
    let(:folder) { Dir.mktmpdir('icon-') }
    after { FileUtils.rm_rf(folder) }

    def convert(bytes, sizes = [16, 32])
      path = File.join(folder, 'download')
      File.binwrite(path, bytes)
      Fetcher.convert(path, sizes, folder)
    end

    def result(size)
      ChunkyPNG::Image.from_file(File.join(folder, "#{size}.png"))
    end

    it "writes square PNGs of each size and returns the original size" do
      assert_equal [64, 64], convert(solid(64, Color.rgb(200, 0, 0)).to_blob)
      assert_equal 16, result(16).width
      assert_equal [200, 0, 0, 255], rgba(result(32), 5, 5)
    end

    it "uses the largest image in an ICO file" do
      small = solid(16, Color.rgb(0, 0, 255)).to_blob
      large = solid(48, Color.rgb(0, 255, 0)).to_blob
      assert_equal [48, 48], convert(ico([[16, small], [48, large]]))
      assert_equal [0, 255, 0, 255], rgba(result(32), 16, 16)
    end

    it "renders SVG images on a transparent background" do
      svg = '<?xml version="1.0"?><svg xmlns="http://www.w3.org/2000/svg" width="16" height="8"><rect width="16" height="8" fill="#0000ff"/></svg>'
      assert_equal [16, 8], convert(svg)
      assert_equal 0, rgba(result(32), 16, 2)[3]
      assert_equal [0, 0, 255, 255], rgba(result(32), 16, 16)
    end

    it "centres a wide image in the square" do
      convert solid(4, Color.rgb(255, 0, 0), 2).to_blob, [4]
      assert_equal 0, rgba(result(4), 0, 0)[3]
      assert_equal [255, 0, 0, 255], rgba(result(4), 0, 1)
      assert_equal 0, rgba(result(4), 0, 3)[3]
    end

    it "refuses other files" do
      assert_match "isn't a PNG", assert_raises(Fetcher::Error) { convert('<html>') }.message
      assert_match "can't be read", assert_raises(Fetcher::Error) { convert("\x89PNG\r\n\x1A\nbroken") }.message
    end
  end

  describe ".icon_candidates" do
    it "tries the page's icons smallest first from 32 pixels, before the usual addresses" do
      html = <<~HTML
        <head>
          <link rel="icon" href="/favicon-16.png" sizes="16x16">
          <link rel="stylesheet" href="/site.css">
          <link rel="icon" type="image/svg+xml" href="/logo.svg">
          <link rel="apple-touch-icon" href="touch.png">
          <link href="/favicon-32.png" sizes="32x32" rel="icon">
          <link rel="shortcut icon" href="/old.ico?a=1&amp;b=2">
        </head>
      HTML
      assert_equal %w(
        https://example.com/favicon-32.png
        https://example.com/docs/touch.png
        https://example.com/old.ico?a=1&b=2
        https://example.com/favicon-16.png
        https://example.com/apple-touch-icon.png
        https://example.com/favicon.ico
        https://example.com/logo.svg
      ), Fetcher.icon_candidates(html, 'https://example.com/docs/')
    end
  end

  describe "#fetch" do
    let(:root) { Dir.mktmpdir('icon-') }
    let(:fetcher) { Fetcher.new(root: root, log: ->(_) {}) }

    def site(files)
      files.each do |url, body|
        Typhoeus.stub(url).and_return(Typhoeus::Response.new(code: 200, body: body))
      end
      Typhoeus.stub(/.*/).and_return(Typhoeus::Response.new(code: 404, body: 'Not found'))
    end

    def read(path)
      ChunkyPNG::Image.from_file(File.join(root, 'public/icons/docs', path))
    end

    after do
      Typhoeus::Expectation.clear
      FileUtils.rm_rf(root)
    end

    it "writes both sizes and a SOURCE file" do
      skip 'GraphicsMagick (gm) is not installed' unless GM
      site 'https://example.com/' => '<link rel="icon" href="/icon.png" sizes="64x64">',
           'https://example.com/icon.png' => solid(64, Color.rgb(200, 0, 0)).to_blob
      fetcher.fetch('example', 'https://example.com/')
      assert_equal 16, read('example/16.png').width
      assert_equal [200, 0, 0, 255], rgba(read('example/16@2x.png'), 5, 5)
      assert_equal "https://example.com/icon.png\n", File.read(File.join(root, 'public/icons/docs/example/SOURCE'))
    end

    it "falls back to /favicon.ico, and saves a version's icon under its doc" do
      skip 'GraphicsMagick (gm) is not installed' unless GM
      site 'https://example.com/' => '<title>Example</title>',
           'https://example.com/favicon.ico' => ico([[32, solid(32, Color.rgb(0, 0, 200)).to_blob]])
      fetcher.fetch('notes~2', 'https://example.com/')
      assert_equal 32, read('notes/16@2x.png').width
      assert_equal "https://example.com/favicon.ico\n", File.read(File.join(root, 'public/icons/docs/notes/SOURCE'))
    end

    it "uses the --icon image without opening the website" do
      skip 'GraphicsMagick (gm) is not installed' unless GM
      site 'https://cdn.example.com/logo.png' => solid(32, Color::WHITE).to_blob
      fetcher.fetch('example', icon_url: 'https://cdn.example.com/logo.png')
      assert_equal "https://cdn.example.com/logo.png\n", File.read(File.join(root, 'public/icons/docs/example/SOURCE'))
    end

    it "explains problems in plain sentences" do
      assert_match "isn't a doc slug", assert_raises(Fetcher::Error) { fetcher.fetch('Vue', 'https://vuejs.org') }.message
      assert_match 'should start with https://', assert_raises(Fetcher::Error) { fetcher.fetch('vue', 'vuejs.org') }.message
      assert_match '--icon', assert_raises(Fetcher::Error) { fetcher.fetch('vue') }.message

      site 'https://example.com/' => '<p>No icons</p>'
      error = assert_raises(Fetcher::Error) { fetcher.fetch('example', 'https://example.com/') }
      assert_match(/No usable icon was found.*favicon\.ico: the server answered 404.*--icon/m, error.message)
      refute File.exist?(File.join(root, 'public/icons/docs/example'))
    end
  end
end
