# Design: Packifier

This document captures the decisions behind the tool. CLAUDE.md has the principles; this file has the specifics. Change it through a PR, like code.

## 1. Pipeline overview

```
target repo (at a pinned commit)
  ├─ static collector   (Prism)            ─┐
  ├─ data collector     (schema + AR DSL)   ├─► graph.json ─► clustering ─► proposal.json ─► package.yml files
  ├─ history collector  (git log)           │                 (lab/ now,      │                + report.md
  └─ runtime collector  (optional, later)  ─┘                  Ruby later)    └─► metrics ─► eval results
```

Each collector writes its own edges into a single graph. Clustering reads the graph and writes a proposal: each file mapped to a pack, plus the pack's dependencies and owned tables. Writers, metrics and the report all read graph + proposal.

## 2. Unit of analysis

**The clustering unit is the Ruby source file.** Reasons:
- Packwerk packages are directories of files.
- Co-change history is recorded per file.
- Constants are resolved back to the file that defines them (Zeitwerk convention). Constant-level detail is kept as edge evidence.

Non-Ruby files (views, specs, migrations, locale files, JS) are not clustered on their own. They are **attached** to an owner Ruby file (rules in §4.3), and their co-change history is credited to that owner.

Tables are separate nodes. A table's owning pack is a first-class output.

## 3. Graph format (v1)

One JSON file per analysis run. Validated by `schema/graph.schema.json`.

```json
{
  "format_version": 1,
  "meta": {
    "app": "mastodon",
    "commit": "404178eb7d9a31ea55464c1811dff2eb26fcafe5",
    "generated_at": "2026-12-20T00:00:00Z",
    "tool_version": "0.1.0",
    "collectors": {
      "static":  { "version": "0.1.0", "options": {} },
      "data":    { "version": "0.1.0", "options": {} },
      "history": { "version": "0.1.0", "options": { "since": "2023-12-18", "max_files_per_commit": 40, "half_life_days": 365 } }
    }
  },
  "nodes": [
    { "id": "file:app/models/account.rb", "kind": "file", "path": "app/models/account.rb",
      "constants": ["Account"], "loc": 612, "attached": ["spec/models/account_spec.rb"] },
    { "id": "table:accounts", "kind": "table", "name": "accounts" }
  ],
  "edges": [
    { "source": "file:app/models/status.rb", "target": "file:app/models/account.rb",
      "type": "reference", "origin": "static", "weight": 14,
      "evidence": { "count": 14, "constants": ["Account"], "examples": ["app/models/status.rb:42"] } },
    { "source": "file:app/models/status.rb", "target": "file:app/models/account.rb",
      "type": "association", "origin": "data", "weight": 1,
      "evidence": { "macro": "belongs_to", "name": "account" } },
    { "source": "file:app/models/account.rb", "target": "table:accounts",
      "type": "table_mapping", "origin": "data", "weight": 1, "evidence": {} },
    { "source": "file:app/models/status.rb", "target": "file:app/models/account.rb",
      "type": "co_change", "origin": "history", "weight": 0.31,
      "evidence": { "co_commits": 57, "support_a": 210, "support_b": 340, "confidence": 0.27 } }
  ]
}
```

Rules:
- Edges are **directed** for static and data types (source depends on target). `co_change` edges are undirected; store them once with `source < target` lexically.
- `weight` is collector-native (counts or scores). Normalization happens in clustering, not in collectors, so ablations stay honest.
- Every edge has an `origin`, which is what makes signal ablation and evidence cards possible.
- Edge types in v1: `reference`, `inheritance`, `include` (also covers `extend`/`prepend`), `association`, `table_mapping`, `table_access` (later, from SQL logs), `co_change`, `trace` (later).

### Proposal format (v1)

```json
{
  "format_version": 1,
  "graph_ref": { "app": "mastodon", "commit": "404178e…", "graph_sha256": "…" },
  "config_ref": { "path": "eval/configs/baseline.yml", "sha256": "…" },
  "packs": [
    { "name": "pack_07", "label": null, "layer": "domain",
      "files": ["app/models/status.rb"], "tables": ["statuses"],
      "dependencies": ["platform"] }
  ],
  "unassigned": [],
  "notes": []
}
```

