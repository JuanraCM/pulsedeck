# typed: false
# frozen_string_literal: true

RSpec.describe Pulsedeck::App do
  let(:app) { described_class }

  describe 'GET /' do
    before { get '/' }

    it 'returns an HTML page', :aggregate_failures do
      expect(last_response.status).to eq(200)
      expect(last_response.content_type).to include('text/html')
    end

    it 'has the title and the CPU temperature panel', :aggregate_failures do
      body = last_response.body
      expect(body).to include('<title>Pulsedeck</title>')
      expect(body).to include('CPU temperature')
    end

    it 'renders the 6 panels of the default dashboard and the event stream script', :aggregate_failures do
      expect(last_response.body).not_to include('http-equiv="refresh"')
      expect(last_response.body.scan('class="panel"').size).to eq(7)
      expect(last_response.body).to match(%r{<script src="/js/events\.js\?v=\h{12}"></script>})
    end

    it 'has a no-cache header' do
      expect(last_response.headers['cache-control']).to include('no-cache')
    end

    it 'serves the fingerprinted events script', :aggregate_failures do
      src = last_response.body[%r{/js/events\.js\?v=\h{12}}]
      get src
      expect(last_response.status).to eq(200)
      expect(last_response.body).to include('EventSource')
    end

    it 'shows a data-metric for each default provider' do
      ids = %w[cpu_temperature cpu_load ram_usage gpu_temperature gpu_power gpu_load vram_usage]
      expect(ids.map { |id| last_response.body.include?("data-metric=\"#{id}\"") }).to all(be(true))
    end

    it 'writes the default config file' do
      expect(File.read(Pulsedeck::Config.path)).to eq(Pulsedeck::Config::DEFAULT)
    end
  end

  describe 'GET / with an invalid config file' do
    before do
      FileUtils.mkdir_p(File.dirname(Pulsedeck::Config.path))
      File.write(Pulsedeck::Config.path, "grid: [\n")
      get '/'
    end

    it 'returns 500 with the path and the message, and renders no dashboard', :aggregate_failures do
      expect(last_response.status).to eq(500)
      expect(last_response.content_type).to include('text/html')
      expect(last_response.body).to include(Pulsedeck::Config.path)
      expect(last_response.body).not_to include('class="panel"')
    end

    it 'reloads itself so the dashboard returns when the file is valid' do
      expect(last_response.body).to include('http-equiv="refresh"')
    end

    it 'escapes the message', :aggregate_failures do
      File.write(Pulsedeck::Config.path, "grid: { columns: 1, rows: 1 }\nwidgets: [{ provider: '<b>' }]\n")
      get '/'
      expect(last_response.body).to include('&lt;b&gt;')
      expect(last_response.body).not_to include('<b>')
    end
  end

  describe 'GET /events' do
    before do
      Pulsedeck::Config.load # Writes the default file, so the version does not change.
      allow(Pulsedeck::EventStream).to receive(:new).and_wrap_original do |original, **args|
        original.call(**args).tap { |stream| allow(stream).to receive(:sleep).and_raise(StopIteration) }
      end
      get '/events'
    end

    it 'streams the metric values as server-sent events', :aggregate_failures do
      expect(last_response.status).to eq(200)
      expect(last_response.content_type).to include('text/event-stream')
      expect(last_response.body).to start_with('data: {').and include('"cpu_temperature":')
    end
  end

  describe 'GET /events when the config version changes' do
    before do
      allow(Pulsedeck::Config).to receive(:version).and_return(1, 2)
      get '/events'
    end

    it 'ends the stream with an empty body', :aggregate_failures do
      expect(last_response.status).to eq(200)
      expect(last_response.body).to be_empty
    end
  end

  describe 'GET /events with a custom config file' do
    before do
      FileUtils.mkdir_p(File.dirname(Pulsedeck::Config.path))
      File.write(Pulsedeck::Config.path, "grid:\n  columns: 1\n  rows: 1\nwidgets: []\n")
      allow(Pulsedeck::EventStream).to receive(:new).and_wrap_original do |original, **args|
        original.call(**args).tap { |stream| allow(stream).to receive(:sleep).and_raise(StopIteration) }
      end
      get '/events'
    end

    it 'streams the providers from the file' do
      expect(last_response.body).to start_with('data: {}')
    end
  end

  describe 'with a stylesheet in the config' do
    let(:style_path) { File.join(File.dirname(Pulsedeck::Config.path), 'style.css') }

    before do
      FileUtils.mkdir_p(File.dirname(Pulsedeck::Config.path))
      File.write(style_path, ":root { --pd-page-background: #203; }\n")
      File.write(Pulsedeck::Config.path, "stylesheet: style.css\n#{Pulsedeck::Config::DEFAULT}")
    end

    it 'links the stylesheet after the default style', :aggregate_failures do
      get '/'
      expect(last_response.body)
        .to match(%r{/css/default\.css\?v=\h{12}">\s*<link rel="stylesheet" href="/stylesheet\.css\?v=\d+"})
      expect(last_response.body).to include('data-stylesheet')
    end

    it 'serves the file as CSS', :aggregate_failures do
      get '/stylesheet.css'
      expect(last_response.status).to eq(200)
      expect(last_response.content_type).to include('text/css')
      expect(last_response.headers['cache-control']).to eq('no-cache')
      expect(last_response.body).to eq(File.read(style_path))
    end

    it 'shows the error page when the file is missing', :aggregate_failures do
      FileUtils.rm(style_path)
      get '/'
      expect(last_response.status).to eq(500)
      expect(last_response.body).to include(style_path, 'http-equiv="refresh"')
      expect(last_response.body).not_to include('class="panel"')
    end
  end

  describe 'GET /events with a stylesheet in the config' do
    let(:style_path) { File.join(File.dirname(Pulsedeck::Config.path), 'style.css') }

    before do
      FileUtils.mkdir_p(File.dirname(Pulsedeck::Config.path))
      File.write(style_path, 'a {}')
      File.write(Pulsedeck::Config.path, "stylesheet: style.css\n#{Pulsedeck::Config::DEFAULT}")
    end

    it 'starts with the style event', :aggregate_failures do
      allow(Pulsedeck::EventStream).to receive(:new).and_wrap_original do |original, **args|
        original.call(**args).tap { |stream| allow(stream).to receive(:sleep).and_raise(StopIteration) }
      end
      get '/events'
      expect(last_response.body).to start_with("event: style\ndata: ").and include("\n\ndata: {")
    end

    it 'ends the stream when the stylesheet is not readable' do
      allow_any_instance_of(Pulsedeck::Stylesheet).to receive(:version).and_return(nil) # rubocop:disable RSpec/AnyInstance
      get '/events'
      expect(last_response.body).to be_empty
    end
  end

  describe 'without a stylesheet in the config' do
    it 'has no stylesheet link', :aggregate_failures do
      get '/'
      expect(last_response.body).not_to include('stylesheet.css')
    end

    it 'returns 404 for /stylesheet.css' do
      get '/stylesheet.css'
      expect(last_response.status).to eq(404)
    end
  end

  describe 'GET /vendor/chart.umd.min.js' do
    before { get '/vendor/chart.umd.min.js' }

    it 'serves the vendored Chart.js file', :aggregate_failures do
      expect(last_response.status).to eq(200)
      expect(last_response.content_type).to include('javascript')
    end
  end

  describe 'GET /js/events.js' do
    before { get '/js/events.js' }

    it 'serves the event stream script', :aggregate_failures do
      expect(last_response.status).to eq(200)
      expect(last_response.body).to include("EventSource('/events')", 'location.reload()', 'pulsedeck:values',
                                            "addEventListener('style'", 'pulsedeck:style')
      expect(last_response.body).not_to include('fetch(')
    end
  end

  describe 'GET /js/graphs.js' do
    before { get '/js/graphs.js' }

    it 'serves the graph script', :aggregate_failures do
      expect(last_response.status).to eq(200)
      expect(last_response.body).to include(
        'new Chart(', 'data-graph', 'minMaxLabels', 'pulsedeck:values', 'getComputedStyle', '--pd-graph-line',
        'pulsedeck:style'
      )
    end
  end

  it 'returns 404 for an unknown path' do
    get '/nope'
    expect(last_response.status).to eq(404)
  end
end
