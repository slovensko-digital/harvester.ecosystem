require 'rails_helper'

RSpec.describe HarvesterUtils::Downloader do
  before do
    allow(described_class).to receive(:sleep)
  end

  describe '.url_exists?' do
    let(:url) { 'https://opendata.itms2014.sk/v2/intenzita/1' }
    let(:ok_response) { double(status: 200, headers: {}) }

    it 'retries when the API responds with 429' do
      rate_limited_response = double(status: 429, headers: { 'Retry-After' => '5' })
      allow(Faraday).to receive(:head).with(url).and_return(rate_limited_response, ok_response)

      expect(described_class.url_exists?(url)).to eq(true)
      expect(described_class).to have_received(:sleep).with(5.0)
    end

    it 'retries when the API responds with 500' do
      error_response = double(status: 500, headers: {})
      allow(Faraday).to receive(:head).with(url).and_return(error_response, ok_response)

      expect(described_class.url_exists?(url)).to eq(true)
      expect(described_class).to have_received(:sleep).with(1)
    end

    it 'raises when transient errors keep coming' do
      error_response = double(status: 500, headers: {})
      allow(Faraday).to receive(:head).with(url).and_return(error_response)

      expect { described_class.url_exists?(url) }
        .to raise_error(described_class::DownloadError, "Given url: '#{url}' returned status status: 500")
      expect(Faraday).to have_received(:head).with(url).exactly(4).times
    end
  end

  describe '.get' do
    let(:url) { 'https://opendata.itms2014.sk/v2/intenzita/1' }
    let(:ok_response) { double(status: 200, headers: {}, body: '{}') }

    it 'retries transient errors' do
      error_response = double(status: 502, headers: {})
      allow(Faraday).to receive(:get).with(url).and_return(error_response, ok_response)

      expect(described_class.get(url)).to eq(ok_response)
      expect(described_class).to have_received(:sleep).with(1)
    end
  end
end
