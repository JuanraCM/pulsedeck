# typed: true
# frozen_string_literal: true

module Pulsedeck
  module Components
    # typed: true because the Phlex HTML DSL is generated at runtime.
    class Layout < Phlex::HTML
      extend T::Sig

      # The style options. Each name is a CSS custom property that a user stylesheet can override.
      STYLE_OPTIONS = T.let(
        {
          '--pd-font' => 'sans-serif',
          '--pd-value-font' => 'var(--pd-font)',
          '--pd-text-color' => '#eee',
          '--pd-page-background' => '#111',
          '--pd-widget-background' => '#1b1b1b',
          '--pd-widget-border' => '1px solid #444',
          '--pd-widget-radius' => '8px',
          '--pd-title-color' => '#999',
          '--pd-subtitle-color' => '#999',
          '--pd-value-color' => 'var(--pd-text-color)',
          '--pd-graph-line' => '#4fc3f7',
          '--pd-graph-fill' => 'transparent'
        }.freeze,
        T::Hash[String, String]
      )

      ROOT_CSS = [
        ':root {', '  --gap: 0.75rem;', *STYLE_OPTIONS.map { |name, default| "  #{name}: #{default};" }, '}'
      ].join("\n").freeze

      CSS = <<~CSS.freeze
        #{ROOT_CSS}
        * { box-sizing: border-box; }
        body {
          margin: 0; padding: var(--gap); height: 100vh; display: flex; flex-direction: column; overflow: hidden;
          background: var(--pd-page-background); color: var(--pd-text-color); font-family: var(--pd-font);
        }
        .grid { flex: 1; min-height: 0; display: grid; gap: var(--gap); }
        .error { margin: 0; white-space: pre-wrap; color: #f88; }
        .panel {
          display: flex; flex-direction: column; container-type: size; min-width: 0; min-height: 0; overflow: hidden; padding: var(--gap);
          background: var(--pd-widget-background); border: var(--pd-widget-border); border-radius: var(--pd-widget-radius);
        }
        .panel-title { margin: 0 0 0.5rem; font-size: 1rem; color: var(--pd-title-color); }
        .panel-body { flex: 1; min-height: 0; }
        .graph-widget { display: flex; flex-direction: column; height: 100%; }
        .graph-widget .value { font-size: clamp(1rem, 12cqmin, 3rem); }
        .graph { position: relative; flex: 1; min-height: 0; }
        .value { font-size: clamp(1rem, 22cqmin, 8rem); font-weight: bold; color: var(--pd-value-color); font-family: var(--pd-value-font); }
        .panel-body:has(> .value-fit) { display: flex; align-items: center; justify-content: center; }
        .value-fit { font-size: min(22cqw, 60cqh); line-height: 1; white-space: nowrap; }
      CSS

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
        style { raw safe(CSS) }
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
