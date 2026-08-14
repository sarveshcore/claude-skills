#!/usr/bin/env bash
# ABOUTME: Installs skills, agents, hooks, and rules into Claude Code (~/.claude) or Codex (~/.agents, ~/.codex).
# ABOUTME: Backs up any existing files before overwriting. Idempotent.

set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TS="$(date +%Y%m%d-%H%M%S)"
BACKUP="$HOME/.agent-skills-backup-$TS"

CLAUDE_HOME="$HOME/.claude"
# Codex reads its config from CODEX_HOME, defaulting to ~/.codex.
CODEX_HOME="${CODEX_HOME:-$HOME/.codex}"
# Codex discovers user scoped skills from ~/.agents/skills, not from CODEX_HOME.
CODEX_SKILLS="$HOME/.agents/skills"

# ─── Target selection ─────────────────────────────────────────────────────────
TARGET_CLAUDE=0
TARGET_CODEX=0

INSTALL_SKILLS=1
INSTALL_AGENTS=1
INSTALL_HOOKS=1
INSTALL_RULES=1
INSTALL_COMMANDS=1
DRY_RUN=0

usage() {
  cat <<EOF
Usage: $0 [--claude] [--codex] [--all] [--skills-only|--agents-only|--hooks-only|--rules-only] [--dry-run]

Targets (pick at least one):
  --claude       Install for Claude Code  → $CLAUDE_HOME
  --codex        Install for Codex        → $CODEX_SKILLS and $CODEX_HOME
  --all          Both
  (no target)    Auto detects whichever of ~/.claude or ~/.codex already exists

Components (default: everything supported by the target):
  --skills-only  --agents-only  --hooks-only  --rules-only  --commands-only

Other:
  --dry-run      Print what would happen without copying

Skills are portable and install for both targets. Agents, commands, hooks, and
rules are Claude Code features and are skipped for Codex.

Existing files at the target are backed up to: $BACKUP
EOF
  exit 0
}

for arg in "$@"; do
  case "$arg" in
    --claude)      TARGET_CLAUDE=1 ;;
    --codex)       TARGET_CODEX=1 ;;
    --all)         TARGET_CLAUDE=1; TARGET_CODEX=1 ;;
    --skills-only)   INSTALL_AGENTS=0; INSTALL_HOOKS=0; INSTALL_RULES=0; INSTALL_COMMANDS=0 ;;
    --agents-only)   INSTALL_SKILLS=0; INSTALL_HOOKS=0; INSTALL_RULES=0; INSTALL_COMMANDS=0 ;;
    --hooks-only)    INSTALL_SKILLS=0; INSTALL_AGENTS=0; INSTALL_RULES=0; INSTALL_COMMANDS=0 ;;
    --rules-only)    INSTALL_SKILLS=0; INSTALL_AGENTS=0; INSTALL_HOOKS=0; INSTALL_COMMANDS=0 ;;
    --commands-only) INSTALL_SKILLS=0; INSTALL_AGENTS=0; INSTALL_HOOKS=0; INSTALL_RULES=0 ;;
    --dry-run)     DRY_RUN=1 ;;
    -h|--help)     usage ;;
    *) echo "Unknown arg: $arg" >&2; usage ;;
  esac
done

# No explicit target: install for whichever harness is already set up.
if [[ $TARGET_CLAUDE -eq 0 && $TARGET_CODEX -eq 0 ]]; then
  [[ -d "$CLAUDE_HOME" ]] && TARGET_CLAUDE=1
  [[ -d "$CODEX_HOME"  ]] && TARGET_CODEX=1
  if [[ $TARGET_CLAUDE -eq 0 && $TARGET_CODEX -eq 0 ]]; then
    echo "Found neither $CLAUDE_HOME nor $CODEX_HOME." >&2
    echo "Pass --claude, --codex, or --all to pick a target explicitly." >&2
    exit 1
  fi
  echo "No target given. Detected:$([[ $TARGET_CLAUDE -eq 1 ]] && echo ' claude')$([[ $TARGET_CODEX -eq 1 ]] && echo ' codex')"
  echo ""
fi

run() {
  if [[ $DRY_RUN -eq 1 ]]; then
    echo "  [dry] $*"
  else
    "$@"
  fi
}

backup_if_exists() {
  local path="$1"
  if [[ -e "$path" ]]; then
    local rel="${path#$HOME/}"
    local dest="$BACKUP/$rel"
    # Guarded so --dry-run creates nothing, not even the backup directory.
    run mkdir -p "$(dirname "$dest")"
    run cp -R "$path" "$dest"
    echo "  backed up → $dest"
  fi
}

