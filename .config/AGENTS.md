# Dotfiles: how this repository works

Read this before committing anything under `$HOME` that the dotfiles repo
tracks. It applies to humans and agents alike.

## Layout

The dotfiles are a **bare git repository** at `~/.dotfiles` whose work tree is
`$HOME`. There are no symlinks; files live where their programs expect them,
and git only knows about the ones that were explicitly added
(`status.showUntrackedFiles = no`, so untracked files are invisible).

Always talk to it through the `conf` fish function (`ds` is the same thing):

```sh
conf status
conf add .config/fish/functions/heic2jpg.fish
conf commit --no-gpg-sign -m "fish: add heic2jpg"
conf log --oneline -10
```

`conf` expands to `git --git-dir=$HOME/.dotfiles/ --work-tree=$HOME`. Plain
`git` in `$HOME` does nothing useful. Agents cannot sign commits (signing
asks for Touch ID in 1Password), so always pass `--no-gpg-sign`. `dotfiles-setup` also turns
signing off for every agent commit, in any repo: it puts
`GIT_CONFIG_COUNT=1`, `GIT_CONFIG_KEY_0=commit.gpgsign` and
`GIT_CONFIG_VALUE_0=false` in the `env` of `~/.claude/settings.json` and the
`[shell_environment_policy.set]` of `~/.codex/config.toml`.

## Branch model

```text
 main ──●──●──●──●──●──●──●──▶   shared configuration
          \                 \
 imac      ●──●              ●──●    machine overlay, checked out on the iMac
                              \
 mbp                           ●──●──●──●   machine overlay, checked out on the MacBook
```

- **`main`** holds everything that is the same on every machine: fish
  functions and config, television, git, starship, the fonts, the
  Claude Code skills, this file.
- **`mbp`**, **`imac`** and **`mbp-m6`** are *machine overlays*. Each is
  `main` plus a handful of commits with machine-specific values: AeroSpace
  gaps and resize steps, the Starship badge, the `imac` SSH helper.
- A machine branch is named after the hardware and never reused; the Mac's
  hostname is `rix1-<branch>` (`dotfiles-setup` sets it), and so is its
  Tailscale node. See "Naming a machine" in `~/.github/README.md`.
- The machine branches are **never merged into `main`** and never into each
  other. They are always **rebased on top of `main`**, so that `main..mbp`
  and `main..imac` stay short lists of overrides. Their history is rewritten
  on every rebase and they are pushed with `--force-with-lease`.
- Each machine has its own branch checked out in `$HOME`; `conf branch
  --show-current` says which one this is.

## Where does a change go?

| The change...                                             | Commit on |
| --------------------------------------------------------- | --------- |
| would be correct on both machines                         | `main`    |
| only makes sense here (paths, hosts, screen sizes, fonts) | the machine branch |
| is machine *state* (caches, plugin checkouts, credentials) | nowhere: leave it untracked |

Ask "would the other machine want this line?" If yes, it is `main`.

## Claude Code skills

User-level skills live in `~/.claude/skills/<name>/SKILL.md`, with optional
`scripts/` and `reference/` next to it, and are invoked as `/<name>`. They
are shared configuration, so they go on `main` with the scope `skills`.
Everything else under `~/.claude` (credentials, history, plugins, settings)
is state or secrets and stays ignored: `~/.gitignore` has `.claude/*`
followed by `!.claude/skills/`. Keep personal data (email, hostnames) out of
skill files; the repo is public.

The `dotfiles` skill (`/dotfiles`, in `~/.claude/skills/dotfiles`) is this
document as a procedure for agents: `scripts/changes` lists modified tracked
files and new candidates with the branch each belongs on, and
`scripts/commit --to main|machine` performs the commits described below.
`scripts/hook` provides two Claude Code hooks, registered in the machine-local
`~/.claude/settings.json` by `dotfiles-setup`: `UserPromptSubmit` snapshots
the repo state at the start of every turn, and `Stop` compares; when tracked
files or skills changed during the turn without being committed, it makes
Claude run the skill before it stops. The skill asks before committing.

## Day to day: `conf sync` and `conf setup`

Getting shared changes onto a machine is one command:

```sh
conf sync              # fetch, rebase this machine's branch onto origin/main, push, then conf setup
conf sync --dry-run    # only say what would happen
```

`conf sync` runs `~/.local/bin/dotfiles-sync`. It rebases in a temporary
linked worktree, moves the branch pointer, and then updates `$HOME` with
git's two-tree merge: only files that changed on `main` are written, local
edits to other files are kept, and a local edit to a file `main` also
changed aborts the whole run with nothing touched. Files `main` stopped
tracking that you have edited locally (`fish_variables`) stay on disk and
become untracked. Overlay commits that conflict only because `main` deleted
a file are resolved by keeping the deletion; any other conflict aborts and
tells you. It is idempotent and pushes with `--force-with-lease`.

