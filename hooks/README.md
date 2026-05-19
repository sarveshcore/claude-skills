# Hooks

Shell scripts that Claude Code runs at specific points in the tool-call lifecycle (PreToolUse, PostToolUse, etc.). Configure them in `~/.claude/settings.json`.

## Available

- **[bash-guard.sh](./bash-guard.sh)** — `PreToolUse` hook on the Bash tool. Blocks destructive commands (`git push`, `git reset --hard`, `git branch -D`, `rm -rf /`, `DROP TABLE`, etc.) before they execute. Customize the blocklist by editing the script.
- **[auto-format.sh](./auto-format.sh)** — `PostToolUse` hook on Edit/Write. Runs the project-local Prettier against any edited TS/JS/JSON/CSS file. Silently skips if no project-local Prettier is installed (no global dependency).

## Wiring up

After `./install.sh` copies the scripts to `~/.claude/hooks/`, add to `~/.claude/settings.json`:

```json
{
  "hooks": {
    "PreToolUse": [
      {
        "matcher": "Bash",
        "hooks": [
          { "type": "command", "command": "~/.claude/hooks/bash-guard.sh" }
        ]
      }
    ],
    "PostToolUse": [
      {
        "matcher": "Edit|Write",
        "hooks": [
          { "type": "command", "command": "~/.claude/hooks/auto-format.sh" }
        ]
      }
    ]
  }
}
```

If `~/.claude/settings.json` already exists, merge into the existing `hooks` object rather than overwriting it.

## Requirements

- `jq` must be on PATH (hooks parse JSON from stdin).
- `auto-format.sh` looks for `<project-root>/node_modules/.bin/prettier`. If your project doesn't use Prettier, the hook is a no-op.

## Customizing bash-guard

Add or remove patterns by editing the script. Each pattern is one `grep -qE` block that calls `block "reason"`. Keep the reason message short — it surfaces directly to the agent.