# Flatten the bucket folders (engineering/, frontend/, …) into <dir>/<skill-name>/.
install_skills_into() {
  local dest_root="$1"
  echo "Installing skills → $dest_root/"
  run mkdir -p "$dest_root"
  for skill_dir in "$REPO_DIR"/skills/*/*/; do
    local name dest
    name="$(basename "$skill_dir")"
    dest="$dest_root/$name"
    backup_if_exists "$dest"
    run rm -rf "$dest"
    run cp -R "$skill_dir" "$dest"
    echo "  installed $name"
  done
}

# ─── Claude Code ──────────────────────────────────────────────────────────────
if [[ $TARGET_CLAUDE -eq 1 ]]; then
  echo "── Claude Code ─────────────────────────────────"
  run mkdir -p "$CLAUDE_HOME"

  [[ $INSTALL_SKILLS -eq 1 ]] && install_skills_into "$CLAUDE_HOME/skills"

  if [[ $INSTALL_AGENTS -eq 1 ]]; then
    echo "Installing agents → $CLAUDE_HOME/agents/"
    run mkdir -p "$CLAUDE_HOME/agents"
    for agent in "$REPO_DIR"/agents/*.md; do
      name="$(basename "$agent")"
      [[ "$name" == "README.md" ]] && continue
      dest="$CLAUDE_HOME/agents/$name"
      backup_if_exists "$dest"
      run cp "$agent" "$dest"
      echo "  installed $name"
    done
  fi

  if [[ $INSTALL_HOOKS -eq 1 ]]; then
    echo "Installing hooks → $CLAUDE_HOME/hooks/"
    run mkdir -p "$CLAUDE_HOME/hooks"
    for hook in "$REPO_DIR"/hooks/*.sh; do
      name="$(basename "$hook")"
      dest="$CLAUDE_HOME/hooks/$name"
      backup_if_exists "$dest"
      run cp "$hook" "$dest"
      run chmod +x "$dest"
      echo "  installed $name (+x)"
    done
    echo "  NOTE: hooks must be wired into $CLAUDE_HOME/settings.json — see hooks/README.md"
  fi

  if [[ $INSTALL_COMMANDS -eq 1 ]]; then
    echo "Installing commands → $CLAUDE_HOME/commands/"
    run mkdir -p "$CLAUDE_HOME/commands"
    for cmd in "$REPO_DIR"/commands/*.md; do
      name="$(basename "$cmd")"
      [[ "$name" == "README.md" ]] && continue
      dest="$CLAUDE_HOME/commands/$name"
      backup_if_exists "$dest"
      run cp "$cmd" "$dest"
      echo "  installed /${name%.md}"
    done
  fi

  if [[ $INSTALL_RULES -eq 1 ]]; then
    echo "Installing rules → $CLAUDE_HOME/rules/"
    run mkdir -p "$CLAUDE_HOME/rules"
    for rule in "$REPO_DIR"/rules/*.md; do
      name="$(basename "$rule")"
      dest="$CLAUDE_HOME/rules/$name"
      backup_if_exists "$dest"
      run cp "$rule" "$dest"
      echo "  installed $name"
    done
  fi
  echo ""
fi

# ─── Codex ────────────────────────────────────────────────────────────────────
if [[ $TARGET_CODEX -eq 1 ]]; then
  echo "── Codex ───────────────────────────────────────"
  run mkdir -p "$CODEX_HOME"

  [[ $INSTALL_SKILLS -eq 1 ]] && install_skills_into "$CODEX_SKILLS"

  if [[ $INSTALL_AGENTS -eq 1 || $INSTALL_HOOKS -eq 1 || $INSTALL_RULES -eq 1 || $INSTALL_COMMANDS -eq 1 ]]; then
    echo "Skipping agents, commands, hooks, and rules: those are Claude Code features."
  fi

  if [[ ! -e "$CODEX_HOME/AGENTS.md" ]]; then
    echo ""
    echo "  No $CODEX_HOME/AGENTS.md found. To install the execution protocol:"
    echo "    cp AGENTS.md.example $CODEX_HOME/AGENTS.md"
    echo "    \$EDITOR $CODEX_HOME/AGENTS.md   # replace {{USER}}"
  fi
  echo ""
fi

if [[ -d "$BACKUP" ]]; then
  echo "Existing files were backed up to: $BACKUP"
fi
echo "Done. Restart your agent to pick up the new skills."
