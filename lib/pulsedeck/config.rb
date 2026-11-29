# typed: strict
# frozen_string_literal: true

module Pulsedeck
  # Builds the dashboard from the YAML config file.
  module Config
    extend T::Sig

    # Raised when the config file is not valid. The message starts with the file path.
    class Error < StandardError; end

    DEFAULT = T.let(File.read(File.expand_path('default_config.yml', __dir__)), String)

    PROVIDERS = T.let({
      'cpu_temperature' => Providers::CpuTemperature,
      'cpu_load' => Providers::CpuLoad,
      'gpu_temperature' => Providers::GpuTemperature,
      'gpu_power' => Providers::GpuPower,
      'gpu_load' => Providers::GpuLoad,
      'ram_usage' => Providers::RamUsage,
      'vram_usage' => Providers::VramUsage
    }.freeze, T::Hash[String, T.class_of(Providers::Base)])

    sig { returns(String) }
    def self.path
      File.join(Dir.home, '.config', 'pulsedeck', 'config.yml')
    end

    # The modification time of the config file, or nil when the file does not exist.
    sig { params(path: String).returns(T.nilable(Time)) }
    def self.version(path = self.path)
      File.mtime(path)
    rescue SystemCallError
      nil
    end

    sig { params(path: String).returns(Views::Dashboard) }
    def self.load(path = self.path)
      write_default(path) unless File.exist?(path)
      build(T.let(YAML.safe_load_file(path), T.untyped), path)
    rescue Psych::SyntaxError, KeyError, TypeError, ArgumentError => e
      raise Error, "#{path}: #{e.message}"
    end

    sig { params(path: String).void }
    def self.write_default(path)
      FileUtils.mkdir_p(File.dirname(path))
      File.write(path, DEFAULT)
    end

    sig { params(data: T.untyped, config_path: String).returns(Views::Dashboard) }
    def self.build(data, config_path)
      raise TypeError, 'The file must contain a mapping' unless data.is_a?(Hash)

      grid = fetch_hash(data, 'grid')
      widgets = data.fetch('widgets')
      raise TypeError, '"widgets" must be a list' unless widgets.is_a?(Array)

      Views::Dashboard.new(columns: grid.fetch('columns'), rows: grid.fetch('rows'),
                           widgets: widgets.map { |widget| build_widget(widget) },
                           stylesheet: build_stylesheet(data['stylesheet'], config_path))
    end

    # The optional stylesheet is read once, so a missing or unreadable file is an error at once.
    sig { params(value: T.untyped, config_path: String).returns(T.nilable(Stylesheet)) }
    def self.build_stylesheet(value, config_path)
      return nil if value.nil?
      raise TypeError, '"stylesheet" must be a path' unless value.is_a?(String)

      Stylesheet.new(File.expand_path(value, File.dirname(config_path))).tap(&:read)
    rescue SystemCallError => e
      raise Error, "#{config_path}: stylesheet: #{e.message}"
    end

    sig { params(data: T::Hash[T.untyped, T.untyped], key: String).returns(T::Hash[T.untyped, T.untyped]) }
    def self.fetch_hash(data, key)
      value = data.fetch(key)
      raise TypeError, "\"#{key}\" must be a mapping" unless value.is_a?(Hash)

      value
    end

    sig { params(widget: T.untyped).returns(Components::Widget) }
    def self.build_widget(widget)
      raise TypeError, 'Each widget must be a mapping' unless widget.is_a?(Hash)

      attributes = widget.transform_keys { |key| key.to_s.to_sym }
      id = attributes.delete(:provider) { raise KeyError, 'A widget has no "provider"' }
      type = attributes.delete(:type) { 'value' }
      build_typed(type, provider_class(id).new, attributes)
    end

    sig do
      params(type: T.untyped, provider: Providers::Base, attributes: T::Hash[Symbol, T.untyped])
        .returns(Components::Widget)
    end
    def self.build_typed(type, provider, attributes)
      case type
      when 'value' then Components::ValueWidget.new(provider: provider,
                                                    placement: Placement.new(**T.unsafe(attributes)))
      when 'line_graph'
        readings = attributes.delete(:readings) { Components::LineGraphWidget::DEFAULT_READINGS }
        Components::LineGraphWidget.new(provider: provider, placement: Placement.new(**T.unsafe(attributes)),
                                        readings: readings)
      else raise ArgumentError, "Unknown widget type #{type.inspect}. Known types: value, line_graph"
      end
    end

    sig { params(id: T.untyped).returns(T.class_of(Providers::Base)) }
    def self.provider_class(id)
      PROVIDERS.fetch(id) do
        raise ArgumentError, "Unknown provider #{id.inspect}. Known providers: #{PROVIDERS.keys.join(', ')}"
      end
    end

    private_class_method :write_default, :build, :build_stylesheet, :fetch_hash, :build_widget, :build_typed,
                         :provider_class
  end
end
