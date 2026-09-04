# Agent Guided Setup Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Turn `claude-skills` into a self-installing toolkit that an agent (Codex or Claude Code) can walk a new colleague through, covering protocol, skills, agents, commands, hooks, plugins, and MCP servers on both harnesses.

**Architecture:** `install.sh` stays a single bash script but is reorganised into one function per install step, driven by two plain text manifests (`plugins.txt`, `mcp-servers.txt`). A repo root `AGENTS.md` (plus a `CLAUDE.md` pointer) tells the agent how to operate the installer. A bash test file exercises the installer against a throwaway `HOME` with stub `claude` and `codex` binaries.

**Tech Stack:** bash 3.2 compatible (macOS default), `jq`, `sed`, `git`. No other dependencies.

**Spec:** `docs/superpowers/specs/2026-09-04-agent-guided-setup-design.md`

## Global Constraints

- **No commits.** Sarvesh's global rule: nothing is committed without his explicit green hand. Tasks end with the working tree changed and tests passing. The final task runs `git status` and hands off.
- **No secrets.** No API key, token, or account value enters any tracked file. The reference machine's Context7 and Firecrawl keys exist in `~/.claude.json` and `~/.codex/config.toml`; never copy them. Manifests carry env var names only.
- **No personal paths.** Imported files must not contain `/Users/sarveshsrinath`. Use `$HOME` or `$CODEX_HOME` forms.
- **Templating.** Every occurrence of `Sarvesh` in imported content becomes `{{USER}}`. The installer substitutes it at install time.
- **No dashes in user facing copy.** README and onboarding prose use commas, periods, or "and" instead of `-`, `–`, `—` in sentences. Code, identifiers, CLI flags, and tables of flags are exempt.
- **ABOUTME headers.** Every new script starts with two `# ABOUTME:` lines.
- **Do not overwrite the human's files.** Existing protocol files get a `.new` sibling. Existing `settings.json`, `hooks.json`, and `config.toml` are merged or appended, never replaced, and always backed up first.
- **bash 3.2.** No associative arrays, no `mapfile`, no `${var,,}`.
- Run tests with `bash tests/install.test.sh` from the repo root. Run the installer's own dry run against the real machine only with `--dry-run`.

---

## File map

| Path | Responsibility |
|---|---|
| `install.sh` | Bootstrap. One function per step. Reads manifests. |
| `plugins.txt` | Plugin manifest, `name@marketplace` per line. |
| `mcp-servers.txt` | MCP manifest, pipe separated. |
| `.env.example` | Names of keys the MCP step reads. |
| `tests/install.test.sh` | All installer tests. Creates its own stub CLIs. |
| `AGENTS.md` | Onboarding instructions for the agent. |
| `CLAUDE.md` | Pointer to `AGENTS.md`. |
| `AGENTS.md.example` | Codex execution protocol, rebuilt from `CLAUDE.md.example`. |
| `examples/settings.json.example`, `examples/config.toml.example`, `examples/hooks.json.example` | Reference config for humans. Not installed. |
| `agents/codex/*.toml` | Seven Codex agent definitions. |
| `commands/codex/*.md` | Codex prompt variants that override the Claude command of the same name. |
| `commands/learning-scout.md` | New command. |
| `skills/engineering/vibe-security/`, `skills/frontend/frontend-taste/` | New skills. |
| `README.md`, `agents/README.md`, `commands/README.md`, `hooks/README.md`, `skills/README.md` | Docs, corrected. |

---

### Task 1: Test harness and `--user` substitution

**Files:**
- Create: `tests/install.test.sh`
- Modify: `install.sh` (add `USER_NAME`, `--user`, `--protocol-only`, `--plugins-only`, `--mcp-only`, `--no-plugins`, `--no-mcp`, `--verify` parsing; add `copy_with_user`; substitute in skills)

**Interfaces:**
- Produces: shell functions `copy_with_user <src> <dest>` (single file, substitutes `{{USER}}`) and `substitute_user_in_tree <dir>` (in place, all `.md`, `.toml`, `.sh` files). Variables `USER_NAME`, `INSTALL_PROTOCOL`, `INSTALL_PLUGINS`, `INSTALL_MCP`, `DO_VERIFY`.
- Produces for tests: helpers `setup`, `run_install`, `assert_file`, `assert_no_file`, `assert_grep`, `assert_no_grep`, `assert_log`, `assert_no_log`, `pass`, `fail`, and stub CLIs at `$STUB_BIN/claude` and `$STUB_BIN/codex` that log every call to `$STUB_LOG` and answer `plugin list`, `plugin marketplace list`, and `mcp list` from files in `$STUB_DIR`.

- [ ] **Step 1: Write the test harness with the first two tests**

```bash
#!/usr/bin/env bash
# ABOUTME: Tests install.sh against a throwaway HOME with stub claude and codex CLIs on PATH.
# ABOUTME: Run from the repo root: bash tests/install.test.sh. Exits non zero on any failure.

set -uo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PASSED=0
FAILED=0

pass() { PASSED=$((PASSED + 1)); echo "  ok   $1"; }
fail() { FAILED=$((FAILED + 1)); echo "  FAIL $1"; [[ -n "${2:-}" ]] && echo "       $2"; }

# Fresh sandbox per test: HOME, CODEX_HOME, stub CLIs, empty call log.
setup() {
  TMP="$(mktemp -d)"
  export HOME="$TMP/home"
  export CODEX_HOME="$HOME/.codex"
  export STUB_DIR="$TMP/stub"
  export STUB_BIN="$STUB_DIR/bin"
  export STUB_LOG="$STUB_DIR/calls.log"
  mkdir -p "$HOME" "$STUB_BIN"
  : > "$STUB_LOG"
  printf 'Installed plugins:\n\n' > "$STUB_DIR/claude-plugin-list.txt"
  printf '' > "$STUB_DIR/claude-marketplace-list.txt"
  printf '' > "$STUB_DIR/claude-mcp-list.txt"
  printf '' > "$STUB_DIR/codex-plugin-list.txt"
  printf '' > "$STUB_DIR/codex-marketplace-list.txt"
  printf '' > "$STUB_DIR/codex-mcp-list.txt"
  for cli in claude codex; do
    cat > "$STUB_BIN/$cli" <<EOF
#!/usr/bin/env bash
echo "$cli \$*" >> "\$STUB_LOG"
case "\$1 \$2 \${3:-}" in
  "plugin list "*)         cat "\$STUB_DIR/$cli-plugin-list.txt" ;;
  "plugin marketplace list") cat "\$STUB_DIR/$cli-marketplace-list.txt" ;;
  "mcp list "*)            cat "\$STUB_DIR/$cli-mcp-list.txt" ;;
esac
exit 0
EOF
    chmod +x "$STUB_BIN/$cli"
  done
  export PATH="$STUB_BIN:$PATH"
  cd "$REPO"
}

teardown() { rm -rf "$TMP"; }

run_install() { OUT="$(bash "$REPO/install.sh" "$@" 2>&1)"; RC=$?; }

assert_file()    { [[ -f "$1" ]] && pass "file exists: ${1#$HOME/}" || fail "file missing: ${1#$HOME/}"; }
assert_no_file() { [[ ! -e "$1" ]] && pass "absent: ${1#$HOME/}" || fail "should be absent: ${1#$HOME/}"; }
assert_grep()    { grep -qF -- "$1" "$2" && pass "'$1' in ${2#$HOME/}" || fail "'$1' not in ${2#$HOME/}"; }
assert_no_grep() { grep -qF -- "$1" "$2" && fail "'$1' should not be in ${2#$HOME/}" || pass "'$1' absent from ${2#$HOME/}"; }
assert_log()     { grep -qF -- "$1" "$STUB_LOG" && pass "called: $1" || fail "not called: $1" "$(cat "$STUB_LOG")"; }
assert_no_log()  { grep -qF -- "$1" "$STUB_LOG" && fail "should not call: $1" || pass "not called: $1"; }

# ── Tests ─────────────────────────────────────────────────────────────────────

test_dry_run_writes_nothing() {
  echo "dry run writes nothing"
  setup
  run_install --all --user Alice --dry-run --no-plugins --no-mcp
  [[ $RC -eq 0 ]] && pass "exit 0" || fail "exit $RC" "$OUT"
  assert_no_file "$HOME/.claude/skills"
  assert_no_file "$HOME/.agents/skills"
  assert_no_file "$HOME/.claude/CLAUDE.md"
  teardown
}

test_user_substituted_in_skills() {
  echo "--user replaces {{USER}} in installed skills"
  setup
  run_install --all --user Alice --skills-only
  assert_file "$HOME/.claude/skills/issue/SKILL.md"
  assert_grep "Alice invokes /issue" "$HOME/.claude/skills/issue/SKILL.md"
  assert_no_grep "{{USER}}" "$HOME/.claude/skills/issue/SKILL.md"
  assert_grep "Alice invokes /issue" "$HOME/.agents/skills/issue/SKILL.md"
  teardown
}

# ── Runner ────────────────────────────────────────────────────────────────────

for t in $(declare -F | awk '{print $3}' | grep '^test_'); do "$t"; done
echo
echo "passed: $PASSED  failed: $FAILED"
[[ $FAILED -eq 0 ]]
```

