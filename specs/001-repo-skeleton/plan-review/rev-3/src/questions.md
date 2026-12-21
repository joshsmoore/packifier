# 001 Repo skeleton: questions

## Open questions

1. **CLI library.** Proposed: stdlib `OptionParser` with a small hand-written dispatcher, so the gem has no runtime dependencies besides Prism (added in S-004). Alternative: Thor (or dry-cli). It gives free subcommand help but adds a runtime dependency and its own help format. If you pick it, `Packifier::CLI` becomes a `Thor` subclass and the help text in AC-2 changes to Thor's layout.
   **RESOLVED (rev 3): proposed answer accepted.** Hand-rolled with OptionParser (agreed in chat: no dependency conflicts with a host app's Thor, a thin CLI, full control of stdout and exit codes). The executable stays at `exe/packifier`, the Bundler convention for shipped executables, leaving `bin/` for dev scripts.

2. **Ruby versions in CI.** Proposed: Ruby 3.3 only (the floor in CLAUDE.md), set by `.ruby-version`. Alternative: a matrix of 3.3 and the latest stable Ruby. That catches newer-Ruby breakage early, but doubles the Ruby job.
   **RESOLVED (rev 2): Ruby 3.3 only for now.** Widen to a matrix once the tool has more features.

3. **Local Ruby.** This machine only has the system Ruby 2.6.10. No rbenv, mise, asdf or chruby is installed, and there's no Homebrew Ruby. `/build-feature` can't run the gates without Ruby 3.3+. Proposed: you install it with a manager that reads `.ruby-version` (for example `brew install mise && mise use -g ruby@3.3`) before the build starts. A keg-only `brew install ruby@3.3` isn't enough on its own, because system Ruby 2.6 stays first on PATH. The plan doesn't install toolchains on your machine. Alternative: the build installs mise itself.
   **RESOLVED (rev 2): mise.** You install it, and `/build-feature` checks `ruby -v` >= 3.3 before commit 1.

4. **Version string.** Proposed: `0.1.0`, printed as `packifier 0.1.0`. Alternative: `0.0.1` (or a `.dev` suffix), to signal pre-release more strongly. Only AC-1 and AC-9 change.
   **RESOLVED (rev 3): proposed answer accepted.**

5. **Exit status for usage errors.** Proposed: 64 (`EX_USAGE` from sysexits) for an unknown command or a bad option, and 1 for "not implemented yet" and other runtime failures. Alternative: 1 for everything. That's simpler, but scripts and the future Claude Code skill can't tell misuse apart from failure.
   **RESOLVED (rev 3): proposed answer accepted.**

6. **Lab layout.** Proposed: a virtual uv project with modules flat in `lab/` (S-003 adds `lab/graph.py`, as `docs/design.md`, the backlog and the profile already say), imported by tests through pytest's `pythonpath = ["."]`. Alternative: an installable `lab/src/packifier_lab/` package built with hatchling. That's cleaner imports, but the docs and the profile's shared-surface path (`lab/graph.py`) would need updating.
   **RESOLVED (rev 3): proposed answer accepted.**

## Suggestions

- **In this plan:** commit both lockfiles (`Gemfile.lock`, `lab/uv.lock`). Determinism is a core principle, and CI's `uv sync --locked` fails on a stale lock.
- **In this plan:** the analyze help already lists `--only` and `-o/--output`, matching the commands in `docs/backlog.md` S-004 and S-007, so later stories add behaviour without changing the documented interface.
- **Proposed for later:** check that `packifier` is free on RubyGems before the first release (CLAUDE.md asks for this). It's out of scope, because gem publishing is out of scope for now.
