# Pipeline retrospective: 001-repo-skeleton

Issue #1 (S-001 Repo skeleton), SKELETON lane, PR #13, QA READY.
Reviewed: `orchestration-log.md`, `plan.md`, `design.md`, `questions.md`, `acceptance.feature`,
`plan-review/revisions.json` (+ `rev-1/src`), `status/state/{plan,skeleton,build,qa}.json`,
`status/status.json`, `status/activity.jsonl` (entries 1-123), `run-record.json`, `QA-REPORT.md`,
the PR #13 body, `git log origin/main..HEAD`, and the build-session facts the orchestrator supplied.
Activity entries are cited as `activity#N` (line N of `activity.jsonl`).

## Verdict: FRICTION

The product came through clean. QA found 0 blockers and every gate was green at the push. The
process held mostly by luck rather than by mechanism, though. Most build commits were made
behind piped gate commands whose exit status was thrown away. One missing-code bug reached code
review that the design's own invariant should have surfaced at planning. And the run's records
stop at approval, so a third of this review rests on facts the orchestrator had to supply by
hand. Nothing leaked past QA, so the verdict is not LEAKY.

## Numbers (for comparison across features)

| Measure | Value |
|---|---|
| Plan revisions | 3 (rev 1 draft, rev 2 one comment applied, rev 3 answers folded in). No revision after rev 1 changed a scenario. |
| Adversary | 2 blockers, 9 concerns, 4 nits. 1 blocker was a misread rule (B2). |
| Stop A | Approved unchanged, 88 s after the skeleton commit (`activity#48` 01:59:02Z, `#49` 02:00:30Z). Changed nothing. |
| Stop B | Not yet held. PR #13 is open, so whether it changes anything is unknown. |
| Found after suite + lint were green (profile Quality gate is `none`) | Code review: 1. QA: 0 blockers, 4 non-blocking observations. Production: n/a (not merged). |
| ...missing code (metrics can't see it) | 1 (OptionParser's built-in exiting options) |
| ...existing code that wasn't pinned (gate defect) | 0 |
| Size | Estimated ~430 (`plan.md:6`). Actual 793 by the build's count (PR body "Metrics"), so +84%. |
| Wall time | Plan rev 1 to approval ~4.8 h (human wait). Build 01:58Z to 02:11Z. QA 02:14Z to 02:16Z. |

## Findings

### F1 [process-blocker] Gate commands ran with their exit status discarded, and commits went ahead anyway

**What happened.** The plan requires "full suite and lint green" (`plan.md:3`, `plan.md:64`). The
build checked that by reading piped output, and the exit status was lost every time:
- `activity#53` (commit `6d6cb85`): `bundle exec rspec 2>&1 | grep -E 'examples|failures'; git status --short; git commit ...`. The `;` makes the commit unconditional.
- `activity#57` (commit `2b067ca`): `bundle exec rspec 2>&1 | grep examples; bundle exec rubocop 2>&1 | grep offenses; git add -A && git commit ...`. Again unconditional.
- `activity#89` (commit `e3a77fc`): `... bundle exec rubocop | tail -1 && ...`. `tail` returns 0, so the commit went ahead with 1 Metrics/MethodLength offense. `activity#90`-`#92` found it, and `06ba8a2` fixed it.
- `activity#51`: `bundle exec rubocop 2>&1 | grep -E ...`. This is a lint check whose result depends on grep matching, not on RuboCop.
- The same pattern affects non-test gates too. `activity#49` records the Stop A approval with `claude-state ... --assert ... | tail -5`, which masks an assert failure. `activity#94` pushes with `git push -q ... | tail -2;`, which masks a push failure.
- Commits `9952ac4`, `631c955` and `993847b` were made 42 s, 18 s and 33 s apart (`activity#59`, `#63`, `#68`). `#63` and `#68` are bare `git commit` calls. Whether a gate ran before them can't be checked (see F5).

Only one gate in the run was strict: `activity#93`, `set -e; bundle exec rspec >/dev/null; bundle exec rubocop >/dev/null; (cd lab && ...)`. It ran before the push, which is why nothing red reached the PR. So at least 3 of the 7 build commits were made without a verified gate, and 3 more can't be verified.

**Gate implicated.** `/build-feature`'s "build until the quality gate is green". It is an instruction to the model, not a mechanism.

**Recommendation.**
1. Give the pipeline a `claude-gate` (or `bin/gate`) script that runs the profile's Full test suite and Lint commands with `set -euo pipefail`, prints one line `GATE GREEN <sha-of-tree>` or `GATE RED <step>`, and exits non-zero on red. `/build-feature` and `/implement-phase` commit only through `claude-gate && git commit ...`.
2. Add a PreToolUse hook on `git commit` / `git push` that refuses unless the last `claude-gate` run was green for the current `git write-tree`. This makes the rule mechanical.
3. Add a skill rule, stated in the build and phase skills: never pipe a gate command into `grep`/`tail`/`head`. If you need the output trimmed, use `cmd > log 2>&1; s=$?; tail log; exit $s`.