`label` stays null until the LLM naming step. `layer` is `platform` or `domain` in v1.

## 4. Collectors

### 4.1 Static (Prism)

- Parse every `.rb` and `.rake` file under `app/`, `lib/`, `config/` (initializers included, because Packwerk misses them), and any directories Zeitwerk autoloads (for example `app/*` subdirectories).
- Record constants **defined** in each file (class/module, including nested and compact `A::B` forms).
- Record constant **references** and resolve them lexically, the way Zeitwerk does: try the innermost nesting first, then outward, then top level. Unresolvable references (gems, stdlib) are counted in meta and otherwise dropped.
- Emit `reference`, `inheritance` and `include` edges between files.
- Cross-check the edge counts against pks and uml-viewer on the fixture app and Mastodon (story S-004).

### 4.2 Data

- Parse `db/schema.rb` (or `db/structure.sql`) for tables and foreign keys.
- Statically parse ActiveRecord macros: `belongs_to`, `has_many`, `has_one`, `has_and_belongs_to_many`, `through:`, `class_name:`, `polymorphic:`, `self.table_name =`.
- Map each model file to its table (`table_mapping`), and model-to-model associations to `association` edges.
- Polymorphic associations: record the edge to the polymorphic interface with the evidence flagged. Don't guess targets in v1.
- Later, an optional boot collector uses `reflect_on_all_associations` to confirm the static parse.

### 4.3 History (git)

- Walk `git log --name-status` from the pinned commit back over a window (default 3 years).
- Filters:
  - Skip merge commits.
  - Skip commits touching more than `max_files_per_commit` files (default 40). These are renames, lint sweeps, dependency bumps.
  - Follow renames, so history carries across the move.
- Attachment rules (non-Ruby files credited to an owner):
  - `spec/**/x_spec.rb` / `test/**/x_test.rb` → the file defining the subject under test (by path convention).
  - `app/views/<controller>/**` → `app/controllers/<controller>_controller.rb`.
  - `db/migrate/*` → model files whose tables the migration touches (parse `create_table`, `add_column`, etc.).
  - Anything else: unattached, ignored in v1.
- Score: for files A and B, `co_commits` is the time-decayed count of commits touching both, using an exponential half-life (default 365 days). Keep an edge only if `co_commits >= 3` and `confidence = co / min(support_a, support_b) >= 0.1`. Store weight = confidence (decayed).

### 4.4 Runtime (later)

TracePoint during the test suite, emitting `trace` edges. Coverage-biased, so optional and low weight.

## 5. Clustering (lab/ first)

1. **Platform pre-pass.** Pin to a `platform` layer the files whose in-degree (static + data) is in the top N percent and that are referenced from more than K distinct namespaces. ApplicationRecord, ApplicationController, shared concerns and utilities usually land here. Without this step they glue every cluster together.
2. **Combine signals** into one undirected weighted graph over the remaining files: `w = a·static + b·data + c·co_change (+ d·trace)`, each normalized per origin. Default weights favor co-change (Common Closure Principle), then data, then static. Weights live in the eval config.
3. **Main clustering.** Leiden with a resolution sweep. Cross-check against HDBSCAN on a spectral embedding and against agglomerative clustering. Report how much they agree (adjusted Rand index).
4. **Acyclicity.** Build the directed pack-dependency graph, find strongly connected components, and for each cycle either merge it or report the specific edges whose removal breaks it (whichever costs fewer references). Packwerk needs an acyclic dependency graph.
5. **Data refinement.** Assign each table to the pack with the most access. Move a file if doing so raises the "table ownership purity" metric without raising cross-pack violations (a CARGO-style pass).
6. **Small-pack handling.** Merge packs below a minimum size into their strongest neighbor, unless they're isolated leaves.

## 6. Metrics

Computed per pack and overall, from graph + proposal.

