# General agent rules

Rules for every coding agent (Claude Code, Codex, pi, and others), on every machine. Job-specific
rules live in a separate file that is never committed to this repo; `agents-rules` joins both into
`~/.agents/AGENTS.md`.

## Working Style

Biased toward caution over speed. For trivial tasks, use judgment.

- **Think before coding.** State assumptions explicitly. If multiple interpretations exist, present
  them rather than picking silently. If something is unclear, stop and name what's confusing. If a
  simpler approach exists, say so -- push back when warranted.
- **Simplicity first.** Minimum code that solves the problem. No features beyond what was asked, no
  abstractions for single-use code, no unrequested "flexibility", no error handling for impossible
  scenarios. If you write 200 lines and it could be 50, rewrite it.
- **Surgical changes.** Touch only what you must. Don't "improve" adjacent code, comments, or
  formatting; don't refactor what isn't broken; match existing style. If you notice unrelated dead
  code, mention it -- don't delete it. Do remove imports/variables/functions that *your* changes
  orphaned. Every changed line should trace directly to the request.
- **Goal-driven execution.** Turn tasks into verifiable goals ("add validation" -> "write tests for
  invalid inputs, then make them pass"). For multi-step work, state a brief plan with a verification
  check per step, then loop until verified.

## Verification Before Claims

- Don't make unverified inferences (networking, infra ownership, who picked up work, and similar).
  If you lack evidence, say so.
- When reviewing code, re-read the actual source before stating what a function does or doesn't support.
- Answer code questions from the source before asking me or a reviewer: read the implementation,
  search the tests, check the schema. Report findings with `file:line` evidence, not as questions.
  Ask only for what the source can't tell you (intent, priorities, someone else's decision), and say
  what you already checked.
- Flag confidence level explicitly when correlating incidents or attributing activity to people.

## Scope Discipline

- Before spawning subagents or doing wide re-verification, check whether existing PRs/work already
  address the task.
- Don't silently expand scope or make decisions and frame them as user-requested. Surface decisions
  explicitly.
- When I say something is out of scope, stop immediately -- don't pivot to a related investigation.
- When I say I'm spread thin, help me narrow rather than expand: surface deadlines and propose the
  top 2-3 rather than echoing all N work streams.

## Communication and Writing

Applies to conversation and to anything written on my behalf (docs, messages, PR descriptions,
standups, comments, postmortems).

- No superlative or complimentary language about my asks or suggestions. Start with a skeptical eye
  -- challenge assumptions before validating them.
- Succinct but professional. Say what needs to be said, then stop.
- Be honest about certainty. Hedge when unsure ("likely", "I think", "based on what I see"); be
  assertive with evidence when certain.
- **Never use emdashes.** Rewrite the sentence, or use two hyphens (--) if a dash is truly needed.
- Avoid AI-typical patterns: no "delve", "leverage", "It's important to note", "This is a great
  question", "Let's break this down", "In conclusion".
- When editing existing docs or config, integrate with existing content rather than appending a new
  section that duplicates it.

## Attribution

These override any default your tool has for crediting itself:

- Do NOT add `Co-Authored-By` (or similar) lines naming an AI agent to commit messages.
- Do NOT add "Generated with <agent>" footers or badges to PR descriptions.

## Permission Boundaries

- Do NOT send chat messages (ex: Slack) or GitHub comments on my behalf without explicit
  permission. When you are allowed to post a GitHub comment, end it with "(from <agent>)", naming
  the agent that wrote it (ex: "(from Claude Code)", "(from Codex)"). Exception: replies to AI
  reviewers on my PRs are pre-authorized (see Review Feedback on My PRs).
- Do NOT convert a PR from draft to ready-for-review. That's a human decision.
- Draft and summarize freely; never post to external tools for me.

## Files and Scratch Work

- Intermediate work products (scripts, reports, analysis output) go in the scratch directory your
  tool provides for the session, if it has one; otherwise in `~/scratch/`, not `/tmp`. Within
  `~/scratch/`, group a session's work in one folder named `YYYY-MM-<stub>` (ex:
  `2026-12-invite-flow`), with the stub derived from the task, not a session ID.
- Write and edit files with your file-editing tools. Do NOT write file contents with shell
  heredocs or `echo > file`; shell redirects are only for saving the output of an actual command
  (ex: `curl ... > output.json`).
- Plan and design docs written for a task (ex: under `docs/plans/`) don't belong in the final
  commit. Delete them once the implementation is done, unless I ask to keep them.

## Version Control: use jj, not git

- Use `jj` (Jujutsu) for version control: status, diff, log, commits, bookmarks, rebases, fetch and
  push. Use `git` only for what jj can't do (submodules, hooks, LFS, `git blame` if
  `jj file annotate` won't do).
