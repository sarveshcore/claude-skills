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
  "plugin list "*)           cat "\$STUB_DIR/$cli-plugin-list.txt" ;;
  "plugin marketplace list") cat "\$STUB_DIR/$cli-marketplace-list.txt" ;;
  "mcp list "*)              cat "\$STUB_DIR/$cli-mcp-list.txt" ;;
esac
EOF
    chmod +x "$STUB_BIN/$cli"
  done
  # Only the stubs plus system tools, so a real claude or codex on the machine is never reached.
  export PATH="$STUB_BIN:/usr/bin:/bin"
  cd "$REPO"
}

teardown() { rm -rf "$TMP"; }

run_install() { OUT="$(bash "$REPO/install.sh" "$@" 2>&1)"; RC=$?; }

assert_file()    { [[ -f "$1" ]] && pass "file exists: ${1#$HOME/}" || fail "file missing: ${1#$HOME/}"; }
assert_no_file() { [[ ! -e "$1" ]] && pass "absent: ${1#$HOME/}" || fail "should be absent: ${1#$HOME/}"; }
assert_grep()    { grep -qF -- "$1" "$2" 2>/dev/null && pass "'$1' in ${2#$HOME/}" || fail "'$1' not in ${2#$HOME/}"; }
assert_no_grep() { grep -qF -- "$1" "$2" 2>/dev/null && fail "'$1' should not be in ${2#$HOME/}" || pass "'$1' absent from ${2#$HOME/}"; }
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

test_hooks_wired_into_fresh_settings() {
  echo "hooks are wired into settings.json and hooks.json when the files are absent"
  setup
  run_install --all --user Alice --hooks-only
  assert_file "$HOME/.claude/settings.json"
  assert_grep "bash $HOME/.claude/hooks/bash-guard.sh" "$HOME/.claude/settings.json"
  assert_grep '"async": true' "$HOME/.claude/settings.json"
  assert_file "$CODEX_HOME/hooks.json"
  assert_grep "bash $CODEX_HOME/hooks/auto-format.sh" "$CODEX_HOME/hooks.json"
  jq -e '.hooks.PreToolUse[0].matcher == "Bash"' "$HOME/.claude/settings.json" >/dev/null 2>&1 && pass "PreToolUse matcher" || fail "PreToolUse matcher"
  teardown
}

test_hooks_merge_preserves_existing_keys() {
  echo "existing settings keys survive the hooks merge and rerun is idempotent"
  setup
  mkdir -p "$HOME/.claude"
  echo '{"model":"opus","hooks":{"Stop":[{"hooks":[{"type":"command","command":"echo bye"}]}]}}' > "$HOME/.claude/settings.json"
  run_install --claude --user Alice --hooks-only
  run_install --claude --user Alice --hooks-only
  jq -e '.model == "opus"' "$HOME/.claude/settings.json" >/dev/null 2>&1 && pass "model kept" || fail "model lost"
  jq -e '.hooks.Stop | length == 1' "$HOME/.claude/settings.json" >/dev/null 2>&1 && pass "Stop hook kept" || fail "Stop hook lost"
  jq -e '.hooks.PreToolUse | length == 1' "$HOME/.claude/settings.json" >/dev/null 2>&1 && pass "PreToolUse not duplicated" || fail "PreToolUse duplicated"
  teardown
}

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

