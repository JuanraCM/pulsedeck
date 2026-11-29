# typed: strict
# frozen_string_literal: true

module Pulsedeck
  # URLs for the files in public/. Each URL has a digest of the file content,
  # so a browser fetches the file again when the content changes.
  module Assets
    extend T::Sig

    ROOT = T.let(File.expand_path('../../public', __dir__), String)

    # The first 12 hex chars of the SHA-256 digest of the content.
    sig { params(content: String).returns(String) }
    def self.fingerprint(content)
      Digest::SHA256.hexdigest(content).slice(0, 12).to_s
    end

    sig { params(path: String, root: String).returns(String) }
    def self.url(path, root = ROOT)
      "#{path}?v=#{fingerprint(File.binread(File.join(root, path)))}"
    end
  end
end
