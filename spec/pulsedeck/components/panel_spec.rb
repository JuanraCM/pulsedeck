# typed: false
# frozen_string_literal: true

RSpec.describe Pulsedeck::Components::Panel do
  let(:placement) { Pulsedeck::Placement.new(column: 2, row: 1, width: 2) }
  let(:provider) do
    Class.new(Pulsedeck::Providers::Base) do
      define_method(:id) { 'my_metric' }
      define_method(:label) { 'My title' }
      define_method(:unit) { 'W' }
      define_method(:read) { 1.0 }
    end.new
  end

  it 'renders its title and block content', :aggregate_failures do
    html = described_class.new(provider: provider, placement: placement).call { |panel| panel.plain 'My content' }
    expect(html).to include('My title')
    expect(html).to include('My content')
  end

  it 'renders its grid position' do
    html = described_class.new(provider: provider, placement: placement).call { |panel| panel.plain 'x' }
    expect(html).to include('grid-column: 2 / span 2; grid-row: 1 / span 1')
  end

  it 'renders the provider id as the data-provider attribute' do
    html = described_class.new(provider: provider, placement: placement).call { |panel| panel.plain 'x' }
    expect(html).to include('data-provider="my_metric"')
  end
end