test_mcp_skips_unset_key_and_registers_rest() {
  echo "mcp step skips servers whose key is unset and registers the others"
  setup
  ( unset CONTEXT7_API_KEY FIRECRAWL_API_KEY; run_install --all --user Alice --mcp-only; echo "$OUT" > "$TMP/out"; )
  OUT="$(cat "$TMP/out")"
  assert_no_log "claude mcp add --transport http context7"
  assert_no_log "codex mcp add firecrawl"
  assert_log "claude mcp add --transport http stack-auth https://mcp.stack-auth.com/"
  assert_log "codex mcp add stack-auth --url https://mcp.stack-auth.com/"
  assert_log "codex mcp add openaiDeveloperDocs --url https://developers.openai.com/mcp"
  assert_no_log "claude mcp add --transport http openaiDeveloperDocs"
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

test_verify_passes_after_install_and_reports_gaps() {
  echo "--verify passes after a full install and reports a removed file"
  setup
  printf '  ❯ %s\n' $(grep -v '^#' "$REPO/plugins.txt" | grep -v '^$') > "$STUB_DIR/claude-plugin-list.txt"
  printf '%s   installed, enabled  1  /x\n' $(grep -v '^#' "$REPO/plugins.txt" | grep -v '^$') > "$STUB_DIR/codex-plugin-list.txt"
  printf 'context7: u (HTTP)\nfirecrawl: npx (stdio)\nstack-auth: u (HTTP)\n' > "$STUB_DIR/claude-mcp-list.txt"
  printf 'context7  u\nfirecrawl  npx\nstack-auth  u\nopenaiDeveloperDocs  u\n' > "$STUB_DIR/codex-mcp-list.txt"
  # Real CLIs print wide tables; pad the list so an early match plus a closed pipe would surface as SIGPIPE.
  yes "filler-row $(printf 'x%.0s' $(seq 1 400))" | head -400 >> "$STUB_DIR/codex-mcp-list.txt"
  yes "  ❯ filler@claude-plugins-official" | head -3000 >> "$STUB_DIR/claude-plugin-list.txt"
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

test_no_personal_data_in_repo() {
  echo "no personal name, home path, or key-looking string in tracked content"
  cd "$REPO"
  local hits
  hits="$(grep -rIl --exclude-dir=.git --exclude-dir=docs --exclude-dir=tests -e 'Sarvesh' -e '/Users/sarveshsrinath' -e 'ctx7sk-' -e 'fc-[0-9a-f]\{16\}' . || true)"
  [[ -z "$hits" ]] && pass "clean" || fail "personal data found" "$hits"
}

test_hooks_merge_recognises_tilde_and_quoted_forms() {
  echo "existing wiring written with ~ or quotes is recognised, not duplicated, and verify passes"
  setup
  mkdir -p "$HOME/.claude" "$CODEX_HOME"
  echo '{"hooks":{"PreToolUse":[{"matcher":"Bash","hooks":[{"type":"command","command":"bash ~/.claude/hooks/bash-guard.sh"}]}],"PostToolUse":[{"matcher":"Edit|Write","hooks":[{"type":"command","command":"bash ~/.claude/hooks/auto-format.sh","async":true}]}]}}' > "$HOME/.claude/settings.json"
  printf '{"hooks":{"PreToolUse":[{"matcher":"Bash","hooks":[{"type":"command","command":"bash \x27%s/hooks/bash-guard.sh\x27"}]}]}}\n' "$CODEX_HOME" > "$CODEX_HOME/hooks.json"
  run_install --all --user Alice --hooks-only
  jq -e '.hooks.PreToolUse | length == 1' "$HOME/.claude/settings.json" >/dev/null 2>&1 && pass "claude PreToolUse not duplicated" || fail "claude PreToolUse duplicated" "$(cat "$HOME/.claude/settings.json")"
  jq -e '.hooks.PostToolUse | length == 1' "$HOME/.claude/settings.json" >/dev/null 2>&1 && pass "claude PostToolUse not duplicated" || fail "claude PostToolUse duplicated"
  jq -e '.hooks.PreToolUse | length == 1' "$CODEX_HOME/hooks.json" >/dev/null 2>&1 && pass "codex PreToolUse not duplicated" || fail "codex PreToolUse duplicated" "$(cat "$CODEX_HOME/hooks.json")"
  run_install --all --verify
  [[ "$OUT" != *"MISSING  hook wiring"* ]] && pass "verify accepts existing wiring" || fail "verify rejects existing wiring" "$OUT"
  teardown
}

# ── Runner ────────────────────────────────────────────────────────────────────

for t in $(declare -F | awk '{print $3}' | grep '^test_'); do "$t"; done
echo
echo "passed: $PASSED  failed: $FAILED"
[[ $FAILED -eq 0 ]]