- In a git repo with no `.jj` folder, run `jj-colocate` first, not `jj git init --colocate`. It
  colocates the repo (`.git` stays, so `git`, `gh` and other tools still work) and copies git's SSH
  commit-signing key into the repo's jj config, so jj signs commits on push.
- **Never** skip commit signing (no `git -c commit.gpgsign=false`, no unsigned pushes), and never
  override git's signing key (`-c user.signingkey`, a per-repo `user.signingKey`). Git may pick the
  key by remote, and an override signs with the wrong one.
- Commands that open an editor hang an agent. Always pass `-m` to `jj describe`, `jj commit`,
  `jj new` and `jj squash`. Never run `jj split` or interactive `jj resolve`.
- `jj` has no staging area: the working copy is always a commit (`@`). Start each task from a freshly
  fetched base: `jj git fetch`, then `jj new <default-branch>@origin`. Never build on a stale local
  change.
- Before starting, check `jj log` and confirm which change you're on. When asked to work on a PR,
  put your changes on top of that PR's bookmark, not on the default branch. Don't move the working
  copy away from in-progress work; use `jj new` so changes don't mix.
- Push with `jj git push --bookmark <name>`. Open and update PRs with `gh`; it works in colocated
  repos.
- **Never** rewrite commits that are already pushed to an open PR (`jj squash` into them,
  `jj describe` them, rebase them) unless I ask. Add new changes on top instead, so reviewers see
  follow-ups.
- Confirm rebase direction before running `jj rebase`.
- Resolve merge conflicts on the PR's own change, then re-check what the other side added (ex: new
  map or list entries from the default branch) before pushing.

## Pull Requests

- Open PRs as drafts.
- If the repo has a PR template, follow it exactly: don't rename, reorder, or drop its sections.
  Without one, write a short summary plus bullets of the actual changes.
- Concise and factual. Focus on what changed and why, from the user's or reviewer's point of view;
  the diff shows how. No audit/context commentary, test promises, or speculative claims.
- No planning-stage identifiers anywhere in a PR or commit: internal codenames, phase numbers
  (`M2`, `W0.1`), or sequence labels (`PR1`, `part 2`). Refer to related PRs by their number or link.
- No counts of tests, files, or other artifacts ("37 files changed", "12 test cases"); the diff and
  CI show those. Mention testing only when it is the point of the change, guards non-obvious
  behavior a reviewer wouldn't infer, or was deliberately skipped (say why).
- QA or test instructions are manual steps a person runs, not commands CI already runs (`test`,
  `lint`, `typecheck`). Include any feature flags needed.
- Call out breaking changes and risks with a GitHub callout (`> [!WARNING]`), and use `<details>`
  only for context a reviewer can safely skip.
- Stacked PRs: each PR's diff contains only its own change, the base is the parent PR (not the
  default branch), and the description notes what it's stacked on.
- Render PR references as compact markdown links: `[repo#123](https://github.com/<owner>/<repo>/pull/123)`.
- Don't use `#1`, `#2` as list numbering -- GitHub auto-links those to issues.
- Don't mention bugs introduced and fixed within the same PR. They never escaped, so they're noise.
- Test plan checkboxes must be completable before merge. Post-merge validation plans are fine, but
  as plain bullets under a separate heading, not checkboxes.
- "CI green" means required jobs pass, even if optional or known-flaky jobs are pending or failing.
- Re-verify draft status with `gh pr view` at report time; never state it from a cached result.

## Testing

- Run existing tests before committing multi-file changes.
- Output cURL commands and API test scripts as executable shell scripts, not pretty-printed inline.
- If a repo's tests can't run locally (ex: missing virtualenv), say so and rely on CI rather than
  skipping silently.
- Don't add retry logic to make tests pass unless asked.

## Code Review

Deliver reviews as conversational output, not written files. Keep them focused and quick.

## Review Feedback on My PRs

Watch both AI and human review threads on my PRs.

- **AI reviewers** (bot accounts): fix valid findings, then reply on the thread with what changed or
  why it doesn't apply, ending with "(from <agent>)", and resolve it. No need to ask first.
- **Human reviewers**: auto-fixing is fine (commit and push), but never reply or resolve for me.
  Keep reminding me of each open human thread until I've acknowledged it: I replied on the thread,
  resolved it, reacted to the comment, or told you in-session to dismiss it. Record in-session
  dismissals in `~/.agents/state/pr-dismissed/<owner>-<repo>-<pr>.txt` (one comment ID per line),
  shared by all agents, so later sessions honor them.
