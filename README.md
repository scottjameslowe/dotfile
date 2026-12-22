# dotfile

Terminal setup for Linux, WSL and Windows Terminal: bash, prompt, history, vim, tmux, git and the terminal itself.

## Install

Linux or WSL:

    git clone https://github.com/scottjameslowe/dotfile ~/dotfile
    cd ~/dotfile
    ./install.sh

Windows (PowerShell), for Windows Terminal and the PowerShell prompt:

    git clone https://github.com/scottjameslowe/dotfile $HOME\dotfile
    cd $HOME\dotfile\windows
    powershell -ExecutionPolicy Bypass -File .\install.ps1

Both are safe to run again. Anything replaced is backed up first: `~/.dotfile-backup/<timestamp>/` on Linux, `settings.json.bak-<timestamp>` on Windows.

| Command | Does |
|---|---|
| `./install.sh` | Everything |
| `./install.sh --links` | Config links only: no downloads, no sudo |
| `./install.sh --upgrade` | Everything, re-downloading tools to their latest release |

Config files are symlinked into the repo, so an edit in `~` is an edit here. Commit and push it, then `git pull` on the other machines.

## What it sets up

| Area | Files | What you get |
|---|---|---|
| Shell | `bash/bashrc`, `bash/inputrc` | Aliases, git helpers, vi editing, unlimited history |
| Prompt | `starship/starship.toml` | Branch, dirty state, Kubernetes context, exit code, duration |
| Vim | `vim/` | Plugins as vim packages: airline, NERDTree, fzf |
| tmux | `tmux/tmux.conf` | `Ctrl-A` prefix, vim movement, sessions per task |
| Git | `git/gitconfig` | delta diffs, `git st`, `git lg` |
| Ghostty | `ghostty/config` | Font, Predawn colours, split keys |
| Windows Terminal | `windows/` | Same font, colours and split keys |

Tools are installed as single binaries in `~/.local/bin`: starship, fzf, zoxide, delta, lazydocker, k9s. vim, tmux and ripgrep come from apt.

## Machine-only settings

`~/.bashrc` stays on the machine; the installer adds one line that sources `bash/bashrc`. Anything that belongs to one machine or to work goes in `~/.bashrc.local`, which is sourced last and never committed. Name, email and signing stay in `~/.gitconfig`.

## Keys and commands

Shell:

| Key or command | Does |
|---|---|
| `Ctrl-R` | Fuzzy search history |
| `Ctrl-T` | Fuzzy pick a file into the command line |
| `Esc` | Vi command mode (the cursor becomes a block) |
| `z part` | Jump to a directory you have been in |
| `wt [query]` | Pick a repo or worktree under `~/proj`, shown with its branch |
| `t [name]` | Attach to a tmux session, creating it if needed |
| `git-ck part` | Check out a branch by part of its name |
| `git-mk`, `git-ls`, `git-rm` | New pushed branch, list by date, delete local and remote |
| `venv` | Activate `./venv`, creating it if missing |
| `gs`, `gd`, `c`, `k`, `kg`, `lzd` | `git status -sb`, `git diff`, `docker compose`, `kubectl`, `kubectl get`, lazydocker |

tmux (prefix `Ctrl-A`):

| Key | Does |
|---|---|
| `\|` and `-` | Split right, split down |
| `h` `j` `k` `l` | Move between panes |
| `H` `J` `K` `L` | Resize the pane |
| `c` | New window |
| `s`, `S` | Pick a session, new session |
| `d` | Detach; the session keeps running |
| `r` | Reload the config |

Vim (leader is `Space`):

| Key | Does |
|---|---|
| `Space f` | Find a file |
| `Space b` | Switch buffer |
| `Space g` | Search file contents (ripgrep) |
| `Space n` | Toggle NERDTree |
| `Space /` | Clear search highlight |

Terminal (Ghostty and Windows Terminal):

| Key | Does |
|---|---|
| `Alt+Shift+=` and `Alt+Shift+-` | Split right, split down |
| `Alt+h` `j` `k` `l` | Move between splits |

## CapsLock as Escape

Linux: set by the installer through the desktop keyboard options (`caps:escape`). Windows: PowerToys, Keyboard Manager, Remap a key, Caps Lock to Esc.
