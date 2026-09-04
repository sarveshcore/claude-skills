# claude-skills

An opinionated, easy to adapt toolkit for coding agents: an execution protocol, skills, sub agents, slash commands, hooks, plugins, and MCP servers, with an installer that sets all of it up in one go.

Works with **[Claude Code](https://claude.com/claude-code)** and **[Codex](https://developers.openai.com/codex)**. Skills, agents, commands, and hooks all have a home on both harnesses, and the plugins come from the same marketplace on both, so one install gives you the same working setup whichever agent you open.

## Fastest path: let your agent do it

```bash
git clone https://github.com/sarveshcore/claude-skills.git
cd claude-skills
codex        # or: claude
```

Then say **"set me up"**. The agent reads [`AGENTS.md`](./AGENTS.md) (Claude Code reads [`CLAUDE.md`](./CLAUDE.md), which points at the same file), detects which harnesses you have, previews the install, runs it, asks you for the two optional API keys by name, and finishes with a verification table. It never commits, never touches files outside the install targets, and never guesses a key.

## Fastest path: one command

```bash
./install.sh --all --user "Your Name"     # files, hooks wiring, plugins, MCP servers without keys
cp .env.example .env && $EDITOR .env       # add CONTEXT7_API_KEY and FIRECRAWL_API_KEY
./install.sh --all --mcp-only              # register the servers that needed keys
./install.sh --all --verify                # one PASS or MISSING line per item
```

Use `--claude` or `--codex` instead of `--all` for one harness. Anything already present at a target is backed up to `~/.agent-skills-backup-<timestamp>/` first, and an existing protocol file is never overwritten (a `.new` sibling is written instead).

| Flag | What it does |
|---|---|
| `--claude`, `--codex`, `--all` | Pick the target. With no flag, whichever of `~/.claude` and `~/.codex` exists is used. |
| `--user "Name"` | Name used when the protocol addresses you. Defaults to `git config user.name`. |
| `--skills-only`, `--agents-only`, `--commands-only`, `--hooks-only`, `--rules-only`, `--protocol-only`, `--plugins-only`, `--mcp-only` | Install one slice. |
| `--no-plugins`, `--no-mcp` | Skip the network steps. |
| `--dry-run` | Print the plan, change nothing. |
| `--verify` | Check the installed state against this repo. Exits non zero if anything is missing. |

## What gets installed and where

| Component | Claude Code | Codex | Source |
|---|---|---|---|
| Skills | `~/.claude/skills/<name>/` | `~/.agents/skills/<name>/` | `skills/**` |
| Protocol | `~/.claude/CLAUDE.md` | `$CODEX_HOME/AGENTS.md` | `CLAUDE.md.example`, `AGENTS.md.example` |
| Agents | `~/.claude/agents/*.md` | `$CODEX_HOME/agents/*.toml` | `agents/`, `agents/codex/` |
| Commands | `~/.claude/commands/*.md` | `$CODEX_HOME/prompts/*.md` | `commands/`, `commands/codex/` |
| Hooks | `~/.claude/hooks/` wired into `settings.json` | `$CODEX_HOME/hooks/` wired into `hooks.json` | `hooks/` |
| Rules | `~/.claude/rules/*.md` | folded into `AGENTS.md` | `rules/` |
| Plugins | `claude plugin install` | `codex plugin add` | `plugins.txt` |
| MCP servers | `claude mcp add` | `codex mcp add` | `mcp-servers.txt` |

`$CODEX_HOME` defaults to `~/.codex`. The installer respects it if you have set it.

## What's in here

```
.
├── AGENTS.md              # Setup guide the agent follows when you open this repo
├── CLAUDE.md              # Pointer to AGENTS.md for Claude Code
├── install.sh             # The installer. Idempotent, backs up, verifies.
├── plugins.txt            # Plugin manifest, one name@marketplace per line
├── mcp-servers.txt        # MCP manifest, one server per line
├── .env.example           # Names of the keys the MCP step reads
├── CLAUDE.md.example      # Execution protocol for Claude Code
├── AGENTS.md.example      # Execution protocol for Codex, same rules, Codex paths
├── examples/              # Reference settings.json, config.toml, hooks.json
├── skills/
│   ├── engineering/       # zoom-out, doc-sweep, issue, vibe-security
│   ├── productivity/      # grill-me, handoff, caveman, find-skills, full-output-enforcement
│   └── frontend/          # frontend-design, frontend-taste, context7-mcp, image-to-code,
│                          #   imagegen-frontend-web, imagegen-frontend-mobile, stitch-design-taste
├── agents/                # Claude Code agents (markdown) and agents/codex/ (TOML), same seven
├── commands/              # /doc-sweep, /watch-pushes, /learning-scout; commands/codex/ holds variants
├── hooks/                 # bash-guard.sh, auto-format.sh
├── rules/                 # context7.md (Claude Code)
└── tests/                 # install.test.sh, runs the installer against a throwaway HOME
```

Each subdirectory has its own README explaining the pieces in detail.

## Plugins

The protocol leans on a set of marketplace plugins: `superpowers` for the TDD, debugging, and brainstorming workflows, `commit-commands` for `/commit`, `code-simplifier` for `/simplify`, `feature-dev`, `code-review`, `context7`, `frontend-design`, `playwright`, `github`, `skill-creator`, `claude-md-management`, `typescript-lsp`, `security-guidance`, `ralph-loop`, and `vercel`. All of them come from the `anthropics/claude-plugins-official` marketplace, which both Claude Code and Codex can read.

[`plugins.txt`](./plugins.txt) lists them, one per line. The installer adds the marketplace if it is not known yet and installs whatever is not already present. Delete lines you do not want. Warp terminal users can uncomment the `warp` entry.

## MCP servers

[`mcp-servers.txt`](./mcp-servers.txt) lists the servers: Context7 for library docs, Firecrawl for web scraping, Stack Auth, and the OpenAI developer docs (Codex only). Context7 and Firecrawl need an API key. Put the keys in `.env` (copy `.env.example`, it is gitignored) or export them in your shell, then run `./install.sh --all --mcp-only`. A server whose key is missing is reported and skipped, never registered half configured.

Codex has no CLI flag for HTTP headers, so for Context7 the installer appends an `http_headers` block to `config.toml` after registering the URL. It does this once and leaves an existing block alone.

To add a server, add one line to the manifest in the format described at the top of the file and rerun the MCP step.

## Compatibility

| Component | Claude Code | Codex | Notes |
|---|---|---|---|
| Skills | ✅ | ✅ | Identical `SKILL.md` format |
| Execution protocol | ✅ `CLAUDE.md` | ✅ `AGENTS.md` | Same rules, harness specific paths |
| Sub agents | ✅ markdown | ✅ TOML | Same seven agents in both formats |
| Slash commands | ✅ `commands/` | ✅ `prompts/` | Codex loads them as custom prompts |
| Hooks | ✅ `settings.json` | ✅ `hooks.json` | Same JSON shape, wired by the installer |
| Rules | ✅ | folded in | The Codex protocol carries the rule inline |
| Plugins | ✅ | ✅ | Same marketplace |
| MCP servers | ✅ | ✅ | Same manifest |

## Workflow: how to actually use this

| Moment | What to do |
|---|---|
| Starting a fuzzy task | `grill-me`, get interviewed until you have actually decided what to build |
| Exploring unfamiliar code | `zoom-out` |
| Docs drifted from the code | `/doc-sweep` |
| One GitHub issue, end to end | `/issue <number>` |
| Watching the repo for pushes | `/watch-pushes` |
| Stuck and unsure what to learn next | `/learning-scout`, get a short, just in time resource list |
| Before shipping anything with auth, payments, or user data | `vibe-security` |
| Looking for a skill you do not have | `find-skills` |
| Agent truncating its output | `full-output-enforcement` |
| Any UI work | `frontend-taste` (image first, anti slop gate) or `frontend-design` |
| Need design references before building | `imagegen-frontend-web` or `imagegen-frontend-mobile` |
| Building a site from a design image | `image-to-code` |
| Setting a project's design system | `stitch-design-taste` |
| Library or framework question | `context7-mcp` |
| Want terse replies for a while | `caveman` (stop with `normal mode`) |
| Conversation getting long, handing over | `handoff` |
| Architectural question | dispatch the `architecture-advisor` agent |
| Hard bug | dispatch the `bug-hunter` agent |
| Code chunk done | dispatch the `code-security-reviewer` agent |
| Needs test coverage | dispatch the `test-writer` agent |
| Read only investigation | dispatch the `issue-reader` agent |
| Gmail, Docs, Drive, Calendar | dispatch the `workspace-conductor` agent |
| Want something explained plainly | dispatch the `professor-timmy` agent |

`bash-guard.sh` intercepts destructive commands (pushes, hard resets, recursive deletes from root, table drops) before they fire, and `auto-format.sh` runs Prettier on every edited file using the project's own Prettier install. Both run on both harnesses.

The protocol file is where the discipline lives: tests first, debugging order, naming, comments, minimalism, git authorization. Read it before anything else.

## Updating

```bash
git pull
./install.sh --all --user "Your Name"
```

Backups are taken on every run, and your existing protocol file is never overwritten. If the protocol changed upstream, diff the `.new` sibling and merge what you want.

## Customizing

This repo is meant to be **forked, not depended on**. Three layers to adapt:

1. **The protocol.** Trim sections you do not use. Add a project specific `CLAUDE.md` or `AGENTS.md` per repo.
2. **Any skill or agent.** Skills are short prompts in `SKILL.md`. Agents are longer system prompts. Both are plain text.
3. **Add your own.** New skill: make a folder under `skills/<bucket>/`, drop in a `SKILL.md` with `name` and `description` frontmatter, rerun `./install.sh`. The `description` decides when the skill fires, so be precise about when it should and should not trigger. New agent: a markdown file in `agents/` and a TOML file in `agents/codex/`. New command: a markdown file in `commands/`; the filename becomes the command. New plugin or MCP server: one line in the manifest.

A few common edits:

- The `code-security-reviewer` agent assumes you care about OWASP style web issues. Rewrite it for embedded, ML, or data work.
- `bash-guard.sh` blocks a sensible default set. Add patterns relevant to your stack (`terraform destroy`, `kubectl delete`, `psql -c "DELETE"`).
- Both protocol files reference the plugins in `plugins.txt`. If you drop a plugin, drop the lines that call it.

## Optional extras

**ui-ux-pro-max** is a large UI/UX intelligence pack (styles, palettes, font pairings, per stack component guidance). It is about 2 MB of CSV data and Python scripts and carries no license file, so it is not vendored here. Ask the `find-skills` skill to locate and install it if you want it.

## Codex notes

- **Skill discovery.** Codex reads user skills from `~/.agents/skills/`, and repo scoped skills from `.agents/skills/` in the working directory or repo root. To ship a skill with a project, commit it to `.agents/skills/` and everyone on the repo gets it.
- **Disabling a skill.** Codex enables discovered skills by default. To turn one off, add it to `~/.codex/config.toml` and restart:

  ```toml
  [[skills.config]]
  path = "/Users/you/.agents/skills/caveman/SKILL.md"
  enabled = false
  ```

- **Protocol precedence.** Codex concatenates `AGENTS.md` from the repo root down, so a project file appends to (and overrides) your global `~/.codex/AGENTS.md`. Put durable rules in the global file and project specifics in the repo.
- **Reference config.** [`examples/config.toml.example`](./examples/config.toml.example) shows the model, plugin, and MCP shape the installer produces.

## Prerequisites

- [Claude Code](https://claude.com/claude-code) or [Codex](https://developers.openai.com/codex) on PATH
- `jq` on PATH (the hooks parse JSON, and the installer uses it to merge hook wiring)
- `git`

## Tests

```bash
bash tests/install.test.sh
```

Runs the installer against a throwaway `HOME` with stub `claude` and `codex` binaries, so nothing on your machine is touched.

## License

[MIT](./LICENSE). Fork it, ship it, change it, sell it.

## Credits

The base ideas for the `grill-me`, `handoff`, `caveman`, and `zoom-out` skills draw on [mattpocock/skills](https://github.com/mattpocock/skills), also MIT licensed. `vibe-security` is by Chris Raroque, MIT licensed, included with its license metadata intact.
