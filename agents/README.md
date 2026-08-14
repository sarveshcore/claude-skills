# Agents

Hand-written sub-agents you can dispatch with the `Agent` tool. Each is a single markdown file with YAML frontmatter and a system prompt.

## Available

- **[architecture-advisor](./architecture-advisor.md)** — System design, framework decisions, major refactor planning, evaluating technical approaches. Pragmatic, YAGNI-first, presents 2-3 options with trade-offs.
- **[bug-hunter](./bug-hunter.md)** — Tracks root causes of runtime errors, logic bugs, test failures, performance regressions. Methodical detective approach.
- **[code-security-reviewer](./code-security-reviewer.md)** — Comprehensive quality, security, and efficiency review after a logical code chunk. Catches OWASP-style issues, dead code, perf footguns.
- **[test-writer](./test-writer.md)** — Writes test coverage for new features, regression tests for bug fixes, and updated tests during refactors. Runs on `sonnet`.
- **[issue-reader](./issue-reader.md)** — Low-cost read-only analyst for GitHub issues, contracts, code, tests, and Git state. Also does the independent adversarial review pass. Runs on `haiku` to keep a premium model off routine scans.
- **[workspace-conductor](./workspace-conductor.md)** — Google Workspace operations: Gmail, Docs, Drive, Calendar, Meet. Runs on `haiku`.
- **[professor-timmy](./professor-timmy.md)** — Explains anything in plain terms, grounded in the actual code rather than a textbook answer. Trigger it when you want a concept, bug, or decision unpacked. Runs on `sonnet`.

## Frontmatter format

```yaml
---
name: kebab-case-name
description: When to use this agent. Include 1-3 concrete examples in the description for better routing.
model: opus | sonnet | haiku   # which model the agent runs on
color: pink | blue | cyan | ...  # optional, for UI
---
```

The body is the agent's system prompt — written in second person ("You are…"), describing its mission, principles, and process.

## Model routing

Set `model` by role rather than defaulting everything to the most capable option:

| Role | Model |
|---|---|
| Exploration, search, read only investigation | `haiku` |
| Coding and implementation | `sonnet` |
| Planning and architecture | `opus` |

Orchestration (the main session) keeps the session default.

## Customizing

Edit the model field to control cost/quality. Edit the description to refine when Claude Code auto-routes work to the agent. The system-prompt body is yours to rewrite for your domain.
