# typed: false
# frozen_string_literal: true

RSpec.describe Pulsedeck::Components::Layout do
  let(:css) { File.read(File.expand_path('../../../public/css/default.css', __dir__)) }
  let(:options) { css[/:root \{.*?^\}/m].scan(/^\s*(--pd-[\w-]+):/).flatten }

  it 'declares the 12 style options in the :root rule of the default CSS' do
    expect(options.size).to eq(12)
  end

  it 'documents every style option in the README' do
    readme = File.read(File.expand_path('../../../README.md', __dir__))
    expect(options.reject { |name| readme.include?("`#{name}`") }).to be_empty
  end

  it 'links the default CSS in the head' do
    html = described_class.new(style: Pulsedeck::Style.new).call { 'x' }
    expect(html).to match(%r{<link rel="stylesheet" href="/css/default\.css\?v=\h{12}">})
  end
end
