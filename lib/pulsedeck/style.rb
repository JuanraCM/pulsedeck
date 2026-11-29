# typed: strict
# frozen_string_literal: true

module Pulsedeck
  # The page style: the default CSS file, then the optional user CSS file.
  class Style
    extend T::Sig

    DEFAULT_PATH = T.let(File.join(Assets::ROOT, 'css', 'default.css'), String)

    # The absolute path of the user file, or nil when there is none.
    sig { returns(T.nilable(String)) }
    attr_reader :custom

    sig { params(custom: T.nilable(String)).void }
    def initialize(custom: nil)
      @custom = custom
    end

    # Without a user file: the default CSS.
    # With a user file: an @import of the default CSS, then the user CSS. The @import comes first,
    # so the user CSS can also start with @import rules (for example, for web fonts).
    # Raises SystemCallError when a file cannot be read.
    sig { returns(String) }
    def read
      path = custom
      return File.read(DEFAULT_PATH) unless path

      "@import url(\"#{Assets.url('/css/default.css')}\");\n#{File.read(path)}"
    end

    # A digest of the CSS content, or nil when a file is missing or not readable.
    sig { returns(T.nilable(String)) }
    def version
      Assets.fingerprint(read)
    rescue SystemCallError
      nil
    end

    # The URL of the CSS for the page. Without a user file, it is the static default file.
    sig { returns(String) }
    def url
      return Assets.url('/css/default.css') unless custom

      "/style.css?v=#{version}"
    end
  end
end
