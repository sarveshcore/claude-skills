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
5. **Keys.** The output lists any MCP server skipped because its key is unset. For each, ask the human for the key by its exact variable name (`CONTEXT7_API_KEY`, `FIRECRAWL_API_KEY`), and tell them where to get it (`.env.example` has the links). Copy `.env.example` to `.env` and write the values there. Then run `./install.sh <target> --mcp-only`. If they do not want a server, skip it and say so in the summary.
6. **Verify.** Run `./install.sh <target> --verify`. Show the table. If anything is MISSING, rerun the matching `--<component>-only` flag once, then verify again. If it is still missing, show the output and stop.
7. **Hand over.** Tell the human to restart their agent, and suggest three things to try first: type `grill-me` before a fuzzy task, run `/doc-sweep` in a repo with stale docs, and dispatch the `bug-hunter` agent on a real bug. Point them to `README.md` for the full workflow table.

## If the human has an existing setup

The installer writes `CLAUDE.md.new` or `AGENTS.md.new` beside an existing protocol file. Offer to show a diff (`diff ~/.claude/CLAUDE.md ~/.claude/CLAUDE.md.new`) and let them decide what to merge. Do not merge it for them unless asked.
