# Packifier

**Find the boundaries your Rails monolith already has.**

Packifier analyzes a Ruby on Rails codebase and proposes module boundaries: which files belong together, which tables each module owns, and how modules should depend on each other. It writes the result as Packwerk-compatible `package.yml` files, along with a report that shows the evidence behind every proposed pack.

> **Status: early prototype.** Nothing here is stable yet. The first goal is a credible proposal for [Mastodon](https://github.com/mastodon/mastodon) at v5.0.4.

## Why

Tools like [Packwerk](https://github.com/Shopify/packwerk), [pks](https://github.com/alexevanczuk/packs) and the [rubyatscale](https://github.com/rubyatscale) ecosystem are good at **enforcing** boundaries. They all assume someone has already decided where those boundaries go. That decision is the hard part:

- Teams group code by what it's *named*, not by how it actually runs and changes. Shopify found that this led them astray.
- Turning on enforcement in a real app produces huge todo lists, because the boundaries were drawn in the wrong places.
- Wrong boundaries cost months of untangling before anyone notices.

Packifier is the missing step **before** Packwerk: infer boundaries from evidence, review them, then enforce them with the tools you already use.

## How it works

Packifier builds one graph of your app from several independent signals:

| Signal | Source | What it captures |
|---|---|---|
| **Static** | Constant references, inheritance and mixins, parsed with [Prism](https://github.com/ruby/prism) and resolved the way Zeitwerk does | What depends on what in the code |
| **Data** | `db/schema.rb` and ActiveRecord associations | Which models share data, and who owns each table |
| **History** | Git co-change, with bulk commits filtered and older history decayed | What actually changes together, including views, specs and migrations |
| **Runtime** *(planned)* | Traces from your test suite | What actually runs together |

Then it:

1. **Separates the platform layer**, the base classes, concerns and utilities everything uses, so they don't glue every module together.
2. **Clusters** the rest into proposed packs, using community detection checked against other clustering methods.
3. **Removes cycles**, because Packwerk needs an acyclic dependency graph. It either merges a cycle or tells you the specific references to break.
4. **Assigns table ownership**, and refines packs to keep data access inside its owner.
5. **Measures the result** with component metrics from *Clean Architecture* (afferent and efferent coupling, instability, abstractness, distance from the main sequence) and decomposition metrics from the research literature.

## What you get

- `packs/*/package.yml`: Packwerk-compatible packages with dependencies, in the packs-rails layout.
- `report.md`: one card per proposed pack, covering:
  - its files and owned tables
  - coupling (Ca, Ce), instability (I), abstractness (A) and distance (D)
  - cycles it's part of, and Stable Dependencies Principle violations
  - **Zone of Pain** warnings (stable, concrete, central models, the usual god models)
  - **hidden coupling** (files that change together without referencing each other)
  - borderline files, with the reason they're borderline
  - a suggested order for isolating and extracting packs
- A **projected violation count**: how many references would cross pack boundaries if you applied the proposal. Packifier can check this against pks in a scratch copy of your repo.

Every proposal is a **starting point for expert review**, not an automatic refactor. Packifier shows its reasoning so you can disagree with it.

## Principles

- **Deterministic.** The same commit and config always produce the same proposal.
- **Evidence-first.** Every pack and every edge says where it came from.
- **AI explains, never decides.** An optional LLM step can name packs and summarize evidence. It never assigns files to packs, because LLMs asked to decompose code directly tend to invent structure.
- **Read-only, local-only, no telemetry.** Packifier never modifies your repo and never sends code anywhere.
- **Fits your existing tools.** Output works with Packwerk, pks, packs-rails and packwerk-extensions as-is.

## Usage (planned)

```bash
gem install packifier

cd your-rails-app
packifier analyze .            # build the graph (static, data, history)
packifier propose              # cluster into packs, write proposal.json and packs/
packifier report               # write report.md
packifier score --materialize  # verify projected violations with pks in a scratch worktree
```

Later: a Claude Code skill, then an MCP server, so coding agents can ask things like "which pack owns this file?" or "what boundaries would this diff cross?"

## Evaluation

Proposals are measured, not eyeballed:

- A **fixture app** with planted domains and planted traps: a misleadingly named model, a cycle, a god model, platform glue, hidden coupling, a polymorphic association, initializer coupling.
- **Open-source Rails apps** at pinned commits: Mastodon first, then Discourse and Forem.
- **GitLab**, whose hand-defined bounded contexts in `config/bounded_contexts.yml` provide a real-world reference decomposition to compare against.
- Every run records structural metrics, projected violations, stability across history windows, and signal ablations.

## Project docs

- [`CLAUDE.md`](CLAUDE.md): principles, architecture and conventions
- [`docs/design.md`](docs/design.md): graph format, collectors, clustering, metrics, evaluation
- [`docs/fixture-app.md`](docs/fixture-app.md): the fixture app spec
- [`docs/backlog.md`](docs/backlog.md): current milestone stories

## Requirements

- Ruby 3.3+
- Git, with full history for the repo being analyzed (co-change depends on it)
- For development: Python 3.12+ with [uv](https://github.com/astral-sh/uv), for clustering experiments in `lab/`

## Development

You need Ruby 3.3 and [uv](https://github.com/astral-sh/uv). `.ruby-version` pins the Ruby
version, so [mise](https://mise.jdx.dev) (or rbenv, chruby or asdf) picks it up. uv installs
Python 3.12 for the lab by itself.

```bash
bundle install
bundle exec rspec          # Ruby specs
bundle exec rubocop        # Ruby lint

cd lab
uv sync --locked           # Python lab environment
uv run pytest              # lab tests
uv run ruff check . && uv run ruff format --check .   # lab lint
```

CI (`.github/workflows/ci.yml`) runs all of these on every pull request and every push to `main`.

## License

To be decided before the first release.
