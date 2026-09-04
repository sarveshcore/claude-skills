# Hooks

Shell scripts that Claude Code and Codex run at specific points in the tool call lifecycle (PreToolUse, PostToolUse, and so on). Both harnesses use the same JSON shape: Claude Code in `~/.claude/settings.json`, Codex in `~/.codex/hooks.json`.

## Available

- **[bash-guard.sh](./bash-guard.sh)** — `PreToolUse` hook on the Bash tool. Blocks destructive commands (`git push`, `git reset --hard`, `git branch -D`, `rm -rf /`, `DROP TABLE`, etc.) before they execute. Customize the blocklist by editing the script.
- **[auto-format.sh](./auto-format.sh)** — `PostToolUse` hook on Edit/Write. Runs the project-local Prettier against any edited TS/JS/JSON/CSS file. Silently skips if no project-local Prettier is installed (no global dependency).

## Wiring up

`./install.sh` copies the scripts to `~/.claude/hooks/` and `~/.codex/hooks/`, then merges the wiring into `~/.claude/settings.json` and `~/.codex/hooks.json` using `jq`. Existing keys in those files are kept and a rerun does not duplicate entries. The result looks like this (Claude paths shown; Codex uses `~/.codex/hooks/`):

```json
{
  "hooks": {
    "PreToolUse": [
      {
        "matcher": "Bash",
        "hooks": [
          { "type": "command", "command": "bash /Users/you/.claude/hooks/bash-guard.sh" }
        ]
      }
    ],
    "PostToolUse": [
      {
        "matcher": "Edit|Write",
        "hooks": [
          { "type": "command", "command": "bash /Users/you/.claude/hooks/auto-format.sh", "async": true }
        ]
      }
    ]
  }
}
```

`auto-format` runs asynchronously so a slow Prettier never blocks the agent. If `jq` is not installed the installer prints this block for you to paste in by hand.

## Requirements

- `jq` must be on PATH (hooks parse JSON from stdin, and the installer uses it to merge the wiring).
- `auto-format.sh` looks for `<project-root>/node_modules/.bin/prettier`. If your project doesn't use Prettier, the hook is a no-op.

## Customizing bash-guard

Add or remove patterns by editing the script. Each pattern is one `grep -qE` block that calls `block "reason"`. Keep the reason message short, it surfaces directly to the agent.
