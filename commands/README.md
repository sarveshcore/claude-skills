# Commands

Custom slash commands. Each is a markdown file whose name becomes the command: `doc-sweep.md` → `/doc-sweep`.

Claude Code loads these from `~/.claude/commands/`. Codex loads the same files as custom prompts from `~/.codex/prompts/`. When a command uses Claude only tools, put a Codex variant with the same file name in `commands/codex/` and the installer prefers it for the Codex target.

## Available

- **[/doc-sweep](./doc-sweep.md)** — Sweep the repo's docs for stale claims and fix them. Thin wrapper over the `doc-sweep` skill.
- **[/watch-pushes](./watch-pushes.md)** — Watch the current repo for new pushes and alert on branch, hash, and description. Calling it with no argument toggles it on or off.
- **[/learning-scout](./learning-scout.md)** — Interview you to find where learning would have the biggest impact right now, then research a short, just in time resource list and deliver it as a spreadsheet. A Codex variant lives in `codex/`.

## Format

```yaml
---
description: One line shown in the slash command menu.
# optional:
# argument-hint: "What to type after the command"
---

The prompt body. `$ARGUMENTS` interpolates whatever the user typed after the command.
```