**Component metrics (Clean Architecture):**
- `Ca` (afferent coupling): number of files outside the pack that reference files inside it.
- `Ce` (efferent coupling): number of files outside the pack referenced from inside it.
- `I = Ce / (Ca + Ce)` (instability), 0 when there's no coupling.
- `A` (abstractness, approximate): share of the pack's constants that are modules mixed in elsewhere, base classes subclassed outside the pack, or classes whose methods raise `NotImplementedError`. Report it as a proxy.
- `D = |A + I − 1|` (distance from the main sequence). Diagnostic only.
- **Zone of Pain flag:** I < 0.3 and A < 0.2 and high Ca (stable, concrete, central), for example god models.
- **SDP violations:** dependency edges from a pack with lower I to one with higher I.
- **Cycles:** number of SCCs with more than one pack, and the edges involved.

**Decomposition quality (from the literature):**
- **Projected violations:** count of static references crossing pack boundaries that aren't covered by a declared dependency. This approximates what pks would report. It's computed from the graph without moving files, and a later `materialize` step verifies it with pks in a scratch worktree.
- **ICP** (inter-pack percentage): weighted share of edges that cross packs.
- **SM** (structural modularity): mean intra-pack cohesion minus mean inter-pack coupling.
- **NED** (non-extreme distribution): share of files in packs whose size is in a sensible band (configurable, for example 10 to 300 files).
- **Table ownership purity:** share of table accesses that come from the owning pack.
- **Stability:** adjusted Rand index between proposals built from different history windows (for example the last 2 years against the last 3).
- **Ground-truth agreement (when available):** MoJoFM and adjusted Rand index against reference labels.

## 7. Evaluation harness

- Configs in `eval/configs/*.yml`: collector options, signal weights, clustering parameters.
- `eval/run <app> <config>` writes `eval/results/<app>/<timestamp>_<config-name>_<short-hash>.json` with: graph hash, config hash, proposal summary, every metric above, and runtime.
- `eval/compare <a.json> <b.json>` prints a metric diff table.
- **Ablations:** the standard suite reruns with each origin's weight set to zero.
- Results files are the record of what was tried. Commit summaries, not raw proposals for third-party apps.

## 8. Ground truth

- **Fixture app (shopfront):** exact labels, planted cycles, platform layer and Zone of Pain model. See `docs/fixture-app.md`. Used in unit tests with pass/fail thresholds.
- **GitLab (milestone 2):** `config/bounded_contexts.yml` lists domain bounded contexts (top-level namespaces) mapped to feature categories, plus platform namespaces. It is enforced by the `Gitlab/BoundedContexts` RuboCop cop. Labels come from each file's top-level namespace. A second, independent label source is the `feature_category` annotations on controllers, workers and specs. Caveats:
  - These boundaries were defined around product feature categories, which GitLab itself notes don't always translate into clean code boundaries. Disagreement is a finding, not automatically a tool error.
  - Evaluate only on files whose namespace appears in the file. Legacy top-level constants have no label.
  - The repo includes `ee/`. Decide whether to include it and keep that choice fixed.
- **Mastodon, Discourse, Forem:** no reference decomposition. Use the metrics above plus expert review (Josh plus one other Rails engineer, a short checklist per pack).

## 9. Outputs

- `proposal.json` (machine-readable, see §3).
- `packs/<name>/package.yml` files, Packwerk-compatible: `enforce_dependencies: true` and a `dependencies:` list. Privacy settings are left to packwerk-extensions and omitted in v1. Directory layout follows packs-rails conventions so the output can be applied without restructuring.
- `report.md`: overview (pack table, dependency diagram as Mermaid), one card per pack (files, owned tables, Ca/Ce/I/A/D, Zone of Pain flag, cycles, SDP violations, strongest evidence edges, borderline files with the reason), and a suggested order for isolation and extraction.
- Optional: a uml-viewer policy file for visual review.

## 10. Extraction order heuristic

Rank packs by: fewer projected violations, higher I (closer to a leaf), higher table ownership purity, lower co-change leakage. Isolate the platform layer first, extract it last.
