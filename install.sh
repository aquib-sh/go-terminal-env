#!/usr/bin/env bash
# go-terminal-env installer: Ubuntu/Debian, Fedora, Arch Linux and macOS.
#
#   ./install.sh                 everything (asks for your sudo password once)
#   ./install.sh --help          all options
#
# Safe to re-run: installed things are skipped, links are only replaced when they
# point somewhere else, and anything it replaces is kept as <file>.bak-<timestamp>.
# Written for bash 3.2 too (macOS ships it), so no bash-4-only features.
set -euo pipefail

REPO=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)
STAMP=$(date +%Y%m%d-%H%M%S)
LOCAL_BIN=$HOME/.local/bin
STATE_DIR=${XDG_STATE_HOME:-$HOME/.local/state}/go-terminal-env

GO_MIN=1.24          # the `tool` directive in go.mod needs 1.24
NVIM_MIN=0.11.0      # native vim.lsp.config / vim.lsp.enable
TS_CLI_MIN=0.25.0    # nvim-treesitter (main branch) compiles parsers with it

GO_TOOLS="
golang.org/x/tools/gopls@latest
github.com/go-delve/delve/cmd/dlv@latest
mvdan.cc/gofumpt@latest
golang.org/x/tools/cmd/goimports@latest
gotest.tools/gotestsum@latest
github.com/air-verse/air@latest
golang.org/x/perf/cmd/benchstat@latest
golang.org/x/vuln/cmd/govulncheck@latest
github.com/golangci/golangci-lint/v2/cmd/golangci-lint@latest
"

TS_PARSERS="go gomod gosum gowork lua bash yaml json toml sql markdown markdown_inline vimdoc query diff gitcommit"

DO_PACKAGES=1 DO_GO_TOOLS=1 DO_FONTS=1 DO_GHOSTTY=1 DO_NVIM=1 DO_SHELL=1 DO_GIT=1 UPDATE=0

usage() {
    cat <<'EOF'
Usage: ./install.sh [options]

Installs the tools, links the configs from this folder into place, and sets up
Neovim's plugins. Run it again any time; it only does what is missing.

Options:
  --skip-packages     don't use the system package manager (no sudo needed)
  --skip-go-tools     don't install gopls, dlv, golangci-lint and the other Go tools
  --skip-fonts        don't install the JetBrainsMono Nerd Font
  --skip-ghostty      don't install the Ghostty terminal (servers, containers)
  --skip-nvim         don't install Neovim plugins and parsers
  --skip-shell        don't touch ~/.bashrc / ~/.zshrc
  --skip-git          don't set delta as git's pager
  --update            reinstall the Go tools and fallback binaries at their latest versions
  -h, --help          this help

Environment:
  GITHUB_TOKEN        used for GitHub API calls if set (avoids the 60/hour rate limit)
EOF
}

while [ $# -gt 0 ]; do
    case $1 in
        --skip-packages) DO_PACKAGES=0 ;;
        --skip-go-tools) DO_GO_TOOLS=0 ;;
        --skip-fonts) DO_FONTS=0 ;;
        --skip-ghostty) DO_GHOSTTY=0 ;;
        --skip-nvim) DO_NVIM=0 ;;
        --skip-shell) DO_SHELL=0 ;;
        --skip-git) DO_GIT=0 ;;
        --update) UPDATE=1 ;;
        -h|--help) usage; exit 0 ;;
        *) echo "unknown option: $1 (see --help)" >&2; exit 2 ;;
    esac
    shift
done

