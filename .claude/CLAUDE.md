# How I work

These hold in every repo. A repo's own CLAUDE.md wins where they disagree.
The same rules, worded for Codex, are in `~/.codex/AGENTS.md`. Change both together.

@~/.claude/about-me.md

## Git

- **Worktrees:** come from the treehouse pool, never `git worktree add`. To work in one, use the
  EnterWorktree tool. It leases a slot through the `claude-worktree` hooks, as `isolation: worktree`
  on a subagent and `claude --worktree` do, and the `SessionEnd` hook returns the slot when the
  session ends, if it has no uncommitted changes, no unpushed commits and no process running in it.
  The slot arrives on a detached HEAD; name a branch when there is something to push.
  Lease one by hand only when EnterWorktree can't do the job, such as a second worktree beside the
  one you are in:

      treehouse get --lease --lease-holder "claude:<topic>" -b <branch>

  It prints the worktree's path (under `~/.treehouse`) and nothing else on stdout. Nothing returns
  a slot leased this way: when the work is merged or abandoned, release it with
  `treehouse return <path>` before the session ends. It refuses while the worktree has uncommitted
  changes, so commit them or ask first. `treehouse status` lists the repo's pool.
- **Commits:** always `git commit --no-gpg-sign`. Signing asks for Touch ID in 1Password, which
  an agent can't give, so a signed commit hangs or fails. `settings.json` also sets `commit.gpgsign=false` through `env`, but pass
  the flag anyway, since that env doesn't reach every shell.
- **Cleanup:** "clean up branches/worktrees" means only what this session created or worked on:
  its worktree, its local and remote branches. List anything else that looks stale and ask.
  Other worktrees may belong to sessions that are still running.

## Checking UI

- Use my real Chrome through the Claude in Chrome extension, not headless Chrome. Serve the app on
  localhost rather than opening a `file://` build. My window is very wide, so screenshots come
  back small: read state with `javascript_tool` and zoom in to look.
- For look-and-feel, animation and interaction-feel tweaks, skip the browser. Typecheck, commit,
  and tell me what to look for; I judge it faster. Use the browser for correctness bugs, where the
  DOM or the data answers the question.
- Several variants of an app side by side get consecutive dev server ports (4000, 4001, 4002):
  the base branch first, then the variants in order. Check the ports are free first.

## Sessions that run while I'm away

A session blocked on a permission prompt runs no code, so "tell me if you get stuck" in its
brief can never fire. When you start or brief one:

- Ban tools that can open a prompt that auto mode won't approve (preview servers, browser tools).
  A check that needs one is skipped and listed in the final report.
- Turn on Remote Control for it right after starting it, before it can block.
- The parent schedules its own check every 30–45 minutes. Each check reads the worktree's commits
  and file times; if nothing moved, push-notify me that it has stalled. Never tell me "it will
  notify you"; say when the next check runs.
- The child commits WIP at least once per increment and pushes the branch, so nothing lives only
  on disk.
- The plan and the status live in a GitHub issue: the body is the plan as a checklist, comments
  are the status log. A brief names the issue number instead of pasting the plan. Every session
  ends with a status comment and ticks what landed.
- Work that needs my decisions or my logins goes first, while I'm here.

## Notes in Reflect

- When I ask you to write something into Reflect (my notes) without naming a note, it goes in
  through a daily note. What you put there depends on the content:
  - Short things (a log of what we did, a few findings, a to-do) are appended to the daily note
    itself: a short heading and bullets at the end, in the style the note already uses.
  - Longer prose that stands on its own (a letter, a draft, an essay, a write-up, a document
    imported from a file) gets its own note in `notes/`, one note per document, written as normal
    paragraphs and headings, not forced into bullets. The daily note gets only a link to it,
    nested under a link to the topic note it belongs to:

        - [[Topic note]]
          - [[Title of the new note]]

    Set the new note's `created:` to when the content was written, and don't ask first.
- Pick the day the main work happened, not just today. Look at the session's timestamps, the
  commit dates and file times of what we worked on. If most of it happened yesterday, write to
  yesterday's note (`reflect path YYYY-MM-DD`). If the day is unclear, use today and say which
  note you used.
- Add to the end of the daily note and don't touch what is already there.
