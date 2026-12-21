# frozen_string_literal: true

require_relative "packifier/version"

# Proposes Packwerk module boundaries for a Rails monolith.
module Packifier
  class Error < StandardError; end
end

require_relative "packifier/cli"