# ---------------------------------------------------------------- output helpers
if [ -t 1 ]; then B=$'\033[1m' BLUE=$'\033[1;34m' GREEN=$'\033[1;32m' YELLOW=$'\033[1;33m' RED=$'\033[1;31m' N=$'\033[0m'
else B="" BLUE="" GREEN="" YELLOW="" RED="" N=""; fi
step() { printf '\n%s==> %s%s\n' "$BLUE" "$*" "$N"; }
info() { printf '    %s\n' "$*"; }
ok()   { printf '    %s✓%s %s\n' "$GREEN" "$N" "$*"; }
warn() { printf '    %s!%s %s\n' "$YELLOW" "$N" "$*" >&2; WARNINGS="${WARNINGS:-}  - $*"$'\n'; }
die()  { printf '%serror:%s %s\n' "$RED" "$N" "$*" >&2; exit 1; }
have() { command -v "$1" >/dev/null 2>&1; }
# Show paths under $HOME as ~/...
# shellcheck disable=SC2088  # a literal ~ is the point here
tildify() { case $1 in "$HOME"/*) printf '~/%s' "${1#"$HOME"/}" ;; *) printf '%s' "$1" ;; esac; }

# version_ge 1.24.3 1.24  -> true. Numeric, dot-separated; ignores suffixes like -rc1.
version_ge() {
    awk -v a="$1" -v b="$2" 'BEGIN {
        n = split(a, x, "."); m = split(b, y, ".")
        for (i = 1; i <= (n > m ? n : m); i++) {
            xi = x[i] + 0; yi = y[i] + 0
            if (xi > yi) exit 0
            if (xi < yi) exit 1
        }
        exit 0
    }'
}
# First x.y or x.y.z in a string ("NVIM v0.11.6" -> 0.11.6).
first_version() { grep -oE '[0-9]+\.[0-9]+(\.[0-9]+)?' | head -1; }

# ---------------------------------------------------------------- platform
OS="" ARCH=""
case $(uname -s) in
    Darwin) OS=macos ;;
    Linux)
        [ -r /etc/os-release ] || die "can't read /etc/os-release; unsupported Linux"
        # shellcheck disable=SC1091
        . /etc/os-release
        case " ${ID:-} ${ID_LIKE:-} " in
            *" arch "*) OS=arch ;;
            *" fedora "*) OS=fedora ;;
            *" debian "*|*" ubuntu "*) OS=debian ;;
            *) die "unsupported Linux distribution '${ID:-unknown}'. Supported: Ubuntu/Debian, Fedora, Arch (and their derivatives)." ;;
        esac
        ;;
    *) die "unsupported OS $(uname -s)" ;;
esac
case $(uname -m) in
    x86_64|amd64) ARCH=x86_64 ;;
    aarch64|arm64) ARCH=aarch64 ;;
    *) die "unsupported CPU architecture $(uname -m)" ;;
esac

SUDO=""
if [ "$(id -u)" != 0 ] && [ "$OS" != macos ]; then SUDO=sudo; fi

mkdir -p "$LOCAL_BIN" "$STATE_DIR"
export PATH="$HOME/.local/go/bin:$HOME/go/bin:$LOCAL_BIN:$PATH"
[ "$OS" = macos ] && [ -x /opt/homebrew/bin/brew ] && eval "$(/opt/homebrew/bin/brew shellenv)"
[ "$OS" = macos ] && [ -x /usr/local/bin/brew ] && eval "$(/usr/local/bin/brew shellenv)"

printf '%sgo-terminal-env%s installer: %s (%s), repo %s\n' "$B" "$N" "${PRETTY_NAME:-macOS $(sw_vers -productVersion 2>/dev/null)}" "$ARCH" "$REPO"

# ---------------------------------------------------------------- system packages
pkgs_debian() {
    export DEBIAN_FRONTEND=noninteractive
    $SUDO apt-get update -qq
    local want="git curl ca-certificates tar gzip xz-utils unzip build-essential tmux fzf fd-find ripgrep
        bat eza zoxide direnv git-delta just lazygit starship wl-clipboard xclip fontconfig util-linux"
    [ "$DO_GHOSTTY" = 1 ] && want="$want ghostty"
    local p avail=""
    for p in $want; do
        # Only ask for what this release has; older ones lack lazygit, starship, ...
        apt-cache show "$p" >/dev/null 2>&1 && avail="$avail $p"
    done
    # Neovim from apt only if it is new enough (Ubuntu 24.04 has 0.9).
    local nv
    nv=$(apt-cache policy neovim 2>/dev/null | awk '/Candidate:/ {print $2}' | first_version || true)
    if [ -n "$nv" ] && version_ge "$nv" "$NVIM_MIN"; then avail="$avail neovim"; fi
    # shellcheck disable=SC2086
    $SUDO apt-get install -y -qq --no-install-recommends $avail
}

pkgs_fedora() {
    local want="git curl tar gzip xz unzip gcc make tmux fzf fd-find ripgrep bat eza zoxide direnv
        git-delta just neovim wl-clipboard xclip fontconfig util-linux golang tree-sitter-cli lazygit starship"
    # Ghostty is not in Fedora's own repositories (it's in a COPR); see the README.
    # No weak dependencies: they would pull in e.g. Node.js and its docs (hundreds of MB).
    # shellcheck disable=SC2086
    $SUDO dnf install -y --setopt=install_weak_deps=False --skip-unavailable $want 2>/dev/null \
        || $SUDO dnf install -y --setopt=install_weak_deps=False --setopt=strict=0 $want
}

pkgs_arch() {
    local want="git curl tar gzip xz unzip base-devel tmux fzf fd ripgrep bat eza zoxide direnv git-delta
        just lazygit starship neovim wl-clipboard xclip fontconfig util-linux go tree-sitter-cli"
    [ "$DO_FONTS" = 1 ] && want="$want ttf-jetbrains-mono-nerd"
    [ "$DO_GHOSTTY" = 1 ] && want="$want ghostty"
    # Arch doesn't support partial upgrades, so this upgrades the system too (-Syu).
    # shellcheck disable=SC2086
    $SUDO pacman -Syu --needed --noconfirm $want
}

pkgs_macos() {
    have brew || die "Homebrew is required on macOS. Install it from https://brew.sh, then re-run this script."
    local p
    for p in git tmux fzf fd ripgrep bat eza zoxide direnv git-delta just lazygit starship neovim go tree-sitter-cli; do
        brew list --formula "$p" >/dev/null 2>&1 || brew install "$p" || warn "brew install $p failed"
    done
    [ "$DO_GHOSTTY" = 1 ] && { brew list --cask ghostty >/dev/null 2>&1 || brew install --cask ghostty || warn "brew install --cask ghostty failed"; }
    [ "$DO_FONTS" = 1 ] && { brew list --cask font-jetbrains-mono-nerd-font >/dev/null 2>&1 || brew install --cask font-jetbrains-mono-nerd-font || warn "font install failed"; }
    return 0
}

if [ "$DO_PACKAGES" = 1 ]; then
    step "System packages ($OS)"
    if [ -n "$SUDO" ]; then
        have sudo || die "sudo is not installed. Run as root, or use --skip-packages and install the tools yourself."
        info "sudo is needed for the package manager:"
        sudo -v
    fi
    "pkgs_$OS"
    ok "packages installed"
    # Debian/Ubuntu rename two binaries; give them their usual names.
    have fdfind && ! have fd && ln -sf "$(command -v fdfind)" "$LOCAL_BIN/fd" && ok "fd -> fdfind"
    have batcat && ! have bat && ln -sf "$(command -v batcat)" "$LOCAL_BIN/bat" && ok "bat -> batcat"
else
    step "System packages: skipped (--skip-packages)"
fi

# ---------------------------------------------------------------- fallback binaries
# Anything the package manager didn't provide (or provided too old) comes from the
# project's own GitHub release, into ~/.local/bin. Linux only; Homebrew has all of them.
github_asset() { # <owner/repo> <regex for the asset file name>
    local auth=()
    [ -n "${GITHUB_TOKEN:-}" ] && auth=(-H "Authorization: Bearer $GITHUB_TOKEN")
    curl -fsSL ${auth[@]+"${auth[@]}"} "https://api.github.com/repos/$1/releases/latest" \
        | grep -oE '"browser_download_url": *"[^"]+"' | cut -d'"' -f4 \
        | grep -E "/$2\$" | head -1
}

install_release_bin() { # <name> <owner/repo> <asset regex>
    local name=$1 url tmp bin
    url=$(github_asset "$2" "$3") || true
    [ -n "$url" ] || { warn "$name: no release asset matching $3 in $2"; return 0; }
    tmp=$(mktemp -d)
    case $url in
        *.tar.gz|*.tgz) curl -fsSL "$url" | tar -xz -C "$tmp" ;;
        *.gz) curl -fsSL "$url" | gunzip > "$tmp/$name" ;;
        *) curl -fsSL "$url" -o "$tmp/$name" ;;
    esac
    bin=$(find "$tmp" -type f -name "$name" | head -1)
    [ -n "$bin" ] || { warn "$name: binary not found in $url"; rm -rf "$tmp"; return 0; }
    install -m 0755 "$bin" "$LOCAL_BIN/$name"
    rm -rf "$tmp"
    ok "$name $("$LOCAL_BIN/$name" --version 2>/dev/null | first_version) (from $2 releases)"
}

install_nvim_release() {
    local a=$ARCH; [ "$a" = aarch64 ] && a=arm64
    local url="https://github.com/neovim/neovim/releases/latest/download/nvim-linux-$a.tar.gz"
    rm -rf "$HOME/.local/opt/nvim"
    mkdir -p "$HOME/.local/opt/nvim"
    curl -fsSL "$url" | tar -xz -C "$HOME/.local/opt/nvim" --strip-components=1
    ln -sf "$HOME/.local/opt/nvim/bin/nvim" "$LOCAL_BIN/nvim"
    ok "neovim $(nvim --version | first_version) (official release, ~/.local/opt/nvim)"
}

# needs_bin <cmd> [min-version]: true when missing, too old, or --update for our own copy.
needs_bin() {
    have "$1" || return 0
    [ "$UPDATE" = 1 ] && [ "$(command -v "$1")" = "$LOCAL_BIN/$1" ] && return 0
    [ -z "${2:-}" ] && return 1
    local v; v=$("$1" --version 2>/dev/null | first_version)
    ! version_ge "${v:-0}" "$2"
}

if [ "$OS" != macos ]; then
    step "Tools missing from the package manager"
    have curl || die "curl is missing; install it (or drop --skip-packages)"
    a=$ARCH; a_alt=$ARCH; [ "$ARCH" = aarch64 ] && a_alt=arm64   # projects disagree on the name
    needs_bin nvim "$NVIM_MIN" && install_nvim_release
    needs_bin lazygit && install_release_bin lazygit jesseduffield/lazygit "lazygit_[0-9.]+_[Ll]inux_(${a}|${a_alt})\.tar\.gz"
    needs_bin starship && install_release_bin starship starship/starship "starship-${a}-unknown-linux-musl\.tar\.gz"
    needs_bin just && install_release_bin just casey/just "just-[0-9.]+-${a}-unknown-linux-musl\.tar\.gz"
    needs_bin eza && install_release_bin eza eza-community/eza "eza_${a}-unknown-linux-(musl|gnu)\.tar\.gz"
    needs_bin delta && install_release_bin delta dandavison/delta "delta-[0-9.]+-${a}-unknown-linux-(musl|gnu)\.tar\.gz"
    ts_a=x64; [ "$ARCH" = aarch64 ] && ts_a=arm64
    needs_bin tree-sitter "$TS_CLI_MIN" && install_release_bin tree-sitter tree-sitter/tree-sitter "tree-sitter-linux-${ts_a}\.gz"
    ok "done"
fi

# ---------------------------------------------------------------- Go
step "Go"
go_version() { go env GOVERSION 2>/dev/null | first_version; }
if have go && version_ge "$(go_version)" "$GO_MIN"; then
    ok "go $(go_version) ($(command -v go))"
elif [ "$OS" = macos ]; then
    die "go $GO_MIN+ is needed; run: brew install go"
else
    v=$(curl -fsSL 'https://go.dev/VERSION?m=text' | head -1)
    ga=amd64; [ "$ARCH" = aarch64 ] && ga=arm64
    info "installing $v to ~/.local/go (the distro's Go is missing or older than $GO_MIN)"
    rm -rf "$HOME/.local/go"
    curl -fsSL "https://go.dev/dl/$v.linux-$ga.tar.gz" | tar -xz -C "$HOME/.local"
    hash -r
    ok "go $(go_version) (~/.local/go)"
fi

if [ "$DO_GO_TOOLS" = 1 ]; then
    for pkg in $GO_TOOLS; do
        name=${pkg%@*}; name=${name##*/}
        if [ "$UPDATE" = 0 ] && [ -x "$(go env GOPATH)/bin/$name" ]; then
            ok "$name (already installed)"
            continue
        fi
        info "go install $pkg"
        if go install "$pkg"; then ok "$name"; else warn "go install $pkg failed"; fi
    done