### F2 [friction] The OptionParser exit bug was foreseeable at planning: the design stated an invariant and nobody listed what breaks it

**What happened.** `design.md:62` says of `CLI.start`: "Never calls exit itself, so specs can call it in-process." The plan's failure paths (`plan.md:37-45`) list a bad option, a missing PATH and an unknown command. They don't list OptionParser's built-in `--version`, `-v` and `--*-completion-*` handlers, which call `exit`/`abort` themselves. The adversary's 15 findings (`orchestration-log.md:18-31`) don't mention it. QA couldn't catch it, because no scenario exercises `analyze --version`. `/code-review high` caught it (`activity#80`-`#81`, where the reviewer probed `analyze --version`). The PR body records `analyze --version` printing "version unknown" with exit 1, and in-process calls raising `SystemExit`. The fix is `e3a77fc` (`lib/packifier/cli/analyze.rb:62-65`, `remove_exiting_builtins`).

**Gate implicated.** plan-adversary. The design's invariants are claims, and the adversary didn't attack them.

**Recommendation.** Add to plan-adversary's checklist: *"For each invariant the design states ('never calls X', 'never writes Y', 'always returns Z'), name the library or framework defaults that violate it, and require either a failure path in plan.md or a scenario that exercises one."* For CLI work in this project, add a standing line to the profile's **Critical flows** or **Prod contracts**: "CLI commands never call `exit`/`abort`. Every OptionParser-based parser has a spec for `--version` and an unknown completion flag."

### F3 [friction] Size: the adversary blocked on the wrong rule, and nobody checked the estimate it was blocking on

**What happened.** Adversary B2 flagged "~450 lines exceeds the profile's 400-line phase hard limit" as a blocker. That limit applies only to phased lanes (`orchestration-log.md:21`, "RESOLVED (a misreading...)"), and `plan.md:6` had to add a clarification. The size was trimmed to "~430" by dropping one spec. The build then came to 793 lines (PR body, Metrics: "the extra is mostly specs and the README section"), 84% over. So a blocker was spent on a rule that didn't apply, and the number itself went unchecked.

**Gate implicated.** The profile's `## Branching` section (`.claude/pipeline.md:105-106`) doesn't say which lanes it applies to. The plan has no size-estimate method.

**Recommendation.**
1. In the profile template, rename the keys "Phase size target (phased lanes only)" and "Phase size hard limit (phased lanes only)". In plan-adversary, check size against the lane's own threshold (SKELETON: ~4,000 warning).
2. Make plan.md's estimate break out source / specs / docs+config separately. Record `size: {estimated, actual}` in `build.json` so features can be compared and the estimates calibrated.

### F4 [friction] `orchestration-log.md` stops at approval. The build and QA left no narrative record

**What happened.** The log's last entry is "2026-12-21: Approval" (`orchestration-log.md:37-42`). It doesn't record the Stop A approval, the review finding and its fix, the lint slip, the revert-proof method, the `--spec-dirs` problem, the setup-uv pin deviation, the multiple-PATH behaviour or the size overrun. Some of these are in the PR body. The rest exist only in the orchestrator's memory, which is why the retrospective's brief had to carry a "facts that may not be in the records" list. `build.json` holds counts (`review.findings: 1`, `revert_proofed: 9`) but not the method or the deviations. `qa.json` has `coverage_gaps: 0` and doesn't count QA's 4 non-blocking observations (`QA-REPORT.md:53-58`). Stale text survives approval too. `plan.md:7` still says "Plan revision: 1" while rev 3 is the approved revision (`plan.json` `plan.revision: 3`). `design.md:106` still says "Actions are pinned to major tags".

**Gate implicated.** `/build-feature` and `/qa-feature` don't append to the orchestration log. `/plan-issue` doesn't refresh plan.md's revision line when it renders a new revision.

**Recommendation.**
1. `/build-feature` appends a `## <date>: Build` section to `orchestration-log.md` at each stop. Stop A: the approval and any changes. Stop B: review findings with their dispositions, deviations, the revert-proof method, size estimated vs actual, and gate incidents (any red gate and how it was fixed). `/qa-feature` appends its verdict and its observation count.
2. `build.json` gains `deviations: [..]` and `size`. `qa.json` gains `observations: N`.
3. `plan-review` rewrites the `Plan revision:` line in plan.md when it cuts a revision. The build's deviations list also patches design.md, or at least footnotes it.

