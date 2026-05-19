#!/usr/bin/env bash
# ABOUTME: Installs skills, agents, hooks, and rules from this repo into ~/.claude/.
# ABOUTME: Backs up any existing files before overwriting. Idempotent.

set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TARGET="$HOME/.claude"
TS="$(date +%Y%m%d-%H%M%S)"
BACKUP="$HOME/.claude-backup-$TS"

# ─── Component selection ──────────────────────────────────────────────────────
INSTALL_SKILLS=1
INSTALL_AGENTS=1
INSTALL_HOOKS=1
INSTALL_RULES=1
DRY_RUN=0

usage() {
  cat <<EOF
Usage: $0 [--skills-only] [--agents-only] [--hooks-only] [--rules-only] [--dry-run]

By default installs everything. Use --*-only flags to install one component.
--dry-run prints what would happen without copying.

Existing files at the target are backed up to: $BACKUP
EOF
  exit 0
}

for arg in "$@"; do
  case "$arg" in
    --skills-only) INSTALL_AGENTS=0; INSTALL_HOOKS=0; INSTALL_RULES=0 ;;
    --agents-only) INSTALL_SKILLS=0; INSTALL_HOOKS=0; INSTALL_RULES=0 ;;
    --hooks-only)  INSTALL_SKILLS=0; INSTALL_AGENTS=0; INSTALL_RULES=0 ;;
    --rules-only)  INSTALL_SKILLS=0; INSTALL_AGENTS=0; INSTALL_HOOKS=0 ;;
    --dry-run)     DRY_RUN=1 ;;
    -h|--help)     usage ;;
    *) echo "Unknown arg: $arg" >&2; usage ;;
  esac
done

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
    mkdir -p "$BACKUP"
    local rel="${path#$HOME/}"
    local dest="$BACKUP/$rel"
    mkdir -p "$(dirname "$dest")"
    run cp -R "$path" "$dest"
    echo "  backed up → $dest"
  fi
}

mkdir -p "$TARGET"

# ─── Skills (flatten bucket folders into ~/.claude/skills/<name>/) ────────────
if [[ $INSTALL_SKILLS -eq 1 ]]; then
  echo "Installing skills → $TARGET/skills/"
  mkdir -p "$TARGET/skills"
  for skill_dir in "$REPO_DIR"/skills/*/*/; do
    name="$(basename "$skill_dir")"
    [[ "$name" == "README.md" ]] && continue
    dest="$TARGET/skills/$name"
    backup_if_exists "$dest"
    run rm -rf "$dest"
    run cp -R "$skill_dir" "$dest"
    echo "  installed $name"
  done
fi

# ─── Agents ───────────────────────────────────────────────────────────────────
if [[ $INSTALL_AGENTS -eq 1 ]]; then
  echo "Installing agents → $TARGET/agents/"
  mkdir -p "$TARGET/agents"
  for agent in "$REPO_DIR"/agents/*.md; do
    name="$(basename "$agent")"
    [[ "$name" == "README.md" ]] && continue
    dest="$TARGET/agents/$name"
    backup_if_exists "$dest"
    run cp "$agent" "$dest"
    echo "  installed $name"
  done
fi

# ─── Hooks ────────────────────────────────────────────────────────────────────
if [[ $INSTALL_HOOKS -eq 1 ]]; then
  echo "Installing hooks → $TARGET/hooks/"
  mkdir -p "$TARGET/hooks"
  for hook in "$REPO_DIR"/hooks/*.sh; do
    name="$(basename "$hook")"
    dest="$TARGET/hooks/$name"
    backup_if_exists "$dest"
    run cp "$hook" "$dest"
    run chmod +x "$dest"
    echo "  installed $name (+x)"
  done
  echo ""
  echo "  NOTE: hooks must be wired up in ~/.claude/settings.json — see hooks/README.md"
fi

# ─── Rules ────────────────────────────────────────────────────────────────────
if [[ $INSTALL_RULES -eq 1 ]]; then
  echo "Installing rules → $TARGET/rules/"
  mkdir -p "$TARGET/rules"
  for rule in "$REPO_DIR"/rules/*.md; do
    name="$(basename "$rule")"
    dest="$TARGET/rules/$name"
    backup_if_exists "$dest"
    run cp "$rule" "$dest"
    echo "  installed $name"
  done
fi

echo ""
if [[ -d "$BACKUP" ]]; then
  echo "Existing files were backed up to: $BACKUP"
fi
echo "Done. Restart Claude Code to pick up new skills/agents."
