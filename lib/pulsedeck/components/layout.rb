# typed: true
# frozen_string_literal: true

module Pulsedeck
  module Components
    # typed: true because the Phlex HTML DSL is generated at runtime.
    class Layout < Phlex::HTML
      extend T::Sig

      # style: the page style. The page links its CSS.
      # refresh: seconds after which the browser reloads the page. Nil means never.
      sig { params(style: Style, refresh: T.nilable(Integer)).void }
      def initialize(style:, refresh: nil)
        @style = style
        @refresh = refresh
        super()
      end

      sig { params(block: T.proc.void).void }
      def view_template(&block)
        doctype
        html do
          head { head_tags }
          body(&block)
        end
      end

      private

      sig { void }
      def head_tags
        meta(charset: 'utf-8')
        refresh_tag
        meta(name: 'viewport', content: 'width=device-width, initial-scale=1')
        title { 'Pulsedeck' }
        link(rel: 'stylesheet', href: @style.url)
      end

      # Phlex marks http-equiv as unsafe, so the value is given as `safe`. It is a fixed string.
      sig { void }
      def refresh_tag
        meta('http-equiv': safe('refresh'), content: @refresh.to_s) if @refresh
      end
    end
  end
end