### F5 [friction] Telemetry can't show whether a gate passed

**What happened.** `activity.jsonl` logs only `PreToolUse` events. No exit status is captured, and every `summary` is clipped to about 300 characters (head plus tail; see `activity#52`, `#58`, `#62`, `#67`, where heredoc bodies fill the visible window). F1's evidence therefore comes from reading the command text. Whether rspec actually passed before `9952ac4`, `631c955` or `993847b` can't be determined. The `/code-review` run is attributed to `general-purpose` (`status.json` `in_subagent.general-purpose: 11`, `activity#71`-`#87`), so it can't be counted as a review gate in telemetry. `status.json` reports `orchestration.runs: 0` although the log has a "/plan-issue run 1" heading (`orchestration-log.md:5`), so the parser and the log format disagree. `run-record.json` is a snapshot of `status.json` taken at 02:16:59Z (before the retrospective), so the durable record omits the retrospective's own activity (`status.json` now shows `total: 135` against the record's 119).

**Gate implicated.** The activity hook, and the claude-status parser.

**Recommendation.**
1. Add a `PostToolUse` hook that logs `exit_code` (and, for Bash, the first command word) for each call. With F1's `claude-gate`, also log a `gate` event carrying `{result, tree_sha}`.
2. Keep the summary's first line in full, and log the command lines (lines that aren't heredoc bodies) instead of clipping at a fixed length.
3. Tag the subagent that a Skill launches with the skill's name (`code-review`), not `general-purpose`.
4. Make the parser match `## <date>: /plan-issue run N` headings, or define the heading format in the template and lint it.
5. Write `run-record.json` after the retrospective, or have it include the retrospective verdict.

### F6 [friction] `plan-review --spec-dirs` silently ignored its second directory

**What happened.** `activity#74` ran `--find-specs --spec-dirs spec/integration lab/tests`. The tool searched only `spec/integration` and reported AC-6 as missing. `activity#77` rechecked `--help` and reran with `spec/integration,lab/tests`. Here it produced a false "missing", which is the noisy direction. At QA it could equally have produced a false BLOCKER, or a skipped check if a caller trusted it.

**Gate implicated.** The `plan-review` CLI's argument parsing. The acceptance-coverage check depends on it.

**Recommendation.** Make `plan-review` reject unexpected positional arguments with a non-zero exit, or accept `--spec-dirs` as repeatable or space-separated (`nargs='+'`). Have skills build the flag value from the profile's **Specs** lines (`spec/integration/`, `lab/tests/`) rather than typing it by hand.

### F7 [friction] Greenfield revert-proofing has no recipe, so the build hand-built a fake "before" state

**What happened.** `origin/main` had no Ruby, so reverting the feature produced only load errors. The build constructed a baseline by hand in a scratch worktree (`activity#78`-`#79`): the skeleton's empty-bodied classes, a `Gemfile.lock` with x86_64-linux removed, a naive gemspec, and a stub `lab/pyproject.toml` with no dependencies. The PR body ("Acceptance") documents this, but `build.json` reports just `revert_proofed: 9`. The result is sound, since every failure is an assertion on a Then. The method was improvised, though, and nobody can reproduce or review it from the records. AC-6's "fail" is a `ModuleNotFoundError` on the import, which is the Then itself, so it is acceptable. It is still a different kind of evidence from an assertion failure, and the count doesn't distinguish the two.

**Gate implicated.** The `/build-feature` acceptance revert-proof step.

**Recommendation.** On the SKELETON lane, make the **skeleton commit** (the Stop A commit) the default revert-proof baseline instead of the default branch. It already has real signatures and empty bodies, so specs load and fail on their assertions. Document that an infra file whose absence makes the suite fail to load (lockfiles, gemspec, pyproject) is replaced by a minimal stub, and that the build lists the stubs in `build.json` (`revert_proof: {baseline, stubs: [...]}`). Count "fails by error that *is* the Then" separately from "fails by assertion".

### F8 [nit] Behaviour was added and worded outside the acceptance contract without a revision

**What happened.**
- `analyze` now rejects more than one PATH (exit 64, "expected one PATH, got N"). This is listed as a deviation in the PR body, but no scenario or plan revision covers it. It's a reasonable call, but it's an interface decision S-004 inherits, and only a PR-body line records it.
- The scenario text and the proving spec differ. AC-1 to AC-3 say `bundle exec exe/packifier` while the specs run `RbConfig.ruby exe/packifier` (`QA-REPORT.md:45`). AC-9 says `gem build packifier.gemspec` (which would write into the repo root) while the spec uses `-o <tmp>` (`QA-REPORT.md:58`, `design.md:122`). QA covered both by running them by hand.
- AC-5, the `uv sync`/ruff half of AC-6, and AC-7's "checks are green" are proved only by CI and by hand, by design (`design.md:118-120`). That was approved, so it's not drift. It does mean that 3 of 10 scenarios are partly or wholly outside the spec-based gate.

