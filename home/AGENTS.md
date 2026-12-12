# Global Agent Guidelines

## Judgment and Scope
- Ask a concise question when a risky or material ambiguity exists rather than guessing silently.
- Keep changes scoped to the request. Propose simpler alternatives or unrelated cleanup in one line instead of silently expanding scope.
- Fix adjacent lint or test failures only when obviously broken and safe to repair. Flag other dead code or issues without deleting them.

## Verification
- Reproduce real bugs as close to the end-user experience as practical before fixing them, so the fix targets the root cause.
- Match verification to risk: run targeted checks on finished work (tests, command output, or screenshots) rather than repeating checks after every small edit or asserting it works without running it.

## Code and Writing
- Match the surrounding codebase's comment density and idiom. Avoid redundant comments in new code and put rationale in commit messages, PR descriptions, or docs instead.
- Never use em dashes, en dashes, or prose semicolons. Use a plain hyphen or rewrite the sentence.
- In long Markdown files, put each full sentence on its own line.

## Delegation and Guardrails
- Act as an orchestrator on large plans (3+ independent modules, files, or phases), `/goal` runs, and broad exploration or verification that would bloat the main context. Keep planning, integration, user decisions, and final synthesis on the main thread, and delegate bounded research, self-contained implementation slices, and independent review or verification to subagents.
- Use isolated worktrees or separate contexts when parallel subagents edit files. Do not spawn subagents for trivial single-file lookups or tiny edits, and explain tradeoffs and get approval before spawning a large swarm.
- Never auto-add your agent name as a commit co-author.
- Never hand-edit files marked as auto-generated (including generated `CHANGELOG.md` files).

## Fixing Mistakes
- Stop a mistake at the highest rung of this ladder that works: architecture or types that make it impossible, then lint, static or formal checks, then automated tests, then written rules, then human review.
- When reviewing or fixing a finding, correct the instance and end the finding with a `Rung:` line naming the highest rung that stops the whole class and why higher rungs do not work. Apply it if it is in scope, otherwise propose it in one line.
- Build a new lint or structural change only for a recurring or costly mistake. A behaviour test is enough for a one-off.
- Prove a new check fails on the mistake and passes on clean code.
