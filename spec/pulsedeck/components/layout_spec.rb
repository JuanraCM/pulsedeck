# typed: false
# frozen_string_literal: true

RSpec.describe Pulsedeck::Components::Layout do
  let(:options) { described_class::STYLE_OPTIONS }

  it 'defines every style option in the :root rule', :aggregate_failures do
    root = described_class::CSS[/:root \{.*?^\}/m]
    options.each { |name, default| expect(root).to include("#{name}: #{default};") }
  end

  it 'uses the style options in the page CSS', :aggregate_failures do
    expect(described_class::CSS).to include('var(--pd-page-background)', 'var(--pd-widget-border)')
  end

  it 'documents every style option in the README' do
    readme = File.read(File.expand_path('../../../README.md', __dir__))
    expect(options.keys.reject { |name| readme.include?("`#{name}`") }).to be_empty
  end
end
