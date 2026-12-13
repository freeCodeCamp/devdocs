require_relative '../../../test_helper'
require_relative '../../../../lib/docs'
require 'tmpdir'

class DocsIconFetcherTest < Minitest::Spec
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

  describe ".decode" do
    it "reads PNG files" do
      image = solid(4, Color.rgba(10, 20, 30, 128))
      image[0, 0] = Color.rgba(255, 0, 0, 255)
      back = Fetcher.decode(image.to_blob)
      assert_equal image.pixels, back.pixels
    end

    it "reads the largest image in an ICO file, PNG or bitmap" do
      small = solid(16, Color.rgb(0, 0, 255)).to_blob
      large = solid(48, Color.rgb(0, 255, 0)).to_blob
      image = Fetcher.decode(ico([[16, small], [48, large]]))
      assert_equal 48, image.width
      assert_equal [0, 255, 0, 255], rgba(image, 0, 0)

      # A 2×2, 32-bit bitmap: bottom row first, BGRA, then the 1-bit mask.
      bmp = [40, 2, 4, 1, 32].pack('Vl<l<vv').ljust(40, "\0")
      bmp << [0, 0, 255, 255, 0, 0, 255, 255].pack('C*') # bottom row: red
      bmp << [255, 0, 0, 255, 255, 0, 0, 0].pack('C*') # top row: blue, then transparent
      bmp << "\0" * 8
      image = Fetcher.decode(ico([[2, bmp]]))
      assert_equal [0, 0, 255, 255], rgba(image, 0, 0)
      assert_equal 0, rgba(image, 1, 0)[3]
      assert_equal [255, 0, 0, 255], rgba(image, 0, 1)
    end

    it "uses the mask of a bitmap without alpha" do
      bmp = [40, 1, 2, 1, 24].pack('Vl<l<vv').ljust(40, "\0")
      bmp << [0, 255, 0, 0].pack('C*') # one green pixel, padded to 4 bytes
      bmp << [0x80, 0, 0, 0].pack('C*') # masked
      image = Fetcher.decode(ico([[1, bmp]]))
      assert_equal [0, 255, 0, 0], rgba(image, 0, 0)
    end

    it "refuses SVG images with a reason" do
      error = assert_raises(Fetcher::Error) { Fetcher.decode('<svg xmlns="http://www.w3.org/2000/svg"></svg>') }
      assert_match 'SVG', error.message
    end

    it "refuses other files" do
      assert_raises(Fetcher::Error) { Fetcher.decode('<html>') }
    end
  end

  describe ".resize" do
    it "averages pixels without dark edges" do
      # Left half opaque white, right half transparent black.
      image = solid(64, Color::TRANSPARENT)
      64.times { |y| 32.times { |x| image[x, y] = Color::WHITE } }
      small = Fetcher.resize(image, 16)
      assert_equal [255, 255, 255, 255], rgba(small, 0, 0)
      assert_equal 0, rgba(small, 15, 0)[3]
    end

    it "averages partly covered pixels" do
      image = solid(3, Color::BLACK, 1)
      image[1, 0] = Color::WHITE
      two = Fetcher.resize(image, 2)
      assert_equal 2, two.width
      assert_equal 85, rgba(two, 0, 0)[0] # two thirds black, one third white
    end

    it "centres a wide image in the square" do
      square = Fetcher.resize(solid(4, Color.rgb(255, 0, 0), 2), 4)
      assert_equal 0, rgba(square, 0, 0)[3]
      assert_equal [255, 0, 0, 255], rgba(square, 0, 1)
      assert_equal 0, rgba(square, 0, 3)[3]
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
      site 'https://example.com/' => '<link rel="icon" href="/icon.png" sizes="64x64">',
           'https://example.com/icon.png' => solid(64, Color.rgb(200, 0, 0)).to_blob
      fetcher.fetch('example', 'https://example.com/')
      assert_equal 16, read('example/16.png').width
      assert_equal [200, 0, 0, 255], rgba(read('example/16@2x.png'), 5, 5)
      assert_equal "https://example.com/icon.png\n", File.read(File.join(root, 'public/icons/docs/example/SOURCE'))
    end

    it "falls back to /favicon.ico, and saves a version's icon under its doc" do
      site 'https://example.com/' => '<title>Example</title>',
           'https://example.com/favicon.ico' => ico([[32, solid(32, Color.rgb(0, 0, 200)).to_blob]])
      fetcher.fetch('notes~2', 'https://example.com/')
      assert_equal 32, read('notes/16@2x.png').width
      assert_equal "https://example.com/favicon.ico\n", File.read(File.join(root, 'public/icons/docs/notes/SOURCE'))
    end

    it "uses the --icon image without opening the website" do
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