- [ ] **Step 2: Run the tests to confirm they fail**

Run: `bash tests/install.test.sh`
Expected: the dry run test passes (dry run already writes nothing), `--user` test fails with "Unknown arg: --user" in `$OUT` and `{{USER}}` still present.

- [ ] **Step 3: Add the flags and substitution to install.sh**

In the variable block after `DRY_RUN=0` add:

```bash
INSTALL_PROTOCOL=1
INSTALL_PLUGINS=1
INSTALL_MCP=1
DO_VERIFY=0
USER_NAME=""
```

Replace the `for arg in "$@"` loop with a `while` loop so `--user` can take a value:

```bash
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
```

Update `usage()` to list the new flags:

```
  --user "Name"    Name substituted for {{USER}} in the protocol, skills, agents, and commands
                   (default: git config user.name, then "the user")
  --protocol-only  --plugins-only  --mcp-only   (component filters, like the existing ones)
  --no-plugins     --no-mcp                      (skip the network steps on a full install)
  --verify         Check the installed state against this repo and exit non zero on gaps
```

Add the substitution helpers after `backup_if_exists`:

```bash
# Copy one text file, replacing {{USER}} on the way.
copy_with_user() {
  local src="$1" dest="$2"
  if [[ $DRY_RUN -eq 1 ]]; then
    echo "  [dry] copy_with_user $src → $dest"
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
```

In `install_skills_into`, after `run cp -R "$skill_dir" "$dest"` add `substitute_user_in_tree "$dest"`.

- [ ] **Step 4: Run the tests to confirm they pass**

Run: `bash tests/install.test.sh`
Expected: `passed: 8  failed: 0` (counts may differ by one or two; the point is zero failures).

---

### Task 2: Protocol install

**Files:**
- Modify: `install.sh` (add `install_protocol`, call it in both target blocks)
- Modify: `tests/install.test.sh` (two tests)

**Interfaces:**
- Produces: `install_protocol <src> <dest>`. Writes `<dest>` with `{{USER}}` substituted when absent; writes `<dest>.new` when `<dest>` exists.

- [ ] **Step 1: Write the tests**

```bash
test_protocol_installed_when_absent() {
  echo "protocol installs to both targets when absent"
  setup
  run_install --all --user Alice --protocol-only
  assert_file "$HOME/.claude/CLAUDE.md"
  assert_grep "without Alice's explicit go ahead" "$HOME/.claude/CLAUDE.md"
  assert_no_grep "{{USER}}" "$HOME/.claude/CLAUDE.md"
  assert_file "$CODEX_HOME/AGENTS.md"
  assert_no_grep "{{USER}}" "$CODEX_HOME/AGENTS.md"
  teardown
}

test_protocol_not_overwritten() {
  echo "existing protocol is kept and a .new sibling is written"
  setup
  mkdir -p "$HOME/.claude" "$CODEX_HOME"
  echo "mine" > "$HOME/.claude/CLAUDE.md"
  echo "mine" > "$CODEX_HOME/AGENTS.md"
  run_install --all --user Alice --protocol-only
  assert_grep "mine" "$HOME/.claude/CLAUDE.md"
  assert_file "$HOME/.claude/CLAUDE.md.new"
  assert_grep "mine" "$CODEX_HOME/AGENTS.md"
  assert_file "$CODEX_HOME/AGENTS.md.new"
  [[ "$OUT" == *"CLAUDE.md.new"* ]] && pass "reports the .new file" || fail "no mention of .new" "$OUT"
  teardown
}
```

- [ ] **Step 2: Run the tests to confirm they fail**

Run: `bash tests/install.test.sh`
Expected: both new tests fail on missing files.

- [ ] **Step 3: Implement `install_protocol`**

```bash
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
```

Call it in the Claude block: `[[ $INSTALL_PROTOCOL -eq 1 ]] && install_protocol "$REPO_DIR/CLAUDE.md.example" "$CLAUDE_HOME/CLAUDE.md"`. In the Codex block: `[[ $INSTALL_PROTOCOL -eq 1 ]] && install_protocol "$REPO_DIR/AGENTS.md.example" "$CODEX_HOME/AGENTS.md"`. Delete the old "No AGENTS.md found" hint block in the Codex section.

Note: `CLAUDE.md.example` currently contains the literal name `Sarvesh` in its rules, not `{{USER}}`. Replace every `Sarvesh` in `CLAUDE.md.example` with `{{USER}}` in this step (`sed -i.bak 's/Sarvesh/{{USER}}/g' CLAUDE.md.example && rm CLAUDE.md.example.bak`), then check `grep -c '{{USER}}' CLAUDE.md.example` is at least 5. Remove the two leading paragraphs that explain where to drop the file (lines starting "Drop this file" and "Using Codex?"); that guidance moves to the README.

- [ ] **Step 4: Run the tests to confirm they pass**

Run: `bash tests/install.test.sh`
Expected: zero failures.

---

### Task 3: Codex parity for agents, commands, and hooks

**Files:**
- Modify: `install.sh` (Codex block installs agents from `agents/codex/*.toml`, prompts from `commands/*.md` with `commands/codex/` precedence, hooks into `$CODEX_HOME/hooks`; agents and commands substitute `{{USER}}`)
- Create: `agents/codex/placeholder.toml` is NOT created; Task 8 supplies the real files. For this task, create one real file, `agents/codex/issue-reader.toml`, so the test has something to install.
- Modify: `tests/install.test.sh`

**Interfaces:**
- Produces: Codex targets `$CODEX_HOME/agents/<name>.toml`, `$CODEX_HOME/prompts/<name>.md`, `$CODEX_HOME/hooks/<name>.sh`.

- [ ] **Step 1: Create `agents/codex/issue-reader.toml`**

Copy from the reference machine and template it:

```bash
mkdir -p agents/codex
sed -e 's/Sarvesh/{{USER}}/g' ~/.codex/agents/issue-reader.toml > agents/codex/issue-reader.toml
head -3 agents/codex/issue-reader.toml
```

