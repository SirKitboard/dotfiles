# Global agent rules

Shared by Claude Code (`~/.claude/CLAUDE.md`), Codex (`~/.codex/AGENTS.md`) and
pi (`~/.pi/agent/AGENTS.md`), which all link to `~/.agents/AGENTS.md`.

## Version control: use jj, not git

- Use `jj` (Jujutsu) for version control: status, diff, log, commits,
  bookmarks, rebases, fetch and push. Use `git` only for what jj can't do
  (submodules, hooks, LFS, `git blame` if `jj file annotate` won't do).
- In a git repo with no `.jj` folder, run `jj-colocate` first, not
  `jj git init --colocate`. It colocates the repo (`.git` stays, so `git`,
  `gh` and other tools still work) and copies git's SSH commit-signing key
  into the repo's jj config. Without it, jj pushes unsigned commits.
- Commands that open an editor hang an agent. Always pass `-m` to
  `jj describe`, `jj commit`, `jj new` and `jj squash`. Never run `jj split`
  or interactive `jj resolve`.
- Name bookmarks `adi.balwani/<topic>`. Push with
  `jj git push --bookmark <name>`.
- Open and update PRs with `gh` as usual. It works in colocated repos.
- `jj` has no staging area: the working copy is always a commit (`@`). Run
  `jj new` before starting unrelated work, so changes don't mix.
