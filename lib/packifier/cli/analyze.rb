# frozen_string_literal: true

require "optparse"

module Packifier
  class CLI
    # `packifier analyze [options] PATH`. A stub until S-004 adds the collectors.
    class Analyze
      def initialize(out:, err:)
        @out = out
        @err = err
      end

      # --help => 0; bad option or no PATH => 64; PATH given => "not implemented yet", 1
      def run(argv); end
    end
  end
end
