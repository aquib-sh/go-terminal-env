# go-terminal-env

[![install](https://github.com/aquib-sh/go-terminal-env/actions/workflows/install.yml/badge.svg)](https://github.com/aquib-sh/go-terminal-env/actions/workflows/install.yml)
[![License: GPL v3](https://img.shields.io/badge/License-GPLv3-blue.svg)](LICENSE)

A keyboard-driven, terminal-centric environment for Go development: **tmux**, **Neovim**
with `gopls` and `delve`, the **Ghostty** terminal, and a small set of fast command-line
tools, wired together and installed by one script on **Ubuntu, Fedora, Arch Linux and
macOS**.

It's opinionated in a few specific ways:

- **Laptop-friendly keys.** Everyday actions are single `Alt` chords (`Alt+h/j/k/l` to move
  between panes, `Alt+o` to switch project); the tmux prefix is `Ctrl-s`, not the
  finger-twisting `Ctrl-b`/`Ctrl-a`.
- **Quiet editor.** No pop-ups while you type: completion, diagnostics, inlay hints and
  formatting appear when you ask for them.
- **Go first.** Run or debug the test under the cursor with one key; benchmarks that
  produce comparable numbers; lint, vulnerability scan and hot reload ready to go.
- **Small and readable.** One `init.lua` (about 300 lines, six plugins), one `tmux.conf`,
  plain shell scripts. Everything is commented so you can change it.

```
┌ tmux session "myservice" ──────────────────────────────────────────────┐
│ 1 edit  2 term                                                         │
├────────────────────────────────────────────────────────────────────────┤
│ Neovim: gopls (definitions, references, rename, code actions),         │
│         delve debugging, test runner, fuzzy finder, file explorer      │
│                                                                        │
├──────────────────────────────────┬─────────────────────────────────────┤
│ $ air            (service, hot   │ $ gtw ./...   (tests with -race on  │
│                   reload)        │                every save)          │
└──────────────────────────────────┴─────────────────────────────────────┘
  Alt+o: switch project    Alt+g: lazygit popup    Ctrl-s d: detach
```

## Contents

- [What you get](#what-you-get)
- [Install](#install)
- [What the installer changes](#what-the-installer-changes)
- [First steps](#first-steps)
- [Customising](#customising)
- [Updating](#updating)
- [Uninstalling](#uninstalling)
- [Troubleshooting](#troubleshooting)
- Docs: [the workflow](docs/workflow.md) · [every key](docs/keys.md) · [Neovim keys](config/nvim/KEYMAPS.md)

## What you get

| Area | Tools | What for |
| --- | --- | --- |
| Terminal | [Ghostty](https://ghostty.org) + JetBrainsMono Nerd Font | Fast native terminal; opens straight into tmux |
| Workspace | [tmux](https://github.com/tmux/tmux) + `tmux-sessionizer` | One session per project, kept alive in the background; fuzzy project switcher |
| Editor | [Neovim](https://neovim.io) 0.11+ | Built-in LSP with `gopls`; [snacks.nvim](https://github.com/folke/snacks.nvim) picker and explorer; [harpoon](https://github.com/ThePrimeagen/harpoon/tree/harpoon2); tree-sitter; [nvim-dap-go](https://github.com/leoluz/nvim-dap-go) |
| Go | Go 1.24+, `gopls`, `dlv`, `gofumpt`, `goimports`, `gotestsum`, `air`, `golangci-lint` v2, `govulncheck`, `benchstat` | Language server, debugger, formatting, test watch, hot reload, lint, vulnerability scan, benchmark comparison |
| Shell | bash or zsh, [starship](https://starship.rs), [fzf](https://github.com/junegunn/fzf), [zoxide](https://github.com/ajeetdsouza/zoxide), [direnv](https://direnv.net) | Prompt with git/Go info, fuzzy history and file search, jump to folders, per-project env vars |
| Files | [fd](https://github.com/sharkdp/fd), [ripgrep](https://github.com/BurntSushi/ripgrep), [bat](https://github.com/sharkdp/bat), [eza](https://github.com/eza-community/eza) | Fast find, grep, file preview, listings |
| Git | [lazygit](https://github.com/jesseduffield/lazygit), [delta](https://github.com/dandavison/delta) | Staging and committing in a popup; readable diffs |
| Tasks | [just](https://github.com/casey/just) | Short names for each project's commands |

## Install

Supported: **Ubuntu 24.04+ / Debian 13+, Fedora 41+, Arch Linux, macOS 14+** (Intel or
Apple Silicon; x86_64 or arm64 Linux). Derivatives (Pop!_OS, Mint, EndeavourOS, Manjaro, …)
are detected through their parent (Debian itself isn't covered by CI). Each run of the [CI workflow](.github/workflows/install.yml)
installs everything from scratch on fresh Ubuntu 24.04, Ubuntu 26.04, Fedora, Arch and macOS
and checks that it works.

You need `git` to clone. Then:

```sh
git clone https://github.com/aquib-sh/go-terminal-env.git ~/Projects/go-terminal-env
cd ~/Projects/go-terminal-env
./install.sh
```

Get git first, if the system doesn't have it:

| System | Command |
| --- | --- |
| Ubuntu / Debian | `sudo apt install git` |
| Fedora | `sudo dnf install git` |
| Arch | `sudo pacman -S git` |
| macOS | Install [Homebrew](https://brew.sh) (it brings git along) |

The configs are **linked**, not copied, so keep the clone where it is (anywhere is fine;
`~/Projects/go-terminal-env` is just a suggestion). If you move it, run `./install.sh` again.

It takes a few minutes, mostly compiling the Go tools. It asks for your password once
(for the package manager). When it finishes it runs `scripts/check.sh`, which verifies
every tool and that Neovim actually attaches `gopls` to a Go file.

### Options

```
./install.sh --skip-ghostty     # servers, WSL, containers: no terminal app
./install.sh --skip-packages    # no sudo: only user-level installs (needs the tools present)
./install.sh --skip-fonts --skip-go-tools --skip-nvim --skip-shell --skip-git
./install.sh --update           # also update Go tools and downloaded binaries to latest
./install.sh --help
```

### Ghostty on each system

| System | How it's installed |
| --- | --- |
| Arch | `pacman` (official repos) |
| macOS | Homebrew cask |
| Ubuntu 25.10+ | `apt` |
| Ubuntu 24.04 | Not in apt. Use the snap (`sudo snap install ghostty --classic`) or any terminal you like |
| Fedora | Not in Fedora's repos. Use the COPR: `sudo dnf copr enable scottames/ghostty && sudo dnf install ghostty` |

Ghostty is optional. Everything else works in any modern terminal; see
[Alt keys](#alt-shortcuts-dont-work) if you use a different one.

To open Ghostty with **Ctrl+Alt+T** on GNOME:

Settings → Keyboard → View and Customise Shortcuts → Custom Shortcuts → add one with
the command `ghostty --gtk-single-instance=true` and the shortcut Ctrl+Alt+T.

## What the installer changes

Everything is listed here so nothing is a surprise. Re-running is safe: present things
are skipped, and **anything it would replace is moved aside as `<name>.bak-<timestamp>`**
(and `uninstall.sh` puts it back).

**System-wide (with sudo):**
- Installs packages with `apt`, `dnf`, `pacman` or `brew`. On Arch this is
  `pacman -Syu`, which also upgrades the system (Arch doesn't support partial upgrades).
- Linux: raises the file-watch limit (`fs.inotify.max_user_watches=524288` in
  `/etc/sysctl.d/90-inotify.conf`) so `air`, `gotestsum --watch` and `gopls` can watch large
  projects.

**In your home folder:**
- Tools the package manager lacks or has too old (e.g. Neovim on Ubuntu 24.04, lazygit,
  starship) are downloaded from their official GitHub releases into `~/.local/bin`
  (Neovim into `~/.local/opt/nvim`).
- Go goes to `~/.local/go` if the system's Go is missing or older than 1.24. Go tools go
  to `~/go/bin`.
- The JetBrainsMono Nerd Font goes to `~/.local/share/fonts` (Ubuntu, Fedora).
- Links: `~/.config/{nvim, tmux/tmux.conf, ghostty/config}` and
  `~/.local/bin/{tmux-sessionizer, clip}` point into this repo. An existing `~/.tmux.conf` is
  moved aside, because tmux would read it instead.
- `~/.bashrc` (and `~/.zshrc` if zsh is installed) gets a marked block that loads
  [`config/shell/`](config/shell).
- git: sets delta as the pager, plus `merge.conflictStyle zdiff3`, only for keys you
  haven't set yourself.
- Neovim plugins are installed at the versions pinned in
  [`lazy-lock.json`](config/nvim/lazy-lock.json); tree-sitter parsers are compiled.

## First steps

1. Open a new terminal (or `exec $SHELL`) so the shell setup loads.
2. Type `t`, pick a project. You're in tmux, with Neovim open in window 1 and a shell in
   window 2.
3. In Neovim: `Space Space` finds files, `gd` jumps to a definition, `Space tt` runs the
   test under the cursor. `Space sk` searches every key.
4. `Alt+2` for the shell, `Alt+\` to split it, run `gtw ./...` in one half.
5. `Alt+g` for lazygit when it's time to commit.

Then read **[docs/workflow.md](docs/workflow.md)**: a walk through the whole loop (open,
navigate, test, debug, benchmark, run, lint, commit) in about ten minutes.

## Customising

The files in this repo *are* your config (they're linked into place), so edit them
directly and commit the changes to your fork.

| To change | Edit | Apply |
| --- | --- | --- |
| Neovim | [`config/nvim/init.lua`](config/nvim/init.lua) | Restart Neovim |
| tmux | [`config/tmux/tmux.conf`](config/tmux/tmux.conf) | `Ctrl-s r` |
| Ghostty | [`config/ghostty/config`](config/ghostty/config) | `Ctrl+Shift+,` |
| Shell | [`config/shell/common.sh`](config/shell/common.sh) (+ `bash.sh` / `zsh.sh`) | New terminal |
| Project folders for `t` | `export TMUX_SESSIONIZER_DIRS="$HOME/a:$HOME/b"` | New terminal |

Machine-specific settings that shouldn't go into the repo have a place too:
`~/.config/tmux/local.conf` and `~/.config/ghostty/local.conf` are loaded if they exist,
and anything in `~/.bashrc` after the go-terminal-env block wins.

## Updating

```sh
cd ~/Projects/go-terminal-env
git pull
./install.sh            # picks up anything new
./install.sh --update   # also moves Go tools and downloaded binaries to their latest versions
```

Neovim plugins: `:Lazy update` inside Neovim (updates `lazy-lock.json`; commit it to keep
the new versions), or `:Lazy restore` to go back to the pinned ones.

## Uninstalling

```sh
./uninstall.sh
```

This removes the links and the shell block, and restores the files `install.sh` moved
aside. Packages, Go, the Go tools, fonts and the git settings stay (other things may use
them); remove them with your package manager, `rm -rf ~/.local/go ~/go/bin`, and
`git config --global --unset core.pager` if you want.

## Troubleshooting

**First thing to try:** `scripts/check.sh` shows what's missing or broken.

#### Alt shortcuts don't work
The terminal must send Alt as "Meta". Ghostty, GNOME Terminal, Ptyxis, Konsole, kitty,
WezTerm and Alacritty do on Linux. On macOS: Ghostty is set up for it; in iTerm2 set
*Profiles → Keys → Left Option key: Esc+*; in Terminal.app tick *Profiles → Keyboard →
Use Option as Meta key*.

#### Icons show up as boxes or question marks
The terminal isn't using a Nerd Font. Ghostty is configured for JetBrainsMono Nerd Font;
for another terminal, pick that font in its settings.

#### The screen froze after pressing Ctrl-s
Outside tmux, some terminals treat Ctrl-s as "pause". The shell setup turns that off, but
in a shell without it press `Ctrl-q` to resume.

#### gopls doesn't start in Neovim
`:checkhealth vim.lsp` inside Neovim. Usually `~/go/bin` isn't on `PATH` because the shell
setup isn't loaded yet: open a new terminal.

#### Copy from tmux doesn't reach the clipboard
Wayland needs `wl-copy` (package `wl-clipboard`), X11 needs `xclip`; the installer adds both
on Linux. Over SSH, copying uses OSC 52, which most modern terminals accept.

#### "too many open files" / file watchers stop
The inotify limit wasn't raised (`--skip-packages` skips it). Run
`echo fs.inotify.max_user_watches=524288 | sudo tee /etc/sysctl.d/90-inotify.conf && sudo sysctl --system`.

## Repository layout

```
install.sh              the installer (bash 3.2+; Linux and macOS)
uninstall.sh            undo the home-folder changes
scripts/check.sh        verify the installation
bin/tmux-sessionizer    fuzzy project switcher (t, Alt+o)
bin/clip                copy to the clipboard on any system
config/nvim/            init.lua, lazy-lock.json, KEYMAPS.md
config/tmux/tmux.conf
config/ghostty/config
config/shell/           common.sh (bash + zsh), bash.sh, zsh.sh
docs/                   workflow.md, keys.md
```

## License

[GNU General Public License v3.0](LICENSE). You may use, change and share it; if you
distribute a modified version, it must stay under the GPL too.
