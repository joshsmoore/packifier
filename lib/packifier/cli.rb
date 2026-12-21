# frozen_string_literal: true

require "optparse"
require_relative "cli/analyze"

module Packifier
  # Dispatches the first argument to a command. Returns an exit status and
  # never calls exit itself, so specs can run it in-process.
  class CLI
    EX_USAGE = 64
    COMMANDS = { "analyze" => CLI::Analyze }.freeze

    USAGE = <<~TEXT.freeze
      Usage: packifier COMMAND [options]

      Commands: #{COMMANDS.keys.join(', ')}

      Options:
          -v, --version    Print the version
          -h, --help       Show this help

      Run 'packifier COMMAND --help' for a command's options.
    TEXT

    def self.start(argv, out: $stdout, err: $stderr)
      new(out: out, err: err).run(argv)
    end

    def initialize(out:, err:)
      @out = out
      @err = err
    end

    def run(argv)
      command, *rest = argv
      case command
      when nil, "-h", "--help" then print_usage
      when "-v", "--version" then print_version
      else dispatch(command, rest)
      end
    end

    private

    def print_usage
      @out.print USAGE
      0
    end

    def print_version
      @out.puts "packifier #{VERSION}"
      0
    end

    def dispatch(command, rest)
      klass = COMMANDS[command]
      return klass.new(out: @out, err: @err).run(rest) if klass

      @err.puts "packifier: unknown command '#{command}'"
      @err.print USAGE
      EX_USAGE
    end
  end
end
