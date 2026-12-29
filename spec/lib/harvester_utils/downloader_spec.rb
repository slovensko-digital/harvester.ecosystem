require 'rails_helper'
require 'harvester_utils/downloader'

RSpec.describe HarvesterUtils::Downloader do
  describe '.url_exists?' do
    let(:url) { 'https://opendata.itms2014.sk/v2/projekty/1' }

    before do
      stub_const('HarvesterUtils::Downloader::RETRY_DELAY', 0)
    end

    it 'retries after a connection reset and returns true on success' do
      stub_request(:head, url)
        .to_raise(Faraday::ConnectionFailed.new('Connection reset by peer - SSL_read'))
        .then
        .to_return(status: 200)

      expect(described_class.url_exists?(url)).to be(true)
    end

    it 're-raises the connection reset after all attempts fail' do
      stub_request(:head, url)
        .to_raise(Faraday::ConnectionFailed.new('Connection reset by peer - SSL_read'))

      expect { described_class.url_exists?(url) }
        .to raise_error(Faraday::ConnectionFailed, 'Connection reset by peer - SSL_read')
    end
  end
end