Prepend two ABOUTME comment lines:

```toml
# ABOUTME: Codex agent definition for low-cost read-only analysis of issues, code, tests, and Git state.
# ABOUTME: Runs on a cheap model with low reasoning so premium models stay off routine scans.
```

- [ ] **Step 2: Write the tests**

```bash
test_codex_gets_agents_prompts_hooks() {
  echo "codex target installs agents (toml), prompts, and hooks"
  setup
  run_install --codex --user Alice --no-plugins --no-mcp
  assert_file "$CODEX_HOME/agents/issue-reader.toml"
  assert_file "$CODEX_HOME/prompts/doc-sweep.md"
  assert_file "$CODEX_HOME/prompts/watch-pushes.md"
  assert_file "$CODEX_HOME/hooks/bash-guard.sh"
  [[ -x "$CODEX_HOME/hooks/bash-guard.sh" ]] && pass "bash-guard executable" || fail "bash-guard not executable"
  assert_no_file "$CODEX_HOME/prompts/README.md"
  teardown
}

test_codex_prompt_variant_takes_precedence() {
  echo "commands/codex/<name>.md overrides commands/<name>.md for the codex target"
  setup
  mkdir -p "$REPO/commands/codex"
  printf -- '---\ndescription: codex variant\n---\nCODEX VARIANT for {{USER}}\n' > "$REPO/commands/codex/zz-test.md"
  printf -- '---\ndescription: claude variant\n---\nCLAUDE VARIANT\n' > "$REPO/commands/zz-test.md"
  run_install --all --user Alice --commands-only
  assert_grep "CODEX VARIANT for Alice" "$CODEX_HOME/prompts/zz-test.md"
  assert_grep "CLAUDE VARIANT" "$HOME/.claude/commands/zz-test.md"
  rm -f "$REPO/commands/codex/zz-test.md" "$REPO/commands/zz-test.md"
  teardown
}
```

- [ ] **Step 3: Run the tests to confirm they fail**

Run: `bash tests/install.test.sh`
Expected: the Codex files are missing.

- [ ] **Step 4: Implement the Codex file steps**

Refactor the Claude block's agent, command, hook loops into functions so both targets share them:

```bash
# install_flat_files <src_glob_dir> <ext> <dest_dir> <label> [exec]
# Copies every <src_glob_dir>/*.<ext> except README.md into <dest_dir>, substituting {{USER}}.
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
  local f name src dest
  for f in "$REPO_DIR"/commands/*.md; do
    name="$(basename "$f")"
    [[ "$name" == "README.md" ]] && continue
    src="$f"
    [[ -f "$REPO_DIR/commands/codex/$name" ]] && src="$REPO_DIR/commands/codex/$name"
    dest="$dest_dir/$name"
    backup_if_exists "$dest"
    copy_with_user "$src" "$dest"
    echo "  installed /${name%.md}$([[ "$src" == *"/codex/"* ]] && echo ' (codex variant)')"
  done
}
```

Claude block becomes:

```bash
[[ $INSTALL_AGENTS   -eq 1 ]] && install_flat_files "$REPO_DIR/agents"   md "$CLAUDE_HOME/agents"   "agents"
[[ $INSTALL_HOOKS    -eq 1 ]] && install_flat_files "$REPO_DIR/hooks"    sh "$CLAUDE_HOME/hooks"    "hooks" exec
[[ $INSTALL_COMMANDS -eq 1 ]] && install_flat_files "$REPO_DIR/commands" md "$CLAUDE_HOME/commands" "commands"
[[ $INSTALL_RULES    -eq 1 ]] && install_flat_files "$REPO_DIR/rules"    md "$CLAUDE_HOME/rules"    "rules"
```

Codex block becomes:

```bash
[[ $INSTALL_SKILLS   -eq 1 ]] && install_skills_into "$CODEX_SKILLS"
[[ $INSTALL_AGENTS   -eq 1 ]] && install_flat_files "$REPO_DIR/agents/codex" toml "$CODEX_HOME/agents" "agents"
[[ $INSTALL_HOOKS    -eq 1 ]] && install_flat_files "$REPO_DIR/hooks" sh "$CODEX_HOME/hooks" "hooks" exec
[[ $INSTALL_COMMANDS -eq 1 ]] && install_codex_prompts
[[ $INSTALL_RULES    -eq 1 ]] && echo "Rules: folded into AGENTS.md for Codex, nothing to copy."
```

Delete the "Skipping agents, commands, hooks, and rules" message. Note `install_flat_files` loops over `agents/*.md` for Claude; the `agents/codex/` subdirectory is not matched by `*.md` so it is naturally skipped.

- [ ] **Step 5: Run the tests to confirm they pass**

Run: `bash tests/install.test.sh`
Expected: zero failures.

---

### Task 4: Hook wiring into settings.json and hooks.json

**Files:**
- Modify: `install.sh` (add `wire_hooks_json <file> <hooks_dir>`, call after hooks install for both targets)
- Modify: `tests/install.test.sh`

**Interfaces:**
- Produces: `wire_hooks_json <settings_file> <hooks_dir>`. Merges a `hooks` object with `PreToolUse` Bash → `bash <hooks_dir>/bash-guard.sh` and `PostToolUse` Edit|Write → `bash <hooks_dir>/auto-format.sh` (async). Creates the file if absent, preserves other keys, replaces an existing `hooks.PreToolUse`/`hooks.PostToolUse` entry only when it references the same script.

- [ ] **Step 1: Write the tests**

```bash
test_hooks_wired_into_fresh_settings() {
  echo "hooks are wired into settings.json and hooks.json when the files are absent"
  setup
  run_install --all --user Alice --hooks-only
  assert_file "$HOME/.claude/settings.json"
  assert_grep "bash $HOME/.claude/hooks/bash-guard.sh" "$HOME/.claude/settings.json"
  assert_grep "\"async\": true" "$HOME/.claude/settings.json"
  assert_file "$CODEX_HOME/hooks.json"
  assert_grep "bash $CODEX_HOME/hooks/auto-format.sh" "$CODEX_HOME/hooks.json"
  jq -e '.hooks.PreToolUse[0].matcher == "Bash"' "$HOME/.claude/settings.json" >/dev/null && pass "PreToolUse matcher" || fail "PreToolUse matcher"
  teardown
}

test_hooks_merge_preserves_existing_keys() {
  echo "existing settings keys survive the hooks merge and rerun is idempotent"
  setup
  mkdir -p "$HOME/.claude"
  echo '{"model":"opus","hooks":{"Stop":[{"hooks":[{"type":"command","command":"echo bye"}]}]}}' > "$HOME/.claude/settings.json"
  run_install --claude --user Alice --hooks-only
  run_install --claude --user Alice --hooks-only
  jq -e '.model == "opus"' "$HOME/.claude/settings.json" >/dev/null && pass "model kept" || fail "model lost"
  jq -e '.hooks.Stop | length == 1' "$HOME/.claude/settings.json" >/dev/null && pass "Stop hook kept" || fail "Stop hook lost"
  jq -e '.hooks.PreToolUse | length == 1' "$HOME/.claude/settings.json" >/dev/null && pass "PreToolUse not duplicated" || fail "PreToolUse duplicated"
  teardown
}
```

- [ ] **Step 2: Run the tests to confirm they fail**

Run: `bash tests/install.test.sh`
Expected: settings.json and hooks.json missing.

- [ ] **Step 3: Implement `wire_hooks_json`**

