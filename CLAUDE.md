# CLAUDE.md: Packifier

Gem and CLI name: `packifier` (`Packifier` Ruby namespace). Confirm it's free on RubyGems before the first release.

## What this project is

An open-source tool that analyzes a Ruby on Rails monolith and **proposes** module boundaries. It outputs Packwerk-compatible `package.yml` files, a projected violation count, and per-pack evidence cards.

Existing tools (Packwerk, pks, the rubyatscale ecosystem, GitLab's BoundedContexts cop) **enforce** boundaries a human already chose. This tool fills the missing first step: inferring the boundaries the code already has, from how it actually references, stores and changes data.

Positioning: "the step before Packwerk." Output is always a **proposal for expert review**, never an automatic refactor.

## Core principles (non-negotiable)

1. **Deterministic analysis, explained by AI.** Clustering and metrics are computed and reproducible: the same input commit and config always produce the same output. LLMs may only name packs, write pack READMEs, and explain borderline assignments using computed evidence. LLMs never assign files to packs.
2. **Evidence on every claim.** Every proposed pack and every edge carries its origin (static, data, history, runtime) and supporting counts or examples. If we can't show why, we don't propose it.
3. **Read-only, local-only, no telemetry.** The tool never modifies the analyzed repo, never makes network calls, and never phones home. Any "materialize" step works in a scratch copy or worktree.
4. **Rails-native.** Prefer Rails semantics (Zeitwerk constants, ActiveRecord associations, schema) over generic heuristics. Name similarity is a low-weight signal only, because names mislead.
5. **Measure everything.** Every change to signals, weights or clustering must be evaluated with the harness (`eval/`) and compared against the previous results. No tuning by feel.
6. **Fit the existing ecosystem.** Output must work with Packwerk, pks, packs-rails and packwerk-extensions without hand edits.

## Architecture (build order)

1. **Ruby core gem:** collectors, graph export, proposal writer, metrics, report.
2. **Python lab (`lab/`):** clustering experiments only (Leiden/Louvain, HDBSCAN, resolution sweeps, ablations). Not shipped to users. The chosen algorithm is ported to Ruby later.
3. **CLI:** `packifier analyze`, `packifier propose`, `packifier report`, `packifier score`.
4. **Claude Code skill** wrapping the CLI.
5. **MCP server** (last), reading the cached analysis.

Ruby and Python share one graph format, defined in `docs/design.md` and validated by `schema/graph.schema.json`. Do not change that format without updating the schema, the docs and both sides' tests.

## Stack and conventions

- Ruby >= 3.3, Prism for parsing. No runtime dependency on booting the target app in the core path; booting is an optional collector.
- Python >= 3.12, managed with uv, in `lab/`. Libraries: networkx, igraph + leidenalg, hdbscan, numpy, pandas.
- Tests: RSpec (Ruby), pytest (Python). The fixture app (`fixtures/shopfront`) is the unit-test ground truth.
- Lint: RuboCop for Ruby, ruff for Python.
- Small, reviewable PRs. Each story in `docs/backlog.md` maps to one branch/PR.

## Corpus (pinned)

| App | Commit | Purpose |
|---|---|---|
| fixtures/shopfront | in repo | Unit tests with planted boundaries (see `docs/fixture-app.md`) |
| mastodon/mastodon | `404178eb7d9a31ea55464c1811dff2eb26fcafe5` (v5.0.4) | Milestone 1 target and public write-up |
| discourse/discourse | TBD, pin when cloned | Second app, plugins/ as weak ground truth |
| forem/forem | TBD | Metric-only evaluation |
| gitlab-org/gitlab | TBD | Milestone 2: ground-truth evaluation against config/bounded_contexts.yml |

Corpus apps need **full git history** (no shallow clones), because co-change depends on it. Clones live in `corpus/` (gitignored).

## Milestone 1 (definition of done, target end of February)

- On Mastodon at the pinned commit, the tool produces a proposal: packs, file assignments, owned tables, dependency graph.
- Projected cross-pack violations are reported and compared with the current state (zero packs).
- The proposal survives review by Josh and one other experienced Rails engineer.
- An evaluation results file and a draft write-up exist.
- Checkpoint: if the proposals aren't credible by end of February, write up the learnings and shift focus to Resume Pro.

## Out of scope for now

Gem publishing, licensing decisions, MCP server, runtime tracing, automated file moves in the target repo, UI beyond Markdown reports (uml-viewer can be used for visual review during prototyping).

## Safety

- Never run analysis against employer code or use it as test data.
- Never commit corpus clones or analysis output from third-party repos to this repo, except small curated results for the write-up.
