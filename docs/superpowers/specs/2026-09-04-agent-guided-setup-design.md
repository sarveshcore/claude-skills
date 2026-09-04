# Agent guided setup for claude-skills

Date: 2026-09-04
Status: draft for review

## Goal

A colleague clones this repo, opens it in Codex or Claude Code, says "set me up", and the agent walks them through installing the complete toolkit: protocol, skills, agents, commands, hooks, plugins, and MCP servers. The same result is reachable by one command without an agent. Both harnesses get parity wherever the harness supports it.

## Why now

The repo ships files but not the things the protocol depends on. `CLAUDE.md.example` tells the agent to invoke `superpowers:test-driven-development`, `/commit`, `/simplify`, `/feature-dev`, `typescript-lsp`, and Context7. Those come from 15 marketplace plugins and 3 MCP servers that the installer never touches. The README also states that hooks, agents, and commands are Claude Code only; Codex now supports all three and the reference machine runs them. Several skills and one command in daily use are missing from the repo.

## Audience and entry points

Two entry points, same outcome:

1. **Agent guided.** `cd claude-skills && codex` (or `claude`). The agent reads the repo root `AGENTS.md` (Codex) or `CLAUDE.md` (Claude Code) and runs the onboarding flow below.
2. **Direct.** `./install.sh --all --user "Name"` followed by `./install.sh --verify`.

## Repo layout after this change

```
.
├── AGENTS.md                  # onboarding instructions for the agent (Codex reads this)
├── CLAUDE.md                  # one line: read AGENTS.md and follow it (Claude Code reads this)
├── README.md                  # rewritten; fast paths first, corrected compatibility table
├── install.sh                 # bootstrap: files, protocol, plugins, MCP, verify
├── plugins.txt                # plugin manifest, one name@marketplace per line
├── mcp-servers.txt            # MCP manifest, one server per line
├── .env.example               # API key names the MCP step reads
├── CLAUDE.md.example          # execution protocol for Claude Code
├── AGENTS.md.example          # execution protocol for Codex, plugin wired like the Claude one
├── examples/
│   ├── settings.json.example  # Claude Code: hooks wiring, model, effort, statusline, plugins
│   ├── config.toml.example    # Codex: model, effort, personality, plugins, MCP with placeholders
│   └── hooks.json.example     # Codex hooks wiring
├── skills/                    # unchanged layout; adds vibe-security, frontend-taste
├── agents/
│   ├── *.md                   # Claude Code agents (existing)
│   └── codex/*.toml           # Codex agents, same seven, templated
├── commands/
│   ├── *.md                   # Claude Code commands; adds learning-scout
│   └── codex/*.md             # Codex prompt variants where the Claude one uses Claude-only tools
├── hooks/                     # unchanged scripts; README corrected
├── rules/                     # unchanged
├── tests/
│   └── install.test.sh        # runs install.sh against a throwaway HOME with stub CLIs
└── docs/superpowers/specs/    # this file
```

## Section 1: agent guided onboarding

`AGENTS.md` at the repo root is written for the agent, not the human. It instructs the agent to:

1. Detect which of `claude` and `codex` are on PATH. Tell the human what was found and confirm the target (one or both).
2. Ask the human for the name to use in the protocol (replaces `{{USER}}`). Default to `git config user.name` if they have no preference.
3. Run `./install.sh <target> --user "<name>" --dry-run` and show the plan.
4. Run the real install. Report the backup directory if one was created.
5. For MCP servers that need a key, ask the human for each key by its exact name (`CONTEXT7_API_KEY`, `FIRECRAWL_API_KEY`), write them to `.env` in the repo (gitignored), and rerun `./install.sh <target> --mcp-only`. Never invent a key, never reuse one found elsewhere on the machine, never paste a key into chat output.
6. Run `./install.sh --verify` and show the result. Fix anything reported missing, then verify again.
7. Tell the human to restart the agent, and list the three things to try first (`grill-me`, `/doc-sweep`, the `bug-hunter` agent).

