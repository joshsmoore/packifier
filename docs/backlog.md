# Backlog: Milestone 1 (Mastodon proposal and write-up, target end of February)

Stories are ordered. Each one maps to one branch and PR. "Done" means the acceptance criteria pass in CI and docs are updated where noted.

## S-001 Repo skeleton
- Ruby gem layout for `packifier` (`lib/packifier`, `exe/packifier`, RSpec, RuboCop).
- `lab/` Python project with uv, pytest and ruff. Dependencies: networkx, python-igraph, leidenalg, hdbscan, numpy, pandas, pyyaml.
- `eval/`, `schema/`, `fixtures/`, `corpus/` (gitignored), `docs/`.
- CI runs `rspec`, `rubocop`, `pytest` and `ruff`.
- CLI stub: `packifier --version` and `packifier analyze --help`.
- **Done when:** CI is green on an empty test in each language.

## S-002 Fixture app and synthetic history
- Build `fixtures/shopfront` exactly per `docs/fixture-app.md`, including `expected.yml`.
- Write `fixtures/build_history.rb` (deterministic) to generate its git history.
- **Done when:** the app boots with `bin/rails runner`, running the history script twice gives identical commit SHAs, and every planted trap is present (a spec asserts each trap's files and references exist).

## S-003 Graph format and schema
- `schema/graph.schema.json` and `schema/proposal.schema.json` matching `docs/design.md` §3.
- Ruby `Packifier::Graph` (build, merge collector outputs, serialize) and Python `lab/graph.py` (load and validate).
- **Done when:** a hand-written sample graph validates on both sides, and round-trip tests pass (Ruby writes, Python reads, and back).

## S-004 Static collector (Prism)
- Per `docs/design.md` §4.1: constants defined, references resolved Zeitwerk-style, inheritance and include edges, initializers included.
- `packifier analyze --only static <path>`.
- **Done when:** fixture tests pass (including trap 7), and on Mastodon the edge counts are compared against pks and uml-viewer, with a short note in `docs/notes/static-crosscheck.md` explaining any differences.

## S-005 Data collector (static parse)
- Per §4.2: schema tables, AR macros with `class_name`, `through`, `polymorphic`, `table_name` overrides.
- **Done when:** fixture tests pass for every association and table mapping, trap 6 is flagged in evidence, and it runs on Mastodon without errors (unparsed macros are counted and listed in meta).

## S-006 History collector
- Per §4.3: window, merge and bulk-commit filters, rename following, attachment rules, time decay, support and confidence thresholds.
- **Done when:** fixture tests pass (noise commits filtered, rename followed, trap 5 edge present, decayed old coupling below the threshold), and Mastodon history (full clone) runs in a reasonable time, with the runtime recorded.

## S-007 Corpus setup
- `bin/corpus fetch mastodon` clones with full history and checks out `404178eb7d9a31ea55464c1811dff2eb26fcafe5`. A config file lists apps and pins.
- `packifier analyze corpus/mastodon -o eval/graphs/mastodon.json`.
- **Done when:** a Mastodon graph exists and validates, and its summary stats (nodes and edges by origin) are recorded.

## S-008 Clustering lab
- Per §5: platform pre-pass, signal combination with config weights, Leiden resolution sweep, HDBSCAN and agglomerative cross-checks, SCC handling, data refinement, small-pack merging.
- Output `proposal.json` (validated).
- **Done when:** fixture ARI ≥ 0.8, traps 1 to 4 pass, and a Mastodon proposal is produced with its parameters recorded.

## S-009 Metrics and evaluation harness
- Per §6 and §7: all metrics, `eval/run`, `eval/compare`, the ablation suite, results files.
- **Done when:** a baseline config and its ablations have run on the fixture and on Mastodon, with results committed (summaries only for Mastodon).

## S-010 Proposal writer
- Write `packs/<name>/package.yml` (Packwerk-compatible, packs-rails layout) from `proposal.json`.
- `packifier score --materialize`: copies the target into a scratch worktree, moves files per the proposal, runs pks, and compares its violation count with the graph-based projection.
- **Done when:** on the fixture, pks runs cleanly against the generated packs and the projection matches pks within 10%. Repeat on Mastodon and record the gap.

## S-011 Report
- `report.md` per §9: overview table, Mermaid dependency diagram, a card per pack, borderline files, extraction order.
- Optional LLM step (behind a flag, off by default): name packs and write a one-paragraph summary per pack, using only evidence from the graph. Every name must be traceable to evidence.
- **Done when:** the fixture report shows all traps correctly, and the Mastodon report is ready for expert review.

## S-012 Mastodon review and write-up draft
- Josh reviews each Mastodon pack with a checklist (does it make sense, borderline files, what's wrong). Then one other Rails engineer does the same.
- Draft "Where I'd split Mastodon, and why" in `docs/writeup/`, with uml-viewer diagrams.
- **Done when:** review notes exist for both reviewers, any changes to the method go back through the harness, and the draft is complete.

## Later (Milestone 2 and beyond)
- GitLab ground-truth evaluation (bounded_contexts.yml, feature_category labels, MoJoFM and ARI).
- Discourse and Forem runs.
- Boot collector (`reflect_on_all_associations`) and runtime trace collector.
- Port the chosen clustering to Ruby (with a Rust extension if needed).
- Claude Code skill wrapper, then MCP server (`which_pack`, `crossings_for_diff`, `explain_pack`, `what_if_move`).
- uml-viewer policy export.
- danger-packwerk-style PR comments for new crossings against the proposed map.
