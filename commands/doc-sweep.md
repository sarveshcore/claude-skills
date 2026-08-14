---
description: Sweep every doc in the repo for stale claims with a swarm of auditors, then fix them
---

<!-- ABOUTME: Slash command that runs the doc-sweep skill over this repository. -->
<!-- ABOUTME: Thin wrapper: the whole method lives in ~/.claude/skills/doc-sweep/SKILL.md. -->

Invoke the `doc-sweep` skill and follow it exactly.

$ARGUMENTS

If arguments are given, treat them as the scope: a directory, a set of files, or a subject ("everything about the auth flow"). Build the file groups from that scope only, and say in the final report what you did not sweep.

If no arguments are given, sweep every markdown file in the repository plus the code comments and user facing strings, as the skill describes.