else
    info "Go tools: skipped (--skip-go-tools)"
fi

# ---------------------------------------------------------------- font
if [ "$DO_FONTS" = 1 ] && [ "$OS" != macos ] && [ "$OS" != arch ]; then
    step "Font: JetBrainsMono Nerd Font"
    if fc-list 2>/dev/null | grep -i 'JetBrainsMono Nerd Font' >/dev/null; then
        ok "already installed"
    else
        fdir=${XDG_DATA_HOME:-$HOME/.local/share}/fonts/JetBrainsMonoNerdFont
        mkdir -p "$fdir"
        # Only the regular family (16 files), not the Mono/Propo variants.
        curl -fsSL https://github.com/ryanoasis/nerd-fonts/releases/latest/download/JetBrainsMono.tar.xz \
            | tar -xJ -C "$fdir" --wildcards 'JetBrainsMonoNerdFont-*.ttf'
        fc-cache -f "$fdir" >/dev/null 2>&1 || true
        ok "installed to $fdir"
    fi
fi

# ---------------------------------------------------------------- config links
step "Linking configs from $REPO"
BACKUPS="$STATE_DIR/backups"
link() { # <source in repo> <destination>
    local src=$1 dst=$2
    mkdir -p "$(dirname "$dst")"
    if [ -L "$dst" ] && [ "$(readlink "$dst")" = "$src" ]; then
        ok "$(tildify "$dst")"
        return 0
    fi
    if [ -e "$dst" ] || [ -L "$dst" ]; then
        mv "$dst" "$dst.bak-$STAMP"
        echo "$dst.bak-$STAMP" >> "$BACKUPS"
        info "kept your old $(tildify "$dst") as $(tildify "$dst.bak-$STAMP")"
    fi
    ln -s "$src" "$dst"
    ok "$(tildify "$dst") -> repo"
}
CONFIG=${XDG_CONFIG_HOME:-$HOME/.config}
link "$REPO/config/tmux/tmux.conf" "$CONFIG/tmux/tmux.conf"
link "$REPO/config/ghostty/config" "$CONFIG/ghostty/config"
link "$REPO/config/nvim" "$CONFIG/nvim"
link "$REPO/bin/tmux-sessionizer" "$LOCAL_BIN/tmux-sessionizer"
link "$REPO/bin/clip" "$LOCAL_BIN/clip"
# tmux reads ~/.tmux.conf instead of ~/.config/tmux/tmux.conf when it exists.
if [ -e "$HOME/.tmux.conf" ]; then
    mv "$HOME/.tmux.conf" "$HOME/.tmux.conf.bak-$STAMP"
    echo "$HOME/.tmux.conf.bak-$STAMP" >> "$BACKUPS"
    info "moved ~/.tmux.conf aside (it would override ours): ~/.tmux.conf.bak-$STAMP"
