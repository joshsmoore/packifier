# frozen_string_literal: true

require "open3"
require "rbconfig"
require "packifier"

# Helpers for specs that run the real executable or inspect the repo.
module RepoHelpers
  REPO_ROOT = File.expand_path("..", __dir__)

  def repo_root = REPO_ROOT

  # Runs exe/packifier with the current Ruby, never the shebang, so a stray
  # system Ruby on PATH can't run it. Bundler comes from `bundle exec rspec`.
  def run_cli(*)
    Open3.capture3(RbConfig.ruby, "exe/packifier", *, chdir: REPO_ROOT)
  end
end

RSpec.configure do |config|
  config.include RepoHelpers
  config.disable_monkey_patching!
  config.order = :random
  Kernel.srand config.seed
  config.expect_with(:rspec) { |c| c.syntax = :expect }
end
