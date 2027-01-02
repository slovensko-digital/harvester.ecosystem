require 'faraday'
require 'faraday/follow_redirects'
require 'tempfile'
require 'zip'

module HarvesterUtils
  class Downloader

    DownloadError = Class.new(StandardError)
    NoCSVError = Class.new(StandardError)
    MAX_ATTEMPTS = 3
    RETRY_DELAY = 1

    TOO_MANY_REQUESTS = 429

    def self.url_exists?(url)
      status = with_rate_limit_retry { Faraday.head(url) }.status
      if status == 200
        true
      elsif status == 404
        false
      else
        raise DownloadError, "Given url: '#{url}' returned status status: #{status}"
      end
    end

    def self.with_rate_limit_retry
      attempts = 0
      loop do
        attempts += 1
        response = yield
        return response unless response.status == TOO_MANY_REQUESTS && attempts < MAX_ATTEMPTS

        sleep(retry_delay(response, attempts))
      end
    end
    private_class_method :with_rate_limit_retry

    def self.retry_delay(response, attempts)
      retry_after = Integer(response.headers['Retry-After'], exception: false)
      retry_after && retry_after >= 0 ? retry_after : RETRY_DELAY * attempts
    end
    private_class_method :retry_delay

    def self.download_file(url)
      conn = Faraday.new(request: { timeout: 300 }) do |f|
        f.response :follow_redirects
        f.adapter Faraday.default_adapter
      end
      response = with_rate_limit_retry { conn.get(url) }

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
      response = with_rate_limit_retry { Faraday.get(url) }
      raise DownloadError, "Unexpected response status: #{response.status} for url: #{url}" if response.status != 200
      response.body
    end

    def self.get(url)
      with_rate_limit_retry { Faraday.get(url) }
    end
  end
end