fi

# ---------------------------------------------------------------- shell
add_block() { # <rc file> <line to source>
    local rc=$1 tmp
    touch "$rc"
    tmp=$(mktemp)
    # Drop an old block (the repo may have moved), then append the current one.
    awk '/^# >>> go-terminal-env >>>$/ {skip=1} !skip {print} /^# <<< go-terminal-env <<<$/ {skip=0}' "$rc" > "$tmp"
    printf '\n# >>> go-terminal-env >>>\n%s\n# <<< go-terminal-env <<<\n' "$2" >> "$tmp"
    # Keep the file itself (it may be a symlink into someone's dotfiles).
    cat "$tmp" > "$rc"
    rm -f "$tmp"
    ok "$(tildify "$rc") sources the repo's shell setup"
}
if [ "$DO_SHELL" = 1 ]; then
    step "Shell"
    add_block "$HOME/.bashrc" "[ -f \"$REPO/config/shell/bash.sh\" ] && . \"$REPO/config/shell/bash.sh\""
    if have zsh; then
        add_block "${ZDOTDIR:-$HOME}/.zshrc" "[ -f \"$REPO/config/shell/zsh.sh\" ] && source \"$REPO/config/shell/zsh.sh\""
    fi
    # macOS login shells read ~/.bash_profile, not ~/.bashrc.
    if [ "$OS" = macos ] && ! grep -qs 'bashrc' "$HOME/.bash_profile"; then
        printf '\n[ -f ~/.bashrc ] && . ~/.bashrc\n' >> "$HOME/.bash_profile"
    fi