```bash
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
    echo "  [dry] wire hooks into $file"
    return 0
  fi
  run mkdir -p "$(dirname "$file")"
  [[ -f "$file" ]] || echo '{}' > "$file"
  backup_if_exists "$file"
  local tmp="$file.tmp.$$"
  jq --arg guard "$guard" --arg fmt "$fmt" '
    .hooks //= {} |
    .hooks.PreToolUse  = ((.hooks.PreToolUse  // []) | map(select((.hooks // []) | any(.command == $guard) | not))) + [{"matcher":"Bash","hooks":[{"type":"command","command":$guard}]}] |
    .hooks.PostToolUse = ((.hooks.PostToolUse // []) | map(select((.hooks // []) | any(.command == $fmt)   | not))) + [{"matcher":"Edit|Write","hooks":[{"type":"command","command":$fmt,"async":true}]}]
  ' "$file" > "$tmp" && mv "$tmp" "$file"
  echo "  wired bash-guard and auto-format into $file"
}
```

After the hooks install line in the Claude block add `[[ $INSTALL_HOOKS -eq 1 ]] && wire_hooks_json "$CLAUDE_HOME/settings.json" "$CLAUDE_HOME/hooks"`. In the Codex block add `[[ $INSTALL_HOOKS -eq 1 ]] && wire_hooks_json "$CODEX_HOME/hooks.json" "$CODEX_HOME/hooks"`. Remove the old "NOTE: hooks must be wired" line.

- [ ] **Step 4: Run the tests to confirm they pass**

Run: `bash tests/install.test.sh`
Expected: zero failures.

---

### Task 5: Plugin manifest and install step

**Files:**
- Create: `plugins.txt`
- Modify: `install.sh` (add `marketplace_known`, `plugin_installed`, `install_plugins <cli>`)
- Modify: `tests/install.test.sh`

**Interfaces:**
- Consumes: stub `claude plugin list` output lines of the form `  ❯ name@marketplace`; stub `codex plugin list` lines of the form `name@marketplace   installed, enabled ...`; marketplace list outputs containing the marketplace name.
- Produces: `install_plugins <claude|codex>`.

- [ ] **Step 1: Create `plugins.txt`**

```
# Plugins installed on both Claude Code and Codex from the anthropics/claude-plugins-official marketplace.
# One name@marketplace per line. Lines starting with # are ignored. Remove what you do not use.
superpowers@claude-plugins-official
commit-commands@claude-plugins-official
code-simplifier@claude-plugins-official
feature-dev@claude-plugins-official
code-review@claude-plugins-official
context7@claude-plugins-official
frontend-design@claude-plugins-official
playwright@claude-plugins-official
github@claude-plugins-official
skill-creator@claude-plugins-official
claude-md-management@claude-plugins-official
typescript-lsp@claude-plugins-official
security-guidance@claude-plugins-official
ralph-loop@claude-plugins-official
vercel@claude-plugins-official
# Warp terminal users only. Marketplace source: warpdotdev/claude-code-warp
# warp@claude-code-warp
```

- [ ] **Step 2: Write the tests**

```bash
test_plugins_installed_when_missing() {
  echo "plugin step adds the marketplace and installs every manifest entry not already present"
  setup
  printf 'Installed plugins:\n\n  ❯ superpowers@claude-plugins-official\n    Version: 6.3.0\n' > "$STUB_DIR/claude-plugin-list.txt"
  printf 'superpowers@claude-plugins-official   installed, enabled  6.3.0  /x\n' > "$STUB_DIR/codex-plugin-list.txt"
  run_install --all --user Alice --plugins-only
  assert_log "claude plugin marketplace add anthropics/claude-plugins-official"
  assert_log "codex plugin marketplace add anthropics/claude-plugins-official"
  assert_no_log "claude plugin install superpowers@claude-plugins-official"
  assert_no_log "codex plugin add superpowers@claude-plugins-official"
  assert_log "claude plugin install commit-commands@claude-plugins-official"
  assert_log "codex plugin add commit-commands@claude-plugins-official"
  assert_no_log "warp@claude-code-warp"
  teardown
}

test_plugins_skip_known_marketplace_and_missing_cli() {
  echo "known marketplace is not re-added; absent CLI skips cleanly"
  setup
  echo "claude-plugins-official  github anthropics/claude-plugins-official" > "$STUB_DIR/claude-marketplace-list.txt"
  rm "$STUB_BIN/codex"
  run_install --all --user Alice --plugins-only
  [[ $RC -eq 0 ]] && pass "exit 0 without codex" || fail "exit $RC" "$OUT"
  assert_no_log "claude plugin marketplace add"
  assert_log "claude plugin install superpowers@claude-plugins-official"
  [[ "$OUT" == *"codex not on PATH"* ]] && pass "reports missing codex" || fail "no missing codex message" "$OUT"
  teardown
}
```

- [ ] **Step 3: Run the tests to confirm they fail**

Run: `bash tests/install.test.sh`
Expected: `--plugins-only` runs but nothing is logged.

- [ ] **Step 4: Implement the plugin step**

```bash
MARKETPLACE_SOURCE="anthropics/claude-plugins-official"
MARKETPLACE_NAME="claude-plugins-official"

marketplace_known() { # marketplace_known <cli>
  "$1" plugin marketplace list 2>/dev/null | grep -qF "$MARKETPLACE_NAME"
}

plugin_installed() { # plugin_installed <cli> <name@marketplace>
  case "$1" in
    claude) claude plugin list 2>/dev/null | grep -qF "❯ $2" ;;
    codex)  codex  plugin list 2>/dev/null | grep -E "^$2[[:space:]]" | grep -q "installed" ;;
  esac
}

install_plugins() { # install_plugins <cli>
  local cli="$1" line
  echo "Installing plugins via $cli"
  if ! command -v "$cli" >/dev/null 2>&1; then
    echo "  $cli not on PATH, skipping plugins. Install $cli and rerun with --plugins-only."
    return 0
  fi
  if marketplace_known "$cli"; then
    echo "  marketplace $MARKETPLACE_NAME already known"
  else
    run "$cli" plugin marketplace add "$MARKETPLACE_SOURCE"
    echo "  added marketplace $MARKETPLACE_SOURCE"
  fi
  while IFS= read -r line; do
    line="${line%%#*}"; line="${line// /}"
    [[ -z "$line" ]] && continue
    if plugin_installed "$cli" "$line"; then
      echo "  present  $line"
      continue
    fi
    case "$cli" in
      claude) run claude plugin install "$line" ;;
      codex)  run codex plugin add "$line" ;;
    esac && echo "  installed $line" || echo "  FAILED   $line (see output above)"
  done < "$REPO_DIR/plugins.txt"
}
```

Call `[[ $INSTALL_PLUGINS -eq 1 ]] && install_plugins claude` at the end of the Claude block and `install_plugins codex` at the end of the Codex block. Under `set -e` a failing `run` inside `&&`/`||` does not abort the script, which is what we want here.

- [ ] **Step 5: Run the tests to confirm they pass**

Run: `bash tests/install.test.sh`
Expected: zero failures.

---

### Task 6: MCP manifest, `.env`, and register step

**Files:**
- Create: `mcp-servers.txt`, `.env.example`
- Modify: `.gitignore` (add `.env`)
- Modify: `install.sh` (add `load_env`, `mcp_registered`, `install_mcp <cli>`, `append_codex_http_headers`)
- Modify: `tests/install.test.sh`

**Interfaces:**
- Consumes: stub `claude mcp list` lines `name: url (HTTP) ...`; stub `codex mcp list` lines starting with the server name.
- Produces: `install_mcp <claude|codex>`.

- [ ] **Step 1: Create the manifest, env example, and gitignore entry**