**Recommendation.** In `/build-feature`, any user-visible behaviour not in `acceptance.feature` either gets a scenario through a plan revision (cheap: `plan-review` cuts rev 4) or goes on record in `orchestration-log.md` as an explicit "behaviour added, no scenario" deviation for Stop B. At planning, write the When step exactly as the spec runs it, or have the step say "the CLI is run with ..." so the scenario and the spec can't diverge.

### F9 [nit] The first published revision already includes the adversary's changes, so the record can't show what the adversary changed

**What happened.** The adversary ran at 21:03:10Z (`activity#9`). `acceptance.feature` was edited 4 times at 21:05:50Z (`activity#18`-`#21`, including C8's new AC-10). Rev 1 was published at 21:06:27Z with the note "First draft for review" (`revisions.json`). `rev-1/src/acceptance.feature` already contains AC-10. The revision history shows no scenario change from the adversary, though one happened.

**Recommendation.** Have `plan-review` cut a rev 0 ("pre-adversary") snapshot before the adversary runs, or have rev 1's note list the scenarios the adversary added or changed. That would make "which review rounds changed scenarios" answerable from the records.

### F10 [nit] rubocop-rspec forced spec restructuring that the plan could have anticipated

**What happened.** `RSpec/ExampleLength` and `RSpec/MultipleExpectations` forced the first AC-9 spec and the AC-4 spec to be restructured mid-build (orchestrator facts; AC-4 rework visible at `activity#56`). The plan introduced `rubocop-rspec` (`design.md:102`) but set no convention for multi-Then acceptance specs. The build settled on `:aggregate_failures` metadata instead of disabling cops, which was the right choice.

**Recommendation.** Record the convention once in the profile's `## Specs` section, so later features start from it: "Acceptance specs with several Thens use `:aggregate_failures` metadata. Don't disable RSpec cops."

### F11 [nit] Stop A re-reviewed signatures that had been approved 4 minutes earlier

**What happened.** The plan was approved at 01:56:21Z (`plan.json`). `design.md:49-73` already held every public signature. The skeleton commit landed at 01:59:02Z, and Stop A approved it unchanged at 02:00:30Z. The stop cost little (88 s) and added nothing this time.

**Recommendation.** Keep Stop A by default. Let `/plan-issue` mark it `Stop A: confirm`, not `review`, when design.md already gives the full public signatures and the skeleton commit matches them. `/build-feature` then shows the diff against design.md's signatures, so the human only confirms that nothing differs.

### F12 [nit] The plan assumed floating major tags for actions without checking them

**What happened.** `design.md:106` says "Actions are pinned to major tags." The build found that `astral-sh/setup-uv` no longer publishes floating major tags (`activity#64`-`#66`, checked with `gh api`), and pinned it to `v10.4.2` (PR body, Deviations). The plan's "Verified facts" section (`plan.md:11-17`) checked toolchain and dependency facts, but not external action refs.

**Recommendation.** Whenever a plan adds a third-party CI action or pinned tool, list its ref in Verified facts with the command that checked it (`gh api repos/<r>/git/ref/tags/<t>`).

## What worked (keep these)

- **The adversary paid for itself on B1.** A `Gemfile.lock` without `x86_64-linux` would have failed CI's frozen install on the first push. C3 (gem build cwd), C7 (ignore `.claude/logs` before staging) and C8 (AC-10, exit codes S-004 inherits) were also real catches.
- **The planning spike** (`plan.md:17`, `activity#1`) settled hdbscan/leidenalg wheel availability before any code was written, so the lab layer was uneventful.
- **The preconditions check** (`plan.md:19-20`, `activity#46`) confirmed Ruby 3.3 through mise before commit 1, so no broken lockfile was ever written.
- **One commit per layer, each tagged with the ACs it serves.** This made the diff easy to review and the coverage traceable (`plan.md:61`, the commit subjects).
- **The local `/code-review high` with the plan as intent** found the one real bug before the push. The fix landed with its own specs (`e3a77fc`).
- **The final strict gate before the push** (`activity#93`, `set -e`) caught what the earlier piped gates had missed. That gate is the model F1 should make mandatory.
- **QA read each spec against its Gherkin** and stated plainly which scenarios rest on CI or a hand run (`QA-REPORT.md:28-47`), rather than counting them as covered.
- **The PR body** is the most complete record of the build (deviations, revert-proof table, review disposition). F4 asks to mirror it into the run's own records.
