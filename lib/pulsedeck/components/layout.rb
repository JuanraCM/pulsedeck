# typed: true
# frozen_string_literal: true

module Pulsedeck
  module Components
    # typed: true because the Phlex HTML DSL is generated at runtime.
    class Layout < Phlex::HTML
      extend T::Sig

      # refresh: seconds after which the browser reloads the page. Nil means never.
      # stylesheet: the user stylesheet. The page links it after the default CSS.
      sig { params(refresh: T.nilable(Integer), stylesheet: T.nilable(Stylesheet)).void }
      def initialize(refresh: nil, stylesheet: nil)
        @refresh = refresh
        @stylesheet = stylesheet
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
        link(rel: 'stylesheet', href: Assets.url('/css/default.css'))
        stylesheet_tag
      end

      sig { void }
      def stylesheet_tag
        return unless @stylesheet

        link(rel: 'stylesheet', href: "/stylesheet.css?v=#{@stylesheet.version}", data: { stylesheet: true })
      end

      # Phlex marks http-equiv as unsafe, so the value is given as `safe`. It is a fixed string.
      sig { void }
      def refresh_tag
        meta('http-equiv': safe('refresh'), content: @refresh.to_s) if @refresh
      end
    end
  end
end
