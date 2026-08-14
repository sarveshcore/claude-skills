# claude-skills

An opinionated, easy to adapt starter set for coding agents: skills, sub agents, hooks, and a global execution protocol.

Works with **[Claude Code](https://claude.com/claude-code)** and **[Codex](https://developers.openai.com/codex)**. Skills use the same `SKILL.md` format on both, so the same set installs to either, or both. Run `./install.sh` and your agent picks them up next session. Each piece is small, readable, and meant to be edited.

## Why this repo exists

After a few months of daily agent use, three patterns become obvious:

1. **The default agent is too eager.** It implements before aligning. It explains what you already see in the diff. It capitulates the moment you push back. You can fix all three with a short discipline file and a few skills.
2. **Skills accumulate quietly.** Without an index, you forget half of what you have installed. A flat, documented set you actually understand beats a sprawling marketplace you do not.
3. **Most "AI engineering" content is process heavy** (BMAD, Spec Kit, GSD). Useful in places, but the moment something breaks you cannot see *why*. The pieces here are small enough to read in one sitting and rewrite in an afternoon.

This repo is what I actually use. It is batteries included for solo product work, and designed so you can fork it and bend it to your stack in under an hour.

## What's in here

```
.
├── CLAUDE.md.example     # Execution protocol for Claude Code → ~/.claude/CLAUDE.md
├── AGENTS.md.example     # Execution protocol for Codex       → ~/.codex/AGENTS.md
├── install.sh            # Installs into Claude Code, Codex, or both (with backups)
├── skills/               # Portable. Work on both agents.
│   ├── engineering/      # zoom-out, doc-sweep, issue
│   ├── productivity/     # grill-me, handoff, caveman, find-skills, full-output-enforcement
│   └── frontend/         # frontend-design, context7-mcp, image-to-code,
│                         #   imagegen-frontend-web, imagegen-frontend-mobile, stitch-design-taste
├── agents/               # Claude Code only — architecture-advisor, bug-hunter, code-security-reviewer,
│                         #   test-writer, issue-reader, workspace-conductor, professor-timmy
├── commands/             # Claude Code only — /doc-sweep, /watch-pushes
├── hooks/                # Claude Code only — bash-guard.sh, auto-format.sh
└── rules/                # Claude Code only — context7.md
```

Each subdirectory has its own README explaining the pieces in detail.

## Compatibility

| Component | Claude Code | Codex | Notes |
|---|---|---|---|
| Skills | ✅ | ✅ | Identical `SKILL.md` format (`name` + `description` frontmatter) |
| Execution protocol | ✅ `CLAUDE.md` | ✅ `AGENTS.md` | Two variants of the same rules |
| Sub agents | ✅ | ❌ | Claude Code feature |
| Slash commands | ✅ | ❌ | Claude Code feature |
| Hooks | ✅ | ❌ | Claude Code `settings.json` feature |
| Rules | ✅ | ❌ | Claude Code feature. The Codex protocol folds the useful parts inline |

## Install

### Option A — Run the installer

```bash
git clone https://github.com/sarveshcore/claude-skills.git
cd claude-skills

./install.sh --claude     # Claude Code only
./install.sh --codex      # Codex only
./install.sh --all        # both
./install.sh              # auto detects whichever you already have
```

Component flags if you only want one slice:

```bash
./install.sh --all --skills-only
./install.sh --claude --agents-only
./install.sh --claude --commands-only
./install.sh --claude --hooks-only
./install.sh --claude --rules-only
./install.sh --all --dry-run        # show what would happen, change nothing
```

Anything already present at the target is backed up to `~/.agent-skills-backup-<timestamp>/` first. Nothing is deleted.

Where things land:

| | Claude Code | Codex |
|---|---|---|
| Skills | `~/.claude/skills/<name>/` | `~/.agents/skills/<name>/` |
| Protocol | `~/.claude/CLAUDE.md` | `~/.codex/AGENTS.md` |
| Agents, commands, hooks, rules | `~/.claude/…` | not applicable |

### Option B — Cherry pick by hand

Everything is plain files. Copy what you want:

```bash
# Claude Code
cp -R skills/productivity/grill-me ~/.claude/skills/
cp agents/bug-hunter.md ~/.claude/agents/
cp hooks/bash-guard.sh ~/.claude/hooks/ && chmod +x ~/.claude/hooks/bash-guard.sh

# Codex
mkdir -p ~/.agents/skills
cp -R skills/productivity/grill-me ~/.agents/skills/
```

For the protocol, copy and edit:

```bash
# Claude Code
cp CLAUDE.md.example ~/.claude/CLAUDE.md && $EDITOR ~/.claude/CLAUDE.md

# Codex
cp AGENTS.md.example ~/.codex/AGENTS.md && $EDITOR ~/.codex/AGENTS.md
```

Replace `{{USER}}` with your name and trim what you do not use.

For Claude Code hooks, you also need to wire them into `~/.claude/settings.json`. See [hooks/README.md](./hooks/README.md).

## Codex notes

- **Skill discovery.** Codex reads user skills from `~/.agents/skills/`, and repo scoped skills from `.agents/skills/` in the working directory or repo root. To ship a skill with a project, commit it to `.agents/skills/` and everyone on the repo gets it.
- **Disabling a skill.** Codex enables discovered skills by default. To turn one off, add it to `~/.codex/config.toml` and restart:

  ```toml
  [[skills.config]]
  path = "/Users/you/.agents/skills/caveman/SKILL.md"
  enabled = false
  ```

- **Protocol precedence.** Codex concatenates `AGENTS.md` from the repo root down, so a project file appends to (and overrides) your global `~/.codex/AGENTS.md`. Put durable rules in the global file and project specifics in the repo.
- **`CODEX_HOME`.** If you have set it, the installer respects it instead of `~/.codex`.

## Workflow — how to actually use this

| Moment | What to do |
|---|---|
| Starting a fuzzy task | `grill-me` — get interviewed until you have actually decided what to build |
| Exploring unfamiliar code | `zoom-out` |
| Docs drifted from the code | `/doc-sweep` |
| One GitHub issue, end to end | `/issue <number>` |
| Watching the repo for pushes | `/watch-pushes` |
| Looking for a skill you do not have | `find-skills` |
| Agent truncating its output | `full-output-enforcement` |
| Frontend work | `frontend-design` |
| Need design references before building | `imagegen-frontend-web` or `imagegen-frontend-mobile` |
| Building a site from a design image | `image-to-code` |
| Setting a project's design system | `stitch-design-taste` |
| Library or framework question | `context7-mcp` |
| Want terse replies for a while | `caveman` (stop with `normal mode`) |
| Conversation getting long, handing over | `handoff` |
| Architectural question (Claude Code) | dispatch the `architecture-advisor` agent |
| Hard bug (Claude Code) | dispatch the `bug-hunter` agent |
| Code chunk done (Claude Code) | dispatch the `code-security-reviewer` agent |
| Needs test coverage (Claude Code) | dispatch the `test-writer` agent |
| Read only investigation (Claude Code) | dispatch the `issue-reader` agent on `haiku` |
| Gmail, Docs, Drive, Calendar (Claude Code) | dispatch the `workspace-conductor` agent |
| Want something explained plainly (Claude Code) | dispatch the `professor-timmy` agent |

On Claude Code, `bash-guard.sh` intercepts destructive commands (`git push`, `git reset --hard`, `rm -rf /`, `DROP TABLE`) before they fire, and `auto-format.sh` runs Prettier on every edited file using the project's own Prettier install.

The protocol file is where the discipline lives: tests first, debugging order, naming, comments, minimalism, git authorization. Read it before anything else.

## Customizing

This repo is meant to be **forked, not depended on**. Three layers to adapt:

1. **Replace `{{USER}}`** in the protocol file with your name. Trim sections you do not use. Add a project specific file per repo.
2. **Edit any skill or agent.** Skills are short prompts in `SKILL.md`. Agents are longer system prompts. Both are plain markdown.
3. **Add your own.** New skill: make a folder under `skills/<bucket>/`, drop in a `SKILL.md` with `name` and `description` frontmatter, re run `./install.sh`. The `description` is what decides when the skill fires, so be precise about when it should and should not trigger. New agent: drop a markdown file in `agents/` with frontmatter, and set `model` by role (`haiku` for read only work, `sonnet` for coding, `opus` for planning). New slash command: drop a markdown file in `commands/`; the filename becomes the command.

A few common edits:

- The `code-security-reviewer` agent assumes you care about OWASP style web issues. Rewrite it for embedded, ML, or data work.
- `bash-guard.sh` blocks a sensible default set. Add patterns relevant to your stack (`terraform destroy`, `kubectl delete`, `psql -c "DELETE"`).
- `CLAUDE.md.example` references the `superpowers` plugin and `/commit` style slash commands. `AGENTS.md.example` deliberately does not, since those are Claude Code specific. If you do not use them, replace those lines with however you work.

## Recommended companions

Skills I use daily but that are **not mine**, so they are not vendored here. Install them separately:

- **vibe-security** — audits codebases for the security mistakes AI coding assistants introduce: exposed keys, broken access control, missing auth validation, insecure payment flows. By Chris Raroque, MIT licensed.
- **ui-ux-pro-max** — a large UI/UX intelligence pack covering styles, palettes, font pairings, and per-stack component guidance.

The [`find-skills`](./skills/productivity/find-skills/SKILL.md) skill in this repo will locate and install both.

## Prerequisites

- [Claude Code](https://claude.com/claude-code) or [Codex](https://developers.openai.com/codex)
- `jq` on PATH (used by the Claude Code hooks)
- Optional: the [`superpowers` plugin](https://github.com/obra/superpowers-marketplace) for the TDD, debugging, and brainstorming skills that `CLAUDE.md.example` references

## License

[MIT](./LICENSE). Fork it, ship it, change it, sell it.

## Credits

The base ideas for the `grill-me`, `handoff`, `caveman`, and `zoom-out` skills draw on [mattpocock/skills](https://github.com/mattpocock/skills), also MIT licensed.
