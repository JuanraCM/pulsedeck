# typed: strict
# frozen_string_literal: true

module Pulsedeck
  # Rack body for a Server-Sent Events stream. Each interval it sends one message with the value of every provider.
  # It ends when the stale callable returns true.
  # When style_version returns a value that is new, it sends a "style" event before the data message.
  # It is not an Array, so Puma writes each message to the socket at once.
  class EventStream
    extend T::Sig

    sig do
      params(providers: T::Array[Providers::Base], interval: Numeric, stale: T.proc.returns(T::Boolean),
             style_version: T.proc.returns(T.nilable(String))).void
    end
    def initialize(providers:, interval:, stale:, style_version: -> {})
      @providers = providers
      @interval = interval
      @stale = stale
      @style_version = style_version
      @sent_style = T.let(nil, T.nilable(String))
    end

    sig { params(block: T.proc.params(frame: String).void).void }
    def each(&block)
      loop do
        break if @stale.call

        style = @style_version.call
        if style && style != @sent_style
          block.call("event: style\ndata: #{style}\n\n")
          @sent_style = style
        end
        block.call(frame)
        sleep(@interval)
      end
    end

    private

    sig { returns(String) }
    def frame
      "data: #{JSON.generate(@providers.to_h { |provider| [provider.id, provider.value] })}\n\n"
    end
  end
end
