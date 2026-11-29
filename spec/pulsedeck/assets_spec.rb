# typed: false
# frozen_string_literal: true

require 'tmpdir'

RSpec.describe Pulsedeck::Assets do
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
