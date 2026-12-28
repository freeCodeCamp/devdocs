require 'time'

module Docs
  class Requester < Typhoeus::Hydra
    include Instrumentable

    # How long to wait (in seconds) after a 429 without a Retry-After header,
    # and the longest wait to accept from one that has it.
    DEFAULT_RETRY_AFTER = 60
    MAX_RETRY_AFTER = 600

    # How many times a single url is requested again after a 429.
    MAX_RATE_LIMIT_RETRIES = 5

    attr_reader :request_options

    def self.run(urls, options = {}, &block)
      urls = urls.dup
      requester = new(options)
      requester.on_response(&block) if block_given?
      requester.on_response do # cheap hack to ensure root page is processed first
        if urls
          requester.request(urls)
          urls = nil
        end
      end
      requester.request(urls.shift)
      requester.run
      requester
    end

    def initialize(options = {})
      @request_options = options.extract!(:request_options)[:request_options].try(:dup) || {}
      options[:max_concurrency] ||= 20
      options[:pipelining] = 0
      super
    end

    def request(urls, options = {}, &block)
      requests = [urls].flatten.map do |url|
        build_and_queue_request(url, options, &block)
      end
      requests.length == 1 ? requests.first : requests
    end

    def queue(request)
      request.on_complete(&method(:handle_response))
      super
    end

    # Cached responses are set aside instead of being handed over right away,
    # because delivering them from here would nest one request's callbacks
    # inside the previous one's and blow the stack on large documentations.
    def add(request)
      if response = request.cached_response
        cached_responses << [request, response]
      else
        wait_until_resumed
        request.sent_at = Time.now
        super
      end
    end

    def run
      loop do
        while pair = cached_responses.shift
          pair[0].finish(pair[1])
        end
        break if queued_requests.empty? && multi.easy_handles.empty?
        super
      end
    end

    def cached_responses
      @cached_responses ||= []
    end

    def on_response(&block)
      @on_response ||= []
      @on_response << block if block
      @on_response
    end

    private

    def build_and_queue_request(url, options = {}, &block)
      request = Request.new(url, **request_options.merge(options))
      request.on_complete(&block) if block
      queue(request)
      request
    end

    def handle_response(response)
      if ENV['RETRY'] == '1' && [0, 500, 501, 502, 503, 504].include?(response.code.to_i)
        instrument 'handle_response.retry', url: response.url do
          build_and_queue_request(response.url)
        end
        return
      end
      return if retry_rate_limited(response)
      instrument 'handle_response.requester', url: response.url do
        on_response.each do |callback|
          result = callback.call(response)
          result.each { |url| request(url) } if result.is_a?(Array)
        end
      end
    end

    # Queues the url again when the server turned the request down for coming
    # too soon, and holds back the ones that haven't been sent yet. Otherwise
    # every page left in the queue fails too, and is missing from the doc.
    def retry_rate_limited(response)
      return unless response.code == 429

      url = response.request.base_url
      delay = retry_after(response)
      return if delay > MAX_RETRY_AFTER || rate_limit_retries[url] >= MAX_RATE_LIMIT_RETRIES

      rate_limit_retries[url] += 1

      # The requests that were in flight along with the first one to be turned
      # down are too, but they're no reason to wait any longer.
      if @resume_at.nil? || response.request.sent_at >= @resume_at
        @resume_at = Time.now + delay
        instrument 'rate_limited.requester', url: url, delay: delay
      end

      build_and_queue_request(url)
    end

    def rate_limit_retries
      @rate_limit_retries ||= Hash.new(0)
    end

    def retry_after(response)
      value = (response.headers || {})['Retry-After'].to_s
      return DEFAULT_RETRY_AFTER if value.empty?
      return value.to_i if value.match?(/\A\d+\z/)
      [(Time.httpdate(value) - Time.now).ceil, 0].max
    rescue ArgumentError
      DEFAULT_RETRY_AFTER
    end

    def wait_until_resumed
      delay = @resume_at ? @resume_at - Time.now : 0
      sleep delay if delay > 0
    end
  end
end
