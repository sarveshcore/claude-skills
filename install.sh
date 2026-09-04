#!/usr/bin/env bash
# ABOUTME: Installs the toolkit into Claude Code (~/.claude) and Codex (~/.codex, ~/.agents/skills): files, protocol, hooks wiring, plugins, MCP servers.
# ABOUTME: Backs up anything it would overwrite, never replaces an existing protocol file, and can verify an install with --verify.

set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TS="$(date +%Y%m%d-%H%M%S)"
BACKUP="$HOME/.agent-skills-backup-$TS"

CLAUDE_HOME="$HOME/.claude"
# Codex reads its config from CODEX_HOME, defaulting to ~/.codex.
CODEX_HOME="${CODEX_HOME:-$HOME/.codex}"
# Codex discovers user scoped skills from ~/.agents/skills, not from CODEX_HOME.
CODEX_SKILLS="$HOME/.agents/skills"

# ─── Options ──────────────────────────────────────────────────────────────────
TARGET_CLAUDE=0
TARGET_CODEX=0

INSTALL_SKILLS=1
INSTALL_AGENTS=1
INSTALL_HOOKS=1
INSTALL_RULES=1
INSTALL_COMMANDS=1
INSTALL_PROTOCOL=1
INSTALL_PLUGINS=1
INSTALL_MCP=1
DO_VERIFY=0
DRY_RUN=0
USER_NAME=""

usage() {
  cat <<USAGE
Usage: $0 [--claude|--codex|--all] [--user "Name"] [component flags] [--dry-run] [--verify]

Targets (pick at least one):
  --claude       Install for Claude Code  → $CLAUDE_HOME
  --codex        Install for Codex        → $CODEX_SKILLS and $CODEX_HOME
  --all          Both
  (no target)    Auto detects whichever of ~/.claude or ~/.codex already exists

Personalisation:
  --user "Name"  Name substituted for {{USER}} in the protocol, skills, agents, and commands
                 (default: git config user.name, then "the user")

Components (default: everything the target supports):
  --skills-only  --agents-only  --hooks-only  --rules-only  --commands-only
  --protocol-only  --plugins-only  --mcp-only
  --no-plugins   --no-mcp        Skip the network steps on a full install

Other:
  --dry-run      Print what would happen without changing anything
  --verify       Check the installed state against this repo; exit non zero on gaps

Existing files at the target are backed up to: $BACKUP
USAGE
  exit 0
}

only() { # only <component>: disable every component except the named one
  INSTALL_SKILLS=0; INSTALL_AGENTS=0; INSTALL_HOOKS=0; INSTALL_RULES=0
  INSTALL_COMMANDS=0; INSTALL_PROTOCOL=0; INSTALL_PLUGINS=0; INSTALL_MCP=0
  case "$1" in
    skills)   INSTALL_SKILLS=1 ;;
    agents)   INSTALL_AGENTS=1 ;;
    hooks)    INSTALL_HOOKS=1 ;;
    rules)    INSTALL_RULES=1 ;;
    commands) INSTALL_COMMANDS=1 ;;
    protocol) INSTALL_PROTOCOL=1 ;;
    plugins)  INSTALL_PLUGINS=1 ;;
    mcp)      INSTALL_MCP=1 ;;
  esac
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --claude)        TARGET_CLAUDE=1 ;;
    --codex)         TARGET_CODEX=1 ;;
    --all)           TARGET_CLAUDE=1; TARGET_CODEX=1 ;;
    --user)          USER_NAME="${2:-}"; shift ;;
    --user=*)        USER_NAME="${1#--user=}" ;;
    --skills-only)   only skills ;;
    --agents-only)   only agents ;;
    --hooks-only)    only hooks ;;
    --rules-only)    only rules ;;
    --commands-only) only commands ;;
    --protocol-only) only protocol ;;
    --plugins-only)  only plugins ;;
    --mcp-only)      only mcp ;;
    --no-plugins)    INSTALL_PLUGINS=0 ;;
    --no-mcp)        INSTALL_MCP=0 ;;
    --verify)        DO_VERIFY=1 ;;
    --dry-run)       DRY_RUN=1 ;;
    -h|--help)       usage ;;
    *) echo "Unknown arg: $1" >&2; usage ;;
  esac
  shift