fi

# ---------------------------------------------------------------- git
if [ "$DO_GIT" = 1 ] && have delta; then
    step "git: delta for diffs"
    gitset() {
        local cur; cur=$(git config --global --get "$1" || true)
        if [ -z "$cur" ]; then git config --global "$1" "$2"; ok "$1 = $2"
        elif [ "$cur" = "$2" ]; then ok "$1 = $2"
        else info "$1 is '$cur' already; left alone"; fi
    }
    gitset core.pager delta
    gitset interactive.diffFilter "delta --color-only"
    gitset delta.navigate true
    gitset delta.line-numbers true
    gitset merge.conflictStyle zdiff3
fi

# ---------------------------------------------------------------- file watching (Linux)
if [ "$OS" != macos ] && [ "$DO_PACKAGES" = 1 ]; then
    cur=$(cat /proc/sys/fs/inotify/max_user_watches 2>/dev/null || echo 0)
    if [ "$cur" -lt 524288 ]; then
        step "File watchers: raising inotify limit ($cur -> 524288) for air, gotestsum --watch and gopls"
        # Best effort: minimal systems (containers) may lack /etc/sysctl.d or sysctl.
        if $SUDO mkdir -p /etc/sysctl.d \
            && echo 'fs.inotify.max_user_watches=524288' | $SUDO tee /etc/sysctl.d/90-inotify.conf >/dev/null; then
            $SUDO sysctl -q -p /etc/sysctl.d/90-inotify.conf 2>/dev/null || info "applies after the next reboot"
        else
            warn "couldn't raise the inotify limit; see Troubleshooting in the README"
        fi
    fi
