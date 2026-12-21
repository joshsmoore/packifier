# frozen_string_literal: true

require "optparse"

module Packifier
  class CLI
    # `packifier analyze [options] PATH`. A stub until S-004 adds the collectors:
    # it parses its options and PATH, and never touches the files under PATH.
    class Analyze
      EX_FAILURE = 1

      def initialize(out:, err:)
        @out = out
        @err = err
        @help = false
        @options = {}
      end

      # --help => 0; bad option or no PATH => 64; PATH given => "not implemented yet", 1
      def run(argv)
        paths = parser.parse(argv)
        return show_help if @help
        return usage_error("missing PATH") if paths.empty?
        return usage_error("expected one PATH, got #{paths.size}") if paths.size > 1

        @err.puts "packifier analyze: not implemented yet"
        EX_FAILURE
      rescue OptionParser::ParseError => e
        usage_error(e.message)
      end

      private

      def show_help
        @out.print parser.help
        0
      end

      def usage_error(message)
        @err.puts "packifier analyze: #{message}"
        @err.print parser.help
        EX_USAGE
      end

      def parser
        @parser ||= OptionParser.new("Usage: packifier analyze [options] PATH") do |opts|
          define_options(opts)
          remove_exiting_builtins(opts)
        end
      end

      def define_options(opts)
        opts.on("--only COLLECTORS", "Comma-separated collectors to run (static,data,history)") do |value|
          @options[:only] = value
        end
        opts.on("-o", "--output FILE", "Where to write the graph JSON (default: stdout)") do |value|
          @options[:output] = value
        end
        opts.on("-h", "--help", "Show this help") { @help = true }
      end

      # OptionParser adds --version and shell-completion options that call exit
      # or abort on their own. Removing them keeps every outcome an exit status.
      def remove_exiting_builtins(opts)
        opts.base.long.delete_if { |name, _| name == "version" || name.include?("completion") }
      end
    end
  end
end
