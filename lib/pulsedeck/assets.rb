# typed: strict
# frozen_string_literal: true

module Pulsedeck
  # URLs for the files in public/. Each URL has a digest of the file content,
  # so a browser fetches the file again when the content changes.
  module Assets
    extend T::Sig

    ROOT = T.let(File.expand_path('../../public', __dir__), String)

    sig { params(path: String, root: String).returns(String) }
    def self.url(path, root = ROOT)
      "#{path}?v=#{Digest::SHA256.file(File.join(root, path)).hexdigest[0, 12]}"
    end
  end
end