`mcp-servers.txt`:

```
# name|transport|target|key env var|header name|harness
# transport: http or stdio. target: URL for http, command line for stdio.
# key env var: set in your shell or in .env; the server is skipped when it is empty.
# header name: for http servers that authenticate with a header (Codex writes it into config.toml).
# harness: both, claude, or codex.
context7|http|https://mcp.context7.com/mcp|CONTEXT7_API_KEY|CONTEXT7_API_KEY|both
firecrawl|stdio|npx -y firecrawl-mcp|FIRECRAWL_API_KEY||both
stack-auth|http|https://mcp.stack-auth.com/|||both
openai-developer-docs|http|https://developers.openai.com/mcp|||codex
```

`.env.example`:

```
# Copy to .env (gitignored) and fill in. install.sh reads this file for the MCP step.
# Context7: https://context7.com/dashboard
CONTEXT7_API_KEY=
# Firecrawl: https://www.firecrawl.dev/app/api-keys
FIRECRAWL_API_KEY=
```

Append to `.gitignore`:

```
# Local secrets for the MCP step
.env
```

- [ ] **Step 2: Write the tests**

```bash
test_mcp_skips_unset_key_and_registers_rest() {
  echo "mcp step skips servers whose key is unset and registers the others"
  setup
  ( unset CONTEXT7_API_KEY FIRECRAWL_API_KEY; run_install --all --user Alice --mcp-only; echo "$OUT" > "$TMP/out"; )
  OUT="$(cat "$TMP/out")"
  assert_no_log "claude mcp add --transport http context7"
  assert_no_log "codex mcp add firecrawl"
  assert_log "claude mcp add --transport http stack-auth https://mcp.stack-auth.com/"
  assert_log "codex mcp add stack-auth --url https://mcp.stack-auth.com/"
  assert_log "codex mcp add openai-developer-docs --url https://developers.openai.com/mcp"
  assert_no_log "claude mcp add --transport http openai-developer-docs"
  [[ "$OUT" == *"CONTEXT7_API_KEY is not set"* ]] && pass "reports unset key" || fail "no unset key report" "$OUT"
  teardown
}

test_mcp_uses_env_file_and_codex_headers() {
  echo "mcp step reads .env, passes headers to claude, and appends http_headers to codex config.toml"
  setup
  printf 'CONTEXT7_API_KEY=ctx-test\nFIRECRAWL_API_KEY=fc-test\n' > "$REPO/.env"
  mkdir -p "$CODEX_HOME"; echo 'model = "x"' > "$CODEX_HOME/config.toml"
  run_install --all --user Alice --mcp-only
  rm -f "$REPO/.env"
  assert_log "claude mcp add --transport http context7 https://mcp.context7.com/mcp --header CONTEXT7_API_KEY: ctx-test"
  assert_log "claude mcp add firecrawl -e FIRECRAWL_API_KEY=fc-test -- npx -y firecrawl-mcp"
  assert_log "codex mcp add context7 --url https://mcp.context7.com/mcp"
  assert_log "codex mcp add firecrawl --env FIRECRAWL_API_KEY=fc-test -- npx -y firecrawl-mcp"
  assert_grep "[mcp_servers.context7.http_headers]" "$CODEX_HOME/config.toml"
  assert_grep 'CONTEXT7_API_KEY = "ctx-test"' "$CODEX_HOME/config.toml"
  assert_grep 'model = "x"' "$CODEX_HOME/config.toml"
  run_install --codex --user Alice --mcp-only
  [[ "$(grep -c 'mcp_servers.context7.http_headers' "$CODEX_HOME/config.toml")" -eq 1 ]] && pass "headers block not duplicated" || fail "headers block duplicated"
  teardown
}

test_mcp_skips_already_registered() {
  echo "mcp step does not re-add a registered server"
  setup
  echo "stack-auth: https://mcp.stack-auth.com/ (HTTP) - ✓ Connected" > "$STUB_DIR/claude-mcp-list.txt"
  run_install --claude --user Alice --mcp-only
  assert_no_log "claude mcp add --transport http stack-auth"
  teardown
}
```

Note: the `.env` test temporarily writes `$REPO/.env`; it is gitignored and removed by the test.

- [ ] **Step 3: Run the tests to confirm they fail**

Run: `bash tests/install.test.sh`
Expected: no mcp calls logged.

- [ ] **Step 4: Implement the MCP step**

```bash
load_env() {
  [[ -f "$REPO_DIR/.env" ]] || return 0
  set -a; . "$REPO_DIR/.env"; set +a
}

mcp_registered() { # mcp_registered <cli> <name>
  case "$1" in
    claude) claude mcp list 2>/dev/null | grep -qE "^$2:" ;;
    codex)  codex  mcp list 2>/dev/null | grep -qE "^$2([[:space:]]|$)" ;;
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
  backup_if_exists "$cfg"
  printf '\n[mcp_servers.%s.http_headers]\n%s = "%s"\n' "$1" "$2" "$3" >> "$cfg"
  echo "  wrote $2 header for $1 into config.toml"
}

install_mcp() { # install_mcp <cli>
  local cli="$1" name transport target keyvar header harness key
  echo "Registering MCP servers via $cli"
  if ! command -v "$cli" >/dev/null 2>&1; then
    echo "  $cli not on PATH, skipping MCP. Install $cli and rerun with --mcp-only."
    return 0
  fi
  load_env
  while IFS='|' read -r name transport target keyvar header harness; do
    [[ -z "$name" || "$name" == \#* ]] && continue
    [[ "$harness" == "both" || "$harness" == "$cli" ]] || continue
    key=""
    if [[ -n "$keyvar" ]]; then
      key="$(eval "printf '%s' \"\${$keyvar:-}\"")"
      if [[ -z "$key" ]]; then
        echo "  skipped  $name ($keyvar is not set; add it to .env or your shell and rerun with --mcp-only)"
        continue
      fi
    fi
    if mcp_registered "$cli" "$name"; then
      echo "  present  $name"
      continue
    fi
    case "$cli:$transport" in
      claude:http)
        if [[ -n "$header" ]]; then run claude mcp add --transport http "$name" "$target" --header "$header: $key"
        else run claude mcp add --transport http "$name" "$target"; fi ;;
      claude:stdio)
        if [[ -n "$keyvar" ]]; then run claude mcp add "$name" -e "$keyvar=$key" -- $target
        else run claude mcp add "$name" -- $target; fi ;;
      codex:http)
        run codex mcp add "$name" --url "$target"
        [[ -n "$header" ]] && append_codex_http_headers "$name" "$header" "$key" ;;
      codex:stdio)
        if [[ -n "$keyvar" ]]; then run codex mcp add "$name" --env "$keyvar=$key" -- $target
        else run codex mcp add "$name" -- $target; fi ;;
    esac && echo "  registered $name" || echo "  FAILED   $name"
  done < "$REPO_DIR/mcp-servers.txt"
}
```

`$target` is intentionally unquoted for stdio so the command line splits into words. Call `install_mcp claude` after `install_plugins claude` and `install_mcp codex` after `install_plugins codex`, each guarded by `[[ $INSTALL_MCP -eq 1 ]]`.

The stub's log line for `--header "CONTEXT7_API_KEY: ctx-test"` will read `--header CONTEXT7_API_KEY: ctx-test` because the stub echoes `$*`; the test asserts that exact string.

- [ ] **Step 5: Run the tests to confirm they pass**

Run: `bash tests/install.test.sh`
Expected: zero failures.

---

### Task 7: `--verify`

