# Pipeline learnings

Lessons from each feature's retrospective, newest first. Each one links to the
retrospective it came from.

## 001-repo-skeleton (#1, PR #13): verdict FRICTION

Source: [`specs/001-repo-skeleton/RETROSPECTIVE.md`](001-repo-skeleton/RETROSPECTIVE.md)

1. **Never pipe a gate command into `grep`, `tail` or `head`.** The pipe hides the exit status, and at least three build commits went in without a verified gate. Run gates under `set -euo pipefail` (or one strict gate script), and enforce it with a hook on `git commit` and `git push` rather than by instruction.
2. **Every invariant a design states needs its library defaults named.** For claims such as "never calls exit" or "never writes", the adversary names the library behaviours that break the claim, and the plan adds a failure path or scenario for each. OptionParser's hidden `--version` and completion options would have been caught at planning.
3. **Keep `orchestration-log.md` going after approval.** `/build-feature` and `/qa-feature` append at each stop: findings, deviations, the revert-proof method, size estimated vs actual, and gate incidents. The PR body should not be the only record.
4. **Log exit codes, and don't clip commands.** Without exit codes in the activity log, a retrospective can't verify that any gate passed.
5. **Revert-proofing a SKELETON greenfield repo:** revert-proof against the skeleton commit, stub any missing infra files, and record the baseline and stubs in `build.json`. `plan-review --spec-dirs` takes a comma-separated list; a space-separated second dir is silently dropped.
