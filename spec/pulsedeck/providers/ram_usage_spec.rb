# typed: false
# frozen_string_literal: true

require 'tmpdir'

RSpec.describe Pulsedeck::Providers::RamUsage do
  let(:dir) { Dir.mktmpdir }
  let(:meminfo) { File.join(dir, 'meminfo') }
  let(:dmi) { File.join(dir, 'dmi') }

  before do
    stub_const('Pulsedeck::Providers::RamUsage::MEMINFO', meminfo)
    stub_const('Pulsedeck::Providers::RamUsage::DMI_UDEV', dmi)
  end

  after { FileUtils.remove_entry(dir) }

  it 'subtracts available memory from total memory' do
    File.write(meminfo, "MemTotal:       32121476 kB\nMemFree:  100 kB\nMemAvailable:   27292304 kB\n")
    expect(described_class.new.read).to be_within(0.05).of(4.6)
  end

  it 'returns nil for a missing file' do
    expect(described_class.new.read).to be_nil
  end

  it 'returns nil when a field is missing' do
    File.write(meminfo, "MemTotal:       32121476 kB\n")
    expect(described_class.new.read).to be_nil
  end

  it 'has an id, a label and a unit', :aggregate_failures do
    provider = described_class.new
    expect(provider.id).to eq('ram_usage')
    expect(provider.label).to eq('RAM usage')
    expect(provider.unit).to eq('GB')
  end

  describe '#min' do
    it 'is 0.0' do
      expect(described_class.new.min).to eq(0.0)
    end
  end

  describe '#max' do
    let(:eight_gib) { 8_589_934_592 }

    it 'sums the installed memory devices' do
      File.write(dmi, (0..3).map { |i| "E:MEMORY_DEVICE_#{i}_SIZE=#{eight_gib}\n" }.join)
      expect(described_class.new.max).to eq(32.0)
    end

    it 'sums devices of different sizes' do
      File.write(dmi, "E:MEMORY_DEVICE_0_SIZE=#{eight_gib}\nE:MEMORY_DEVICE_1_SIZE=#{eight_gib}\n" \
                      "E:MEMORY_DEVICE_2_SIZE=#{eight_gib * 2}\nE:MEMORY_DEVICE_3_SIZE=#{eight_gib * 2}\n")
      expect(described_class.new.max).to eq(48.0)
    end

    it 'uses MemTotal when the DMI file is missing' do
      File.write(meminfo, "MemTotal:       16777216 kB\n")
      expect(described_class.new.max).to eq(16.0)
    end

    it 'uses MemTotal when the DMI file has no size lines' do
      File.write(dmi, "E:ID_VENDOR=x\n")
      File.write(meminfo, "MemTotal:       16777216 kB\n")
      expect(described_class.new.max).to eq(16.0)
    end

    it 'returns nil when no source is available' do
      expect(described_class.new.max).to be_nil
    end
  end
end