**Files:**
- Modify: `install.sh` (add `verify_item`, `verify`, and an early branch: when `DO_VERIFY=1` run `verify` and exit with its status, skipping installs)
- Modify: `tests/install.test.sh`

**Interfaces:**
- Produces: `verify`. Prints one line per expected item, `PASS` or `MISSING`, then a summary. Returns 1 if anything is missing.

- [ ] **Step 1: Write the tests**

```bash
test_verify_passes_after_install_and_reports_gaps() {
  echo "--verify passes after a full install and reports a removed file"
  setup
  printf '  ❯ %s\n' $(grep -v '^#' "$REPO/plugins.txt" | grep -v '^$') > "$STUB_DIR/claude-plugin-list.txt"
  printf '%s   installed, enabled  1  /x\n' $(grep -v '^#' "$REPO/plugins.txt" | grep -v '^$') > "$STUB_DIR/codex-plugin-list.txt"
  printf 'context7: u (HTTP)\nfirecrawl: npx (stdio)\nstack-auth: u (HTTP)\n' > "$STUB_DIR/claude-mcp-list.txt"
  printf 'context7  u\nfirecrawl  npx\nstack-auth  u\nopenai-developer-docs  u\n' > "$STUB_DIR/codex-mcp-list.txt"
  run_install --all --user Alice --no-plugins --no-mcp
  run_install --all --verify
  [[ $RC -eq 0 ]] && pass "verify exit 0" || fail "verify exit $RC" "$OUT"
  [[ "$OUT" != *"MISSING"* ]] && pass "no MISSING lines" || fail "unexpected MISSING" "$OUT"
  rm "$HOME/.claude/skills/grill-me/SKILL.md"
  run_install --all --verify
  [[ $RC -eq 1 ]] && pass "verify exit 1 after removal" || fail "verify exit $RC" "$OUT"
  [[ "$OUT" == *"MISSING  skill grill-me"* ]] && pass "names the missing skill" || fail "missing skill not named" "$OUT"
  teardown
}
```

- [ ] **Step 2: Run the test to confirm it fails**

Run: `bash tests/install.test.sh`
Expected: `--verify` currently just installs; the second run's exit code is 0 and the MISSING line is absent.

- [ ] **Step 3: Implement `verify`**

```bash
VERIFY_MISSING=0
verify_item() { # verify_item <label> <test-expression...>
  local label="$1"; shift
  if "$@"; then printf '  PASS     %s\n' "$label"; else printf '  MISSING  %s\n' "$label"; VERIFY_MISSING=$((VERIFY_MISSING + 1)); fi
}
has_hook_wiring() { command -v jq >/dev/null 2>&1 && jq -e --arg c "$2" '[.hooks[]?[]?.hooks[]?.command] | index($c) != null' "$1" >/dev/null 2>&1; }

verify_files_for() { # verify_files_for <claude|codex>
  local cli="$1" d n
  local skills_root agents_dir agents_ext cmds_dir hooks_dir
  if [[ "$cli" == claude ]]; then
    skills_root="$CLAUDE_HOME/skills"; agents_dir="$CLAUDE_HOME/agents"; agents_ext=md
    cmds_dir="$CLAUDE_HOME/commands"; hooks_dir="$CLAUDE_HOME/hooks"
    verify_item "protocol ~/.claude/CLAUDE.md" test -f "$CLAUDE_HOME/CLAUDE.md"
    for d in "$REPO_DIR"/rules/*.md; do n="$(basename "$d")"; verify_item "rule $n" test -f "$CLAUDE_HOME/rules/$n"; done
  else
    skills_root="$CODEX_SKILLS"; agents_dir="$CODEX_HOME/agents"; agents_ext=toml
    cmds_dir="$CODEX_HOME/prompts"; hooks_dir="$CODEX_HOME/hooks"
    verify_item "protocol \$CODEX_HOME/AGENTS.md" test -f "$CODEX_HOME/AGENTS.md"
  fi
  for d in "$REPO_DIR"/skills/*/*/; do n="$(basename "$d")"; verify_item "skill $n" test -f "$skills_root/$n/SKILL.md"; done
  local src_agents="$REPO_DIR/agents"; [[ "$cli" == codex ]] && src_agents="$REPO_DIR/agents/codex"
  for d in "$src_agents"/*."$agents_ext"; do n="$(basename "$d")"; [[ "$n" == README.md ]] && continue; verify_item "agent $n" test -f "$agents_dir/$n"; done
  for d in "$REPO_DIR"/commands/*.md; do n="$(basename "$d")"; [[ "$n" == README.md ]] && continue; verify_item "command $n" test -f "$cmds_dir/$n"; done
  for d in "$REPO_DIR"/hooks/*.sh; do n="$(basename "$d")"; verify_item "hook $n" test -x "$hooks_dir/$n"; done
  local wiring="$CLAUDE_HOME/settings.json"; [[ "$cli" == codex ]] && wiring="$CODEX_HOME/hooks.json"
  verify_item "hook wiring in $(basename "$wiring")" has_hook_wiring "$wiring" "bash $hooks_dir/bash-guard.sh"
}

verify_cli_state() { # verify_cli_state <claude|codex>
  local cli="$1" line name transport target keyvar header harness
  if ! command -v "$cli" >/dev/null 2>&1; then echo "  ($cli not on PATH, skipping plugin and MCP checks)"; return 0; fi
  while IFS= read -r line; do
    line="${line%%#*}"; line="${line// /}"; [[ -z "$line" ]] && continue
    verify_item "plugin $line" plugin_installed "$cli" "$line"
  done < "$REPO_DIR/plugins.txt"
  while IFS='|' read -r name transport target keyvar header harness; do
    [[ -z "$name" || "$name" == \#* ]] && continue
    [[ "$harness" == "both" || "$harness" == "$cli" ]] || continue
    verify_item "mcp $name" mcp_registered "$cli" "$name"
  done < "$REPO_DIR/mcp-servers.txt"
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
```

Insert right after target auto detection and before the Claude block:

```bash
if [[ $DO_VERIFY -eq 1 ]]; then
  verify
  exit $?
fi
```

- [ ] **Step 4: Run the tests to confirm they pass**

Run: `bash tests/install.test.sh`
Expected: zero failures.

---

### Task 8: Content import

**Files:**
- Create: `agents/codex/{architecture-advisor,bug-hunter,code-security-reviewer,professor-timmy,test-writer,workspace-conductor}.toml` (issue-reader exists from Task 3)
- Create: `commands/learning-scout.md`, `commands/codex/learning-scout.md`, `commands/codex/watch-pushes.md`
- Create: `skills/engineering/vibe-security/**`, `skills/frontend/frontend-taste/**`
- Create: `examples/settings.json.example`, `examples/config.toml.example`, `examples/hooks.json.example`
- Modify: `AGENTS.md.example` (rebuilt), `tests/install.test.sh` (one test for Sarvesh and personal path leakage)

- [ ] **Step 1: Write the leakage test**

```bash
test_no_personal_data_in_repo() {
  echo "no personal name, home path, or key-looking string in tracked content"
  cd "$REPO"
  local hits
  hits="$(grep -rIl --exclude-dir=.git --exclude-dir=docs --exclude-dir=tests -e 'Sarvesh' -e '/Users/sarveshsrinath' -e 'ctx7sk-' -e 'fc-[0-9a-f]\{16\}' . || true)"
  [[ -z "$hits" ]] && pass "clean" || fail "personal data found" "$hits"
}
```

- [ ] **Step 2: Run it to confirm it fails**

