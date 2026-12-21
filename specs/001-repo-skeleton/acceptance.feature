Feature: Repo skeleton
  As the Packifier maintainer I want a Ruby gem, a Python lab and CI that runs both,
  so every later story starts from a green, reproducible base.

  @AC-1 @P1 @non-ui
  Scenario: The CLI prints its version
    Given the gem's dependencies are installed with "bundle install"
    When I run "bundle exec exe/packifier --version"
    Then stdout is exactly "packifier 0.1.0" followed by a newline
    And the exit status is 0

  @AC-2 @P1 @non-ui
  Scenario: The analyze command prints its help
    When I run "bundle exec exe/packifier analyze --help"
    Then stdout starts with "Usage: packifier analyze [options] PATH"
    And stdout contains "--only"
    And the exit status is 0

  @AC-3 @P2 @non-ui
  Scenario: An unknown command is refused with the list of commands
    When I run "bundle exec exe/packifier frobnicate"
    Then stderr contains "packifier: unknown command 'frobnicate'"
    And stderr contains "Commands: analyze"
    And stdout is empty
    And the exit status is 64

  @AC-4 @P3 @non-ui
  Scenario: The analyze stub says it is not implemented and writes nothing
    Given a copy of a directory with one file in it
    When I run "bundle exec exe/packifier analyze" on that directory
    Then stderr contains "packifier analyze: not implemented yet"
    And the exit status is 1
    And the directory's files and their contents are unchanged

  @AC-10 @P3 @non-ui
  Scenario: Analyze without a PATH is a usage error
    When I run "bundle exec exe/packifier analyze"
    Then stderr contains "packifier analyze: missing PATH"
    And stderr contains "Usage: packifier analyze [options] PATH"
    And the exit status is 64

  @AC-5 @P1 @non-ui
  Scenario: The Ruby suite and lint pass
    Given "ruby -v" reports 3.3 or later
    When I run "bundle exec rspec" from the repo root
    Then it reports 0 failures and exits 0
    When I run "bundle exec rubocop" from the repo root
    Then it reports "no offenses detected" and exits 0

  @AC-6 @P1 @non-ui
  Scenario: The Python lab installs, tests and lints on Python 3.12
    When I run "uv sync --locked" in "lab/"
    Then it exits 0 and the environment's Python is 3.12
    When I run "uv run pytest" in "lab/"
    Then a test that imports networkx, igraph, leidenalg, hdbscan, numpy, pandas and yaml passes
    When I run "uv run ruff check ." and "uv run ruff format --check ." in "lab/"
    Then both exit 0

  @AC-7 @P1 @non-ui
  Scenario: CI runs all four tools on every pull request and push to main
    Given the workflow ".github/workflows/ci.yml"
    Then it triggers on "pull_request" and on "push" to "main"
    And it runs "bundle exec rspec" and "bundle exec rubocop"
    And in "lab/" it runs "uv sync --locked", "uv run pytest", "uv run ruff check ." and "uv run ruff format --check ."
    And "Gemfile.lock" lists the platform "x86_64-linux"
    And the checks on this story's pull request are all green

  @AC-8 @P2 @non-ui
  Scenario: The project layout exists and corpus clones are ignored
    Then the directories "lib/packifier", "exe", "spec", "lab", "eval", "schema", "fixtures" and "docs" are tracked by git
    And "git check-ignore corpus/mastodon/app/models/account.rb" exits 0
    And "git check-ignore specs/001-repo-skeleton/status/state/plan.json" exits 0
    And "git check-ignore .claude/worktrees/x/file" exits 0
    And "git check-ignore .claude/logs/activity.jsonl" exits 0
    And "git check-ignore .claude/settings.local.json" exits 0
    And "exe/packifier" is tracked with mode 100755

  @AC-9 @P2 @non-ui
  Scenario: The gem package ships the CLI and leaves the lab out
    When I run "gem build packifier.gemspec"
    Then "packifier-0.1.0.gem" is written
    And its file list includes "exe/packifier" and "lib/packifier/cli.rb"
    And its file list has no path under "lab/", "spec/", "fixtures/", "eval/", "corpus/" or "specs/"
    And the gemspec requires Ruby ">= 3.3"
