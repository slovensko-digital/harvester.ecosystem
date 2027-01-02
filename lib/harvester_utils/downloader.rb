require 'faraday'
require 'faraday/follow_redirects'
require 'tempfile'
require 'zip'

module HarvesterUtils
  class Downloader

    DownloadError = Class.new(StandardError)
    NoCSVError = Class.new(StandardError)

    RETRYABLE_STATUSES = [429, 500, 502, 503, 504].freeze
    MAX_ATTEMPTS = 4
    RETRY_DELAY = 1
    MAX_RETRY_DELAY = 60

    def self.url_exists?(url)
      status = with_retries { Faraday.head(url) }.status
      if status == 200
        true
      elsif status == 404
        false
      else
        raise DownloadError, "Given url: '#{url}' returned status status: #{status}"
      end
    end

    def self.download_file(url)
      conn = Faraday.new(request: { timeout: 300 }) do |f|
        f.response :follow_redirects
        f.adapter Faraday.default_adapter
      end
      response = with_retries { conn.get(url) }

      raise DownloadError, "Unexpected response status: #{response.status} for url: #{url}" if response.status != 200

      file = Tempfile.new
      file.binmode
      file.write(response.body)
      file.close
      file
    end

    def self.extract_csv(zip_file)
      Zip::File.open(zip_file) do |zip|
        csv_file = zip.glob('*.csv')
        raise NoCSVError, "No CSV file found in the provided zip_file: #{zip_file}" if csv_file.nil?

        file = Tempfile.new
        file.binmode
        file.write(csv_file.first.get_input_stream.read)
        file.close
        file
      end
    end

    def self.download(url)
      response = with_retries { Faraday.get(url) }
      raise DownloadError, "Unexpected response status: #{response.status} for url: #{url}" if response.status != 200
      response.body
    end

    def self.get(url)
      with_retries { Faraday.get(url) }
    end

    def self.with_retries
      attempt = 0
      loop do
        response = yield
        return response unless RETRYABLE_STATUSES.include?(response.status)

        attempt += 1
        return response if attempt >= MAX_ATTEMPTS

        sleep(retry_delay(response, attempt))
      end
    end
    private_class_method :with_retries

    def self.retry_delay(response, attempt)
      headers = response.headers if response.respond_to?(:headers)
      retry_after = headers && headers['Retry-After'].to_f
      return [retry_after, MAX_RETRY_DELAY].min if retry_after && retry_after > 0

      [RETRY_DELAY * (2 ** (attempt - 1)), MAX_RETRY_DELAY].min
    end
    private_class_method :retry_delay
  end
end
