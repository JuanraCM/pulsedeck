# typed: true
# frozen_string_literal: true

module Pulsedeck
  # typed: true because the Sinatra route DSL (`get`) is not fully typed.
  class App < Sinatra::Base
    extend T::Sig

    UPDATE_INTERVAL = 1.0

    set :public_folder, Assets::ROOT

    error Config::Error do
      T.bind(self, Pulsedeck::App)
      status 500
      content_type 'text/html'
      Views::ConfigError.new(message: T.cast(env['sinatra.error'], Config::Error).message).call
    end

    get '/' do
      T.bind(self, Pulsedeck::App)
      content_type 'text/html'
      cache_control :no_cache
      Config.load.call
    end

    get '/style.css' do
      T.bind(self, Pulsedeck::App)
      content_type 'text/css'
      cache_control :no_cache
      Config.load.style.read
    end

    get '/events' do
      T.bind(self, Pulsedeck::App)
      version = Config.version
      dashboard = Config.load
      style = dashboard.style
      style_version = style.version
      stale = -> { Config.version != version || style.version != style_version }
      [200, { 'content-type' => 'text/event-stream', 'cache-control' => 'no-cache' },
       EventStream.new(providers: dashboard.providers, interval: UPDATE_INTERVAL, stale: stale)]
    end
  end
end