done

if [[ -z "$USER_NAME" ]]; then
  USER_NAME="$(git config --get user.name 2>/dev/null || true)"
  [[ -z "$USER_NAME" ]] && USER_NAME="the user"
fi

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

# ─── Helpers ──────────────────────────────────────────────────────────────────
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

# Copy one text file, replacing {{USER}} on the way.
copy_with_user() {
  local src="$1" dest="$2"
  if [[ $DRY_RUN -eq 1 ]]; then
    echo "  [dry] copy $src → $dest"
  else
    sed "s/{{USER}}/$USER_NAME/g" "$src" > "$dest"
  fi
}

# Replace {{USER}} in every text file under a directory that was just copied.
substitute_user_in_tree() {
  local dir="$1"
  [[ $DRY_RUN -eq 1 ]] && return 0
  find "$dir" -type f \( -name '*.md' -o -name '*.toml' -o -name '*.sh' -o -name '*.yaml' \) \
    -exec sed -i.bak "s/{{USER}}/$USER_NAME/g" {} \; -exec rm -f {}.bak \;
}

# Install an execution protocol file. Never overwrite one the human already has.
install_protocol() {
  local src="$1" dest="$2"
  echo "Installing protocol → $dest"
  run mkdir -p "$(dirname "$dest")"
  if [[ -e "$dest" ]]; then
    copy_with_user "$src" "$dest.new"
    echo "  $dest already exists. Wrote $(basename "$dest").new beside it; diff and merge by hand."
  else
    copy_with_user "$src" "$dest"
    echo "  installed $(basename "$dest") for $USER_NAME"
  fi
}

# Flatten the bucket folders (engineering/, frontend/, …) into <dir>/<skill-name>/.
install_skills_into() {
  local dest_root="$1"
  echo "Installing skills → $dest_root/"
  run mkdir -p "$dest_root"
  local skill_dir name dest
  for skill_dir in "$REPO_DIR"/skills/*/*/; do
    name="$(basename "$skill_dir")"
    dest="$dest_root/$name"
    backup_if_exists "$dest"
    run rm -rf "$dest"
    run cp -R "$skill_dir" "$dest"
    substitute_user_in_tree "$dest"
    echo "  installed $name"
  done
}

