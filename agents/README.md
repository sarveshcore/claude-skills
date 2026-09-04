# Agents

Hand written sub agents you can dispatch from the main session. Each exists twice: a markdown file with YAML frontmatter for Claude Code, and a TOML file in `codex/` for Codex. Same seven agents, same instructions, harness specific packaging.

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

The body is the agent's system prompt, written in second person ("You are…"), describing its mission, principles, and process.

## Codex format

Codex reads agents from `~/.codex/agents/*.toml`. The installer copies `codex/*.toml` there.

```toml
name = "kebab-case-name"
description = "When to use this agent."
nickname_candidates = ["Scout", "Probe"]   # optional
model = "gpt-5.6-terra"                     # optional, defaults to the session model
model_reasoning_effort = "low"              # optional
sandbox_mode = "read-only"                  # optional
developer_instructions = """
The system prompt, same content as the markdown body.
"""
```

## Model routing

Set `model` by role rather than defaulting everything to the most capable option:

| Role | Model |
|---|---|
| Exploration, search, read only investigation | `haiku` |
| Coding and implementation | `sonnet` |
| Planning and architecture | `opus` |

Orchestration (the main session) keeps the session default. On Codex the same idea applies through `model` and `model_reasoning_effort` in the TOML file: cheap model and low effort for read only work, default for implementation, higher effort for planning.

## Customizing

Edit the model field to control cost and quality. Edit the description to refine when the harness routes work to the agent. The system prompt body is yours to rewrite for your domain. Keep the markdown and TOML versions in step when you change one.
