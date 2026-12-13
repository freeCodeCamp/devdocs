require 'open3'
require 'tmpdir'

module Docs
  # Downloads a website's icon and saves it the way DevDocs expects:
  # public/icons/docs/<slug>/16.png, 16@2x.png and SOURCE, which the
  # spritesheet is built from.
  #
  # The icon is looked up in the page's <link rel="icon"> and
  # <link rel="apple-touch-icon"> tags, then at /apple-touch-icon.png and
  # /favicon.ico. Images are read and resized with GraphicsMagick (`gm`).
  class IconFetcher
    # An error whose message is meant for the person running the task.
    class Error < StandardError; end

    SLUG_RGX = /\A[a-z0-9_.]+(?:~[a-z0-9_.]+)?\z/
    MAX_DOWNLOAD_BYTES = 2 * 1024 * 1024

    # The formats icons come in, by their first bytes. Naming the format to gm
    # keeps it from guessing one of its more exotic ones from the content.
    FORMATS = {
      'PNG' => /\A\x89PNG\r\n\x1A\n/n,
      'ICO' => /\A\x00\x00\x01\x00/n,
      'GIF' => /\AGIF8[79]a/n,
      'JPEG' => /\A\xFF\xD8\xFF/n,
      'WEBP' => /\ARIFF....WEBP/mn,
      'SVG' => /\A(?:\xEF\xBB\xBF)?\s*(?:<\?xml[^>]*>\s*)?(?:<!--.*?-->\s*|<!DOCTYPE[^>]*>\s*)*<svg[\s>]/min
    }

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

      folder = File.join(@root, 'public', 'icons', 'docs', slug.split('~').first)
      Dir.mktmpdir('devdocs-icon') do |tmp|
        url = find_icon(website, icon_url, tmp)
        FileUtils.mkdir_p(folder)
        FileUtils.cp File.join(tmp, '16.png'), File.join(folder, '16.png')
        FileUtils.cp File.join(tmp, '32.png'), File.join(folder, '16@2x.png')
        File.write(File.join(folder, 'SOURCE'), "#{url}\n")
        log.call "Saved the icon from #{url} to #{folder}. Run `thor sprites:generate` (or restart DevDocs) and check it looks right at 16 pixels."
      end
      folder
    end

    # The icon addresses to try for a page, best first: the page's own icons,
    # the smallest of those at least 32 pixels wide first, then the usual
    # addresses. SVG icons come last: GraphicsMagick renders them less faithfully
    # than a raster icon drawn for small sizes.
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


    # Converts an image file to square PNGs of the given sizes, centred on a
    # transparent background, and returns the original's width and height. For
    # an ICO file, its largest image is used.
    def self.convert(path, sizes, folder)
      head = File.binread(path, 512)
      format, = FORMATS.find { |_, pattern| head =~ pattern }
      raise Error, "it isn't a PNG, ICO, SVG, GIF, JPEG or WebP image" unless format

      frames = gm('identify', '-format', '%w %h\n', "#{format}:#{path}").lines.map { |line| line.split.map(&:to_i) }.reject(&:empty?)
      index = frames.each_index.max_by { |i| frames[i][0] * frames[i][1] }
      raise Error, "the image can't be read" unless index
      # SVGs are rendered at four times their size, so that small ones stay sharp.
      density = format == 'SVG' ? %w(-density 288) : []

      sizes.each do |size|
        gm 'convert', '-background', 'none', *density, "#{format}:#{path}[#{index}]",
          '-resize', "#{size}x#{size}", '-gravity', 'center', '-extent', "#{size}x#{size}",
          '+profile', '*', "PNG32:#{File.join(folder, "#{size}.png")}"
      end
      frames[index]
    end

    def self.gm(*args)
      output, error, status = Open3.capture3('gm', *args)
      raise Error, "the image can't be read (#{error.strip.lines.first&.strip})" unless status.success?
      output
    rescue Errno::ENOENT
      raise Error, 'GraphicsMagick is required: install it with `brew install graphicsmagick` or `apt-get install graphicsmagick`.'
    end

    private

    # Converts the first usable icon into folder and returns its address.
    def find_icon(website, icon_url, folder)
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
        path = File.join(folder, 'download')
        File.binwrite(path, download(url).first)
        width, height = self.class.convert(path, [16, 32], folder)
        if width < 32 || height < 32
          log.call "Note: the best icon found is #{width}×#{height} pixels, so the 32-pixel version is enlarged and may look soft."
        end
        return url
      rescue Error => error
        raise if error.message.start_with?('GraphicsMagick is required')
        "#{url}: #{error.message}"
      end

      raise Error, "No usable icon was found. Tried:\n  #{problems.join("\n  ")}\n" \
        'Save the icon somewhere online and pass its address with --icon, or add the files by hand.'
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
