require 'rails_helper'
require 'harvester_utils/downloader'

RSpec.describe HarvesterUtils::Downloader do
  let(:url) { 'https://opendata.itms2014.sk/v2/polozkaRozpoctu/231516' }

  before do
    stub_const('HarvesterUtils::Downloader::RETRY_DELAY', 0)
  end

  describe '.url_exists?' do
    it 'retries when the server responds with 429 and returns true on success' do
      stub_request(:head, url)
        .to_return(status: 429)
        .then
        .to_return(status: 200)

      expect(described_class.url_exists?(url)).to be(true)
    end

    it 'raises DownloadError after all attempts are rate limited' do
      stub_request(:head, url).to_return(status: 429)

      expect { described_class.url_exists?(url) }
        .to raise_error(HarvesterUtils::Downloader::DownloadError, /429/)
    end

    it 'waits for the Retry-After header before retrying' do
      stub_const('HarvesterUtils::Downloader::RETRY_DELAY', 1)
      stub_request(:head, url)
        .to_return(status: 429, headers: { 'Retry-After' => '5' })
        .then
        .to_return(status: 200)

      expect(described_class).to receive(:sleep).with(5)

      expect(described_class.url_exists?(url)).to be(true)
    end
  end

  describe '.get' do
    it 'retries when the server responds with 429' do
      stub_request(:get, url)
        .to_return(status: 429)
        .then
        .to_return(status: 200, body: 'ok')

      expect(described_class.get(url).body).to eq('ok')
    end
  end
end
