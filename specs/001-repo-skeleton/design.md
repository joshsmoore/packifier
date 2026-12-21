# 001 Repo skeleton: design

## Flows

### Running the CLI

```mermaid
flowchart TD
  A["exe/packifier ARGV"] --> B["Packifier::CLI.start(argv)"]
  B --> C{first arg}
  C -- "--version / -v" --> V["stdout: packifier 0.1.0<br/>exit 0"]
  C -- "--help / -h / none" --> H["stdout: top-level usage<br/>exit 0"]
  C -- "analyze" --> D{analyze args}
  D -- "--help / -h" --> AH["stdout: Usage: packifier analyze [options] PATH<br/>exit 0"]
  D -- "bad option" --> AE["stderr: packifier analyze: invalid option<br/>exit 64"]
  D -- "no PATH" --> AM["stderr: packifier analyze: missing PATH + usage<br/>exit 64"]
  D -- "PATH" --> AN["stderr: packifier analyze: not implemented yet<br/>exit 1, nothing read or written"]
  C -- "anything else" --> U["stderr: unknown command 'x'<br/>Commands: analyze<br/>exit 64"]
```

### CI on a pull request

```mermaid
flowchart LR
  PR["push to main / pull_request"] --> R["job: ruby<br/>setup-ruby from .ruby-version (bundler-cache)"]
  PR --> P["job: python<br/>setup-uv, working-directory: lab"]
  R --> R1["bundle exec rspec"] --> R2["bundle exec rubocop"]
  P --> P1["uv sync --locked"] --> P2["uv run pytest"] --> P3["uv run ruff check ."] --> P4["uv run ruff format --check ."]
  R2 --> G{"all green?"}
  P4 --> G
  G -- yes --> OK["PR mergeable"]
  G -- "any step fails<br/>(incl. lockfile missing x86_64-linux,<br/>stale uv.lock)" --> F["job red, PR blocked<br/>(the failing step's name says which tool)"]
```

## Code design

Layering (profile): graph format → collectors → clustering/proposal/metrics/writers → report → CLI.
This story adds only the outermost layer (the CLI) and the version constant. Nothing inner exists yet, so the CLI has nothing to call.
The CLI depends on `Packifier::VERSION` only.

| Layer | Class / file | Job | Serves |
|---|---|---|---|
| (root) | `Packifier` (`lib/packifier.rb`) | Namespace; requires `version` and `cli`. Defines `Packifier::Error`. | AC-1 |
| (root) | `Packifier::VERSION` (`lib/packifier/version.rb`) | `"0.1.0"`, read by the gemspec and the CLI. | AC-1, AC-9 |
| CLI | `Packifier::CLI` (`lib/packifier/cli.rb`) | Dispatches the first argument to a command, prints version and usage, and maps errors to exit codes. stdlib `OptionParser`, no runtime gem dependencies. | AC-1..3 |
| CLI | `Packifier::CLI::Analyze` (`lib/packifier/cli/analyze.rb`) | Parses `analyze` options (`--only`, `-o/--output`, `--help`) and requires PATH, then reports "not implemented yet". S-004 replaces the body. | AC-2, AC-4, AC-10 |
| exe | `exe/packifier` (mode 100755) | `exit Packifier::CLI.start(ARGV)`. No `$LOAD_PATH` changes: it runs under Bundler or as an installed gem. | AC-1..4, AC-10 |

Public signatures:

```ruby
module Packifier
  VERSION = "0.1.0"
  class Error < StandardError; end
end

module Packifier
  class CLI
    EX_USAGE = 64
    COMMANDS = { "analyze" => CLI::Analyze }.freeze

    # Returns the process exit status. Never calls exit itself, so specs can call it in-process.
    def self.start(argv, out: $stdout, err: $stderr) -> Integer
    def initialize(out:, err:)
    def run(argv) -> Integer
  end

  class CLI::Analyze
    def initialize(out:, err:)
    # --help => 0; bad option or no PATH => 64; PATH given => "not implemented yet", 1
    def run(argv) -> Integer
  end
end
```

Option set for `analyze --help` (only the text exists in this story; the behaviour arrives in S-004 to S-007):

```
Usage: packifier analyze [options] PATH
    --only COLLECTORS     Comma-separated collectors to run (static,data,history)
    -o, --output FILE     Where to write the graph JSON (default: stdout)
    -h, --help            Show this help
```

Python lab: not shipped. Ruby never imports it, per the layering policy. Its layout follows `docs/design.md` and the profile, which name `lab/graph.py`. The lab is a **virtual uv project** (no `[build-system]`, nothing to build or install). Modules sit flat in `lab/` and tests import them through pytest's `pythonpath = ["."]`, so S-003's `lab/graph.py` is imported as `graph`.

| File | Job | Serves |
|---|---|---|
| `lab/pyproject.toml` | uv project `packifier-lab`, `requires-python = ">=3.12"`, the seven runtime deps, a dev group with `pytest` and `ruff`. Ruff config (target py312), and pytest config (`testpaths = ["tests"]`, `pythonpath = ["."]`). | AC-6 |
| `lab/.python-version` | `3.12` | AC-6 |
| `lab/uv.lock` | Committed lockfile (generated). | AC-6 |
| `lab/tests/test_environment.py` | Imports every dependency and asserts `sys.version_info[:2] == (3, 12)`. | AC-6 |

Repo files:

