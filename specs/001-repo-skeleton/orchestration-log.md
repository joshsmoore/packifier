# Orchestration log: 001-repo-skeleton

Issue: #1 S-001 Repo skeleton (https://github.com/joshsmoore/packifier/issues/1)

## 2026-12-20: /plan-issue run 1

- Comments on the issue: none. Attachments: none.
- Read: CLAUDE.md, .claude/pipeline.md, docs/design.md, docs/backlog.md, docs/fixture-app.md, README.md.

**Blast radius: clear.** No profile Prod contract is touched. The skeleton has no collectors, no graph or proposal serialization, no file writes, no shelling out and no network code. It adds CI (`.github/workflows/`), which is not a deploy and has no production; it is also the first run of the commands the profile names, so the plan has to make them true. It does not introduce the graph schema (that is S-003). No new ENV var, migration, storage, auth or external service.

**Ambiguity: clear.** The issue lists the layout, the four CI tools, the dependency list, two CLI commands, and a done-when line. Open choices (CLI library, Ruby version in CI, how hdbscan installs, lockfile policy) are small and are settled in the plan's design points and `questions.md`, not with a spec.md.

**Lane: SKELETON.** Default lane; none of the opt-out reasons apply (not a mechanical sweep, no staged deploy, can be drawn as a skeleton). Stop A: review (adds new classes: `Packifier::CLI`, `Packifier::VERSION`).

### Adversarial review (plan-adversary), 2026-12-20

Verdict: BLOCKERS PRESENT (2 blockers, 9 concerns, 4 nits). Full findings and resolutions:

- **B1 (blocker) Gemfile.lock generated on arm64-darwin fails CI's frozen `bundle install` on x86_64-linux.** RESOLVED: commit 1 runs `bundle lock --add-platform x86_64-linux`. AC-7 now asserts the platform, and so does `ci_workflow_spec`.
- **B2 (blocker) ~450 lines exceeds the profile's 400-line phase hard limit.** RESOLVED (a misreading, but the size was trimmed anyway). The phase size limits apply to the phased lanes. SKELETON warns only past ~4,000 lines (plan-issue §4), and plan.md now says so. Dropped `toolchain_spec.rb`, which re-ran rubocop inside rspec: the lint gate and the CI job prove AC-5. The estimate is now ~430.
- **C1 Local Ruby absent.** ADDRESSED: added a "Preconditions for /build-feature" section to plan.md (Ruby >= 3.3, Bundler >= 2.5, a manager that reads `.ruby-version`). Q3 now warns about keg-only brew Ruby. Specs run the CLI via `RbConfig.ruby`.
- **C2 exe bit.** ADDRESSED: commit 0 runs chmod +x. AC-8 asserts mode 100755.
- **C3 AC-9 build/cwd.** ADDRESSED: the spec runs `gem build -o <tmp>` in a subprocess from the repo root. The gemspec uses `Dir.chdir(__dir__)`, and files must be committed or staged before the spec runs.
- **C4 RuboCop excludes.** ADDRESSED: `inherit_mode: merge: [Exclude]`, glob patterns, `fixtures/**/*` added, MFA metadata in the gemspec, `RSpec/DescribeClass` off for integration specs.
- **C5 AC-6 Python version.** ADDRESSED: the test asserts `== (3, 12)`, and CI's python job sets `working-directory: lab`.
- **C6 Lab package layout.** ADDRESSED: a virtual uv project with flat modules (`lab/graph.py`, as the docs and profile say) and pytest `pythonpath = ["."]`. The alternative is recorded as questions.md Q6.
- **C7 .claude/logs and settings.local.json not ignored.** ADDRESSED: both added to `.gitignore` and AC-8. Commit 0 stages `.claude/pipeline.md` by explicit path.
- **C8 analyze without PATH.** ADDRESSED: it's a usage error with exit 64. Added scenario AC-10.
- **C9 AC-7 partial steps.** ADDRESSED: AC-7 lists all six commands and the lockfile platform.
- **N1** permissions and concurrency in CI: adopted. **N2** full patch version in `.ruby-version`: adopted. **N3** subprocess specs inherit `RUBYOPT=-rbundler/setup`, and `exe/` gets no `$LOAD_PATH` hack: noted in design.md. **N4** keep `*.gem` ignored: already planned.

### Review comments, rev 2 (2026-12-20)

- Thread ce61c5a6, Josh (owner), on Open questions Q2: "use mise and just do 3.3 for now; expand later." **Applied.** Q2 RESOLVED (Ruby 3.3 only in CI) and Q3 RESOLVED (mise). plan.md's preconditions name mise. No scenario, design or commit-order change, so no adversary re-run.

## 2026-12-21: Approval

- Approved by Josh in chat: "approve revision 2". The open questions Q1, Q4, Q5 and Q6 were folded in as "proposed answer accepted" (Q1 also records the chat decisions: OptionParser, `exe/`). That rendered **rev 3, "Approved answers folded in"**, which is the approved revision, with no change to the scenarios or the design.
- The issue #1 body now carries the acceptance block (rev 3).
- Integration branch: `feature/001-repo-skeleton` (pushed). Worktree: `.claude/worktrees/001-repo-skeleton`.
- Deviation from the order of work: `.claude/pipeline.md` is committed with the plan commit, not in commit 0, so the profile exists on the feature branch for `/build-feature`. Commit 0 no longer needs to add it.
