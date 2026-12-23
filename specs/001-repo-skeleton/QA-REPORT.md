# QA Report: 001-repo-skeleton

- Feature: Repo skeleton (S-001)
- Issue: joshsmoore/packifier#1 (SKELETON lane, PR #13)
- Branch: `feature/001-repo-skeleton` @ `06ba8a2` (clean, equal to origin and to PR #13's head)
- Default branch: `main`
- Run note: feature-level acceptance QA by qa-runner. The contract is `acceptance.feature` (plan rev 3). It matches the issue's `gated-pipeline:acceptance` block exactly, so the plan has not drifted. This is a CLI gem plus a Python lab with no app or browser, and the profile's **Boot** is `none`. Each scenario was therefore driven live by running its When steps in a terminal with the scenario's literal values. The evidence is text only; there are no screenshots.

## Acceptance results

| ID | Name | Pri | Proving spec | Spec result | Live drive | Observed outcome | Evidence (in comment) |
|---|---|---|---|---|---|---|---|
| AC-1 | The CLI prints its version | P1 | `spec/integration/cli_spec.rb` "001/AC-1: prints the version" | PASS | PASS | `bundle exec exe/packifier --version` gives stdout `packifier 0.1.0\n` (16 bytes, checked with `od -c`) and exit 0 | `--version` output block |
| AC-2 | The analyze command prints its help | P1 | `cli_spec.rb` "001/AC-2: prints analyze help" | PASS | PASS | stdout starts with `Usage: packifier analyze [options] PATH`, includes `--only`, exit 0 | `analyze --help` output block |
| AC-3 | An unknown command is refused with the list of commands | P2 | `cli_spec.rb` "001/AC-3: refuses an unknown command" | PASS | PASS | stderr has `packifier: unknown command 'frobnicate'` and `Commands: analyze`, stdout is 0 bytes, exit 64 | `frobnicate` output block |
| AC-4 | The analyze stub says it is not implemented and writes nothing | P3 | `cli_spec.rb` "001/AC-4 … leaves the directory unchanged" | PASS | PASS | On a temp copy of a directory holding one file (`app.rb`), stderr says `packifier analyze: not implemented yet` and exit is 1. The file list and sha256 match before and after, and the repo's `git status` stays clean | `analyze <tmp>/copy` block |
| AC-10 | Analyze without a PATH is a usage error | P3 | `cli_spec.rb` "001/AC-10" | PASS | PASS | stderr has `packifier analyze: missing PATH` and the usage line, exit 64 | `analyze` (no PATH) block |
| AC-5 | The Ruby suite and lint pass | P1 | No spec, by the approved design (design.md "AC-5": the CI `ruby` job, read with `gh pr checks`) | PASS (CI `ruby` job) | PASS | `ruby -v` gives 3.3.14. `bundle exec rspec`: 51 examples, 0 failures, exit 0. `bundle exec rubocop`: 15 files, no offenses detected, exit 0. `gh pr checks 13`: `ruby` pass | rspec/rubocop and `gh pr checks` blocks |
| AC-6 | The Python lab installs, tests and lints on Python 3.12 | P1 | `lab/tests/test_environment.py` (7 import params and `runs_on_python_3_12`) | PASS (8/8) | PASS | In `lab/`: `uv sync --locked` exit 0, Python 3.12.13, `uv run pytest` 8 passed, `ruff check .` and `ruff format --check .` exit 0. CI `python` pass covers the sync and ruff steps, as the design specifies | `lab/` block |
| AC-7 | CI runs all four tools on every pull request and push to main | P1 | `spec/integration/ci_workflow_spec.rb` (6 examples) | PASS | PASS | ci.yml triggers on `pull_request` and on `push` to `[main]`. The ruby job runs rspec and rubocop; the python job runs the four uv commands with `working-directory: lab`. `Gemfile.lock` PLATFORMS includes `x86_64-linux`. `gh pr checks 13` shows `python` and `ruby` both pass at head 06ba8a2 | `gh pr checks 13` block |
| AC-8 | The project layout exists and corpus clones are ignored | P2 | `spec/integration/repo_layout_spec.rb` (14 examples) | PASS | PASS | All 8 directories have tracked files. All 5 `git check-ignore` paths exit 0. `git ls-files -s exe/packifier` gives `100755` | check-ignore / ls-files block |
| AC-9 | The gem package ships the CLI and leaves the lab out | P2 | `spec/integration/gem_package_spec.rb` (4 examples) | PASS | PASS | `gem build packifier.gemspec -o <tmp>/…` writes `packifier-0.1.0.gem` (into a temp dir, never the repo). Its files are README.md, exe/packifier, and lib/packifier{.rb,/cli.rb,/cli/analyze.rb,/version.rb}, with none under an excluded prefix. `required_ruby_version` is `>= 3.3` | gem build block |

Acceptance spec run (the profile's **Specs → Run acceptance specs** on `spec/integration/{cli,ci_workflow,repo_layout,gem_package}_spec.rb` and `lab/tests/test_environment.py`): RSpec 29 examples, 0 failures; pytest 8 passed.

Critical-flow scenarios: **Analyze the fixture** and **Fixture traps** are N/A. `fixtures/shopfront` and `expected.yml` don't exist until S-002, and this feature doesn't touch either flow.

### How AC-5 was verified
The approved design (design.md, test table row AC-5) gives AC-5 no spec on purpose, because a spec cannot meaningfully run its own suite. Three things prove it instead:
1. `gh pr checks 13`: the `ruby` job (`bundle exec rspec`, `bundle exec rubocop` on ubuntu-latest) passes at head `06ba8a2`, the same commit as local HEAD.
2. A local `bundle exec rspec`: 51 examples, 0 failures, exit 0.
3. A local `bundle exec rubocop`: "no offenses detected", exit 0, on Ruby 3.3.14.

`plan-review --find-specs` lists AC-5 as `missing`. That is expected under the approved design, so it is not counted as a blocker.

## Evidence

https://github.com/joshsmoore/packifier/issues/1#issuecomment-7899418697

## Coverage gaps

No blocking gaps. Each spec was read against its Gherkin, and every `Then` is asserted at the strength the step names.

Advisory only:
- AC-1/2/3/10 specs run `RbConfig.ruby exe/packifier` inside the `bundle exec rspec` process's Bundler environment, not the literal `bundle exec exe/packifier`. The design chose this on purpose, to avoid a stray system Ruby. The live drive covered the literal form and it passed.
- AC-6's `uv sync --locked`, `ruff check` and `ruff format --check` steps, and AC-7's "checks on this PR are green", have no spec by design. CI and `gh pr checks` cover them, and the live drive confirmed them.
- Critical flows: none touched. No spec named by a critical flow is due yet (S-002).

## Known-red / flaky

None. The profile lists no known flakes, and every run was green on the first attempt.

## Out-of-scope observations (non-blocking)

- `gem build` warns that `licenses is empty`. Licensing is out of scope for now per CLAUDE.md.
- `packifier --bogus` is reported as `unknown command '--bogus'` rather than as an unknown option. This is cosmetic; the exit code is 64, which is correct.
- `packifier analyze` accepts a PATH that doesn't exist and any `--only` value, and replies "not implemented yet" (exit 1). This is expected for a stub, but the PATH and `--only` checks should arrive with the real collector (S-002+).
- The literal AC-9 step `gem build packifier.gemspec` (without `-o`) would write the gem into the repo root. It is ignored by `.gitignore`'s `*.gem` rule, so it is harmless.

## Verdict

**READY**

All 9 spec-backed `@AC` scenarios have a full-stack spec that passed. AC-5 is proved per the approved design. All 10 scenarios passed their live drive, no critical flow is touched, and no blocker was found.
