# Issue workflow

## 1. Resolve readiness

1. Resolve the repository, issue, parent, labels, dependencies, comments, linked decisions, branch,
   worktree state, and remote state.
2. Read `AGENTS.md`. If a private engineering brain exists, read its index and current focus, then
   only the subject files selected by the index.
3. Read the relevant canonical requirements and architecture, current code/tests, and Git state.
   Preserve the evidence status of proposals, research, plans, and open questions.
4. Require an open, formally ready, unblocked, sufficiently specified issue whose implementation
   dependencies are merged. Report the exact blocker and stop before changes when any gate fails.
5. Verify required CLI authentication without printing secrets. For provider work, use only the
   repository-approved profile, project, harness, and scope.

## 2. Gather context economically

For substantive issues, dispatch at most two `issue-reader` agents in parallel:

- one for the issue, parent, contracts, decisions, and acceptance criteria;
- one for code, tests, boundaries, Git state, and likely change surface.

Use `fork_turns=none` when supported. Give each agent one bounded question, direct source paths, a
read-only constraint, and a concise evidence-oriented output contract. Do not delegate trivial GitHub
administration, formatting, or status checks.

If the runtime cannot select or load `issue-reader`, do these reads in the main session. Never spend a
premium-model subagent on a read-only scan without explicit authorization.

## 3. Establish the work context

1. Do not stack work on an unmerged foundational dependency.
2. Preserve unrelated user changes. On a dirty unsafe worktree, merge marker, or in-progress Git
   operation, show `git status` and stop.
3. Update from `main` non-destructively and create a descriptive issue branch such as
   `feat/<number>-<behavior>` unless repository conventions require another prefix.
4. Record issue, branch, constraints, and blockers in private current-focus context. Never record
   credentials, personal data, or opaque production identifiers.

## 4. Design and implement

1. Map every acceptance criterion to behavior, focused tests, external evidence, documentation, and
   non-goals. Invoke the repository-required brainstorming and planning workflows without expanding
   scope or asking {{USER}} to repeat established facts.
2. Use `superpowers:test-driven-development` before production code: write a failing test, verify the
   expected failure, implement minimally, verify green, and refactor while green.
3. Use `superpowers:systematic-debugging` before proposing or applying any fix for unexpected
   behavior.
4. Before a provider mutation, prove exact scope with shadow mode or dry-run. Require typed inputs,
   safe fixed identities, ambiguity handling, bounded cleanup, and redacted evidence.
5. Update canonical documentation only when actual behavior or an approved durable decision changes.

## 5. Verify and review

1. Run focused tests during each TDD cycle.
2. Run every repository-required completion gate with fresh output: formatting, lint, typecheck,
   tests, build, Prisma validation, executable smoke tests, and authorized real-boundary checks.
3. Inspect the diff for unrelated changes, secrets, identifiers, cleanup failures, and documentation
   drift.
4. Dispatch a fresh `issue-reader` thread that did not implement the change. Give it the issue,
   contracts, diff, tests, and evidence. Require adversarial review of scope, security, isolation,
   identity, idempotency, ambiguity, recovery, cleanup, and realistic failure cases.
5. Resolve valid findings through TDD and rerun affected gates. Never rely on stale validation.

## 6. Request green hand

Show {{USER}} one compact completion packet:

- every changed file and its purpose;
- each acceptance criterion mapped to evidence;
- validation results;
- external resources created, retained, or cleaned up;
- risks, limitations, and unresolved items;
- proposed commit and PR titles.

Stop until {{USER}} says `green hand`.

## 7. Publish after green hand

Do not request separate permission for the routine publication steps below:

1. Run `git status` and recheck the scoped diff.
2. Stage only issue files, excluding private or unrelated content.
3. Commit with the approved message.
4. Push only the current issue branch to `origin`.
5. Open a ready PR unless {{USER}} explicitly requested a draft.
6. Generate one structured completion report containing outcome, reason, every changed file,
   acceptance evidence, tests, external mutations, cleanup, risks, rollback or recovery, limitations,
   and applicable security or HAX evidence.
7. Use that report for the PR body and an exhaustive issue comment. Include `Closes #<number>` in the
   PR body and link the PR from the issue comment.
8. Verify the remote branch, PR metadata, issue comment, and GitHub checks. Report pending CI as
   pending; wait or monitor only when requested.
9. Update private current-focus context and confirm it remains unstaged.

Never merge the PR or manually close the issue. Sage reviews and merges; GitHub closes the issue from
the PR keyword.

## Stop conditions

Stop and report one exact blocker when requirements are missing, a dependency is unmerged, scope is
uncertain, authentication targets the wrong account, an external outcome is ambiguous, cleanup cannot
be proven, isolation fails, a destructive action needs new authority, or the implementation would
change an owner decision.