Run: `bash tests/install.test.sh`
Expected: fails naming `CLAUDE.md.example` (if Task 2's substitution was skipped) or passes if it was done. Either way it fails again after Step 3 until the imported files are templated.

- [ ] **Step 3: Import Codex agents**

```bash
for a in architecture-advisor bug-hunter code-security-reviewer professor-timmy test-writer workspace-conductor; do
  sed -e 's/Sarvesh/{{USER}}/g' \
      -e 's#/Users/sarveshsrinath/\.Codex/#$CODEX_HOME/#g' \
      -e 's#/Users/sarveshsrinath/\.codex/#$CODEX_HOME/#g' \
      ~/.codex/agents/$a.toml > agents/codex/$a.toml
done
grep -n "ABOUTME" agents/codex/*.toml | head
```

Any file whose first two lines are not `# ABOUTME:` comments gets two added, describing what the agent does and that it is the Codex form of the Claude agent of the same name. Read each file once; remove any line that references a memory directory under a personal path if the substitution above did not catch it.

- [ ] **Step 4: Import commands**

```bash
mkdir -p commands/codex
sed 's/Sarvesh/{{USER}}/g; s/\bhim\b/them/g; s/\bhis\b/their/g; s/\bhe\b/they/g' ~/.claude/commands/learning-scout.md > commands/learning-scout.md
sed 's/Sarvesh/{{USER}}/g; s/\bhim\b/them/g; s/\bhis\b/their/g; s/\bhe\b/they/g' ~/.codex/prompts/learning-scout.md > commands/codex/learning-scout.md
cp ~/.codex/prompts/watch-pushes.md commands/codex/watch-pushes.md
diff commands/watch-pushes.md commands/codex/watch-pushes.md | head
```

If the watch-pushes diff is empty, delete `commands/codex/watch-pushes.md` (no variant needed). Read `commands/learning-scout.md` once after the sed and fix any sentence the pronoun substitution made ungrammatical.

- [ ] **Step 5: Import skills**

```bash
cp -R ~/.agents/skills/vibe-security skills/engineering/vibe-security
cp -R ~/.agents/skills/frontend-taste skills/frontend/frontend-taste
find skills/engineering/vibe-security skills/frontend/frontend-taste -name '.DS_Store' -delete
find skills/engineering/vibe-security skills/frontend/frontend-taste -type d -name '__pycache__' -exec rm -rf {} +
grep -rn "Sarvesh\|sarveshsrinath" skills/engineering/vibe-security skills/frontend/frontend-taste || echo clean
```

Keep `vibe-security`'s `license: MIT` and author metadata in its frontmatter.

- [ ] **Step 6: Write the examples**

`examples/hooks.json.example` is the Codex hooks file the installer produces, with `$CODEX_HOME` spelled out as `/Users/you/.codex`:

```json
{
  "hooks": {
    "PreToolUse": [
      { "matcher": "Bash", "hooks": [ { "type": "command", "command": "bash /Users/you/.codex/hooks/bash-guard.sh" } ] }
    ],
    "PostToolUse": [
      { "matcher": "Edit|Write", "hooks": [ { "type": "command", "command": "bash /Users/you/.codex/hooks/auto-format.sh", "async": true } ] }
    ]
  }
}
```

`examples/settings.json.example` is the reference machine's `~/.claude/settings.json` with the same two hooks using `/Users/you/.claude/hooks/...`, the `enabledPlugins` map for the 15 manifest plugins plus a commented note that `warp@claude-code-warp` needs `extraKnownMarketplaces`, and these top level keys kept as they are: `model`, `effortLevel`, `permissions.defaultMode`, `statusLine`, `tui`, `theme`. Drop `remoteControlAtStartup`, `agentPushNotifEnabled`, `voiceEnabled`, `skipDangerousModePermissionPrompt` (personal preferences with safety implications). JSON has no comments, so put the explanation in a `_comment` key at the top.

`examples/config.toml.example` is derived from the reference machine's `~/.codex/config.toml`, keeping: `model`, `model_reasoning_effort`, `personality`, `approval_policy`, `sandbox_mode`, the `[marketplaces.claude-plugins-official]` block with only `source_type` and `source`, the `[plugins."<name>@claude-plugins-official"] enabled = true` blocks for the 15 manifest plugins, and the four `[mcp_servers.*]` blocks with `CONTEXT7_API_KEY = "<your key>"` and `FIRECRAWL_API_KEY = "<your key>"`. Drop everything else (notify, OpenAI bundled marketplaces and plugins, node_repl, computer-use, projects, desktop, tui, hooks.state, shell_environment_policy). Add a leading comment that `approval_policy = "never"` and `sandbox_mode = "danger-full-access"` are the reference setup and a new user may prefer the defaults.

- [ ] **Step 7: Rebuild `AGENTS.md.example`**

Start from `CLAUDE.md.example` (already templated after Task 2):

```bash
cp CLAUDE.md.example AGENTS.md.example
```

Then edit `AGENTS.md.example`:
1. Title becomes `# Codex Execution Protocol`.
2. Replace `project level CLAUDE.md` with `project level AGENTS.md`, and add: `Codex concatenates AGENTS.md files from the repo root down, so a project file appends to and overrides this one.`
3. In the Agent protocol section, replace the model routing bullet with: `**Model routing:** Custom agents live in \`~/.codex/agents/*.toml\` and carry their own \`model\` and \`model_reasoning_effort\`. Read only investigation runs on the cheapest model at low reasoning. Implementation runs on the default model. Planning and architecture may use a higher reasoning effort. The main session keeps its configured model.`
4. Replace `~/.claude/agents/` with `~/.codex/agents/` and `.claude/agents/` with `.codex/agents/`; replace `markdown files with YAML frontmatter` with `TOML files with name, description, and developer_instructions`.
5. In Plugin Trigger Reference, replace `Updating any CLAUDE.md` with `Updating any AGENTS.md`.
6. In Auto-running Hooks, replace the `bash-guard` and `auto-format` lines' wording to say they are wired through `~/.codex/hooks.json`.
7. Keep everything else identical, including the Context7 rule; add a bullet under Implement: `Library or API questions → Context7 MCP (\`resolve-library-id\` → \`query-docs\`). Never guess from training data.` if not already present (it is present in `CLAUDE.md.example`; verify).

Run `grep -n "claude\|Claude" AGENTS.md.example` and fix every remaining Claude specific reference except plugin names that contain the word (for example `claude-md-management`).

- [ ] **Step 8: Run the tests to confirm they pass**

Run: `bash tests/install.test.sh`
Expected: zero failures, including the leakage test and the earlier Codex agent test (now seven agents install).

---

### Task 9: Root onboarding files

**Files:**
- Create: `AGENTS.md`, `CLAUDE.md`

- [ ] **Step 1: Write `AGENTS.md`**

```markdown
# Setup guide for the agent

You are reading this because a human opened this repository in Codex or Claude Code and wants the toolkit installed. Your job is to operate `./install.sh` for them, ask for the few things only they know, and prove the result with `./install.sh --verify`. Follow these steps in order. Do not skip the confirmation points.

## Hard rules

- Do not commit, push, or create branches in this repository.
- Do not edit files outside the install targets (`~/.claude`, `~/.codex` or `$CODEX_HOME`, `~/.agents/skills`). The installer handles merges into `settings.json`, `hooks.json`, and `config.toml`; never edit those by hand.
- Never invent an API key, never look for one elsewhere on the machine, and never print one back in chat. Keys go into `.env` in this repository, which is gitignored.
- If a step fails, show the exact error output and stop. Do not work around it.

## Steps

1. **Detect.** Run `command -v claude; command -v codex`. Tell the human which harnesses were found. Ask which target they want: `--claude`, `--codex`, or `--all`. Recommend `--all` if both are present.
2. **Name.** Ask what name the protocol should use when it addresses them. Offer the output of `git config user.name` as the default.
3. **Preview.** Run `./install.sh <target> --user "<name>" --dry-run` and show the plan. Point out that existing files are backed up to a timestamped directory under their home, and that an existing protocol file is never overwritten.
4. **Install files, plugins, and MCP.** Run `./install.sh <target> --user "<name>"`. Plugins and MCP servers that need no key are installed now. Report the backup directory if the output names one.
5. **Keys.** The output lists any MCP server skipped because its key is unset. For each, ask the human for the key by its exact variable name (`CONTEXT7_API_KEY`, `FIRECRAWL_API_KEY`), and tell them where to get it (`.env.example` has the links). Write the values into `.env` (copy `.env.example` first). Then run `./install.sh <target> --mcp-only`. If they do not want a server, skip it and say so in the summary.
6. **Verify.** Run `./install.sh <target> --verify`. Show the table. If anything is MISSING, rerun the matching `--<component>-only` flag once, then verify again. If it is still missing, show the output and stop.
7. **Hand over.** Tell the human to restart their agent, and suggest three things to try first: type `grill-me` before a fuzzy task, run `/doc-sweep` in a repo with stale docs, and dispatch the `bug-hunter` agent on a real bug. Point them to `README.md` for the full workflow table.

## If the human has an existing setup

The installer writes `CLAUDE.md.new` or `AGENTS.md.new` beside an existing protocol file. Offer to show a diff (`diff ~/.claude/CLAUDE.md ~/.claude/CLAUDE.md.new`) and let them decide what to merge. Do not merge it for them unless asked.
```

- [ ] **Step 2: Write `CLAUDE.md`**

```markdown
// ABOUTME: Entry point for Claude Code when this repository is opened as a project.
// ABOUTME: The onboarding flow lives in AGENTS.md so both harnesses share one set of instructions.

Read `AGENTS.md` in this directory and follow it exactly. It is the setup guide for installing this toolkit on the human's machine.
```

- [ ] **Step 3: Check the copy**

Run: `grep -nE ' - | – | — ' AGENTS.md CLAUDE.md`
Expected: no output (no dashes used as punctuation in prose).

---

### Task 10: Documentation

**Files:**
- Modify: `README.md` (rewrite), `agents/README.md`, `commands/README.md`, `hooks/README.md`, `skills/README.md`

- [ ] **Step 1: Rewrite `README.md`**

Structure, in this order:

1. Title and one paragraph: what it is, works with Claude Code and Codex.
2. **Fastest path: let your agent do it.** Three lines: clone, `cd claude-skills`, start `codex` or `claude`, say "set me up". Explain that the agent reads `AGENTS.md` and walks through detection, install, keys, and verify.
3. **Fastest path: one command.** `./install.sh --all --user "Your Name"`, then `cp .env.example .env`, fill in, `./install.sh --all --mcp-only`, then `./install.sh --all --verify`. Note the flags table (targets, components, `--no-plugins`, `--no-mcp`, `--dry-run`, `--verify`).
4. **What gets installed and where.** A table with rows Skills, Protocol, Agents, Commands, Hooks, Rules, Plugins, MCP servers and columns Claude Code, Codex, Source. Codex column shows `~/.agents/skills/`, `$CODEX_HOME/AGENTS.md`, `$CODEX_HOME/agents/*.toml`, `$CODEX_HOME/prompts/*.md`, `$CODEX_HOME/hooks/ + hooks.json`, "folded into AGENTS.md", `codex plugin add`, `codex mcp add`.
5. **What's in here.** Updated tree (add `plugins.txt`, `mcp-servers.txt`, `.env.example`, `examples/`, `agents/codex/`, `commands/codex/`, `tests/`, the two new skills, `learning-scout`).
6. **Plugins.** What `plugins.txt` is, the marketplace, how to trim it, the Warp note.
7. **MCP servers.** What `mcp-servers.txt` is, key handling via `.env`, the Codex header note, how to add a server (one line in the manifest).
8. **Compatibility.** Corrected table: Skills ✅✅, Protocol ✅✅, Agents ✅ (`.md`) ✅ (`.toml`), Commands ✅ ✅ (prompts), Hooks ✅ ✅, Rules ✅ (folded in for Codex), Plugins ✅✅, MCP ✅✅.
9. **Workflow** table: existing rows plus `vibe-security` (security audit before shipping), `frontend-taste` (any UI work, image first), `/learning-scout` (find the resource that moves your current problem).
10. **Updating.** `git pull && ./install.sh --all --user "Your Name"`; backups are taken every time.
11. **Optional extras.** `ui-ux-pro-max`: what it is and that it is not vendored (size, no license in the files); install it from its upstream if wanted.
12. **Codex notes** (existing section, trimmed: skill discovery, disabling a skill, protocol precedence, `CODEX_HOME`).
13. Credits line as today.

Every prose sentence: no dashes as punctuation. Tables and code may use them.

- [ ] **Step 2: Fix the sub READMEs**

`commands/README.md`: replace "Codex has no equivalent, so the installer skips this directory for Codex targets." with: "Codex loads the same files as custom prompts from `~/.codex/prompts/`. When a command uses Claude only tools, put a Codex variant with the same file name in `commands/codex/` and the installer prefers it for the Codex target." Add `/learning-scout` to the list.

`hooks/README.md`: replace the wiring section with: the installer wires both hooks into `~/.claude/settings.json` and `~/.codex/hooks.json` automatically using `jq`; show the resulting JSON (with `bash <path>` commands and `async: true` on auto-format); note that without `jq` the installer prints the block to paste. Keep Requirements and Customizing.

`agents/README.md`: add a "Codex" section: agents live in `agents/codex/*.toml`, fields `name`, `description`, `developer_instructions`, optional `model`, `model_reasoning_effort`, `sandbox_mode`, `nickname_candidates`; installed to `~/.codex/agents/`. Keep the Claude frontmatter section.

`skills/README.md`: add `vibe-security` under Engineering and `frontend-taste` under Frontend with one line each, mirroring the frontmatter descriptions.

- [ ] **Step 3: Dash check on all prose docs**

Run: `grep -nE '[a-z] (-|–|—) [a-z]' README.md agents/README.md commands/README.md hooks/README.md skills/README.md AGENTS.md`
Expected: no output. Fix any hit by rewriting the sentence.

---

### Task 11: End to end check on the reference machine and handoff

**Files:** none modified.

- [ ] **Step 1: Run the full test file**

Run: `bash tests/install.test.sh`
Expected: `failed: 0`.

- [ ] **Step 2: Dry run against the real machine**

Run: `./install.sh --all --user Sarvesh --dry-run`
Expected: exit 0, a plan that lists every skill, seven agents per target, three commands, two hooks, plugin and MCP steps showing `present` for everything already installed (real `claude` and `codex` answer the list commands), and no `[dry]` line pointing outside `~/.claude`, `~/.codex`, `~/.agents/skills`.

- [ ] **Step 3: Verify against the real machine**

Run: `./install.sh --all --verify`
Expected: everything PASS except the items that are new in this change and not yet on the machine (`vibe-security` on Codex is a symlink on the reference machine and passes; `frontend-taste` for Claude, `learning-scout` prompt for Codex may show MISSING). Note the MISSING rows in the handoff message; do not install them without the green hand.

- [ ] **Step 4: Hand off**

Run: `git status --short` and `git diff --stat`. Report the file list, the test result, the dry run and verify outcomes, and stop. Sarvesh commits with `/commit` on green hand.
