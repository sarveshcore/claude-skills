# claude-skills

An opinionated, easy-to-adapt starter set for [Claude Code](https://claude.com/claude-code): skills, sub-agents, hooks, and a global execution protocol.

Drop the pieces you want into `~/.claude/` (or run `./install.sh`) and Claude Code will pick them up next session. Each piece is small, readable, and meant to be edited.

## Why this repo exists

After a few months of daily Claude Code use, three patterns become obvious:

1. **The default agent is too eager.** It implements before aligning. It explains what you already see in the diff. It capitulates the moment you push back. You can fix all three with a short discipline file and a few skills.
2. **Plugins and skills accumulate quietly.** Without an index, you forget half of what you've installed. A flat, documented set you actually understand beats a sprawling marketplace you don't.
3. **Most "AI engineering" content is process-heavy** (BMAD, Spec-Kit, GSD). Useful in places, but the moment something breaks, you can't see *why*. The pieces here are small enough to read in one sitting and rewrite in an afternoon.

This repo is what I actually use. It's batteries-included for solo product work, but designed so you can fork it and bend it to your stack in under an hour.

Credit: the four base skills (`grill-me`, `handoff`, `caveman`, `zoom-out`) come from [mattpocock/skills](https://github.com/mattpocock/skills), which is where a lot of this discipline came from.

## What's in here

```
.
├── CLAUDE.md.example     # Global execution protocol — drop at ~/.claude/CLAUDE.md
├── install.sh            # Copies skills/agents/hooks/rules into ~/.claude/ (with backups)
├── skills/
│   ├── engineering/      # zoom-out
│   ├── productivity/     # grill-me, handoff, caveman
│   └── frontend/         # frontend-design, frontend-taste, context7-mcp
├── agents/               # architecture-advisor, bug-hunter, code-security-reviewer
├── hooks/                # bash-guard.sh, auto-format.sh
└── rules/                # context7.md
```

Each subdirectory has its own README explaining the pieces in detail.

## Install

### Option A — Run the installer

```bash
git clone https://github.com/sarveshcore/claude-skills.git
cd claude-skills
./install.sh
```

Component flags if you only want one slice:

```bash
./install.sh --skills-only
./install.sh --agents-only
./install.sh --hooks-only
./install.sh --rules-only
./install.sh --dry-run        # show what would happen, don't copy
```

Any files already present at the target are backed up to `~/.claude-backup-<timestamp>/` before being overwritten. Nothing is deleted.

### Option B — Cherry-pick by hand

Skills, agents, hooks, and rules are all plain files. Copy the ones you want:

```bash
cp -R skills/productivity/grill-me ~/.claude/skills/
cp agents/bug-hunter.md ~/.claude/agents/
cp hooks/bash-guard.sh ~/.claude/hooks/ && chmod +x ~/.claude/hooks/bash-guard.sh
```

For the global protocol, copy and edit:

```bash
cp CLAUDE.md.example ~/.claude/CLAUDE.md
$EDITOR ~/.claude/CLAUDE.md   # replace {{USER}}, trim what you don't use
```

For hooks, you also need to wire them into `~/.claude/settings.json` — see [hooks/README.md](./hooks/README.md).

## Workflow — how to actually use this

Once installed, the typical session looks like this:

| Moment | What to do |
|---|---|
| Starting a new feature or fuzzy task | `/grill-me` — get interviewed until you've actually decided what to build |
| Implementing | `superpowers:test-driven-development` (from the [superpowers plugin](https://github.com/obra/superpowers-marketplace)) |
| Bug or test failure | `superpowers:systematic-debugging` |
| Exploring an unfamiliar area of the codebase | `/zoom-out` |
| Hitting a complex architectural question | dispatch the `architecture-advisor` agent |
| Hard bug | dispatch the `bug-hunter` agent |
| Code chunk done | dispatch the `code-security-reviewer` agent |
| Want terse replies for a while | `/caveman` (stop with `normal mode`) |
| Conversation getting too long, handing to next session | `/handoff` |
| Library / framework question | Context7 MCP picks up automatically (per `rules/context7.md`) |

The `bash-guard.sh` hook quietly intercepts destructive commands (`git push`, `git reset --hard`, `rm -rf /`, `DROP TABLE`) before they fire. `auto-format.sh` runs Prettier on every edited file using the project's own Prettier install.

The `CLAUDE.md` file is where the discipline lives — TDD, debugging order, naming, comments, minimalism, git authorization. Read it before anything else.

## Customizing

This repo is meant to be **forked, not depended on**. Three layers to adapt:

1. **Replace `{{USER}}` in `CLAUDE.md.example`** with your name. Trim sections you don't use. Add a project-specific section per repo.
2. **Edit any skill or agent.** Skills are short prompts in `SKILL.md`. Agents are longer system prompts. Both are plain markdown — change them to match your domain, stack, and conventions.
3. **Add your own.** New skill: make a folder, drop in a `SKILL.md` with `name` + `description` frontmatter, re-run `./install.sh`. New agent: drop a markdown file in `agents/` with frontmatter. Done.

A few common edits:

- The `code-security-reviewer` agent assumes you care about OWASP-style web issues. Rewrite for embedded, ML, or data work.
- `bash-guard.sh` blocks a sensible default set. Add patterns relevant to your stack (e.g. `terraform destroy`, `kubectl delete`, `psql -c "DELETE"`).
- The `CLAUDE.md.example` references `/commit` and `/commit-push-pr` slash commands from the [`commit-commands` marketplace plugin](https://github.com/anthropics/claude-code-commands). If you don't use it, replace those lines with however you commit.

## Skills intentionally NOT included

If you also use [mattpocock/skills](https://github.com/mattpocock/skills), the following overlap. Pick whichever discipline you prefer:

| Skipped here | Reason |
|---|---|
| `diagnose` (mattpocock) | Overlaps with `superpowers:systematic-debugging` |
| `tdd` (mattpocock) | Overlaps with `superpowers:test-driven-development` |
| `grill-with-docs` (mattpocock) | The plain `grill-me` is the 80% case for most repos |
| `git-guardrails-claude-code` (mattpocock) | This repo's `bash-guard.sh` is the equivalent |
| `write-a-skill` (mattpocock) | Anthropic ships `skill-creator` in the default marketplace |
| `to-issues`, `to-prd`, `triage`, `improve-codebase-architecture` (mattpocock) | Useful but heavier; add them when the project warrants it |

## Prerequisites

- [Claude Code](https://claude.com/claude-code) installed
- `jq` on PATH (used by the hooks)
- Optional: [`superpowers` plugin](https://github.com/obra/superpowers-marketplace) for the TDD, debugging, and brainstorming skills that `CLAUDE.md.example` references

## License

[MIT](./LICENSE). Fork it, ship it, change it, sell it. Attribution to upstream (mattpocock) is appreciated where the four base skills are used unchanged.
