# typed: false
# frozen_string_literal: true

require 'tmpdir'

RSpec.describe Pulsedeck::Style do
  let(:dir) { Dir.mktmpdir }
  let(:path) { File.join(dir, 'style.css') }
  let(:default_css) { File.read(described_class::DEFAULT_PATH) }

  after { FileUtils.remove_entry(dir) }

  describe 'DEFAULT_PATH' do
    it 'declares the 12 style options in the :root rule' do
      options = default_css[/:root \{.*?^\}/m].scan(/^\s*(--pd-[\w-]+):/).flatten
      expect(options.size).to eq(12)
    end
  end

  describe '#read' do
    it 'reads the default CSS without a user file' do
      expect(described_class.new.read).to eq(default_css)
    end

    it 'imports the default CSS before the user CSS' do
      File.write(path, 'a { color: red; }')
      default_url = Pulsedeck::Assets.url('/css/default.css')
      expect(described_class.new(custom: path).read).to eq(%(@import url("#{default_url}");\na { color: red; }))
    end

    it 'raises SystemCallError when the user file is missing' do
      expect { described_class.new(custom: path).read }.to raise_error(SystemCallError)
    end
  end

  describe '#version' do
    it 'changes when the user CSS changes' do
      File.write(path, 'a')
      before = described_class.new(custom: path).version
      File.write(path, 'b')
      expect(described_class.new(custom: path).version).not_to eq(before)
    end

    it 'stays the same for the same content' do
      File.write(path, 'a')
      before = described_class.new(custom: path).version
      File.utime(Time.at(1_000), Time.at(1_000), path)
      expect(described_class.new(custom: path).version).to eq(before)
    end

    it 'is nil when the user file is missing' do
      expect(described_class.new(custom: path).version).to be_nil
    end

    it 'is nil when the user path is a directory' do
      expect(described_class.new(custom: dir).version).to be_nil
    end
  end

  describe '#url' do
    it 'is the asset URL without a user file' do
      expect(described_class.new.url).to eq(Pulsedeck::Assets.url('/css/default.css'))
    end

    it 'is /style.css with the version for a user file' do
      File.write(path, 'a')
      style = described_class.new(custom: path)
      expect(style.url).to eq("/style.css?v=#{style.version}")
    end
  end
end
