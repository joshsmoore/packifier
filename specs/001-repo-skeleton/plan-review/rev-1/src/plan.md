# 001 Repo skeleton: plan

Issue: #1. One branch, one PR. Review happens twice. The profile's **Architecture review** tools are `none`, so you review the diff and this plan's layer list: once on the skeleton commit (architecture), and once on the PR. The full suite and lint (the profile has no separate quality gate) must be green before every push.

Stop A: review (adds `Packifier::CLI`, `Packifier::CLI::Analyze` and `Packifier::VERSION`)
Estimated size: ~430 reviewable lines (lockfiles excluded). That's under the SKELETON warning line of ~4,000. The profile's 300/400 phase sizes apply to phased lanes only.
Plan revision: 1 (the review page: `plan-review/index.html`, published as the feature's plan artifact)

Use cases: `acceptance.feature` (the acceptance contract). Diagrams, code design and the acceptance coverage table: `design.md`. Open questions: `questions.md`.

## Verified facts this plan rests on
- The repo holds only `CLAUDE.md`, `README.md`, `docs/{backlog,design,fixture-app}.md` and the uncommitted `.claude/pipeline.md` (`git ls-files`, `ls`). There's no Ruby, Python, CI or `.gitignore` yet, so nothing existing can break.
- One commit on `main` (`be7686a first commit`). The repo is public (`gh api repos/joshsmoore/packifier`), so GitHub Actions minutes are free.
- CLAUDE.md fixes Ruby >= 3.3 with Prism, Python >= 3.12 with uv, RSpec, RuboCop, pytest and ruff. It also says the `lab/` is not shipped to users, and `corpus/` is gitignored.
- `.claude/pipeline.md` already names the commands this story must make true: `bundle exec rspec`, `bundle exec rubocop`, and `uv run pytest` / `ruff check` / `ruff format --check` run in `lab/`. It also names `spec/integration/` and `lab/tests/` as the spec dirs. The gated-pipeline README asks for `specs/*/status/` in `.gitignore`.
- Local toolchain: `ruby -v` is 2.6.10 (system), and no Ruby version manager is installed (see questions.md Q3). uv is 0.11.17, with CPython 3.14.5 installed. uv downloaded 3.12 for the spike without trouble.
- **Spike result** (run during planning, in a scratch dir): with `requires-python >=3.12` pinned to 3.12, `uv sync` installed all seven deps in under 2 s, and `import networkx, igraph, leidenalg, hdbscan, numpy, pandas, yaml` succeeded. The lock resolves `hdbscan 0.8.44` with prebuilt wheels for cp312 on `macosx universal2` and `manylinux x86_64`, so CI on `ubuntu-latest` needs no C toolchain. Resolved versions: networkx 3.7, python-igraph 1.0.0, leidenalg 0.12.0, numpy 2.5.5, pandas 3.1.2, pyyaml 6.0.5, scikit-learn 1.10.0 (pulled in by hdbscan).

## Preconditions for `/build-feature`
- `ruby -v` reports >= 3.3 and `bundle -v` reports >= 2.5, from a manager that reads `.ruby-version` (mise recommended; see questions.md Q3). The build checks this before commit 1 and stops if it fails. A keg-only `brew install ruby@3.3` alone leaves system Ruby 2.6 and Bundler 1.17 on PATH, which would write a broken lockfile.

## Architecture (the skeleton commit)
Inner layers first, matching the profile's layering policy. Only the CLI layer exists after this story.

| Layer | Class | Job |
|---|---|---|
| (root) | `Packifier`, `Packifier::Error` | Namespace, base error |
| (root) | `Packifier::VERSION` | `"0.1.0"` |
| CLI | `Packifier::CLI` | Dispatch, version, usage, exit codes |
| CLI | `Packifier::CLI::Analyze` | `analyze` options and help, "not implemented yet" stub |

Dependency rule check: the CLI names only `Packifier::VERSION` and `CLI::Analyze`. No inner layer exists yet, and nothing in `lib/` references `lab/`. The lab is a separate uv project with no Ruby coupling.

## Where the logic lives (so the quality gate sees it)
All decisions (argument dispatch, exit codes, help text) live in `Packifier::CLI` and `CLI::Analyze`. Both take `out:` and `err:` IO objects and return an Integer, so unit specs exercise them in-process. `exe/packifier` is a single line, covered by the subprocess integration specs. CI configuration has no logic of its own. A Psych-based spec checks its structure (AC-7), and the PR's own checks prove it runs.

## Failure paths and ordering
- Unknown command → usage error on stderr, exit 64, nothing on stdout (AC-3).
- Bad `analyze` option → `OptionParser::ParseError` message on stderr, exit 64.
- `analyze` with no PATH → "missing PATH" and usage on stderr, exit 64 (AC-10), so S-004 keeps the same exit codes.
- `analyze PATH` → "not implemented yet" on stderr, exit 1. It never opens, writes or stats files under PATH (AC-4, read-only principle).
- CI Ruby job: Bundler runs frozen there, so a `Gemfile.lock` without `x86_64-linux` fails `bundle install`. Commit 1 adds the platform, and AC-7's spec asserts it.
- Running the CLI in specs: always `RbConfig.ruby exe/packifier`, never the shebang, so a stray system Ruby 2.6 on PATH can't run it.
- CI: each job fails on the first failing step, and the step name identifies the tool. `uv sync --locked` fails when `uv.lock` is stale, so a dependency change can't slip in unlocked.
- Nothing runs concurrently, and there is no ordering concern.

## Design points to settle in the skeleton review
See `questions.md`. In short: OptionParser vs Thor (proposed OptionParser), CI Ruby 3.3 only vs a matrix (proposed 3.3), you install Ruby 3.3 locally (proposed), version `0.1.0`, exit 64 for usage errors.

## Spike (only if something is unknown)
Question: do hdbscan and leidenalg install on Python 3.12 without compiling? Timebox: 30 min. **Result: yes** (see Verified facts). No spike remains.

## Order of work (commits)
0. **Skeleton:** `packifier.gemspec`, `Gemfile`, `.ruby-version`, `lib/packifier.rb`, `lib/packifier/version.rb`, `lib/packifier/cli.rb` and `lib/packifier/cli/analyze.rb` with real signatures and empty bodies, `exe/packifier` (`chmod +x`, recorded as 100755), `lab/pyproject.toml`, `.gitignore` (including `.claude/logs/` and `.claude/settings.local.json` before anything under `.claude/` is staged), and a `.github/workflows/ci.yml` job outline. Commit `.claude/pipeline.md` by explicit path, never `git add .claude`. **Stop for the architecture review.**
1. Ruby tooling and packaging: `Gemfile.lock` with `bundle lock --add-platform x86_64-linux`, `Rakefile`, `.rubocop.yml` (merged glob excludes, rubocop-rspec), `.rspec`, `spec/spec_helper.rb` (the `run_cli` helper), and `spec/integration/gem_package_spec.rb` (builds with `-o` into a tmp dir; file list, excludes, Ruby requirement). Serves: AC-5, AC-9.
2. CLI behaviour: the `Packifier::CLI` and `CLI::Analyze` bodies. `spec/packifier/cli_spec.rb` has in-process unit specs for each branch of the flow, including the bad-option path. `spec/integration/cli_spec.rb` has the subprocess specs carrying `001/AC-1` to `001/AC-4` and `001/AC-10`. Serves: AC-1, AC-2, AC-3, AC-4, AC-10.
3. Python lab: `lab/.python-version`, `lab/uv.lock`, and the ruff and pytest config in `pyproject.toml` (virtual project, `pythonpath = ["."]`). `lab/tests/test_environment.py` holds `test_001_AC_6_imports_every_dependency`. Serves: AC-6.
4. Layout: `eval/README.md`, `schema/README.md` and `fixtures/README.md`. `spec/integration/repo_layout_spec.rb` (`001/AC-8`) covers the dirs, the ignores and the exe mode. Serves: AC-8.
5. CI and docs: the full `.github/workflows/ci.yml` (permissions, concurrency, `working-directory: lab`), `spec/integration/ci_workflow_spec.rb` (`001/AC-7`, including the lockfile platform), and the README "Development" section. Serves: AC-7.

Every scenario is named by exactly one commit: AC-5 and AC-9 in 1, AC-1 to AC-4 and AC-10 in 2, AC-6 in 3, AC-8 in 4, AC-7 in 5.

## Gates
- Full suite and lint green: `bundle exec rspec && (cd lab && uv run pytest)`, `bundle exec rubocop && (cd lab && uv run ruff check . && uv run ruff format --check .)`.
- Local gates: code review, test integrity, shared-surface specs (none exist yet), smoke (run `exe/packifier --version` and `analyze --help` by hand).
- Acceptance suite green: every `@AC-<n>` has a spec carrying `001/AC-<n>`, and each new one fails with the feature's code reverted.
- The PR's CI checks are green (AC-7).

## Prod steps
None. Nothing deploys and nothing is published. After merge, check that the `ci` workflow ran green on `main`, and consider making its checks required on `main` in branch protection (your call, through GitHub settings).

Prod contracts check: none touched. No graph or proposal format (S-003). No collector or ordering logic, so determinism doesn't apply beyond fixed help text. Nothing writes or shells out at runtime, so the read-only and no-network rules hold. AC-4 proves the stub writes nothing. (The specs that call `git` and `gem build` run in the test harness, not in the tool.) No package.yml output, no LLM step, no eval change, and no corpus fetching (S-007).

## Out of scope
- Collectors, the graph format, `bin/corpus`, eval scripts and the fixture app: S-002 to S-009 (issues #2 to #9 already exist).
- `propose`, `report` and `score` commands: added by the stories that implement them (#8, #10, #11).
- Checking the RubyGems name and publishing: out of scope by CLAUDE.md. Tracked by CLAUDE.md's own note, so no new issue.
- Installing a Ruby version manager on the maintainer's machine: questions.md Q3. It's a local setup step, not repo work, so no issue.
