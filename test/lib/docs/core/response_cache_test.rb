require_relative '../../../test_helper'
require_relative '../../../../lib/docs'

class DocsResponseCacheTest < Minitest::Spec
  let :path do
    File.join tmp_path, 'response_cache'
  end

  let :cache do
    Docs::ResponseCache.new path
  end

  let :request do
    Docs::Request.new 'http://example.com/page', cache: cache
  end

  let :response do
    Typhoeus::Response.new(
      code: 200,
      headers: { 'Content-Type' => 'text/html' },
      body: '<html></html>',
      effective_url: 'http://example.com/page',
      return_code: :ok
    ).tap { |response| response.extend Docs::Response }
  end

  after do
    FileUtils.rm_rf path
  end

  describe "#set" do
    it "stores the response" do
      cache.set request, response
      assert File.exist?(cache.path_for(request))
    end

    it "marks the directory as a scraper cache" do
      cache.set request, response
      assert File.exist?(File.join(path, Docs::ResponseCache::MARKER_FILENAME))
    end

    it "ignores mocked responses" do
      response.mock = true
      cache.set request, response
      refute File.exist?(cache.path_for(request))
    end

    it "ignores unsuccessful responses" do
      response.options[:code] = 404
      cache.set request, response
      refute File.exist?(cache.path_for(request))
    end

    it "ignores responses that came from the cache" do
      response.cached = true
      cache.set request, response
      refute File.exist?(cache.path_for(request))
    end

    it "stores the response as a HAR entry" do
      cache.set request, response
      entry = JSON.parse File.read(cache.path_for(request))
      assert_equal 'GET', entry['request']['method']
      assert_equal 'http://example.com/page', entry['request']['url']
      assert_equal 200, entry['response']['status']
      assert_equal '<html></html>', entry['response']['content']['text']
      assert_equal 'text/html', entry['response']['content']['mimeType']
      assert_equal 'http://example.com/page', entry['_effectiveUrl']
      assert_includes entry['response']['headers'],
        { 'name' => 'Content-Type', 'value' => 'text/html' }
    end

    it "stores non-ASCII header values" do
      response = Typhoeus::Response.new(
        code: 200,
        headers: { 'X-Olaf' => "\xE2\x9B\x84".b },
        body: '<html></html>',
        effective_url: 'http://example.com/page',
        return_code: :ok
      ).tap { |response| response.extend Docs::Response }
      cache.set request, response
      assert_equal "\u26C4", cache.get(request).headers['X-Olaf']
    end

    it "base64-encodes bodies that aren't valid UTF-8" do
      response.options[:body] = "\xC3<html>".b
      cache.set request, response
      entry = JSON.parse File.read(cache.path_for(request))
      assert_equal 'base64', entry['response']['content']['encoding']
      assert_equal "\xC3<html>".b, cache.get(request).body
    end
  end

  describe "#get" do
    it "returns nil when nothing is stored for the request" do
      assert_nil cache.get(request)
    end

    it "returns the stored response" do
      cache.set request, response
      result = cache.get(request)
      assert_equal response.code, result.code
      assert_equal response.body, result.body
      assert_equal response.headers.to_h, result.headers.to_h
      assert_equal response.effective_url.to_s, result.effective_url
      assert result.cached?
    end

    it "returns the body as binary, like a response off the wire" do
      cache.set request, response
      assert_equal Encoding::BINARY, cache.get(request).body.encoding
    end

    it "returns nil when the stored response can't be read" do
      cache.set request, response
      File.binwrite cache.path_for(request), 'garbage'
      assert_nil cache.get(request)
    end
  end

  describe "#size" do
    it "counts the stored responses" do
      assert_equal 0, cache.size
      cache.set request, response
      assert_equal 1, cache.size
    end
  end

  describe "#fetched_since" do
    it "returns nil when nothing is stored" do
      assert_nil cache.fetched_since
    end

    it "returns when the oldest response was stored" do
      cache.set request, response
      File.utime Time.at(0), Time.at(0), cache.path_for(request)
      assert_equal Time.at(0), cache.fetched_since
    end
  end

  describe "#clear" do
    it "deletes the stored responses" do
      cache.set request, response
      cache.clear
      assert_nil cache.get(request)
      assert_equal 0, cache.size
    end

    it "stores responses again afterwards" do
      cache.set request, response
      cache.clear
      cache.set request, response
      assert_equal 1, cache.size
    end
  end

  describe ".clean" do
    before do
      @cache_path = Docs.cache_path
      Docs.cache_path = File.join(tmp_path, 'cache')
    end

    after do
      FileUtils.rm_rf Docs.cache_path
      Docs.cache_path = @cache_path
    end

    it "deletes the scraper caches" do
      cache = Docs::ResponseCache.new(File.join(Docs.cache_path, 'scraper'))
      cache.set request, response
      Docs::ResponseCache.clean
      refute File.exist?(cache.path)
    end

    it "leaves other directories alone" do
      other = File.join(Docs.cache_path, 'assets')
      FileUtils.mkdir_p other
      Docs::ResponseCache.clean
      assert File.exist?(other)
    end
  end
end
