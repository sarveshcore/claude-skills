# Skills

Each skill is a folder with a `SKILL.md` (YAML frontmatter + body) and any supporting files. Organized into buckets here for navigation; the installer flattens them into `<name>/SKILL.md` at whichever location your agent loads from:

| Agent | Installed to |
|---|---|
| Claude Code | `~/.claude/skills/<name>/SKILL.md` |
| Codex | `~/.agents/skills/<name>/SKILL.md` |

The format is identical on both: `name` and `description` frontmatter, then the body. The `description` is what decides when the skill fires, so write it to say exactly when the skill should and should not trigger.

To ship a skill with a project instead of installing it globally, commit it to `.agents/skills/<name>/SKILL.md` in the repo. Codex discovers those from the working directory up to the repo root.

## Engineering

Daily code work.

- **[zoom-out](./engineering/zoom-out/SKILL.md)** — Tell the agent to zoom out and map the relevant modules / callers at a higher abstraction.
- **[doc-sweep](./engineering/doc-sweep/SKILL.md)** — Sweep every doc in the repo for stale claims and fix them. Fans out cheap read-only auditors over disjoint file groups, verifies findings against source, then applies edits centrally.
- **[vibe-security](./engineering/vibe-security/SKILL.md)** — Audit a codebase for the security mistakes AI coding assistants introduce: exposed keys, broken access control, missing auth validation, client side trust, insecure payment flows. Fires on any auth, payment, or user data work. By Chris Raroque, MIT.
- **[issue](./engineering/issue/SKILL.md)** — Own a single GitHub issue end to end, from readiness checks through a reviewable pull request, stopping for approval before any Git publication.

## Productivity

Non-code workflow.

- **[grill-me](./productivity/grill-me/SKILL.md)** — Relentlessly interview the user about a plan or design until every branch of the decision tree is resolved.
- **[handoff](./productivity/handoff/SKILL.md)** — Compact the current conversation into a handoff document for the next session.
- **[caveman](./productivity/caveman/SKILL.md)** — Ultra-compressed responses. Cuts ~75% of tokens without losing technical accuracy.
- **[find-skills](./productivity/find-skills/SKILL.md)** — Discover and install agent skills when you ask "how do I do X" or "is there a skill for X".
- **[full-output-enforcement](./productivity/full-output-enforcement/SKILL.md)** — Overrides default truncation behavior. Bans placeholder patterns and handles token-limit splits cleanly.

## Frontend

UI / design / library lookups.

- **[frontend-design](./frontend/frontend-design/SKILL.md)** — Distinctive, production-grade frontend code. Avoids generic AI aesthetics. Ships with a `reference/` library on typography, color, spatial, motion, interaction, responsive, and UX writing.
- **[frontend-taste](./frontend/frontend-taste/SKILL.md)** — Image first frontend workflow with six archetypes, production engineering guardrails, motion discipline, and a final anti slop gate. Fires on any UI, page, component, or mobile screen work.
- **[context7-mcp](./frontend/context7-mcp/SKILL.md)** — Trigger Context7 MCP for library / framework / API docs instead of relying on training data.
- **[imagegen-frontend-web](./frontend/imagegen-frontend-web/SKILL.md)** — Generate premium website design references, one horizontal image per section, with a consistent palette and a narrative concept spine across the set.
- **[imagegen-frontend-mobile](./frontend/imagegen-frontend-mobile/SKILL.md)** — The same discipline for mobile: app-native screen concepts and flows, framed in a subtle phone mockup, with strong multi-screen consistency.
- **[image-to-code](./frontend/image-to-code/SKILL.md)** — Generate the design image first, analyze it, then implement the site to match. Built for Codex, and works anywhere image generation is available.
- **[stitch-design-taste](./frontend/stitch-design-taste/SKILL.md)** — Generates agent-friendly `DESIGN.md` files that enforce premium, anti-generic UI standards: strict typography, calibrated color, asymmetric layouts, and performance budgets.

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
