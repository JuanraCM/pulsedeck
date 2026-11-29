# typed: false
# frozen_string_literal: true

RSpec.describe Pulsedeck::Components::Layout do
  it 'links the default CSS in the head' do
    html = described_class.new(style: Pulsedeck::Style.new).call { 'x' }
    expect(html).to match(%r{<link rel="stylesheet" href="/css/default\.css\?v=\h{12}">})
  end
end
