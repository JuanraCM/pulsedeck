# typed: strict
# frozen_string_literal: true

module Pulsedeck
  # A user CSS file. The page loads it after the default CSS.
  class Stylesheet
    extend T::Sig

    # The absolute path of the file.
    sig { returns(String) }
    attr_reader :path

    sig { params(path: String).void }
    def initialize(path)
      @path = path
    end

    # Raises SystemCallError when the file cannot be read.
    sig { returns(String) }
    def read
      File.read(path)
    end

    # A string that changes when the file changes, or nil when the file is missing or not readable.
    sig { returns(T.nilable(String)) }
    def version
      return nil unless File.file?(path) && File.readable?(path)

      File.mtime(path).strftime('%s%N')
    rescue SystemCallError
      nil
    end
  end
end
