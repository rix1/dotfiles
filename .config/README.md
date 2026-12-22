# Config Notes

How the dotfiles repo itself works (bare repo, `conf`, the `main` vs
`mbp`/`imac` branch model, what to commit where) is documented in
[`AGENTS.md`](AGENTS.md). This file is about what the individual tools do.

## Starship

The active Starship config lives at:

```text
~/.config/starship.toml
```

The prompt includes a custom LLM conversation counter on the main prompt info
line, just before the prompt arrow:

```text
rix1 🖥️ repo on  branch via  v3.11.11 ✻ 1 󰚩 2
➜
```

Current markers (private-use glyphs, rendered by the "LLM Logos" font). Each
logo exists in two sizes: a single-cell glyph sized to cap height, and a
two-cell version (about 2x) made of a left and a right half that are printed
back to back. The two-cell version is the default.

| Logo          | Single cell | Two cells (left + right) |
| ------------- | ----------- | ------------------------ |
| Claude        | `U+F8001`   | `U+F8011` `U+F8021`      |
| OpenAI/Codex  | `U+F8002`   | `U+F8012` `U+F8022`      |
| Anthropic "A" | `U+F8003`   | `U+F8013` `U+F8023`      |

The glyphs are set in `~/.config/fish/config.fish` through
`LLM_COUNT_CLAUDE_ICON` / `LLM_COUNT_CODEX_ICON`. No other font covers the
range, so the terminal finds them in LLM Logos through macOS font fallback.
The machine that displays the prompt (the one running Rex, also when SSHing
into another) needs the font installed; `dotfiles-setup` (`conf setup`) does
that.

See the "Fonts" section below for how the font is built. The old text fallbacks
were `✻` (Claude) and the Nerd Font robot `󰚩` (Codex); set the env vars to
those if the font is missing.

The active counter command is a compiled Rust binary:

```text
~/.config/bin/llm-conversation-count
```

The Rust source and Python fallback live at:

```text
~/.config/src/llm-conversation-count.rs
~/.config/bin/llm-conversation-count.py
```

Rebuild after changing the Rust source (`dotfiles-setup` does this whenever
the source is newer than the binary, and links the Python fallback when
there is no `rustc`):

```fish
rustc -O ~/.config/src/llm-conversation-count.rs -o ~/.config/bin/llm-conversation-count
```

How it works:

- The binary checks the current working directory.
- If the directory is inside a git repo, it also checks the git root so
  subdirectories share the repo-level count.
- Claude conversations are counted from
  `~/.claude/projects/<path-encoded-directory>/*.jsonl`.
- Codex conversations are counted from `~/.codex/state_5.sqlite`, using the
  `threads.cwd` field through the system SQLite library.
- Providers with a zero count are hidden.

The icons can be overridden with environment variables:

```fish
set -gx LLM_COUNT_CLAUDE_ICON "C"
set -gx LLM_COUNT_CODEX_ICON "O"
```

## Fish

Custom commands live in `~/.config/fish/functions/`, with tab completions in
`~/.config/fish/completions/`. Helper scripts they depend on live in
`~/.config/bin/`.

