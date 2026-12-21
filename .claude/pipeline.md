# Pipeline profile

<!--
Copied from the gated-pipeline template and filled in for Packifier.
Every command, skill and agent in gated-pipeline reads it before acting.
Keep the headings exactly as written: the pipeline looks sections up by heading.

Packifier is a CLI gem plus a Python lab, with no web app and no deploy. The
"prod contracts" below are the contracts the tool's users and its evaluation rely on.
The commands below assume the layout S-001 (#1) creates: Gemfile and RSpec at
the root, uv/pytest/ruff in `lab/`. They fail until S-001 is merged.
-->

## Project rules

- Rules file: `CLAUDE.md`
- Supporting docs the planner should read before non-trivial work: `docs/design.md`, `docs/backlog.md`, `docs/fixture-app.md`

## Commands

- Boot the dev stack: `none`
- Resolve the app's base URL: `none`
- Run a command inside the stack: `none`
- Fast verification (targeted tests): `sh -c 'rb=$(printf "%s\n" "$@" | grep "_spec\.rb$"); py=$(printf "%s\n" "$@" | grep "^lab/.*\.py$" | sed "s#^lab/##"); { [ -z "$rb" ] || bundle exec rspec $rb; } && { [ -z "$py" ] || (cd lab && uv run pytest $py); }' _ {files}`
- Full test suite: `bundle exec rspec && (cd lab && uv run pytest)`
- Lint changed files: `bundle exec rubocop && (cd lab && uv run ruff check . && uv run ruff format --check .)`
- Quality gate: `none`
- Stop the dev stack: `none`

## Prod contracts

- **Graph and proposal format**: any change to `schema/*.schema.json`, `docs/design.md` §3,
  `Packifier::Graph` serialization or `lab/graph.py` loading. The plan must update
  the schema, the docs, and both the Ruby and the Python tests together, and say
  whether existing `eval/graphs/*.json` and results files stay valid (bump the format version if not).
- **Determinism**: any change to collectors, clustering, metrics or output ordering.
  The same commit and config must give byte-identical output. The plan must name
  every source of nondeterminism it touches (hash/set ordering, time, randomness
  without a fixed seed, filesystem order, parallelism) and include a spec that runs it twice and compares the output.
- **Read-only, local-only, no telemetry**: any code that writes files, shells out
  (git, pks), or could open a network connection. The plan must show that nothing
  writes inside the analyzed repo (materialize uses a scratch copy or worktree) and that no network call is added.
- **Ecosystem compatibility**: any change to `package.yml` output, pack layout, or
  `packifier score --materialize`. The plan must show that Packwerk/pks accept the output
  without hand edits, proved by a spec that runs against the fixture.
- **LLM boundary**: any LLM step. The plan must keep the LLM to naming and explaining,
  never assigning files to packs. The step stays off by default, and its output must
  trace back to graph evidence.
- **Evaluation integrity**: any change to signals, weights, clustering or metrics.
  The plan must include an `eval/run` + `eval/compare` against the previous
  results, and record the result. No tuning by feel.
- **Corpus pins and safety**: any change to `bin/corpus`, corpus config or pinned
  SHAs. Clones need full history and stay gitignored. Never commit third-party analysis output except curated summaries.
  Never point the tool at employer code.

## Architecture review

- Skeleton review command: `none`
- PR review command: `none`
- Layering policy: inner layers first:
  1. Graph format (`schema/`, `Packifier::Graph`, `lab/graph.py`)
  2. Collectors (`Packifier::Collectors::*`: static, data, history). Each one only emits graph edges.
  3. Clustering (`lab/` for now), then proposal, metrics and writers (`package.yml`, score)
  4. Report
  5. CLI (`exe/packifier`, `Packifier::CLI`)
  Inner layers never reference outer ones. The Ruby gem never imports or shells out to `lab/`, because the
  only interface between them is the graph/proposal JSON. `eval/` sits outside the gem and drives it through the CLI.

## Shared surfaces

- `schema/` (graph and proposal JSON schemas)
- `lib/packifier/graph.rb` and `lab/graph.py`
- `fixtures/shopfront/` and its `expected.yml` (every collector and the clustering tests use it)
- `fixtures/build_history.rb`
- `eval/configs/`

## Specs

- End-to-end / system specs: `spec/integration/` (CLI runs against `fixtures/shopfront`, no browser)
- Request / integration specs: `spec/integration/`, `lab/tests/`
- Run acceptance specs: `sh -c 'rb=$(printf "%s\n" "$@" | grep "_spec\.rb$"); py=$(printf "%s\n" "$@" | grep "^lab/.*\.py$" | sed "s#^lab/##"); { [ -z "$rb" ] || bundle exec rspec $rb; } && { [ -z "$py" ] || (cd lab && uv run pytest $py); }' _ {files}`
- Known flakes (not regressions, don't block on them): none

## Critical flows

- **Analyze the fixture:** `packifier analyze fixtures/shopfront` produces a graph that
  validates against `schema/graph.schema.json`, and running it twice gives identical output.
- **Fixture traps:** every planted trap in `docs/fixture-app.md` is still detected or
  handled as `expected.yml` says.

## UI

- Component preview URL: none
- UI rules the visual gate checks: none

## Issue tracker

- Issue types: labels
- GitHub Project: none

## Branching

- Default branch: `main`
- Worktree directory: `.claude/worktrees`
- Phase size target (net reviewable lines): 300
- Phase size hard limit: 400

## Evidence

- Local screenshot directory (gitignored): `tmp/qa-evidence`
- Guard that blocks committed screenshots: none
