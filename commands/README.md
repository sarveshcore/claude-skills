# Commands

Custom slash commands. Each is a markdown file whose name becomes the command: `doc-sweep.md` → `/doc-sweep`.

Claude Code loads these from `~/.claude/commands/`. Codex has no equivalent, so the installer skips this directory for Codex targets.

## Available

- **[/doc-sweep](./doc-sweep.md)** — Sweep the repo's docs for stale claims and fix them. Thin wrapper over the `doc-sweep` skill.
- **[/watch-pushes](./watch-pushes.md)** — Watch the current repo for new pushes and alert on branch, hash, and description. Calling it with no argument toggles it on or off.

## Format

```yaml
---
description: One line shown in the slash command menu.
# optional:
# argument-hint: "What to type after the command"
---

The prompt body. `$ARGUMENTS` interpolates whatever the user typed after the command.
```