There is no plugin manager. The git abbreviations and helpers (`gst`, `gco`,
`gwip`, `gbda`, ...) are [jhillyerd/plugin-git](https://github.com/jhillyerd/plugin-git)
at commit `85d6929`, copied in unchanged: `conf.d/git.fish`, `functions/__git.*.fish`
and the `g*.fish` helpers, under its MIT licence (`LICENSE.plugin-git`). To take
a newer version, read the diff upstream and copy the files over. Directory
jumping is zoxide from Homebrew, set up in `conf.d/zoxide.fish`: `z foo` jumps
to the best match, and `zi` picks from the directories zoxide knows in
television (the `zoxide` channel), because zoxide's own `zi` needs fzf.

### television pickers

`conf.d/television.fish` binds television (`tv`) pickers on the command line.
They replaced PatrickF1/fzf.fish and kept its keys.

| Key          | Picks                                   | Inserts          |
| ------------ | --------------------------------------- | ---------------- |
| `ctrl-t`     | whatever fits the command being typed   | the selection    |
| `ctrl-r`     | history                                 | the command      |
| `ctrl-f`     | files (`ctrl-s` in tv: hidden files too) | paths            |
| `ctrl-alt-l` | commits (`git-commits`)                 | short hash       |
| `ctrl-alt-s` | `git status` (`git-status`)             | paths            |
| `ctrl-alt-p` | processes                               | pid              |
| `ctrl-v`     | environment variables                   | the name         |

`ctrl-t` chooses a channel from the command before the cursor: `git checkout`
lists branches, `git add` the changed files, `git show` commits, `cd`
directories, `brew uninstall` installed packages, anything unknown lists
files. The mapping is `[shell_integration.channel_triggers]` in
`television/config.toml`. A token that starts with a directory (`src/comp`)
searches inside it. `tab` selects several entries.

The pieces are `functions/_tv_complete.fish`, `_tv_pick.fish`,
`_tv_history.fish` and `_tv_inline.fish`. `tv init fish` is deliberately not
sourced: it costs a process on every shell start, and enter in several stock
channels runs an action (checkout, ssh) instead of returning the entry, which
these functions override. `ctrl-r` filters history by the typed text in fish
before tv opens, because tv 0.15 sometimes lists unsorted results oldest
first when it is started with a query.

Only channels written here are tracked (`git-commits`, `git-status`,
`worktrees`, ...). The stock ones come from `tv update-channels`, which
`dotfiles-setup` runs when they are missing.

### yt-transcript

Downloads the captions of a YouTube video and prints them as plain text, for
pasting into an LLM conversation or saving as notes.

```fish
yt-transcript --llm 'https://www.youtube.com/watch?v=dQw4w9WgXcQ' | pbcopy
yt-transcript -l nb -o talk.txt https://youtu.be/dQw4w9WgXcQ
yt-transcript --list 'https://www.youtube.com/watch?v=dQw4w9WgXcQ'
```

Quote URLs that contain `?`: fish 3.x treats `?` as a wildcard (the
`qmark-noglob` feature flag turns that off, `set -U fish_features qmark-noglob`).

Options:

- `-l, --lang LANG`: caption language code, default `en`. yt-dlp names
  auto-caption tracks inconsistently: the spoken-language track is often
  `en-orig`, and translations are either plain codes (`no`) or
  `<target>-<source>` (`en-no`). The pattern therefore matches `LANG`,
  `LANG-orig` and `LANG-<source>`, preferring the original, then the exact
  code. A track other than `LANG` is reported on stderr. yt-dlp regex syntax
  is accepted.
- `-o, --output FILE`: write to a file instead of stdout.
- `--llm`: prepend a preamble with title, channel, publish date, duration,
  URL, caption source (uploader subtitles or auto-generated), download date
  and chapters, and wrap the text in `--- BEGIN/END TRANSCRIPT ---` markers.
- `--no-timestamps`: drop the per-minute `[m:ss]` markers.
- `--list`: show the caption languages yt-dlp can see for the video.

How it works:

- `yt-dlp --skip-download --write-subs --write-auto-subs --sub-format vtt
  --write-info-json` fetches the VTT and metadata into a temp dir. Uploader
  subtitles win over auto-generated captions for the same language.
- `~/.config/bin/vtt2text.py` (Python, stdlib only) removes YouTube's rolling
  duplicate lines and inline timing tags, decodes HTML entities, and groups
  the text into one paragraph per minute of video. It works on any `.vtt`
  file on its own:

```fish
python3 ~/.config/bin/vtt2text.py --llm --info video.info.json video.en.vtt
```

Requires `yt-dlp` and `python3` (`brew install yt-dlp`).

### nightlight (`nn`)

Night Shift from the command line, in about 150 lines of Objective-C:
`~/.config/src/nightlight.m`. Night Shift has no public API, so it calls
`CBBlueLightClient` in the private CoreBrightness framework, loaded at run
time. `dotfiles-setup` builds it into `~/.local/bin/nightlight` with the
Command Line Tools' clang whenever the source is newer than the binary.

```fish
nn                  # status and warmth: "off until sunset, warmth 60"
nn on / off / toggle
nn 50               # warmth 0-100 (same as: nn temp 50); nn temp 3500K also works
nn schedule start   # sunset to sunrise; or: nn schedule 22:00 07:00, nn schedule stop
```

If a macOS update changes the private class, it prints that
`CBBlueLightClient` is missing or that it cannot read the status.

### HEIC Drop

Drop HEIC/HEIF photos into `~/Desktop/HEIC Drop` and they become JPGs in the
same folder; the originals move to `originals/`, and files that fail to convert
to `failed/`. launchd runs `~/.local/bin/heic-drop` whenever the folder changes
(`~/Library/LaunchAgents/com.rix1.heic-drop.plist`), which calls the
`heic2jpg` fish function, i.e. ImageMagick with libheif. `dotfiles-setup` loads
the job and creates the folder. Log: `~/Library/Logs/heic-drop.log`.

The first drop on a new Mac stalls until macOS is allowed to let `fish` read
the Desktop: answer the prompt on screen, or turn on `fish` under System
Settings → Privacy & Security → Files & Folders → Desktop Folder. Until then
the job hangs in `find` and nothing is logged.

## Fonts

`~/.config/fonts/` holds a tiny OpenType font, `LLMLogos.otf`, with nine
glyphs at private-use codepoints (see the Starship section). It is generated
from the Simple Icons SVGs (CC0) in `fonts/simple-icons/` by
`fonts/build-llm-logos.py`, which reads the units-per-em, advance width, cap
height and ascent/descent from `~/Library/Fonts/iAWriterMonoV.ttf`. The
single-cell glyphs fit one cell centred on cap height. The two-cell glyphs are
the same logo at ~2x, centred in the full line height, split down the middle
with skia-pathops so each half is clipped to its own cell and nothing relies
on the terminal drawing outside a cell.

Rebuild after changing the SVGs or the sizing, then `conf setup` installs it:

```fish
uv run --with fonttools --with skia-pathops python ~/.config/fonts/build-llm-logos.py ~/.config/fonts/LLMLogos.otf ~/.config/fonts/simple-icons
```

New windows and tabs pick up a rebuilt font. The range `U+F8000`–`U+F8FFF` was
chosen because Nerd Fonts do not use it, so the glyphs cannot shadow an
existing icon.
