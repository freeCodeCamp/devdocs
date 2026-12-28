class DocsCLI < Thor
  include Thor::Actions

  def self.to_s
    'Docs'
  end

  def initialize(*args)
    require 'docs'
    trap('INT') { puts; exit! } # hide backtrace on ^C
    super
  end

  desc 'list', 'List available documentations'
  option :packaged, type: :boolean
  def list
    if options[:packaged]
      slugs = Dir[File.join(Docs.store_path, '*.tar.gz')].map { |f| File.basename(f, '.tar.gz') }
      names = find_docs_by_slugs(slugs).map do |doc|
        name = if doc.version?
          "#{doc.superclass.to_s.demodulize.underscore}@#{doc.version}"
        else
          doc.to_s.demodulize.underscore
        end
      end
    else
      names = Docs.all.flat_map do |doc|
        name = doc.to_s.demodulize.underscore
        if doc.versioned?
          doc.versions.map { |_doc| "#{name}@#{_doc.version}" }
        else
          name
        end
      end
    end

    puts names.join("\n")
  end

  desc 'outdated [--verbose] [doc]...', 'Check for outdated documentations'
  option :verbose, type: :boolean
  def outdated(*names)
    invoke 'updates:check', names, options
  end

  desc 'page (<doc> | <doc@version>) [path] [--verbose] [--debug]', 'Generate a page (no indexing)'
  option :verbose, type: :boolean
  option :debug, type: :boolean
  def page(name, path = '')
    unless path.empty? || path.start_with?('/')
      return puts 'ERROR: [path] must be an absolute path.'
    end

    Docs.install_report :image
    Docs.install_report :store if options[:verbose]
    if options[:debug]
      GC.disable
      Docs.install_report :filter, :request, :doc
    end

    name, version = name.split(/@|~/)
    if Docs.generate_page(name, version, path)
      puts 'Done'
    else
      puts "Failed!#{' (try running with --debug for more information)' unless options[:debug]}"
    end
  rescue Docs::DocNotFound => error
    handle_doc_not_found_error(error)
  end

  desc 'generate (<doc> | <doc@version>) [--verbose] [--debug] [--force] [--package] [--fresh]', 'Generate a documentation'
  option :all, type: :boolean
  option :verbose, type: :boolean
  option :debug, type: :boolean
  option :force, type: :boolean
  option :package, type: :boolean
  option :fresh, type: :boolean, desc: 'Fetch every page or source archive again instead of reusing those of an earlier run'
  option :jobs, type: :numeric, default: 1, aliases: '-j', desc: 'Number of processes used to parse the pages (file scrapers only)'
  def generate(name)
    Docs.rescue_errors = true
    Docs.jobs = options[:jobs]
    Docs.install_report :store if options[:verbose]
    Docs.install_report :scraper if options[:debug]
    Docs.install_report :progress_bar, :doc, :image, :requester if $stdout.tty?

    doc = find_doc(name)

    if doc < Docs::UrlScraper && !options[:force]
      puts <<-TEXT.strip_heredoc
        /!\\ WARNING /!\\

        Some scrapers send thousands of HTTP requests in a short period of time,
        which can slow down the source site and trouble its maintainers.

        Please scrape responsibly. Don't do it unless you're modifying the code.

        To download the latest tested version of this documentation, run:
          thor docs:download #{name}\n
      TEXT
      return unless yes? 'Proceed? (y/n)'
    end

    result = if doc.version && options[:all]
      doc.superclass.versions.all? do |_doc|
        puts "==> #{_doc.version}"
        generate_doc(_doc, package: options[:package]).tap { puts "\n" }
      end
    else
      generate_doc(doc, package: options[:package])
    end

    generate_manifest if result
  rescue Docs::DocNotFound => error
    handle_doc_not_found_error(error)
  ensure
    Docs.rescue_errors = false
    Docs.jobs = 1
  end

  desc 'icon <doc> (<website> | --icon <image url>)', "Download a doc's icon from its website"
  long_desc <<~TEXT
    Finds the website's icon and writes public/icons/docs/<doc>/16.png, 16@2x.png and SOURCE.
    Requires GraphicsMagick (gm). PNG, ICO, SVG, GIF, JPEG and WebP icons are read;
    pass --icon to use a different image than the website's icon.

    Example: thor docs:icon vue https://vuejs.org
  TEXT
  option :icon, type: :string, desc: 'Use this image instead of looking one up'
  def icon(slug, website = nil)
    Docs::IconFetcher.new.fetch(slug, website, icon_url: options[:icon])
  rescue Docs::IconFetcher::Error => error
    puts error.message
    exit 1
  end

  desc 'manifest', 'Create the manifest'
  def manifest
    generate_manifest
    puts 'Done'
  end

  desc 'download (<doc> <doc@version>... | --default | --installed | --all)', 'Download documentation packages'
  option :default, type: :boolean
  option :installed, type: :boolean
  option :all, type: :boolean
  option :rclone, type: :boolean
  def download(*names)
    docs = if options[:default]
      Docs.defaults
    elsif options[:installed]
      Docs.installed
    elsif options[:all]
      Docs.all_versions
    else
      find_docs(names)
    end
    assert_docs(docs)
    download_docs(docs)
    generate_manifest
    puts 'Done'
  rescue Docs::DocNotFound => error
    handle_doc_not_found_error(error)
  end

  desc 'baseline <doc> <doc@version>... [--rclone]', 'Download the published documentations for docs:compare'
  option :rclone, type: :boolean
  def baseline(*names)
    docs = find_docs(names)
    assert_docs(docs)
    docs.each do |doc|
      save_baseline(doc)
    end
  rescue Docs::DocNotFound => error
    handle_doc_not_found_error(error)
  end

  desc 'compare <doc> <doc@version>... [--threshold=5]', 'Compare generated documentations with their docs:baseline'
  option :threshold, type: :numeric, default: 5, desc: 'Maximum drop (in %) of entries or pages before failing'
  def compare(*names)
    docs = find_docs(names)
    assert_docs(docs)
    ok = docs.map { |doc| compare_doc(doc) }.all?
    exit 1 unless ok
  rescue Docs::DocNotFound => error
    handle_doc_not_found_error(error)
  end

  desc 'update <doc> <doc@version>... [--rclone] [--threshold=5]', 'Generate documentations afresh and compare them with their published builds'
  long_desc <<~TEXT
    For each documentation: downloads the published build (docs:baseline), generates and packages the
    documentation without reusing cached responses or sources (docs:generate --force --package --fresh), and
    compares both builds (docs:compare). Exits with an error if a generation or comparison fails.
    Committing and uploading are left to you.
  TEXT
  option :rclone, type: :boolean
  option :threshold, type: :numeric, default: 5, desc: 'Maximum drop (in %) of entries or pages before failing'
  option :verbose, type: :boolean
  option :debug, type: :boolean
  def update(*names)
    docs = find_docs(names)
    assert_docs(docs)
    Docs.rescue_errors = true
    Docs.install_report :store if options[:verbose]
    Docs.install_report :scraper if options[:debug]
    Docs.install_report :progress_bar, :doc, :image, :requester if $stdout.tty?

    ok = docs.map { |doc| update_doc(doc) }.all?
    generate_manifest
    exit 1 unless ok
  rescue Docs::DocNotFound => error
    handle_doc_not_found_error(error)
  ensure
    Docs.rescue_errors = false
  end

  desc 'package <doc> <doc@version>...', 'Create documentation packages'
  def package(*names)
    docs = find_docs(names)
    assert_docs(docs)
    docs.each(&method(:package_doc))
    puts 'Done'
  rescue Docs::DocNotFound => error
    handle_doc_not_found_error(error)
  end

  desc 'clean', 'Delete documentation packages and cached responses'
  def clean
    File.delete(*Dir[File.join Docs.store_path, '*.tar.gz'])
    Docs::ResponseCache.clean
    puts 'Done'
  end

  desc 'upload', '[private]'
  option :dryrun, type: :boolean
  option :packaged, type: :boolean
  option :rclone, type: :boolean
  def upload(*names)
    if options[:packaged]
      slugs = Dir[File.join(Docs.store_path, '*.tar.gz')].map { |f| File.basename(f, '.tar.gz') }
      docs = find_docs_by_slugs(slugs)
    else
      docs = find_docs(names)
    end

    assert_docs(docs)

    # Verify files are present
    docs.each do |doc|
      unless Dir.exist?(File.join(Docs.store_path, doc.path))
        puts "ERROR: directory #{File.join(Docs.store_path, doc.path)} not found."
        return
      end

      unless File.exist?(File.join(Docs.store_path, "#{doc.path}.tar.gz"))
        puts "ERROR: package for '#{doc.slug}' documentation not found. Run 'thor docs:package #{doc.slug}' to create it."
        return
      end
    end

    failed = []

    # Sync files with S3 (used by the web app)
    puts '[S3] Begin syncing.'
    docs.each do |doc|
      puts "[S3] Syncing #{doc.path}..."
      cmd = "aws s3 sync #{File.join(Docs.store_path, doc.path)} s3://devdocs-documents/#{doc.path} --delete --profile devdocs"
      cmd << ' --dryrun' if options[:dryrun]
      if options[:rclone]
        puts "[S3] Syncing #{doc.path} using rclone..."
        # --checksum compares MD5 sums instead of size and modification time,
        # to avoid re-uploading the unchanged pages of a re-scraped documentation
        # --transfers/--checkers raise the low defaults of 4/8, since a
        # documentation consists of thousands of small files
        cmd = "rclone sync #{File.join(Docs.store_path, doc.path)} devdocs:devdocs-documents/#{doc.path} --checksum --transfers 32 --checkers 64 --delete-after --progress"
        cmd << ' --dry-run' if options[:dryrun]
      end
      failed << doc unless system(cmd)
    end
    puts '[S3] Done syncing.'

    # Verify that the synced meta.json matches the local one, reading the
    # bucket directly rather than through the CDN, which may serve a stale copy
    unless options[:dryrun]
      puts '[S3] Verifying meta.json.'
      (docs - failed).each do |doc|
        local = File.read(File.join(Docs.store_path, doc.path, 'meta.json'))
        remote = if options[:rclone]
          `rclone cat devdocs:devdocs-documents/#{doc.path}/meta.json`
        else
          `aws s3 cp s3://devdocs-documents/#{doc.path}/meta.json - --profile devdocs`
        end

        if $?.success? && JSON.parse(remote) == JSON.parse(local)
          puts "[S3] #{doc.path}: release #{JSON.parse(remote)['release']} verified."
        else
          puts "[S3] ERROR: #{doc.path}/meta.json on S3 does not match the local file."
          failed << doc
        end
      rescue JSON::ParserError
        puts "[S3] ERROR: #{doc.path}/meta.json on S3 is not valid JSON."
        failed << doc
      end
    end

    # Upload packages to downloads.devdocs.io (used by the "thor docs:download" command)
    puts '[S3 bundle] Begin uploading.'

    docs.each do |doc|
      filename = "#{doc.path}.tar.gz"
      puts "[S3 bundle] Uploading #{filename}..."
      cmd = "aws s3 cp #{File.join(Docs.store_path, filename)} s3://devdocs-downloads/#{filename} --profile devdocs"
      cmd << ' --dryrun' if options[:dryrun]
      if options[:rclone]
        puts "[S3 bundle] Uploading #{filename} using rclone..."
        cmd = "rclone copy #{File.join(Docs.store_path, filename)} devdocs:devdocs-downloads/ --s3-no-check-bucket"
        cmd << ' --dry-run' if options[:dryrun]
      end
      failed << doc unless system(cmd)
    end
    puts '[S3 bundle] Done uploading.'

    # The packages are not needed anymore once uploaded
    unless options[:dryrun]
      (docs - failed).each do |doc|
        File.delete(File.join(Docs.store_path, "#{doc.path}.tar.gz"))
      end
    end

    if failed.any?
      puts "ERROR: upload failed for #{failed.uniq.map(&:path).join(', ')} (packages kept)."
      exit 1
    end
  end

  desc 'commit', '[private]'
  option :message, type: :string
  option :amend, type: :boolean
  def commit(name)
    doc = Docs.find(name, false)
    message = options[:message] || "Update #{doc.name} documentation (#{doc.versions.first.release})".delete_suffix(" ()")
    amend = " --amend" if options[:amend]
    system("git add assets/ *#{name}*") && system("git commit -m '#{message}'#{amend}")
  rescue Docs::DocNotFound => error
    handle_doc_not_found_error(error)
  end

  desc 'prepare_deploy', 'Internal task executed before deployment'
  def prepare_deploy
    puts 'Docs -- BEGIN'

    require 'open-uri'
    require 'net/http'
    require 'thread'

    docs = Docs.all_versions
    time = Time.now.to_i
    mutex = Mutex.new

    (1..6).map do
      Thread.new do
        while doc = docs.shift
          dir = File.join(Docs.store_path, doc.path)
          FileUtils.mkpath(dir)

          # Only meta.json is needed to build the manifest; clients (and the
          # service worker precache) load index.json directly from the CDN,
          # which serves it with CORS headers.
          ['meta.json'].each do |filename|
            json = "https://documents.devdocs.io/#{doc.path}/#{filename}?#{time}"
            begin
              attempts = 0

              begin
                attempts += 1

                URI.open(json, "Accept-Encoding" => "identity") do |file|
                  mutex.synchronize do
                    path = File.join(dir, filename)
                    File.write(path, file.read)
                  end
                end
              rescue Net::OpenTimeout, Net::ReadTimeout, OpenURI::HTTPError => e
                server_error = !e.is_a?(OpenURI::HTTPError) || e.io.status[0].start_with?('5')
                if server_error && attempts <= 3
                  wait_seconds = 2**(attempts - 1)
                  puts "Docs -- Retrying #{json} in #{wait_seconds}s (#{e.class}: #{e.message})"
                  sleep(wait_seconds)
                  retry
                end

                raise
              end
            rescue => e
              puts "Docs -- Failed to download #{json} after #{attempts} attempts!"
              raise
            end
          end

          puts "Docs -- Downloaded #{doc.slug}"
        end
      end
    end.map(&:join)

    puts 'Docs -- Generating manifest...'
    generate_manifest

    puts 'Docs -- DONE'
  end

  private

  def find_doc(name)
    name, version = name.split(/@|~/)
    if version == 'all'
      Docs.find(name, false).versions
    else
      Docs.find(name, version)
    end
  end

  def find_docs(names)
    names.flat_map {|name| find_doc(name)}
  end

  def find_docs_by_slugs(slugs)
    slugs.flat_map do |slug|
      slug, version = slug.split(/~/)
      Docs.find_by_slug(slug, version)
    end
  end

  def assert_docs(docs)
    if docs.empty?
      puts 'ERROR: called with no arguments.'
      puts 'Run "thor list" for usage patterns.'
      exit
    end
  end

  def handle_doc_not_found_error(error)
    puts %(ERROR: #{error}.)
    puts 'Run "thor docs:list" to see the list of docs and versions.'
  end

  def generate_doc(doc, package: nil)
    prepare_response_cache(doc) if doc < Docs::UrlScraper
    doc.new.refresh_source if options[:fresh] && doc < Docs::FileScraper

    if Docs.generate(doc)
      package_doc(doc) if package
      puts 'Done'
      true
    else
      puts "Failed!#{' (try running with --debug for more information)' unless options[:debug]}"
      false
    end
  rescue Docs::SetupError => error
    puts "ERROR: #{error.message}"
    false
  end

  # The cached responses never expire: reusing them is quick when working on
  # a scraper, but regenerating a doc for a new release needs fresh pages.
  def prepare_response_cache(doc)
    cache = Docs::ResponseCache.for(doc.slug)
    if options[:fresh]
      cache.clear
    elsif (size = cache.size) > 0
      puts "Reusing #{size} cached responses fetched since #{cache.fetched_since.strftime('%Y-%m-%d %H:%M')} (pass --fresh to fetch them again)"
    end
  end

  def download_docs(docs)
    # Don't allow downloaded files to be created as StringIO
    require 'open-uri'
    OpenURI::Buffer.send :remove_const, 'StringMax' if OpenURI::Buffer.const_defined?('StringMax')
    OpenURI::Buffer.const_set 'StringMax', 0

    require 'thread'
    length = docs.length
    mutex = Mutex.new
    i = 0

    (1..4).map do
      Thread.new do
        while doc = docs.shift
          status = begin
            download_doc(doc)
            'OK'
          rescue => e
            "FAILED (#{e.class}: #{e.message})"
          end
          mutex.synchronize { puts "(#{i += 1}/#{length}) #{doc.name}#{ " #{doc.version}" if doc.version} #{status}" }
        end
      end
    end.map(&:join)
  end

  def download_doc(doc, target_path = File.join(Docs.store_path, doc.path))
    if options[:rclone]
      require 'tmpdir'
      Dir.mktmpdir do |dir|
        system("rclone copy devdocs:devdocs-downloads/#{doc.path}.tar.gz #{dir}")
        tar_gz_path = File.join(dir, "#{File.basename(doc.path)}.tar.gz")
        raise "rclone did not download #{doc.path}.tar.gz (not found on remote?)" unless File.exist?(tar_gz_path)
        extract_doc(tar_gz_path, target_path)
      end
    else
      URI.open "https://downloads.devdocs.io/#{doc.path}.tar.gz" do |file|
        file.close
        extract_doc(file.path, target_path)
        FileUtils.rm(file.path)
      end
    end
  end

  def extract_doc(tar_gz_path, target_path)
    Docs::Archive.unpack(tar_gz_path, target_path)
  end

  def save_baseline(doc)
    target_path = File.join(baseline_path, doc.path)
    FileUtils.rm_rf(target_path)
    download_doc(doc, target_path)
    puts "#{doc.name}#{" #{doc.version}" if doc.version.present?} saved to #{target_path}"
  end

  def update_doc(doc)
    puts "==> #{doc.name}#{" #{doc.version}" if doc.version.present?}"
    published = begin
      save_baseline(doc)
      true
    rescue StandardError => error
      # A version that hasn't been published yet has nothing to compare with.
      puts "No published build to compare with (#{error.message.lines.first.strip})"
      false
    end

    Docs::ResponseCache.for(doc.slug).clear if doc < Docs::UrlScraper
    return false unless generate_doc(doc, package: true)
    puts
    published ? compare_doc(doc) : true
  end

  def baseline_path
    File.expand_path('../../tmp/baseline', __dir__)
  end

  def load_doc_build(path)
    index = JSON.parse(File.read(File.join(path, 'index.json'), encoding: 'UTF-8'))
    {
      entries: index['entries'].map { |entry| "#{entry['name']} (#{entry['type']})" },
      types: index['types'].to_h { |type| [type['name'], type['count']] },
      pages: JSON.parse(File.read(File.join(path, 'db.json'), encoding: 'UTF-8'))
    }
  end

  def compare_doc(doc)
    old_path = File.join(baseline_path, doc.path)
    new_path = File.join(Docs.store_path, doc.path)
    puts "== #{doc.name}#{" #{doc.version}" if doc.version.present?} (#{doc.path})"

    [old_path, new_path].each do |path|
      next if File.exist?(File.join(path, 'index.json'))
      puts "ERROR: #{path}/index.json not found (run docs:baseline / docs:generate first)."
      puts
      return false
    end

    old, new = load_doc_build(old_path), load_doc_build(new_path)
    old_types, new_types = old[:types], new[:types]
    old_entries, new_entries = old[:entries], new[:entries]
    old_pages, new_pages = old[:pages].keys, new[:pages].keys
    warnings = []

    percentage = ->(a, b) { a.zero? ? 0.0 : ((b - a) * 100.0 / a).round(1) }
    puts format('%-8s %8s %8s %8s', '', 'old', 'new', 'diff %')
    { entries: [old_entries, new_entries], types: [old_types, new_types], pages: [old_pages, new_pages] }.each do |name, (a, b)|
      diff = percentage.(a.size, b.size)
      puts format('%-8s %8d %8d %+8.1f', name, a.size, b.size, diff)
      warnings << "#{name} dropped by #{-diff}%" if diff < -options[:threshold]
    end

    changed = (old_pages & new_pages).count { |page| old[:pages][page] != new[:pages][page] }
    puts "#{changed} of #{(old_pages & new_pages).size} common pages have changed content"

    removed_types = old_types.keys - new_types.keys
    warnings << "types removed: #{removed_types.join(', ')}" if removed_types.any?

    changed_types = (old_types.keys | new_types.keys).sort.select { |type| old_types[type] != new_types[type] }
    if changed_types.any?
      puts "\nType counts changed:"
      changed_types.each { |type| puts format('  %-40s %5d -> %5d', type, old_types[type].to_i, new_types[type].to_i) }
    end

    limit = 50
    { 'Entries' => [old_entries, new_entries], 'Pages' => [old_pages, new_pages] }.each do |name, (a, b)|
      { 'removed' => ['-', a - b], 'added' => ['+', b - a] }.each do |verb, (sign, list)|
        next if list.empty?
        puts "\n#{name} #{verb} (#{list.size}):"
        list.first(limit).each { |item| puts "  #{sign} #{item}" }
        puts '  ...' if list.size > limit
      end
    end

    puts
    if warnings.empty?
      puts 'OK: no large deviations'
    else
      warnings.each { |warning| puts "WARNING: #{warning}" }
    end
    puts
    warnings.empty?
  end

  def package_doc(doc)
    path = File.join Docs.store_path, doc.path

    if File.exist?(path)
      Docs::Archive.pack(path, "#{path}.tar.gz")
    else
      puts %(ERROR: can't find "#{doc.name}" documentation files.)
    end
  end

  def generate_manifest
    Docs.generate_manifest
  end
end
