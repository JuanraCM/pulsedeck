# typed: false
# frozen_string_literal: true

require 'tmpdir'

RSpec.describe Pulsedeck::Assets do
  describe '.fingerprint' do
    it 'gives 12 hex chars of the SHA-256 digest', :aggregate_failures do
      expect(described_class.fingerprint('one')).to eq(Digest::SHA256.hexdigest('one')[0, 12])
      expect(described_class.fingerprint('one')).to match(/\A\h{12}\z/)
    end

    it 'gives another value for other content' do
      expect(described_class.fingerprint('one')).not_to eq(described_class.fingerprint('two'))
    end
  end

  describe '.url' do
    let(:root) { Dir.mktmpdir }
    let(:write) { ->(content) { File.write(File.join(root, 'js', 'a.js'), content) } }

    before { FileUtils.mkdir_p(File.join(root, 'js')) }

    after { FileUtils.remove_entry(root) }

    it 'adds 12 hex chars of the digest' do
      write.call('one')
      expect(described_class.url('/js/a.js', root)).to match(%r{\A/js/a\.js\?v=\h{12}\z})
    end

    it 'gives the same URL for the same content' do
      write.call('one')
      first = described_class.url('/js/a.js', root)
      write.call('one')
      expect(described_class.url('/js/a.js', root)).to eq(first)
    end

    it 'gives another URL for other content' do
      write.call('one')
      first = described_class.url('/js/a.js', root)
      write.call('two')
      expect(described_class.url('/js/a.js', root)).not_to eq(first)
    end

    it 'uses the public folder by default' do
      expect(described_class.url('/js/events.js')).to match(%r{\A/js/events\.js\?v=\h{12}\z})
    end
  end
end
