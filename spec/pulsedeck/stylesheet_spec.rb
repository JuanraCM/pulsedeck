# typed: false
# frozen_string_literal: true

require 'tmpdir'

RSpec.describe Pulsedeck::Stylesheet do
  let(:dir) { Dir.mktmpdir }
  let(:path) { File.join(dir, 'style.css') }
  let(:stylesheet) { described_class.new(path) }

  after { FileUtils.remove_entry(dir) }

  it 'reads the file content' do
    File.write(path, 'a { color: red; }')
    expect(stylesheet.read).to eq('a { color: red; }')
  end

  it 'raises SystemCallError when it reads a missing file' do
    expect { stylesheet.read }.to raise_error(SystemCallError)
  end

  describe '#version' do
    it 'changes after a write with a later mtime' do
      File.write(path, 'a')
      File.utime(Time.at(1_000), Time.at(1_000), path)
      before = stylesheet.version
      File.utime(Time.at(2_000), Time.at(2_000), path)
      expect(stylesheet.version).not_to eq(before)
    end

    it 'is nil for a missing file' do
      expect(stylesheet.version).to be_nil
    end

    it 'is nil for a directory' do
      expect(described_class.new(dir).version).to be_nil
    end
  end
end