| File | Job | Serves |
|---|---|---|
| `packifier.gemspec` | Name, version from `Packifier::VERSION`, `required_ruby_version >= 3.3`, `bindir "exe"`, `metadata["rubygems_mfa_required"] = "true"`. `files` comes from `Dir.chdir(__dir__) { git ls-files -z }`, filtered to `lib/`, `exe/` and `README.md`, so it loads from any cwd. No runtime dependencies yet. | AC-9 |
| `Gemfile`, `Gemfile.lock` | `gemspec`; dev group with `rspec`, `rubocop`, `rubocop-rspec` and `rake`. The lockfile is committed, with PLATFORMS including `x86_64-linux` (`bundle lock --add-platform x86_64-linux`) so CI's frozen install accepts it. | AC-5, AC-7 |
| `.ruby-version` | The full latest 3.3 patch version at build time (for example `3.3.x`), which works with setup-ruby, mise, rbenv and chruby. | AC-5 |
| `Rakefile` | `default: [:spec, :rubocop]` | AC-5 |
| `.rubocop.yml` | `TargetRubyVersion: 3.3`, `NewCops: enable`, `plugins: [rubocop-rspec]`. `inherit_mode: { merge: [Exclude] }` with glob excludes `lab/**/*`, `corpus/**/*`, `fixtures/**/*`, `specs/**/*`, `.claude/**/*`, keeping RuboCop's default `vendor/**/*`, `tmp/**/*`. Integration specs are described by strings, so `RSpec/DescribeClass` is off for `spec/integration/**`. | AC-5 |
| `.rspec`, `spec/spec_helper.rb` | Standard RSpec setup: random order, with the seed printed. A `run_cli(*args)` helper uses `Open3.capture3(RbConfig.ruby, "exe/packifier", *args, chdir: repo_root)`, so specs never depend on the shebang or on which `ruby` is on PATH. They inherit Bundler from `bundle exec rspec` (`RUBYOPT=-rbundler/setup`). | AC-1..4, AC-10 |
| `.gitignore` | `corpus/`, `tmp/`, `.claude/worktrees/`, `.claude/logs/`, `.claude/settings.local.json`, `specs/*/status/`, `*.gem`, `.bundle/`, `vendor/bundle/`, `lab/.venv/`, `.pytest_cache/`, `.ruff_cache/`, `__pycache__/`, `.DS_Store`. | AC-8 |
| `eval/README.md`, `schema/README.md`, `fixtures/README.md` | One paragraph each: what goes there and which story fills it (so git tracks the dirs). | AC-8 |
| `.github/workflows/ci.yml` | Triggers on `push` to `main` and on `pull_request`. Has `permissions: contents: read` and `concurrency` with cancel-in-progress. Two jobs: `ruby` runs rspec and rubocop; `python` runs `uv sync --locked`, pytest, `ruff check .` and `ruff format --check .`, with `defaults.run.working-directory: lab`. Actions are pinned to major tags. | AC-7 |
| `README.md` | A new "Development" section: Ruby 3.3 (via mise or another manager that reads `.ruby-version`), uv, and the four commands. | docs |

## Acceptance coverage

| Scenario | Spec that proves it | Commit |
|---|---|---|
| AC-1 | `spec/integration/cli_spec.rb` "001/AC-1: prints the version". Runs `run_cli("--version")` and asserts stdout and the exit status. | 2 |
| AC-2 | `spec/integration/cli_spec.rb` "001/AC-2: prints analyze help" | 2 |
| AC-3 | `spec/integration/cli_spec.rb` "001/AC-3: refuses an unknown command" | 2 |
| AC-4 | `spec/integration/cli_spec.rb` "001/AC-4: analyze stub writes nothing". Snapshots a temp dir as path→SHA256 before and after the run. | 2 |
| AC-10 | `spec/integration/cli_spec.rb` "001/AC-10: analyze without PATH is a usage error" | 2 |
| AC-5 | The CI `ruby` job, read by QA with `gh pr checks`. A spec can't meaningfully run its own suite, and the lint gate already runs rubocop on every push. Locally, it's the profile's full-suite and lint commands. | 1 |
| AC-6 | `lab/tests/test_environment.py` `test_001_AC_6_imports_every_dependency` (imports and Python 3.12). The `uv sync --locked`, ruff check and ruff format steps are proved by the CI `python` job. | 3 |
| AC-7 | `spec/integration/ci_workflow_spec.rb` "001/AC-7: CI runs every tool". Loads `ci.yml` with Psych and asserts the triggers, `working-directory: lab` and all six commands. It also asserts that `Gemfile.lock` PLATFORMS includes `x86_64-linux`. QA observes "checks are green on the PR" with `gh pr checks`, because a spec can't observe its own PR. | 5 |
| AC-8 | `spec/integration/repo_layout_spec.rb` "001/AC-8: layout and ignores". Runs `git ls-files` for each dir, `git check-ignore` for each path, and checks `exe/packifier` has mode 100755 in `git ls-files -s`. | 4 |
| AC-9 | `spec/integration/gem_package_spec.rb` "001/AC-9: gem ships the CLI only". Runs `gem build packifier.gemspec -o <tmpdir>/packifier.gem` in a subprocess from the repo root (no `Dir.chdir` in-process), reads the file list with `Gem::Package`, and asserts the includes, the excludes and `required_ruby_version`. `files` comes from `git ls-files`, so new files must be staged first: the build commits them before running it. | 1 |