Hard rules in that file: do not commit anything in this repo; do not edit files outside the documented install targets; do not modify the human's existing `settings.json`, `config.toml`, or `hooks.json` by hand, the installer handles merges; if a step fails, show the exact error and stop rather than working around it.

`CLAUDE.md` at the repo root contains a pointer: read `AGENTS.md` and follow it exactly. Claude Code loads `CLAUDE.md` automatically, so the flow is identical.

## Section 2: install.sh

Existing behaviour stays: target flags, component flags, dry run, timestamped backups, flattening skill buckets, idempotency. Additions:

### Flags

| Flag | Effect |
|---|---|
| `--user "Name"` | Replaces `{{USER}}` in protocol, skills, agents, hooks, commands at install time. Falls back to `git config user.name`, then to `the user`. |
| `--protocol-only`, `--plugins-only`, `--mcp-only` | New component filters alongside the existing ones. |
| `--no-plugins`, `--no-mcp` | Skip network steps on a full install. |
| `--verify` | Check the installed state against the repo and print a pass or missing table. Exits non zero if anything is missing. |

### Steps, in order

1. **Files.** Skills, agents, commands, hooks, rules as today, extended to Codex (see Section 4). `{{USER}}` substituted with `sed` on copy.
2. **Protocol.** Copy `CLAUDE.md.example` to `~/.claude/CLAUDE.md` and `AGENTS.md.example` to `$CODEX_HOME/AGENTS.md` with `{{USER}}` substituted. If a file already exists, write `<file>.new` beside it and report, never overwrite the human's protocol.
3. **Settings wiring.** Claude: merge the `hooks` block into `~/.claude/settings.json` with `jq` (backup first); create the file if absent. Codex: write `$CODEX_HOME/hooks.json` if absent, merge with `jq` if present. Hook commands use `bash <absolute path>`, matching the reference machine. If `jq` is missing, print the block to add and continue.
4. **Plugins.** For each target CLI present: add the `anthropics/claude-plugins-official` marketplace if not already known, then for each line in `plugins.txt` install it unless the CLI's plugin list already shows it. Claude: `claude plugin marketplace add`, `claude plugin install <name>@<marketplace>`. Codex: `codex plugin marketplace add`, `codex plugin add <name>@<marketplace>`. Optional marketplaces (warp) are commented lines the human can uncomment.
5. **MCP.** For each line in `mcp-servers.txt`: if the server needs a key and the key is unset in the environment and in `.env`, report it and skip. Otherwise register with the CLI. Claude: `claude mcp add` with `--transport http` and `--header` for HTTP servers, `-e` for stdio servers. Codex: `codex mcp add --url` or `codex mcp add name --env K=V -- cmd`. Codex cannot set HTTP headers from the CLI, so for header authenticated servers the installer appends an `[mcp_servers.<name>.http_headers]` block to `config.toml` if that server block is absent. Existing servers are left alone.
6. **Summary.** Print what was installed, what was skipped and why, and the backup location.

### Verify

Checks every skill directory, agent file, command file, hook script, and rule file exists at its target; hook wiring present in `settings.json` and `hooks.json`; every `plugins.txt` entry appears in `claude plugin list` and `codex plugin list`; every `mcp-servers.txt` entry appears in `claude mcp list` and `codex mcp list`. Prints a table with one row per item and a PASS or MISSING mark. Only checks targets whose CLI is on PATH.

## Section 3: manifests

`plugins.txt`:

```
# name@marketplace, one per line. Lines starting with # are ignored.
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
# warp@claude-code-warp   # Warp terminal users only; marketplace warpdotdev/claude-code-warp
```

`mcp-servers.txt`, pipe separated: `name|transport|target|key env var|header name|harness`.

```
context7|http|https://mcp.context7.com/mcp|CONTEXT7_API_KEY|CONTEXT7_API_KEY|both
firecrawl|stdio|npx -y firecrawl-mcp|FIRECRAWL_API_KEY||both
stack-auth|http|https://mcp.stack-auth.com/|||both
openai-developer-docs|http|https://developers.openai.com/mcp|||codex
```

