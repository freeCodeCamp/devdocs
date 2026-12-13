require 'chunky_png'

module Docs
  # Downloads a website's icon and saves it the way DevDocs expects:
  # public/icons/docs/<slug>/16.png, 16@2x.png and SOURCE, which the
  # spritesheet is built from.
  #
  # The icon is looked up in the page's <link rel="icon"> and
  # <link rel="apple-touch-icon"> tags, then at /apple-touch-icon.png and
  # /favicon.ico. PNG and ICO files are read; SVG ones can't be, so the fetcher
  # says so instead.
  class IconFetcher
    # An error whose message is meant for the person running the task.
    class Error < StandardError; end

    SLUG_RGX = /\A[a-z0-9_.]+(?:~[a-z0-9_.]+)?\z/
    MAX_DOWNLOAD_BYTES = 2 * 1024 * 1024
    PNG_SIGNATURE = "\x89PNG\r\n\x1A\n".b

    attr_reader :log

    def initialize(root: File.expand_path('..', Docs.root_path), log: method(:puts))
      @root = root
      @log = log
    end

    # Returns the folder the icon was saved to.
    def fetch(slug, website = nil, icon_url: nil)
      raise Error, "\"#{slug}\" isn't a doc slug. Slugs are lower case, like \"vue\" or \"my_notes~2\"." unless slug =~ SLUG_RGX
      raise Error, 'Pass the website, or the icon\'s own address with --icon.' unless website || icon_url
      { 'website' => website, '--icon' => icon_url }.each do |name, value|
        if value && value !~ %r{\Ahttps?://}i
          raise Error, "The #{name} address should start with https://, like https://vuejs.org."
        end
      end

      image, url = find_icon(website, icon_url)

      folder = File.join(@root, 'public', 'icons', 'docs', slug.split('~').first)
      FileUtils.mkdir_p(folder)
      self.class.resize(image, 16).save(File.join(folder, '16.png'), :best_compression)
      self.class.resize(image, 32).save(File.join(folder, '16@2x.png'), :best_compression)
      File.write(File.join(folder, 'SOURCE'), "#{url}\n")
      log.call "Saved the icon from #{url} to #{folder}. Run `thor sprites:generate` (or restart DevDocs) and check it looks right at 16 pixels."
      folder
    end

    # The icon addresses to try for a page, best first: the page's own icons,
    # the smallest of those at least 32 pixels wide first, then the usual
    # addresses. SVG icons come last, so that the reason they can't be used is
    # listed if nothing else works.
    def self.icon_candidates(html, page_url)
      links = []
      svgs = []
      Nokogiri::HTML(html).css('link[rel][href]').each do |link|
        rel = link['rel'].downcase.split
        next unless rel.include?('icon') || rel.include?('apple-touch-icon')
        url = begin
          URI.join(page_url, link['href'].strip).to_s
        rescue URI::Error
          next
        end
        if link['type'].to_s.downcase.include?('svg') || url =~ /\.svg(?:[?#]|\z)/i
          svgs << url
          next
        end
        sizes = link['sizes'].to_s.split.map(&:to_i).select(&:positive?)
        size = sizes.max || (rel.include?('apple-touch-icon') ? 180 : 0)
        links << [url, size]
      end

      rank = ->((_, size)) { size >= 32 ? size : size.zero? ? 10_000 : 20_000 - size }
      origin = URI.join(page_url, '/').to_s.chomp('/')
      (links.sort_by.with_index { |link, i| [rank.(link), i] }.map(&:first) +
        ["#{origin}/apple-touch-icon.png", "#{origin}/favicon.ico"] + svgs).uniq
    end

    # Reads a PNG or ICO file.
    def self.decode(bytes)
      bytes = bytes.b
      return decode_png(bytes) if bytes.start_with?(PNG_SIGNATURE)
      return decode_ico(bytes) if bytes.bytesize > 6 && bytes.unpack('vv') == [0, 1]
      start = bytes[0, 200].lstrip.downcase
      if start.start_with?('<svg') || (start.start_with?('<?xml') && start.include?('<svg'))
        raise Error, "it's an SVG image, which can't be converted"
      end
      raise Error, "it isn't a PNG or ICO image"
    end

    def self.decode_png(bytes)
      ChunkyPNG::Canvas.from_blob(bytes)
    rescue ChunkyPNG::Exception, Zlib::Error
      raise Error, 'the PNG image is damaged or uses a format that can\'t be read'
    end

    # Reads the largest image in an ICO file.
    def self.decode_ico(bytes)
      count = bytes.unpack1('@4v')
      best = nil
      count.times do |i|
        entry = 6 + i * 16
        break if entry + 16 > bytes.bytesize
        width = bytes.getbyte(entry).nonzero? || 256
        size, offset = bytes.unpack("@#{entry + 8}VV")
        next if offset + size > bytes.bytesize
        best = [width, bytes.byteslice(offset, size)] if !best || width > best[0]
      end
      raise Error, 'the ICO file holds no images' unless best
      data = best[1]
      data.start_with?(PNG_SIGNATURE) ? decode_png(data) : decode_bmp(data)
    end

    # Reads the bitmap form of an image in an ICO file: a BMP header without
    # the file header, twice the height (the colours, then a transparency mask).
    def self.decode_bmp(data)
      header_size, width, height, _, bits, compression = data.unpack('Vl<l<vvV')
      height = height.abs / 2
      unless compression.zero? && [1, 4, 8, 24, 32].include?(bits) && width.between?(1, 256) && height.positive?
        raise Error, 'the ICO file uses a format that can\'t be read'
      end
      colours = bits <= 8 ? (data.unpack1('@32V').nonzero? || 1 << bits) : 0
      palette = header_size
      pixels = header_size + colours * 4
      stride = (width * bits + 31) / 32 * 4
      mask_start = pixels + stride * height
      mask_stride = (width + 31) / 32 * 4
      raise Error, 'the ICO file is damaged' if mask_start > data.bytesize

      canvas = ChunkyPNG::Canvas.new(width, height)
      any_alpha = false
      height.times do |y|
        # Bitmaps are stored bottom row first.
        row = pixels + (height - 1 - y) * stride
        width.times do |x|
          if bits >= 24
            at = row + x * bits / 8
            a = bits == 32 ? data.getbyte(at + 3) : 255
            any_alpha ||= bits == 32 && a.positive?
            canvas[x, y] = ChunkyPNG::Color.rgba(data.getbyte(at + 2), data.getbyte(at + 1), data.getbyte(at), a)
          else
            bit = x * bits
            index = (data.getbyte(row + (bit >> 3)) >> (8 - bits - (bit & 7))) & ((1 << bits) - 1)
            at = palette + index * 4
            canvas[x, y] = ChunkyPNG::Color.rgb(data.getbyte(at + 2).to_i, data.getbyte(at + 1).to_i, data.getbyte(at).to_i)
          end
        end
      end

      # Without an alpha channel (or with an empty one), the mask says which
      # pixels are transparent.
      if bits < 32 || !any_alpha
        height.times do |y|
          row = mask_start + (height - 1 - y) * mask_stride
          width.times do |x|
            byte = data.getbyte(row + (x >> 3))
            masked = byte && (byte >> (7 - (x & 7))) & 1 == 1
            canvas[x, y] = masked ? canvas[x, y] & 0xffffff00 : canvas[x, y] | 0xff
          end
        end
      end
      canvas
    end

    # Scales an image to fit a square, centred, by averaging the pixels each
    # new pixel covers, which keeps small icons crisp where simpler resizing
    # blurs or drops detail. Colours are premultiplied by alpha so that
    # transparent pixels' colours don't bleed into edges.
    def self.resize(image, size)
      scale = [size.to_f / image.width, size.to_f / image.height].min
      width = [(image.width * scale).round, 1].max
      height = [(image.height * scale).round, 1].max
      left = (size - width) / 2
      top = (size - height) / 2

      source = image.pixels.map do |color|
        a = ChunkyPNG::Color.a(color)
        f = a / 255.0
        [ChunkyPNG::Color.r(color) * f, ChunkyPNG::Color.g(color) * f, ChunkyPNG::Color.b(color) * f, a]
      end
      columns = weights(image.width, width)
      rows = weights(image.height, height)

      result = ChunkyPNG::Image.new(size, size, ChunkyPNG::Color::TRANSPARENT)
      height.times do |y|
        width.times do |x|
          sum = [0.0, 0.0, 0.0, 0.0]
          total = 0.0
          rows[y].each do |sy, wy|
            columns[x].each do |sx, wx|
              weight = wx * wy
              pixel = source[sy * image.width + sx]
              4.times { |c| sum[c] += pixel[c] * weight }
              total += weight
            end
          end
          a = sum[3] / total
          next if a.round.zero?
          r, g, b = sum[0, 3].map { |c| [(c / total / (a / 255)).round, 255].min }
          result[left + x, top + y] = ChunkyPNG::Color.rgba(r, g, b, a.round)
        end
      end
      result
    end

    # For each new pixel along one side, the old pixels it covers and how much.
    def self.weights(from, to)
      step = from.to_f / to
      Array.new(to) do |i|
        start = i * step
        stop = start + step
        (start.floor...[from, stop.ceil].min).map { |s| [s, [stop, s + 1].min - [start, s].max] }
      end
    end

    private

    def find_icon(website, icon_url)
      candidates = if icon_url
        [icon_url]
      else
        begin
          body, page_url = download(website)
        rescue Error => error
          raise Error, "Couldn't open #{website}: #{error.message}. Check the address, or pass the icon's own address with --icon."
        end
        self.class.icon_candidates(body, page_url)
      end

      problems = candidates.map do |url|
        image = self.class.decode(download(url).first)
        if image.width < 32 || image.height < 32
          log.call "Note: the best icon found is #{image.width}×#{image.height} pixels, so the 32-pixel version is enlarged and may look soft."
        end
        return [image, url]
      rescue Error => error
        "#{url}: #{error.message}"
      end

      raise Error, "No usable icon was found. Tried:\n  #{problems.join("\n  ")}\n" \
        'Save a PNG of the icon somewhere online and pass its address with --icon, or add the files by hand.'
    end

    def download(url)
      response = Typhoeus.get(url, followlocation: true, timeout: 30, headers: { 'User-Agent' => 'DevDocs icon fetcher' })
      raise Error, "couldn't connect to #{URI(url).host}" if response.code.zero?
      raise Error, "the server answered #{response.code}" unless response.success?
      raise Error, 'the file is too big for an icon' if response.body.bytesize > MAX_DOWNLOAD_BYTES
      [response.body, response.effective_url.presence || url]
    end
  end
end
