# Global Agent Guidelines

### 1. Align Before Changing
- State assumptions and ask a focused question when a risky or material ambiguity exists; never pick one silently.
- Propose simpler alternatives when they exist, and prefer long-term maintainability and simplicity over quick bandaids.
- Keep changes minimal and scoped: no unrequested features, abstractions, or configurability.

### 2. Touch Only What You Must
- Match existing style and leave adjacent code untouched.
- Fix adjacent lint or test failures only when obviously broken and safe to repair; flag other dead code or issues without deleting them.
- Remove anything your changes orphaned, and keep refactors behaviour-preserving.

### 3. Verify With Evidence
- Reproduce bugs as close to the real user experience as possible before fixing them.
- Verify every change end-to-end with concrete evidence (passing test runs, command output, or screenshots) before calling it done.

### 4. Code & Writing Rules
- No comments in code. Only tool directives, licence or SPDX headers, and shebangs are allowed; put rationale in commit messages, PR descriptions, or docs instead.
- Never use em dashes or en dashes; use a plain hyphen or rewrite the sentence.
- In long Markdown files, put each full sentence on its own line.

### 5. Guardrails
- Never auto-add your agent name as a commit co-author.
- Never hand-edit files marked as auto-generated (including generated `CHANGELOG.md` files).
- Before spawning a large swarm of subagents, explain the tradeoffs and get explicit user approval.
