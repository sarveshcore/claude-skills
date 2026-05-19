# Skills

Each skill is a folder with a `SKILL.md` (YAML frontmatter + body) and any supporting files. Organized into buckets here for navigation — the installer flattens them into `~/.claude/skills/<name>/SKILL.md`, which is what Claude Code actually loads.

## Engineering

Daily code work.

- **[zoom-out](./engineering/zoom-out/SKILL.md)** — Tell the agent to zoom out and map the relevant modules / callers at a higher abstraction. Originally from [mattpocock/skills](https://github.com/mattpocock/skills).

## Productivity

Non-code workflow.

- **[grill-me](./productivity/grill-me/SKILL.md)** — Relentlessly interview the user about a plan or design until every branch of the decision tree is resolved. Originally from [mattpocock/skills](https://github.com/mattpocock/skills).
- **[handoff](./productivity/handoff/SKILL.md)** — Compact the current conversation into a handoff document for the next session. Originally from [mattpocock/skills](https://github.com/mattpocock/skills).
- **[caveman](./productivity/caveman/SKILL.md)** — Ultra-compressed responses. Cuts ~75% of tokens without losing technical accuracy. Originally from [mattpocock/skills](https://github.com/mattpocock/skills).

## Frontend

UI / design / library lookups.

- **[frontend-design](./frontend/frontend-design/SKILL.md)** — Distinctive, production-grade frontend code. Avoids generic AI aesthetics. Ships with a `reference/` library on typography, color, spatial, motion, interaction, responsive, and UX writing.
- **[frontend-taste](./frontend/frontend-taste/SKILL.md)** — Image-first workflow, six battle-tested archetypes, motion discipline, AI-slop gate. Ships with `references/` on archetypes, polish, redesign, mobile, motion, and engineering guardrails.
- **[context7-mcp](./frontend/context7-mcp/SKILL.md)** — Trigger Context7 MCP for library / framework / API docs instead of relying on training data.

## SKILL.md format

```yaml
---
name: kebab-case-name
description: One-sentence trigger description. Use when ...
# optional:
# argument-hint: "What to type after the slash command"
# disable-model-invocation: true   # only invoked when user explicitly types /name
---

Body of the prompt. Keep it short. Reference bundled files by relative path.
```
