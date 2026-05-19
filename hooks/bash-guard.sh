#!/bin/bash
# ABOUTME: Pre-tool hook that blocks destructive and unauthorized bash commands before execution.
# ABOUTME: Fires on every Bash tool call and halts if a known dangerous pattern is matched.

INPUT=$(cat)
CMD=$(echo "$INPUT" | jq -r '.tool_input.command // empty' 2>/dev/null)

[ -z "$CMD" ] && exit 0

block() {
  echo "BLOCKED by bash-guard: $1" >&2
  echo "Command was: $CMD" >&2
  exit 2
}

# ── Git write operations (require explicit user authorization) ────────────────

# git push — external and irreversible
if echo "$CMD" | grep -qE 'git\s+push(\s|$)'; then
  block "git push is blocked — requires explicit user authorization"
fi

# ── Destructive git operations ────────────────────────────────────────────────

# Hard reset discards uncommitted work
if echo "$CMD" | grep -qE 'git\s+reset\s+--hard'; then
  block "git reset --hard discards uncommitted work — confirm first"
fi

# Nuke working tree
if echo "$CMD" | grep -qE 'git\s+(checkout|restore)\s+\.'; then
  block "git checkout . / git restore . discards all uncommitted changes"
fi

# Force-delete branches
if echo "$CMD" | grep -qE 'git\s+branch\s+-D'; then
  block "git branch -D force-deletes branches — confirm first"
fi

# ── Indirect git bypass paths ─────────────────────────────────────────────────

# node -e / node --eval combined with shell execution or git patterns
if echo "$CMD" | grep -qE 'node\s+(-e|--eval)' && \
   echo "$CMD" | grep -qiE '(child_process|execSync|spawnSync|shelljs|git\s+push)'; then
  block "node -e with shell/git execution is a bypass path — blocked"
fi

# pnpm exec git — indirect git invocation
if echo "$CMD" | grep -qE 'pnpm\s+exec\s+git(\s|$)'; then
  block "pnpm exec git is blocked — git write ops require explicit authorization"
fi

# ── Destructive filesystem operations ─────────────────────────────────────────

# rm -rf without a targeted path (bare rm -rf or rm -rf / or rm -rf ~)
if echo "$CMD" | grep -qE 'rm\s+-rf\s+(/|~|\.\.|\$HOME)'; then
  block "rm -rf on root/home — too destructive"
fi

# ── SQL drops ─────────────────────────────────────────────────────────────────

if echo "$CMD" | grep -qiE 'DROP\s+(TABLE|DATABASE|SCHEMA)'; then
  block "DROP TABLE/DATABASE/SCHEMA detected — confirm first"
fi

exit 0
