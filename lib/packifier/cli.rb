# frozen_string_literal: true

require "optparse"
require_relative "cli/analyze"

module Packifier
  # Dispatches the first argument to a command. Returns an exit status and
  # never calls exit itself, so specs can run it in-process.
  class CLI
    EX_USAGE = 64
    COMMANDS = { "analyze" => CLI::Analyze }.freeze

    def self.start(argv, out: $stdout, err: $stderr)
      new(out: out, err: err).run(argv)
    end

    def initialize(out:, err:)
      @out = out
      @err = err
    end

    def run(argv); end
  end
end
