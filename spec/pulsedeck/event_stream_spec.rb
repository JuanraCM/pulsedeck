# typed: false
# frozen_string_literal: true

RSpec.describe Pulsedeck::EventStream do
  define_method(:fake_provider) do |id, reading|
    Class.new(Pulsedeck::Providers::Base) do
      define_method(:id) { id }
      define_method(:label) { id }
      define_method(:unit) { 'W' }
      define_method(:read) { reading }
    end.new
  end

  let(:providers) { [fake_provider('alpha', 47.25), fake_provider('beta', nil)] }
  let(:stream) { described_class.new(providers: providers, interval: 0, stale: -> { false }) }

  it 'sends one message with all values for each interval', :aggregate_failures do
    frames = stream.to_enum(:each).first(2)
    expect(frames.size).to eq(2)
    expect(frames).to all(start_with('data: ').and(end_with("\n\n")))
    expect(frames.map { |frame| JSON.parse(frame.delete_prefix('data: ')) }).to all(eq('alpha' => 47.3, 'beta' => nil))
  end

  it 'sends no frame when stale is true at the start' do
    stale_stream = described_class.new(providers: providers, interval: 0, stale: -> { true })
    expect(stale_stream.to_enum(:each).to_a).to be_empty
  end

  it 'ends after one frame when stale turns true on the second check' do
    answers = [false, true]
    flip_stream = described_class.new(providers: providers, interval: 0, stale: -> { answers.shift })
    expect(flip_stream.to_enum(:each).to_a.size).to eq(1)
  end

  describe 'style events' do
    let(:versions) { [] }
    let(:style_stream) do
      described_class.new(providers: providers, interval: 0, stale: -> { false },
                          style_version: -> { versions.empty? ? nil : versions.shift })
    end

    it 'sends the style event first when style_version has a value', :aggregate_failures do
      versions.push('100', '100')
      frames = style_stream.to_enum(:each).first(2)
      expect(frames.first).to eq("event: style\ndata: 100\n\n")
      expect(frames.last).to start_with('data: {')
    end

    it 'sends no style event when style_version returns nil' do
      frames = style_stream.to_enum(:each).first(3)
      expect(frames).to all(start_with('data: {'))
    end

    it 'sends a new style event only after the value changes' do
      versions.push('100', '100', '200')
      frames = style_stream.to_enum(:each).first(5)
      expect(frames.grep(/\Aevent: style/)).to eq(["event: style\ndata: 100\n\n", "event: style\ndata: 200\n\n"])
    end
  end
end