`conf setup` runs `~/.local/bin/dotfiles-setup`, the per-machine
provisioning: the Mac named `rix1-<branch>`, Homebrew present, everything in `~/.config/Brewfile` installed
(`brew bundle`, never upgrades or removes; afterwards any formula that links a
library that is gone is upgraded or reinstalled), fish >= 4 as the login shell,
the nvim config
(`rix1/kickstart.nvim`, cloned to `~/.config/nvim`), television's
stock channels (`tv update-channels`), fonts from
`~/.config/fonts` into `~/Library/Fonts`, the Starship counter binary,
`nightlight` built from `~/.config/src`, macOS settings (key repeat, trackpad speed,
scrolling, Tab between all controls, the Dock), our launchd jobs
(`~/Library/LaunchAgents/com.rix1.*.plist`, Caps Lock as Escape among them) loaded, Link Router where the Search browser is
installed (cloned to `~/Development/link-router`, or fast-forwarded when that
checkout is clean and behind, and built into `~/Applications`; it checks, but
cannot change, the default browser), SSH through the 1Password
agent (it checks, but cannot flip, the agent toggle, Remote Login and
Tailscale), commit signing with an SSH key in 1Password, pnpm from Homebrew,
treehouse at a pinned, checksum-checked release, the Claude Code hooks, and
unsigned agent commits. Every step
checks before acting, so run it whenever. A CLI tool that fish config,
functions or aliases call belongs in the Brewfile (on `main`).

Fish startup must not fail on a machine where a tool is missing:
`conf.d/00_path.fish` sorts first and puts Homebrew and `~/.local/bin` on
PATH, and files that source an installer's env file (`deno.fish`,
`uv.env.fish`, `rustup.fish`) check that it exists first.

A fresh machine is set up in a fixed order (Command Line Tools, Homebrew,
clone, `dotfiles-setup`, then fish); the steps and the reasons are in
`~/.github/README.md`, "Setting up a new Mac".

## Committing to `main` from a machine

`$HOME` has the machine branch checked out. **Do not `conf checkout main` in
`$HOME`.** That rewrites live files (AeroSpace config, `starship.toml`)
underneath the programs using them, and deletes anything
only the machine branch tracks. A `conf rebase` in `$HOME` does the same
thing for a moment. Commit through a linked worktree instead, then let
`conf sync` put the machine branch back on top:

```sh
W=$(mktemp -d)/main
conf fetch
conf branch -f main origin/main                    # main is never checked out in $HOME, so this is safe
conf worktree add $W main
rsync -R .config/path/to/changed-file $W/          # copy the changed files in, paths preserved
git -C $W add .config/path/to/changed-file
git -C $W commit --no-gpg-sign -m "scope: what changed"
git -C $W push origin main
conf worktree remove --force $W
conf sync
```

`conf status` shows the same thing before and after, minus the change that
is now committed.
`~/.claude/skills/dotfiles/scripts/commit --to main -m "scope: what changed"
-- <paths>` runs exactly this sequence, and refuses overlay files.

## Seeing all branches

Only your own machine's branch is checked out locally. The other machine's
branch lives on `origin`, and a local copy of it (if one exists) is probably
stale. Always look at `origin/<branch>`:

```sh
conf fetch
conf show-branch main mbp origin/imac
conf log --oneline --graph --decorate --simplify-by-decoration main mbp origin/imac
```

## Committing to the machine branch

Ordinary `conf add` / `conf commit` in `$HOME`. Prefix the message with the
tool and say which machine when it matters, e.g. `aerospace: mbp overrides —
no borders`.

## Never commit

- Secrets and credentials: `.config/sanity/`, `.config/GAMConfig/`,
  `gh/hosts.yml`, anything under `op/`, `gcloud/`, `stripe/`. `~/.gitignore`
  lists the known ones and the repo is public.
- Machine state: fish's
  `conf.d/fish_frozen_key_bindings.fish` (generated by fish 4.3 during
  upgrade), caches, `*.local.json`.
- `.config/fish/fish_variables`: fish's universal variables. Fish rewrites it
  on every start, so it is permanently dirty when tracked. It is in
  `~/.gitignore`, and theme
  colours belong in `config.fish` (`fish_config theme choose`). Keep it out
  of every branch.
- Zed's `settings.json`, `settings_backup.json` and `prompts/` (the prompt
  library database). Zed rewrites them while it runs and they differ per
  machine, so they were always dirty. They are in `~/.gitignore`; only
  `keymap.json` and `snippets/` are tracked.

## Commit messages

`scope: Imperative summary`, where scope is the tool (`fish`, `zed`,
`starship`, `television`, `fonts`, `skills`, `docs`). Body only when the *why* is not
obvious. One logical change per commit.

## Related docs

- `~/.config/README.md`: what the Starship, fish and font setups do and
  how to rebuild them.
- `~/.github/README.md`: the public-facing README: what is included and how
  to install on a fresh machine. This file is the source of truth for the
  workflow.