fi

# ---------------------------------------------------------------- Neovim plugins
if [ "$DO_NVIM" = 1 ]; then
    step "Neovim plugins (pinned in config/nvim/lazy-lock.json)"
    nvim --headless "+Lazy! restore" +qa 2>&1 | grep -v '^$' || true
    ok "plugins restored"
    if have tree-sitter && have cc; then
        info "compiling tree-sitter parsers: $TS_PARSERS"
        # shellcheck disable=SC2086  # split the list on purpose
        list=$(printf "'%s'," $TS_PARSERS)
        nvim --headless -c "lua require('nvim-treesitter').install({${list%,}}):wait(600000)" +qa 2>&1 \
            | grep -iE 'error|fail' || true
        ok "parsers ready"
    else
        warn "tree-sitter CLI or a C compiler missing: Neovim falls back to its basic syntax highlighting"
    fi
fi

# ---------------------------------------------------------------- check
step "Check"
"$REPO/scripts/check.sh" || warn "some checks failed (see above)"

printf '\n%sDone.%s ' "$GREEN" "$N"
if [ -n "${WARNINGS:-}" ]; then
    printf 'With warnings:\n%s' "$WARNINGS"
else
    printf '\n'
fi
cat <<EOF

Next:
  1. Open a new terminal (or run: exec \$SHELL) to load the shell setup.
  2. Type ${B}t${N} to pick a project; it opens in tmux with Neovim ready.
  3. Read ${B}docs/workflow.md${N} for the day-to-day loop and ${B}docs/keys.md${N} for every key.
EOF
