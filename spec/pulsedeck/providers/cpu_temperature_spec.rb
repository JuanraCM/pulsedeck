# typed: false
# frozen_string_literal: true

RSpec.describe Pulsedeck::Providers::CpuTemperature do
  it 'converts millidegrees to degrees' do
    add_hwmon_device(3, 'k10temp', 'temp1_input' => "47250\n")
    expect(described_class.new.read).to eq(47.25)
  end

  it 'returns nil without a k10temp device' do
    expect(described_class.new.read).to be_nil
  end

  it 'has an id, a label and a unit', :aggregate_failures do
    provider = described_class.new
    expect(provider.id).to eq('cpu_temperature')
    expect(provider.label).to eq('CPU temperature')
    expect(provider.unit).to eq('°C')
  end

  it 'has no range', :aggregate_failures do
    provider = described_class.new
    expect(provider.min).to be_nil
    expect(provider.max).to be_nil
  end
end