`.env.example` lists the two key names with empty values and a comment on where to get each. `.env` is gitignored.

## Section 4: Codex parity

| Component | Claude Code target | Codex target | Source in repo |
|---|---|---|---|
| Skills | `~/.claude/skills/<name>/` | `~/.agents/skills/<name>/` | `skills/**` |
| Agents | `~/.claude/agents/*.md` | `$CODEX_HOME/agents/*.toml` | `agents/*.md`, `agents/codex/*.toml` |
| Commands | `~/.claude/commands/*.md` | `$CODEX_HOME/prompts/*.md` | `commands/*.md`, with `commands/codex/<name>.md` taking precedence when present |
| Hooks | `~/.claude/hooks/*.sh` + `settings.json` | `$CODEX_HOME/hooks/*.sh` + `hooks.json` | `hooks/*.sh` |
| Rules | `~/.claude/rules/*.md` | folded into `AGENTS.md.example` | `rules/*.md` |
| Protocol | `~/.claude/CLAUDE.md` | `$CODEX_HOME/AGENTS.md` | the two `.example` files |

The seven Codex agent files are the reference machine's `~/.codex/agents/*.toml` with `{{USER}}` substituted and the `model` fields left as they are (Codex model names). The Codex command variants are the reference machine's `~/.codex/prompts/*.md`, which already drop Claude only tools.

## Section 5: content catch up

- Add skills `vibe-security` (MIT, Chris Raroque; keep the license line in frontmatter) and `frontend-taste`.
- Add `commands/learning-scout.md` and its Codex variant.
- Add `examples/settings.json.example`, `examples/config.toml.example`, `examples/hooks.json.example`. Real values replaced with placeholders; the statusline command is kept as is because it is useful and contains nothing personal.
- Rewrite `AGENTS.md.example` from the reference machine's live `~/.codex/AGENTS.md`, templated and de-dashed, so it carries the same plugin wiring as the Claude protocol. The current example is a "portable, no plugins" rewrite that no longer reflects how Codex is used.
- Rewrite the README: fast paths first (agent guided, then one command), the compatibility table corrected to show Codex support for agents, commands, hooks, and MCP, the workflow table extended with the new skills and command, and a short section on updating an existing install by pulling and rerunning.
- Correct `commands/README.md` (Codex has prompts), `hooks/README.md` (wiring snippet matches the installer's `bash <path>` form and mentions `async`), `agents/README.md` (Codex TOML format section), and `skills/README.md` (new entries).
- `ui-ux-pro-max` is not vendored. It is 1.9 MB of third party CSVs and scripts with no license in the files. The README lists it under optional extras with its upstream location.

## Secrets

No key, token, or personal account value enters the repo. Manifests carry env var names only. The installer reads keys from the environment or `.env`. Hooks, commands, and examples must not contain the reference machine's absolute paths where a `$HOME` or `$CODEX_HOME` form works.

## Testing

`tests/install.test.sh`, plain bash, no framework. It creates a throwaway `HOME` and `CODEX_HOME`, puts stub `claude` and `codex` scripts on PATH that append their arguments to a log and print canned `plugin list` and `mcp list` output, then asserts:

- files land at the right paths for each target, with `{{USER}}` replaced;
- `settings.json` and `hooks.json` gain the hooks block, and an existing file keeps its other keys;
- the plugin step issues one install per manifest line not already listed, and none for lines already listed;
- the MCP step skips servers whose key is unset and registers the rest with the expected arguments;
- `--dry-run` writes nothing;
- `--verify` reports MISSING for a removed file and PASS otherwise, with the matching exit code.

Tests are written before the corresponding installer change and run with `bash tests/install.test.sh`.

## Out of scope

- Installing the harness CLIs themselves.
- Project scoped installs (`.agents/skills/`, `.claude/`).
- Windows.
- Automatic updates when the reference machine changes; the repo is updated by hand.