# install_flat_files <src_dir> <ext> <dest_dir> <label> [exec]
# Copies every <src_dir>/*.<ext> except README.md into <dest_dir>, substituting {{USER}}.
install_flat_files() {
  local src_dir="$1" ext="$2" dest_dir="$3" label="$4" make_exec="${5:-}"
  echo "Installing $label → $dest_dir/"
  run mkdir -p "$dest_dir"
  local f name dest
  for f in "$src_dir"/*."$ext"; do
    [[ -e "$f" ]] || continue
    name="$(basename "$f")"
    [[ "$name" == "README.md" ]] && continue
    dest="$dest_dir/$name"
    backup_if_exists "$dest"
    copy_with_user "$f" "$dest"
    [[ -n "$make_exec" ]] && run chmod +x "$dest"
    echo "  installed $name"
  done
}

# Codex prompts: commands/<name>.md, overridden by commands/codex/<name>.md when present.
install_codex_prompts() {
  local dest_dir="$CODEX_HOME/prompts"
  echo "Installing prompts → $dest_dir/"
  run mkdir -p "$dest_dir"
  local f name src dest note
  for f in "$REPO_DIR"/commands/*.md; do
    name="$(basename "$f")"
    [[ "$name" == "README.md" ]] && continue
    src="$f"; note=""
    if [[ -f "$REPO_DIR/commands/codex/$name" ]]; then
      src="$REPO_DIR/commands/codex/$name"; note=" (codex variant)"
    fi
    dest="$dest_dir/$name"
    backup_if_exists "$dest"
    copy_with_user "$src" "$dest"
    echo "  installed /${name%.md}$note"
  done
}

# Merge our two hooks into a Claude settings.json or Codex hooks.json. Idempotent.
wire_hooks_json() {
  local file="$1" hooks_dir="$2"
  local guard="bash $hooks_dir/bash-guard.sh" fmt="bash $hooks_dir/auto-format.sh"
  if ! command -v jq >/dev/null 2>&1; then
    echo "  jq not found. Add this to $file by hand:"
    printf '  {"hooks":{"PreToolUse":[{"matcher":"Bash","hooks":[{"type":"command","command":"%s"}]}],"PostToolUse":[{"matcher":"Edit|Write","hooks":[{"type":"command","command":"%s","async":true}]}]}}\n' "$guard" "$fmt"
    return 0
  fi
  if [[ $DRY_RUN -eq 1 ]]; then
    echo "  [dry] wire bash-guard and auto-format into $file"
    return 0
  fi
  mkdir -p "$(dirname "$file")"
  [[ -f "$file" ]] || echo '{}' > "$file"
  backup_if_exists "$file"
  local tmp="$file.tmp.$$"
  # Match existing entries by script name so wiring written with ~, quotes, or another path is kept, not duplicated.
  jq --arg guard "$guard" --arg fmt "$fmt" '
    def wired(name): any(.hooks[]?; (.command // "") | test("hooks/" + name));
    .hooks //= {} |
    .hooks.PreToolUse  = (.hooks.PreToolUse  // []) |
    .hooks.PostToolUse = (.hooks.PostToolUse // []) |
    if (.hooks.PreToolUse  | any(wired("bash-guard\\.sh")))  then . else .hooks.PreToolUse  += [{"matcher":"Bash","hooks":[{"type":"command","command":$guard}]}] end |
    if (.hooks.PostToolUse | any(wired("auto-format\\.sh"))) then . else .hooks.PostToolUse += [{"matcher":"Edit|Write","hooks":[{"type":"command","command":$fmt,"async":true}]}] end
  ' "$file" > "$tmp" && mv "$tmp" "$file"
  echo "  wired bash-guard and auto-format into $file"
}

# ─── CLI helpers ──────────────────────────────────────────────────────────────
require_cli() { # require_cli <cli> <what>: false with a message when the CLI is absent
  command -v "$1" >/dev/null 2>&1 && return 0
  echo "  $1 not on PATH, skipping $2. Install $1 and rerun with --$2-only."
  return 1
}

# Listings are fetched once per CLI and kind, then reused for every manifest line. The result
# lands in $LISTING rather than stdout: piping a listing straight into grep -q closes the pipe on
# the first match, the producer dies with SIGPIPE, and pipefail turns a hit into a miss.
LISTING=""
cli_listing() { # cli_listing <cli> <plugin|mcp|marketplace>: sets LISTING
  local var="LISTING_$1_$2"
  eval "LISTING=\${$var-__unset__}"
  if [[ "$LISTING" == "__unset__" ]]; then
    case "$2" in
      marketplace) LISTING="$("$1" plugin marketplace list 2>/dev/null </dev/null || true)" ;;
      *)           LISTING="$("$1" "$2" list 2>/dev/null </dev/null || true)" ;;
    esac
    eval "$var=\$LISTING"
  fi
}

# ─── Manifests ────────────────────────────────────────────────────────────────
# each_plugin <callback...>: runs callback with each name@marketplace from plugins.txt.
each_plugin() {
  local line
  while IFS= read -r -u 3 line || [[ -n "$line" ]]; do
    line="${line%%#*}"; line="${line// /}"
    [[ -z "$line" ]] && continue
    "$@" "$line"
  done 3< "$REPO_DIR/plugins.txt"
}

# each_mcp <cli> <callback...>: runs callback with name transport target keyvar header
# for each mcp-servers.txt line that applies to the CLI.
each_mcp() {
  local cli="$1"; shift
  local name transport target keyvar header harness
  while IFS='|' read -r -u 3 name transport target keyvar header harness || [[ -n "$name" ]]; do
    [[ -z "$name" || "$name" == \#* ]] && continue
    [[ "$harness" == "both" || "$harness" == "$cli" ]] || continue
    "$@" "$name" "$transport" "$target" "$keyvar" "$header"
  done 3< "$REPO_DIR/mcp-servers.txt"
}

# ─── Plugins ──────────────────────────────────────────────────────────────────
MARKETPLACE_SOURCE="anthropics/claude-plugins-official"
MARKETPLACE_NAME="claude-plugins-official"

marketplace_known() { # marketplace_known <cli>
  cli_listing "$1" marketplace
  grep -qF "$MARKETPLACE_NAME" <<< "$LISTING"
}

plugin_installed() { # plugin_installed <cli> <name@marketplace>
  cli_listing "$1" plugin
  case "$1" in
    claude) grep -qF "❯ $2" <<< "$LISTING" ;;
    codex)  grep -qE "^$2[[:space:]]+installed" <<< "$LISTING" ;;
  esac
}

install_one_plugin() { # install_one_plugin <cli> <name@marketplace>
  local cli="$1" plugin="$2"
  if plugin_installed "$cli" "$plugin"; then
    echo "  present   $plugin"
    return 0
  fi
  case "$cli" in
    claude) run claude plugin install "$plugin" ;;
    codex)  run codex plugin add "$plugin" ;;
  esac && echo "  installed $plugin" || echo "  FAILED    $plugin (see output above)"
}

install_plugins() { # install_plugins <cli>
  local cli="$1"
  echo "Installing plugins via $cli"
  require_cli "$cli" plugins || return 0
  if marketplace_known "$cli"; then
    echo "  marketplace $MARKETPLACE_NAME already known"
  else
    run "$cli" plugin marketplace add "$MARKETPLACE_SOURCE" && echo "  added marketplace $MARKETPLACE_SOURCE" || echo "  FAILED to add marketplace $MARKETPLACE_SOURCE"
  fi
  each_plugin install_one_plugin "$cli"
}

# ─── MCP servers ──────────────────────────────────────────────────────────────
load_env() {
  [[ -f "$REPO_DIR/.env" ]] || return 0
  set -a; . "$REPO_DIR/.env"; set +a
}

mcp_registered() { # mcp_registered <cli> <name>
  cli_listing "$1" mcp
  case "$1" in
    claude) grep -qE "^$2:" <<< "$LISTING" ;;
    codex)  grep -qE "^$2([[:space:]]|$)" <<< "$LISTING" ;;
  esac
}

# Codex has no CLI flag for HTTP headers, so write the block into config.toml when absent.
append_codex_http_headers() { # <name> <header> <value>
  local cfg="$CODEX_HOME/config.toml"
  if grep -qF "[mcp_servers.$1.http_headers]" "$cfg" 2>/dev/null; then
    echo "  http_headers for $1 already in config.toml"
    return 0
  fi
  if [[ $DRY_RUN -eq 1 ]]; then echo "  [dry] append [mcp_servers.$1.http_headers] to $cfg"; return 0; fi
  mkdir -p "$CODEX_HOME"
  backup_if_exists "$cfg"
  printf '\n[mcp_servers.%s.http_headers]\n%s = "%s"\n' "$1" "$2" "$3" >> "$cfg"
  echo "  wrote $2 header for $1 into config.toml"
}

register_one_mcp() { # register_one_mcp <cli> <name> <transport> <target> <keyvar> <header>
  local cli="$1" name="$2" transport="$3" target="$4" keyvar="$5" header="$6" key=""
  if [[ -n "$keyvar" ]]; then
    key="$(eval "printf '%s' \"\${$keyvar:-}\"")"
    if [[ -z "$key" ]]; then
      echo "  skipped   $name ($keyvar is not set; add it to .env or your shell and rerun with --mcp-only)"
      return 0
    fi
  fi
  if mcp_registered "$cli" "$name"; then
    echo "  present   $name"
    return 0
  fi
  case "$cli:$transport" in
    claude:http)
      if [[ -n "$header" ]]; then run claude mcp add --transport http "$name" "$target" --header "$header: $key"
      else run claude mcp add --transport http "$name" "$target"; fi ;;
    claude:stdio)
      if [[ -n "$keyvar" ]]; then run claude mcp add "$name" -e "$keyvar=$key" -- $target
      else run claude mcp add "$name" -- $target; fi ;;
    codex:http)
      run codex mcp add "$name" --url "$target" && { [[ -z "$header" ]] || append_codex_http_headers "$name" "$header" "$key"; } ;;
    codex:stdio)
      if [[ -n "$keyvar" ]]; then run codex mcp add "$name" --env "$keyvar=$key" -- $target
      else run codex mcp add "$name" -- $target; fi ;;
  esac && echo "  registered $name" || echo "  FAILED    $name (see output above)"
}

install_mcp() { # install_mcp <cli>
  local cli="$1"
  echo "Registering MCP servers via $cli"
  require_cli "$cli" mcp || return 0
  load_env
  each_mcp "$cli" register_one_mcp "$cli"
}

# ─── Verify ───────────────────────────────────────────────────────────────────
VERIFY_MISSING=0
verify_item() { # verify_item <label> <command...>
  local label="$1"; shift
  if "$@"; then printf '  PASS     %s\n' "$label"; else printf '  MISSING  %s\n' "$label"; VERIFY_MISSING=$((VERIFY_MISSING + 1)); fi
}
has_hook_wiring() { # has_hook_wiring <json file> <script name>
  command -v jq >/dev/null 2>&1 && jq -e --arg n "$2" 'any(.hooks[]?[]?.hooks[]?; (.command // "") | test("hooks/" + $n))' "$1" >/dev/null 2>&1
}

verify_files_for() { # verify_files_for <claude|codex>
  local cli="$1" d n
  local skills_root agents_dir agents_ext src_agents cmds_dir hooks_dir wiring
  if [[ "$cli" == claude ]]; then
    skills_root="$CLAUDE_HOME/skills"; agents_dir="$CLAUDE_HOME/agents"; agents_ext=md; src_agents="$REPO_DIR/agents"
    cmds_dir="$CLAUDE_HOME/commands"; hooks_dir="$CLAUDE_HOME/hooks"; wiring="$CLAUDE_HOME/settings.json"
    verify_item "protocol ~/.claude/CLAUDE.md" test -f "$CLAUDE_HOME/CLAUDE.md"
    for d in "$REPO_DIR"/rules/*.md; do n="$(basename "$d")"; verify_item "rule $n" test -f "$CLAUDE_HOME/rules/$n"; done
  else
    skills_root="$CODEX_SKILLS"; agents_dir="$CODEX_HOME/agents"; agents_ext=toml; src_agents="$REPO_DIR/agents/codex"
    cmds_dir="$CODEX_HOME/prompts"; hooks_dir="$CODEX_HOME/hooks"; wiring="$CODEX_HOME/hooks.json"
    verify_item "protocol \$CODEX_HOME/AGENTS.md" test -f "$CODEX_HOME/AGENTS.md"
  fi
  for d in "$REPO_DIR"/skills/*/*/; do n="$(basename "$d")"; verify_item "skill $n" test -f "$skills_root/$n/SKILL.md"; done
  for d in "$src_agents"/*."$agents_ext"; do [[ -e "$d" ]] || continue; n="$(basename "$d")"; [[ "$n" == README.md ]] && continue; verify_item "agent $n" test -f "$agents_dir/$n"; done
  for d in "$REPO_DIR"/commands/*.md; do n="$(basename "$d")"; [[ "$n" == README.md ]] && continue; verify_item "command $n" test -f "$cmds_dir/$n"; done
  for d in "$REPO_DIR"/hooks/*.sh; do n="$(basename "$d")"; verify_item "hook $n" test -x "$hooks_dir/$n"; done
  verify_item "hook wiring in $(basename "$wiring")" has_hook_wiring "$wiring" "bash-guard\\.sh"
}

verify_plugin() { verify_item "plugin $2" plugin_installed "$1" "$2"; }   # <cli> <name@marketplace>
verify_mcp()    { verify_item "mcp $2" mcp_registered "$1" "$2"; }         # <cli> <name> ...

verify_cli_state() { # verify_cli_state <claude|codex>
  local cli="$1"
  if ! command -v "$cli" >/dev/null 2>&1; then echo "  ($cli not on PATH, skipping plugin and MCP checks)"; return 0; fi
  each_plugin verify_plugin "$cli"
  each_mcp "$cli" verify_mcp "$cli"
}

verify() {
  local cli
  for cli in claude codex; do
    if [[ "$cli" == claude && $TARGET_CLAUDE -eq 0 ]] || [[ "$cli" == codex && $TARGET_CODEX -eq 0 ]]; then continue; fi
    echo "── verify $cli ─────────────────────────────────"
    verify_files_for "$cli"
    verify_cli_state "$cli"
    echo ""
  done
  if [[ $VERIFY_MISSING -eq 0 ]]; then echo "Verify: everything present."; return 0; fi
  echo "Verify: $VERIFY_MISSING item(s) missing. Rerun ./install.sh with the matching --<component>-only flag."
  return 1
}

if [[ $DO_VERIFY -eq 1 ]]; then
  verify
  exit $?
fi

# ─── Claude Code ──────────────────────────────────────────────────────────────
if [[ $TARGET_CLAUDE -eq 1 ]]; then
  echo "── Claude Code ─────────────────────────────────"
  run mkdir -p "$CLAUDE_HOME"

  [[ $INSTALL_PROTOCOL -eq 1 ]] && install_protocol "$REPO_DIR/CLAUDE.md.example" "$CLAUDE_HOME/CLAUDE.md"
  [[ $INSTALL_SKILLS -eq 1 ]] && install_skills_into "$CLAUDE_HOME/skills"

  [[ $INSTALL_AGENTS   -eq 1 ]] && install_flat_files "$REPO_DIR/agents"   md "$CLAUDE_HOME/agents"   "agents"
  [[ $INSTALL_HOOKS    -eq 1 ]] && install_flat_files "$REPO_DIR/hooks"    sh "$CLAUDE_HOME/hooks"    "hooks" exec
  [[ $INSTALL_HOOKS    -eq 1 ]] && wire_hooks_json "$CLAUDE_HOME/settings.json" "$CLAUDE_HOME/hooks"
  [[ $INSTALL_COMMANDS -eq 1 ]] && install_flat_files "$REPO_DIR/commands" md "$CLAUDE_HOME/commands" "commands"
  [[ $INSTALL_RULES    -eq 1 ]] && install_flat_files "$REPO_DIR/rules"    md "$CLAUDE_HOME/rules"    "rules"
  [[ $INSTALL_PLUGINS  -eq 1 ]] && install_plugins claude
  [[ $INSTALL_MCP      -eq 1 ]] && install_mcp claude
  echo ""
fi

# ─── Codex ────────────────────────────────────────────────────────────────────
if [[ $TARGET_CODEX -eq 1 ]]; then
  echo "── Codex ───────────────────────────────────────"
  run mkdir -p "$CODEX_HOME"

  [[ $INSTALL_PROTOCOL -eq 1 ]] && install_protocol "$REPO_DIR/AGENTS.md.example" "$CODEX_HOME/AGENTS.md"
  [[ $INSTALL_SKILLS -eq 1 ]] && install_skills_into "$CODEX_SKILLS"

  [[ $INSTALL_AGENTS   -eq 1 ]] && install_flat_files "$REPO_DIR/agents/codex" toml "$CODEX_HOME/agents" "agents"
  [[ $INSTALL_HOOKS    -eq 1 ]] && install_flat_files "$REPO_DIR/hooks" sh "$CODEX_HOME/hooks" "hooks" exec
  [[ $INSTALL_HOOKS    -eq 1 ]] && wire_hooks_json "$CODEX_HOME/hooks.json" "$CODEX_HOME/hooks"
  [[ $INSTALL_COMMANDS -eq 1 ]] && install_codex_prompts
  [[ $INSTALL_RULES    -eq 1 ]] && echo "Rules: folded into AGENTS.md for Codex, nothing to copy."
  [[ $INSTALL_PLUGINS  -eq 1 ]] && install_plugins codex
  [[ $INSTALL_MCP      -eq 1 ]] && install_mcp codex

  echo ""
fi

if [[ -d "$BACKUP" ]]; then
  echo "Existing files were backed up to: $BACKUP"
fi
echo "Done. Restart your agent to pick up the new skills."
